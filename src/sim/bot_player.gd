class_name BotPlayer
extends RefCounted
## A simple player made of rules. The balance test uses it to play whole campaigns and the
## autoplay tool uses it to really play the game on screen. It is not smart on purpose:
## posts towards the threat (or a plain ring), flare when crowded or at a light-eater, pulse
## when cornered, buy the cheapest node.

## STATIC raises a ring of posts once and leaves it alone. MOVING walks single posts to where
## the horde presses, one after the other. MARCHING gives one order for all posts when the
## horde changes sides and corrects a single post now and then. All work the lantern the
## same way, so the difference is what placement and the hands are worth.
enum Style { STATIC, MOVING, MARCHING }

const RING: float = 0.62
const FLARE_CROWD: int = 5
const FLARE_KEEP_OIL: float = 0.25
const PULSE_CROWD: int = 3
## Seconds between two looks at the crowd.
const LOOK_EVERY: float = 0.06
## Tower types in the order the bot likes to fill its slots.
const TASTE: PackedInt32Array = [
	TowerTypes.SPARK,
	TowerTypes.BEAM,
	TowerTypes.MORTAR,
	TowerTypes.SPARK,
	TowerTypes.BELL,
	TowerTypes.BEAM,
]

## Slots the late posts take once they are unlocked.
const LENS_SLOT: int = 3
const HORN_SLOT: int = 4
const WIRE_SLOT: int = 5
## A post is moved off its crack when it has sunk this far.
const TOO_DEEP: float = 0.7
## How far around the light a post that must leave its spot looks for a new one, radians.
const STEP_ASIDE: float = 0.3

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
## A march is an order for everybody: only when the threat is clearly on another side.
const MARCH_EVERY: float = 0.8
const BEAM_LOOK: int = 60
## With so many close to the flame the beam is needed at home.
const BEAM_CALLED: int = 6
const MARCH_OFF: float = 1.0
const MARCH_WORTH: float = 1.6
## Seconds between two single posts the marching bot corrects by hand.
const CORRECT_EVERY: float = 3.0
## Twists the bot likes, best first.
const TWISTS: PackedStringArray = [
	NightModifiers.SKITTERS,
	NightModifiers.GLOOM_TIDE,
	NightModifiers.LOW_WICK,
	NightModifiers.TEMPEST,
	NightModifiers.TWO_FRONTS,
	NightModifiers.TIDES,
	NightModifiers.RESTLESS,
	NightModifiers.ECLIPSE,
	NightModifiers.STILL_AIR,
	NightModifiers.HUNGRY,
	NightModifiers.DRY_WELL,
	NightModifiers.ROOTED,
]
## What the bot takes of the things a night leaves, best first.
const FINDS: PackedStringArray = [
	"rim",
	"valve",
	"glove",
	"fuse",
	"mirror",
	"eye",
	"soot",
	"whistle",
	"flint",
	"bellows",
	"match",
	"pane",
	"wick",
	"sight",
	"salt",
	"cowl",
	"flask",
	"sieve",
	"feather",
]
## An oath node is bought before common ones that cost up to this much less.
const OATH_LOVE: float = 0.55

var style: Style = Style.MARCHING
## Oath the bot swears, "" for whichever comes first.
var oath: String = ""
## Share of the light radius the static ring stands at.
var ring: float = RING
var moves: int = 0
var marches: int = 0
var input: NightInput = NightInput.new()

var _flaring: bool = false
var _look_wait: float = 0.0
var _crowd: int = 0
var _close: int = 0
var _move_wait: float = 0.0
var _march_wait: float = 0.0
var _threat: PackedFloat32Array = PackedFloat32Array()
var _spots: PackedVector2Array = PackedVector2Array()
## Posts of the night before, for players that leave them where they stood.
var _layout: Array[Vector3] = []


## Fills every free slot: a ring, or an arc that faces the front.
func place_towers(sim: NightSim) -> int:
	var placed: int = 0
	if style != Style.STATIC:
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
		var share: float = NightFinds.stand(sim.params, ring)
		var radius: float = maxf(sim.light * share, sim.towers.nearest(sim) + 4.0)
		var at: Vector2 = Vector2.RIGHT.rotated(angle - PI * 0.5) * radius
		if sim.terrain.place != Places.NONE:
			at = sim.towers.free_spot(sim, at, _standing(sim))
		if sim.towers.place(sim, pick_type(sim.params, index), at) >= 0:
			placed += 1
		else:
			attempt += 1
	return placed


