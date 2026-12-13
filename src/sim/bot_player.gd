class_name BotPlayer
extends RefCounted
## A simple player made of rules. The balance test uses it to play whole campaigns and the
## autoplay tool uses it to really play the game on screen. It is not smart on purpose:
## posts towards the threat (or a plain ring), flare when crowded or at a light-eater, pulse
## when cornered, buy the cheapest node.

## STATIC raises a ring of posts once and leaves it alone. MOVING stands them where the
## horde presses and moves them when it changes sides. Both work the lantern the same way,
## so the difference is what placement is worth.
enum Style { STATIC, MOVING }

const RING: float = 0.62
const FLARE_CROWD: int = 5
const FLARE_KEEP_OIL: float = 0.25
const PULSE_CROWD: int = 3
## Tower types in the order the bot likes to fill its slots.
const TASTE: PackedInt32Array = [
	TowerTypes.SPARK,
	TowerTypes.BEAM,
	TowerTypes.MORTAR,
	TowerTypes.SPARK,
	TowerTypes.BELL,
	TowerTypes.BEAM,
]

## Where the moving posts stand: a share of the light edge on that side.
const STAND: float = 0.62
## A person needs about this long to click a post and its new place.
const MOVE_EVERY: float = 0.9
const MOVE_SLACK: float = 52.0
## The moving bot sees the threat as this many slices around the lantern.
const SLICES: int = 16
## What one post leaves of the threat in its own slice and the ones next to it.
const COVERED: float = 0.55
## A move costs setup time: the new side must be this many times worse than the old one.
const MOVE_WORTH: float = 1.0
## The bot looks this many light radii far for the horde.
const THREAT_REACH: float = 2.2

var style: Style = Style.MOVING
## Share of the light radius the static ring stands at.
var ring: float = RING
var moves: int = 0
var input: NightInput = NightInput.new()
## Depth the bot wants before it lights the dawn node.
var dawn_depth: int = 3

var _flaring: bool = false
var _move_wait: float = 0.0
var _threat: PackedFloat32Array = PackedFloat32Array()
var _spots: PackedVector2Array = PackedVector2Array()


## Fills every free slot: a ring, or an arc that faces the front.
func place_towers(sim: NightSim) -> int:
	var placed: int = 0
	if style == Style.MOVING:
		_plan(sim, mini(sim.params.tower_slots, NightTowers.MAX_TOWERS))
		for spot: Vector2 in _spots:
			if sim.towers.slots_free(sim) <= 0:
				break
			if sim.towers.place(sim, pick_type(sim.params, sim.towers.count), spot) >= 0:
				placed += 1
	var slots: int = sim.params.tower_slots
	var attempt: int = 0
	while sim.towers.slots_free(sim) > 0 and attempt < 48:
		var index: int = sim.towers.count
		var angle: float = TAU * (float(index) / float(maxi(slots, 1)) + float(attempt) * 0.07)
		var radius: float = maxf(sim.light * ring, sim.towers.nearest(sim) + 4.0)
		var at: Vector2 = Vector2.RIGHT.rotated(angle - PI * 0.5) * radius
		if sim.towers.place(sim, pick_type(sim.params, index), at) >= 0:
			placed += 1
		else:
			attempt += 1
	return placed


## Tower type for a slot: the bot's taste, limited to what is unlocked.
func pick_type(params: NightParams, slot: int) -> int:
	for offset: int in TASTE.size():
		var type: int = TASTE[(slot + offset) % TASTE.size()]
		if params.tower_unlocked[type]:
			return type
	return TowerTypes.SPARK


## Input for the next tick.
func decide(sim: NightSim) -> NightInput:
	if style == Style.MOVING:
		_reposition(sim)
	var crowd: int = sim.lit_count()
	var oil_share: float = sim.oil / maxf(sim.params.oil_max, 1.0)
	if _flaring:
		_flaring = crowd >= 2 and sim.oil > 0.0
	else:
		_flaring = crowd >= FLARE_CROWD and oil_share >= FLARE_KEEP_OIL
	input.flare = _flaring
	var close: int = sim.count_within(sim.light * 0.45)
	input.pulse = sim.pulse_ready() and close >= PULSE_CROWD
	input.cursor_active = sim.embers.count > 0
	if _flaring:
		# The pointer aims the flare: at a gloom that sits in its dark wedge, else at the
		# side the horde comes from.
		input.cursor_active = true
		input.cursor = Vector2.RIGHT.rotated(_flare_angle(sim)) * sim.light
	elif input.cursor_active:
		var oldest: int = 0
		input.cursor = Vector2(sim.embers.x[oldest], sim.embers.y[oldest])
	return input


func _flare_angle(sim: NightSim) -> float:
	for index: int in sim.e_count:
		if sim.e_type[index] != EnemyTypes.GLOOM:
			continue
		if sim.e_dist[index] <= sim.gloom_stop(sim.e_x[index], sim.e_y[index]) + 1.0:
			return atan2(sim.e_y[index], sim.e_x[index])
	return threat_angle(sim)


