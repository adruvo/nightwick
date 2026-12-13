class_name Progress
extends RefCounted
## What the player keeps between nights: embers, lit tree nodes, depth, records and the
## tower layout. Builds the NightParams for the next night and takes in its result.

enum BuyCheck { OK, UNKNOWN, OWNED, LOCKED, POOR, FULL_GAME_ONLY }

const SAVE_KEY: String = "progress"
## The last night before the first dawn is a set piece with a fixed depth.
const LAST_NIGHT_DEPTH: int = 3

var embers: int = 0
var total_embers: int = 0
var owned: Dictionary[String, bool] = {SkillTree.ROOT: true}
var nights: int = 0
var depth: int = 0
var best_seconds: float = 0.0
var best_kills: int = 0
var best_embers: int = 0
var total_kills: int = 0
var play_seconds: float = 0.0
var dawn_reached: bool = false
## Bit per enemy type the player has met.
var seen_types: int = 0
var run_seed: int = 1
## x, y, tower type.
var towers: Array[Vector3] = []


static func from_dict(data: Dictionary) -> Progress:
	var progress: Progress = Progress.new()
	progress.embers = maxi(_int(data, "embers"), 0)
	progress.total_embers = maxi(_int(data, "total_embers"), progress.embers)
	progress.nights = maxi(_int(data, "nights"), 0)
	progress.depth = maxi(_int(data, "depth"), 0)
	progress.best_seconds = maxf(_float(data, "best_seconds"), 0.0)
	progress.best_kills = maxi(_int(data, "best_kills"), 0)
	progress.best_embers = maxi(_int(data, "best_embers"), 0)
	progress.total_kills = maxi(_int(data, "total_kills"), 0)
	progress.play_seconds = maxf(_float(data, "play_seconds"), 0.0)
	progress.seen_types = maxi(_int(data, "seen_types"), 0)
	progress.run_seed = _int(data, "run_seed") if data.has("run_seed") else 1
	var reached: Variant = data.get("dawn_reached", false)
	progress.dawn_reached = reached is bool and reached
	var nodes: Variant = data.get("nodes", [])
	if nodes is Array:
		var list: Array = nodes
		for item: Variant in list:
			if item is String and SkillTree.has(str(item)):
				progress.owned[str(item)] = true
	var layout: Variant = data.get("towers", [])
	if layout is Array:
		var rows: Array = layout
		for row: Variant in rows:
			if row is Dictionary:
				var entry: Dictionary = row
				var type: int = _int(entry, "type")
				if type >= 0 and type < TowerTypes.COUNT:
					progress.towers.append(Vector3(_float(entry, "x"), _float(entry, "y"), type))
	return progress


## Reads the progress part of a save file. Broken or missing data gives a fresh start.
static func from_save(save: Dictionary) -> Progress:
	var raw: Variant = save.get(SAVE_KEY)
	if raw is Dictionary:
		var data: Dictionary = raw
		return from_dict(data)
	return Progress.new()


func to_dict() -> Dictionary:
	var nodes: Array[String] = []
	for id: String in SkillTree.ids():
		if owned.has(id):
			nodes.append(id)
	var layout: Array[Dictionary] = []
	for tower: Vector3 in towers:
		layout.append(
			{"x": snappedf(tower.x, 0.1), "y": snappedf(tower.y, 0.1), "type": int(tower.z)}
		)
	return {
		"embers": embers,
		"total_embers": total_embers,
		"nodes": nodes,
		"nights": nights,
		"depth": depth,
		"best_seconds": snappedf(best_seconds, 0.01),
		"best_kills": best_kills,
		"best_embers": best_embers,
		"total_kills": total_kills,
		"play_seconds": snappedf(play_seconds, 0.01),
		"dawn_reached": dawn_reached,
		"seen_types": seen_types,
		"run_seed": run_seed,
		"towers": layout,
	}


func write_save(save: Dictionary) -> void:
	save[SAVE_KEY] = to_dict()


func has_node(id: String) -> bool:
	return owned.has(id)


func owned_count() -> int:
	return owned.size()


## True when nothing was played yet.
func is_fresh() -> bool:
	return nights == 0 and owned.size() <= 1 and embers == 0