func _standing(sim: NightSim) -> PackedVector2Array:
	var taken: PackedVector2Array = PackedVector2Array()
	for index: int in sim.towers.count:
		taken.append(sim.towers.position(index))
	return taken


## Tower type for a slot: the bot's taste, limited to what is unlocked.
func pick_type(params: NightParams, slot: int) -> int:
	if slot == LENS_SLOT and params.tower_unlocked[TowerTypes.LENS]:
		return TowerTypes.LENS
	if slot == HORN_SLOT and params.tower_unlocked[TowerTypes.HORN]:
		return TowerTypes.HORN
	if slot == WIRE_SLOT and params.tower_unlocked[TowerTypes.WIRE]:
		return TowerTypes.WIRE
	for offset: int in TASTE.size():
		var type: int = TASTE[(slot + offset) % TASTE.size()]
		if params.tower_unlocked[type]:
			return type
	return TowerTypes.SPARK


## Input for the next tick.
func decide(sim: NightSim) -> NightInput:
	if style != Style.STATIC:
		_reposition(sim)
	_look_wait -= sim.dt
	if _look_wait <= 0.0:
		# Nobody counts a horde sixty times a second.
		_look_wait = LOOK_EVERY
		_crowd = sim.lit_count()
		_close = sim.count_within(sim.light * 0.45)
	var crowd: int = _crowd
	var oil_share: float = sim.oil / maxf(sim.params.oil_max, 1.0)
	var enough: int = 3 if oath == "flame" else FLARE_CROWD
	if _flaring:
		_flaring = crowd >= 2 and sim.oil > 0.0
	else:
		_flaring = crowd >= enough and oil_share >= FLARE_KEEP_OIL
	if _boss_angle(sim) != INF and sim.boss.saves_flare():
		var ready: bool = oil_share >= (0.0 if _flaring or sim.boss.is_diving_soon() else 0.5)
		_flaring = sim.boss.wants_flare() and ready
	if _burns_boss(sim):
		_flaring = sim.oil > 0.0
	input.flare = _flaring
	input.pulse = sim.pulse_ready() and _close >= PULSE_CROWD
	if sim.boss != null and sim.boss.saves_pulse():
		input.pulse = sim.pulse_ready() and sim.boss.wants_pulse()
	input.cursor_active = sim.embers.count > 0
	if _flaring:
		# The pointer aims the flare: at a gloom that sits in its dark wedge, else at the
		# side the horde comes from.
		input.cursor_active = true
		input.cursor = Vector2.RIGHT.rotated(_flare_angle(sim)) * sim.light
	elif input.cursor_active:
		var oldest: int = 0
		input.cursor = Vector2(sim.embers.x[oldest], sim.embers.y[oldest])
	if sim.terrain.has_beam and not _flaring:
		input.cursor_active = true
		input.cursor = _beam_point(sim)
	input.march = false
	if style == Style.MARCHING:
		_order_march(sim)
	return input


## One order for all posts once the horde presses on another side than they stand on.
func _order_march(sim: NightSim) -> void:
	_march_wait -= sim.dt
	if _march_wait > 0.0 or sim.towers.count < 2 or not sim.towers.can_march(sim):
		return
	_march_wait = MARCH_EVERY
	if sim.boss is WeaverBoss and sim.boss.mood == NightBoss.Mood.DIVE:
		# Any march tears the threads, this one leads to where it falls.
		_give_order(sim, sim.boss.angle)
		return
	var side: float = sim.terrain.snap(threat_angle(sim))
	if _boss_angle(sim) != INF and sim.boss.mood == NightBoss.Mood.BARE:
		side = sim.terrain.snap(sim.boss.angle)
	var middle: Vector2 = Vector2.ZERO
	for index: int in sim.towers.count:
		middle += sim.towers.position(index)
	if absf(angle_difference(middle.angle(), side)) < MARCH_OFF:
		return
	var there: float = _threat_at(Vector2.RIGHT.rotated(side))
	if there < _threat_at(middle) * MARCH_WORTH:
		return
	_give_order(sim, side)