## Side with the most threat near the light: what a person sees on screen.
func threat_angle(sim: NightSim) -> float:
	_measure_threat(sim)
	var best: int = 0
	for slice: int in SLICES:
		if _threat[slice] > _threat[best]:
			best = slice
	return float(best) * TAU / float(SLICES)


## Threat per slice: tough nightmares close to the flame count most, and the announced
## front counts a little before anything has arrived from it.
func _measure_threat(sim: NightSim) -> void:
	_threat.resize(SLICES)
	_threat.fill(0.0)
	var near: float = sim.light * THREAT_REACH
	var slice_width: float = TAU / float(SLICES)
	for index: int in sim.e_count:
		var distance: float = sim.e_dist[index]
		if distance > near or distance < 1.0:
			continue
		var angle: float = fposmod(atan2(sim.e_y[index], sim.e_x[index]), TAU)
		var slice: int = int(angle / slice_width + 0.5) % SLICES
		var weight: float = (2.0 + sim.e_hp[index]) * sim.e_speed[index] / (distance * distance)
		_threat[slice] += weight
		_threat[(slice + 1) % SLICES] += weight * 0.5
		_threat[(slice + SLICES - 1) % SLICES] += weight * 0.5
	var front: int = int(fposmod(sim.director.front_angle, TAU) / slice_width + 0.5) % SLICES
	_threat[front] += 0.5


## Picks a spot per post: each covers the slice with the most threat that is left.
func _plan(sim: NightSim, posts: int) -> void:
	_measure_threat(sim)
	_spots.clear()
	for post: int in mini(posts, SLICES):
		var best: int = -1
		for slice: int in SLICES:
			if _threat[slice] >= 0.0 and (best < 0 or _threat[slice] > _threat[best]):
				best = slice
		var way: Vector2 = Vector2.RIGHT.rotated(float(best) * TAU / float(SLICES))
		var edge: float = sim.light_towards(way.x, way.y)
		_spots.append(way * maxf(edge * STAND, sim.towers.nearest(sim) + 3.0))
		# A negative slice is taken, so two posts never share one.
		_threat[best] = -1.0
		for side: int in [1, SLICES - 1, 2, SLICES - 2]:
			_threat[(best + side) % SLICES] *= COVERED


## Moves one post at a time from where it is not needed to a spot nobody covers.
func _reposition(sim: NightSim) -> void:
	_move_wait -= sim.dt
	if _move_wait > 0.0:
		return
	_move_wait = MOVE_EVERY
	var towers: NightTowers = sim.towers
	_plan(sim, towers.count)
	_measure_threat(sim)
	var idle: Array[int] = []
	for index: int in towers.count:
		idle.append(index)
	var open_spot: int = -1
	for spot: int in _spots.size():
		var closest: int = -1
		var closest_gap: float = MOVE_SLACK
		for index: int in idle:
			var gap: float = towers.position(index).distance_to(_spots[spot])
			if gap < closest_gap:
				closest = index
				closest_gap = gap
		if closest >= 0:
			idle.erase(closest)
		elif open_spot < 0:
			open_spot = spot
	if open_spot < 0 or idle.is_empty():
		return
	var calm: int = idle[0]
	for index: int in idle:
		if _threat_at(towers.position(index)) < _threat_at(towers.position(calm)):
			calm = index
	if _threat_at(_spots[open_spot]) < _threat_at(towers.position(calm)) * MOVE_WORTH:
		return
	if towers.move(sim, calm, _spots[open_spot]):
		moves += 1


func _threat_at(at: Vector2) -> float:
	return _threat[int(fposmod(at.angle(), TAU) / TAU * float(SLICES) + 0.5) % SLICES]


## Node the bot buys next, "" when it cannot afford anything it wants.
func choose_purchase(progress: Progress, full_game: bool) -> String:
	var best: String = ""
	var best_cost: int = 0
	for id: String in SkillTree.ids():
		if progress.check_buy(id, full_game) != Progress.BuyCheck.OK:
			continue
		if id == SkillTree.DAWN and progress.depth < dawn_depth:
			continue
		var cost: int = SkillTree.cost(id)
		if id == SkillTree.DAWN:
			return id
		if best.is_empty() or cost < best_cost:
			best = id
			best_cost = cost
	return best


## Spends embers until nothing more is wanted. Returns the ids bought.
func shop(progress: Progress, full_game: bool) -> PackedStringArray:
	var bought: PackedStringArray = PackedStringArray()
	var id: String = choose_purchase(progress, full_game)
	while not id.is_empty():
		progress.buy(id, full_game)
		bought.append(id)
		id = choose_purchase(progress, full_game)
	return bought


## Plays one whole night without a view and applies it to the progress.
func play_night(progress: Progress, tick_seconds: float = 1.0 / 30.0) -> NightResult:
	var sim: NightSim = NightSim.new(progress.build_params(), tick_seconds)
	_flaring = false
	_move_wait = 0.0
	input = NightInput.new()
	sim.step(input)
	place_towers(sim)
	while not sim.over:
		sim.step(decide(sim))
	var result: NightResult = sim.result()
	progress.set_towers(sim.towers.layout())
	progress.apply_result(result)
	return result
