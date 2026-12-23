class_name NodeChange
extends RefCounted
## What a node does to the numbers of the player, as they are now and as they would be: the
## tree shows it beside the words.

## How a number is told.
enum Told { WHOLE, TENTHS, PERCENT }

## Effect, key of its name and how it is told.
const ROWS: Array[Array] = [
	["radius_add", "CHANGE_LIGHT", Told.WHOLE],
	["flame_add", "CHANGE_FLAME", Told.WHOLE],
	["flame_regen_add", "CHANGE_HEAL", Told.TENTHS],
	["oil_add", "CHANGE_OIL", Told.WHOLE],
	["oil_regen_mult", "CHANGE_OIL_BACK", Told.TENTHS],
	["flare_drain_mult", "CHANGE_DRAIN", Told.TENTHS],
	["flare_power_add", "CHANGE_FLARE", Told.PERCENT],
	["pulse_cooldown_mult", "CHANGE_PULSE", Told.TENTHS],
	["pulse_damage_add", "CHANGE_PULSE_DAMAGE", Told.WHOLE],
	["slots_add", "CHANGE_SLOTS", Told.WHOLE],
	["damage_mult", "CHANGE_DAMAGE", Told.PERCENT],
	["rate_mult", "CHANGE_RATE", Told.PERCENT],
	["range_mult", "CHANGE_RANGE", Told.PERCENT],
	["collect_mult", "CHANGE_SWEEP", Told.WHOLE],
	["draft_mult", "CHANGE_DRAFT", Told.WHOLE],
	["ember_mult", "CHANGE_EMBERS", Told.PERCENT],
	["horde_mult", "CHANGE_HORDE", Told.PERCENT],
	["front_warn_add", "CHANGE_WARN", Told.WHOLE],
	["torch_wide", "CHANGE_TORCH", Told.PERCENT],
	["beam_wide", "CHANGE_BEAM", Told.PERCENT],
	["warm_wide", "CHANGE_WARM", Told.PERCENT],
]

## The numbers the tree shows of the whole lantern: effect, key of a short name, how it is told.
const OVERVIEW: Array[Array] = [
	["radius_add", "CHANGE_LIGHT", Told.WHOLE],
	["oil_add", "CHANGE_OIL", Told.WHOLE],
	["flame_add", "TREE_NOW_FLAME", Told.WHOLE],
	["slots_add", "CHANGE_SLOTS", Told.WHOLE],
	["damage_mult", "TREE_NOW_DAMAGE", Told.PERCENT],
	["rate_mult", "TREE_NOW_SPEED", Told.PERCENT],
]

## Key of the name of the number, and how it reads before and after.
var name_key: String = ""
var before: String = ""
var after: String = ""
## In the overview: the node in question changes this number.
var touched: bool = false


## Every number a node changes. A lit node tells what it gives now against going without it.
static func of(progress: Progress, id: String) -> Array[NodeChange]:
	var found: Array[NodeChange] = []
	var without: NightParams = NightParams.new()
	var with: NightParams = NightParams.new()
	for other: String in SkillTree.ids():
		if progress.has_node(other) and other != id:
			_light(without, other)
			_light(with, other)
	_light(with, id)
	for row: Array in ROWS:
		var effect: String = row[0]
		if not SkillTree.effects(id).has(effect):
			continue
		var told: Told = row[2]
		var change: NodeChange = NodeChange.new()
		change.name_key = row[1]
		change.before = _tell(_read(without, effect), told)
		change.after = _tell(_read(with, effect), told)
		found.append(change)
	return found


## The main numbers of the lantern as everything lit makes them now. `before` is now, `after`
## is with the node `id` lit as well, both with what is kept
## (the same when it burns already or touches nothing).
static func overview(progress: Progress, id: String) -> Array[NodeChange]:
	var found: Array[NodeChange] = []
	var now: NightParams = NightParams.new()
	for other: String in SkillTree.ids():
		if progress.has_node(other):
			_light(now, other)
	Keepsakes.lay_on(now, progress)
	var with: NightParams = now
	var effects: Dictionary = SkillTree.effects(id) if SkillTree.has(id) else {}
	if not effects.is_empty() and not progress.has_node(id):
		with = NightParams.new()
		for other: String in SkillTree.ids():
			if progress.has_node(other):
				_light(with, other)
		_light(with, id)
		Keepsakes.lay_on(with, progress)
	for row: Array in OVERVIEW:
		var effect: String = row[0]
		var told: Told = row[2]
		var number: NodeChange = NodeChange.new()
		number.name_key = row[1]
		number.before = _tell(_read(now, effect), told)
		number.after = _tell(_read(with, effect), told)
		number.touched = effects.has(effect)
		found.append(number)
	return found


## Key of the name of the number an effect changes, "" when it changes none.
static func name_of(effect: String) -> String:
	for row: Array in ROWS:
		if row[0] == effect:
			return row[1]
	return ""


static func _light(params: NightParams, id: String) -> void:
	var effects: Dictionary = SkillTree.effects(id)
	for key: String in effects:
		var value: float = effects[key]
		params.apply(key, value)


static func _tell(value: float, told: Told) -> String:
	match told:
		Told.PERCENT:
			return "%d %%" % roundi(value * 100.0)
		Told.TENTHS:
			return "%.1f" % value
	return str(roundi(value))


static func _read(params: NightParams, effect: String) -> float:
	match effect:
		"radius_add":
			return params.light_radius
		"flame_add":
			return params.flame_max
		"flame_regen_add":
			return params.flame_regen
		"oil_add":
			return params.oil_max
		"oil_regen_mult":
			return params.oil_regen
		"flare_drain_mult":
			return params.flare_drain
		"flare_power_add":
			return params.flare_power
		"pulse_cooldown_mult":
			return params.pulse_cooldown
		"pulse_damage_add":
			return params.pulse_damage
		"slots_add":
			return float(params.tower_slots)
		"damage_mult":
			return params.damage_mult
		"rate_mult":
			return params.rate_mult
	return _read_more(params, effect)


static func _read_more(params: NightParams, effect: String) -> float:
	match effect:
		"range_mult":
			return params.range_mult
		"collect_mult":
			return params.collect_radius
		"draft_mult":
			return params.ember_draft
		"ember_mult":
			return params.ember_mult
		"horde_mult":
			return params.horde_mult
		"front_warn_add":
			return params.front_warn
		"torch_wide":
			return params.torch_wide
		"beam_wide":
			return params.beam_wide
		"warm_wide":
			return params.warm_wide
	return 0.0