func _give_order(sim: NightSim, side: float) -> void:
	input.march = true
	input.cursor_active = true
	input.cursor = Vector2.RIGHT.rotated(side) * sim.light
	marches += 1
	_move_wait = CORRECT_EVERY


## Where the boss is, INF when there is none.
func _boss_angle(sim: NightSim) -> float:
	if sim.boss == null or not sim.boss.is_awake():
		return INF
	return sim.boss.angle


## With the oath of the flame the cone itself burns a boss that lies bare.
func _burns_boss(sim: NightSim) -> bool:
	if sim.params.cone_burn <= 0.0 or _boss_angle(sim) == INF:
		return false
	return sim.boss.mood == NightBoss.Mood.BARE


## The beam follows the pointer, so it only sweeps embers that lie on the side of the horde.
func _beam_point(sim: NightSim) -> Vector2:
	if sim.boss != null and sim.boss.wants_beam() and _close < BEAM_CALLED:
		return sim.boss.position()
	var side: float = threat_angle(sim)
	for index: int in mini(sim.embers.count, BEAM_LOOK):
		var at: Vector2 = Vector2(sim.embers.x[index], sim.embers.y[index])
		if absf(angle_difference(at.angle(), side)) < Places.BEAM_HALF * 0.6:
			return at
	return Vector2.RIGHT.rotated(side) * sim.light


func _flare_angle(sim: NightSim) -> float:
	if _boss_angle(sim) != INF and (sim.boss.wants_flare() or _burns_boss(sim)):
		return sim.boss.angle
	var index: int = sim.e_type.find(EnemyTypes.GLOOM)
	while index >= 0 and index < sim.e_count:
		if sim.e_dist[index] <= sim.gloom_stop(sim.e_x[index], sim.e_y[index]) + 1.0:
			return atan2(sim.e_y[index], sim.e_x[index])
		index = sim.e_type.find(EnemyTypes.GLOOM, index + 1)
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
	var threat: PackedFloat32Array = _threat
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var dists: PackedFloat32Array = sim.e_dist
	var hps: PackedFloat32Array = sim.e_hp
	var speeds: PackedFloat32Array = sim.e_speed
	for index: int in sim.e_count:
		var distance: float = dists[index]
		if distance > near or distance < 1.0:
			continue
		var angle: float = atan2(ys[index], xs[index])
		if angle < 0.0:
			angle += TAU
		var slice: int = int(angle / slice_width + 0.5) % SLICES
		var weight: float = (2.0 + hps[index]) * speeds[index] / (distance * distance)
		threat[slice] += weight
		weight *= 0.5
		threat[(slice + 1) % SLICES] += weight
		threat[(slice + SLICES - 1) % SLICES] += weight
	var front: int = int(fposmod(sim.director.front_angle, TAU) / slice_width + 0.5) % SLICES
	_threat[front] += 0.5


## Picks a spot per post: each covers the slice with the most threat that is left.
func _plan(sim: NightSim, posts: int) -> void:
	_measure_threat(sim)
	_spots.clear()
	if sim.terrain.is_bridge:
		# Two ends and one of them in the dark: everybody to where the light leans.
		var end: Vector2 = Vector2.RIGHT.rotated(sim.terrain.snap(sim.wind_angle))
		var out: float = sim.towers.nearest(sim) + 12.0
		for post: int in posts:
			_spots.append(sim.towers.free_spot(sim, end * out, _spots))
		return
	for post: int in mini(posts, SLICES):
		var best: int = -1
		for slice: int in SLICES:
			if _threat[slice] >= 0.0 and (best < 0 or _threat[slice] > _threat[best]):
				best = slice
		var way: Vector2 = Vector2.RIGHT.rotated(float(best) * TAU / float(SLICES))
		var edge: float = sim.light_towards(way.x, way.y)
		var share: float = NightFinds.stand(sim.params, STAND)
		var wish: Vector2 = way * maxf(edge * share, sim.towers.nearest(sim) + 3.0)
		if sim.terrain.place != Places.NONE:
			wish = sim.towers.free_spot(sim, wish, _spots)
		_spots.append(wish)
		# A negative slice is taken, so two posts never share one.
		_threat[best] = -1.0
		for side: int in [1, SLICES - 1, 2, SLICES - 2]:
			_threat[(best + side) % SLICES] *= COVERED


