class_name BotPlayer
extends RefCounted
## A simple player made of rules. The balance test uses it to play whole campaigns and the
## autoplay tool uses it to really play the game on screen. It is not smart on purpose:
## a ring of towers, flare when crowded, pulse when cornered, buy the cheapest node.

const RING: float = 0.56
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

var input: NightInput = NightInput.new()
## Depth the bot wants before it lights the dawn node.
var dawn_depth: int = 3

var _flaring: bool = false


## Fills every free slot on a ring around the lantern.
func place_towers(sim: NightSim) -> int:
	var placed: int = 0
	var slots: int = sim.params.tower_slots
	var attempt: int = 0
	while sim.towers.slots_free(sim) > 0 and attempt < 48:
		var index: int = sim.towers.count
		var angle: float = TAU * (float(index) / float(maxi(slots, 1)) + float(attempt) * 0.07)
		var radius: float = maxf(sim.light * RING, TowerTypes.MIN_LANTERN_DISTANCE + 4.0)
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
	if input.cursor_active:
		var oldest: int = 0
		input.cursor = Vector2(sim.embers.x[oldest], sim.embers.y[oldest])
	return input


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
	place_towers(sim)
	while not sim.over:
		sim.step(decide(sim))
	var result: NightResult = sim.result()
	progress.set_towers(sim.towers.layout())
	progress.apply_result(result)
	return result