## True when every node it needs is lit, so the node can be shown as reachable.
func is_reachable(id: String) -> bool:
	for needed: String in SkillTree.requires(id):
		if not owned.has(needed):
			return false
	return SkillTree.has(id)


func check_buy(id: String, full_game: bool) -> BuyCheck:
	if not SkillTree.has(id):
		return BuyCheck.UNKNOWN
	if owned.has(id):
		return BuyCheck.OWNED
	if not is_reachable(id):
		return BuyCheck.LOCKED
	if SkillTree.full_only(id) and not full_game:
		return BuyCheck.FULL_GAME_ONLY
	if embers < SkillTree.cost(id):
		return BuyCheck.POOR
	return BuyCheck.OK


func buy(id: String, full_game: bool) -> bool:
	if check_buy(id, full_game) != BuyCheck.OK:
		return false
	embers -= SkillTree.cost(id)
	owned[id] = true
	return true


## True when something can be bought right now.
func can_buy_anything(full_game: bool) -> bool:
	for id: String in SkillTree.ids():
		if check_buy(id, full_game) == BuyCheck.OK:
			return true
	return false


## Embers missing for the cheapest node that can be lit next: 0 when one is affordable now,
## -1 when nothing is left.
func embers_to_next(full_game: bool) -> int:
	var missing: int = -1
	for id: String in SkillTree.ids():
		var check: BuyCheck = check_buy(id, full_game)
		if check == BuyCheck.OK:
			return 0
		if check == BuyCheck.POOR:
			var needed: int = SkillTree.cost(id) - embers
			missing = needed if missing < 0 else mini(missing, needed)
	return missing


## The next night is the last one before the dawn.
func is_last_night() -> bool:
	return owned.has(SkillTree.DAWN) and not dawn_reached


func night_number() -> int:
	return nights + 1


func build_params() -> NightParams:
	var params: NightParams = NightParams.new()
	for id: String in SkillTree.ids():
		if not owned.has(id):
			continue
		var effects: Dictionary = SkillTree.effects(id)
		for key: String in effects:
			var value: float = effects[key]
			params.apply(key, value)
	params.depth = depth
	params.seed_value = ("%d:%d" % [run_seed, nights]).hash()
	params.duration = NightParams.seconds_at(depth)
	if is_last_night():
		params.final_night = true
		params.depth = LAST_NIGHT_DEPTH
		params.duration = NightParams.LAST_NIGHT_SECONDS
	params.wind_power = NightParams.wind_at(params.depth)
	params.wind_angle = float(("%d:wind:%d" % [run_seed, nights]).hash() % 3600) / 3600.0 * TAU
	return params


## Takes in a finished night. Returns the names of the records it broke:
## "seconds", "kills", "embers".
func apply_result(result: NightResult) -> PackedStringArray:
	var records: PackedStringArray = PackedStringArray()
	nights += 1
	embers += result.embers
	total_embers += result.embers
	total_kills += result.kills
	play_seconds += result.seconds
	if result.seconds > best_seconds:
		best_seconds = result.seconds
		records.append("seconds")
	if result.kills > best_kills:
		best_kills = result.kills
		records.append("kills")
	if result.embers > best_embers:
		best_embers = result.embers
		records.append("embers")
	if result.survived:
		if result.final_night:
			dawn_reached = true
		depth = maxi(depth, result.depth) + 1
	return records


## Marks enemy types as met. Returns the bits that are new.
func meet_types(bits: int) -> int:
	var fresh: int = bits & ~seen_types
	seen_types |= bits
	return fresh


## Keeps the towers that still fit the unlocked types and the slot count.
func set_towers(layout: Array[Vector3]) -> void:
	towers = layout.duplicate()


static func _int(data: Dictionary, key: String) -> int:
	var raw: Variant = data.get(key, 0)
	if raw is int or raw is float:
		var number: float = raw
		return int(number)
	return 0


static func _float(data: Dictionary, key: String) -> float:
	var raw: Variant = data.get(key, 0.0)
	if raw is int or raw is float:
		var number: float = raw
		return number
	return 0.0