## Moves one post at a time from where it is not needed to a spot nobody covers.
func _reposition(sim: NightSim) -> void:
	_move_wait -= sim.dt
	if _move_wait > 0.0:
		return
	var by_hand: bool = style == Style.MOVING or sim.towers.count < 3
	_move_wait = MOVE_EVERY if by_hand else CORRECT_EVERY
	var towers: NightTowers = sim.towers
	if _save_post(sim):
		return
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


## A post that was put out, that is tied or that sinks into the ice takes a step aside.
func _save_post(sim: NightSim) -> bool:
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		if towers.is_awake(sim, index) and towers.sunk(sim, index) < TOO_DEEP:
			continue
		for turn: float in [STEP_ASIDE, -STEP_ASIDE, STEP_ASIDE * 2.0, -STEP_ASIDE * 2.0]:
			if towers.move(sim, index, towers.position(index).rotated(turn)):
				moves += 1
				return true
	return false


func _threat_at(at: Vector2) -> float:
	return _threat[int(fposmod(at.angle(), TAU) / TAU * float(SLICES) + 0.5) % SLICES]


## Node the bot buys next, "" when it cannot afford anything it wants.
func choose_purchase(progress: Progress, full_game: bool) -> String:
	var best: String = ""
	var best_cost: int = 0
	for id: String in SkillTree.ids():
		if progress.check_buy(id, full_game) != Progress.BuyCheck.OK:
			continue
		var cost: int = SkillTree.cost(id)
		if not SkillTree.oath(id).is_empty() and not oath.is_empty():
			if SkillTree.oath(id) != oath:
				continue
			cost = int(float(cost) * OATH_LOVE)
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


## What the bot plays next: a twist when it must pick one, the last night as soon as it is
## open, and after losing that one ordinary night first to grow.
func choose_night(progress: Progress) -> String:
	var offered: PackedStringArray = progress.choices()
	if offered.is_empty():
		return ""
	if progress.is_last_night() and progress.tries % 2 == 0:
		return Progress.LAST_NIGHT
	# Like a player who knows the build: a late twist that argues with the own oath is taken
	# last. The first six are taken as before, the journey numbers were measured with them.
	for against: bool in [false, true]:
		for id: String in TWISTS:
			var late: bool = NightModifiers.IDS.find(id) >= NightModifiers.FIRST_LATE
			var argues: bool = late and NightModifiers.argues(id) == oath and not oath.is_empty()
			if offered.has(id) and argues == against:
				return id
	return offered[0]


## Which of the two things the night left helps the posts most, "" when it left nothing.
func choose_find(progress: Progress) -> String:
	var offered: PackedStringArray = Keepsakes.offer(progress)
	var last: String = ""
	for id: String in FINDS:
		if not offered.has(id):
			continue
		# In the smoke of the wood the light shrinks where a side is held: a post at its rim sleeps.
		if id == "rim" and progress.place == Places.WOOD:
			last = id
			continue
		return id
	return last


## Takes it.
func take_find(progress: Progress) -> String:
	var id: String = choose_find(progress)
	return id if Keepsakes.take(progress, id) else ""


## Plays one whole night without a view and applies it to the progress. choice is what the
## twist panel would give, "" leaves it to the bot.
func play_night(
	progress: Progress, tick_seconds: float = 1.0 / 30.0, choice: String = ""
) -> NightResult:
	var picked: String = choose_night(progress) if choice.is_empty() else choice
	var sim: NightSim = NightSim.new(progress.build_params(picked), tick_seconds)
	_flaring = false
	_look_wait = 0.0
	_move_wait = 0.0
	_march_wait = 0.0
	input = NightInput.new()
	_layout = progress.towers
	sim.step(input)
	place_towers(sim)
	while not sim.over:
		sim.step(decide(sim))
	var result: NightResult = sim.result()
	progress.set_towers(sim.towers.layout())
	progress.apply_result(result)
	return result
