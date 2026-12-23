class_name Progress
extends RefCounted
## What the player keeps between nights: embers, lit tree nodes, depth, records and the
## tower layout. Builds the NightParams for the next night and takes in its result.

enum BuyCheck { OK, UNKNOWN, OWNED, LOCKED, POOR, FULL_GAME_ONLY, OTHER_OATH, NEEDS_DAWN }

const SAVE_KEY: String = "progress"
## What build_params takes besides the id of a twist.
const LAST_NIGHT: String = "last"
const PLAIN_NIGHT: String = "plain"
## A night without a morning, offered in every place that has seen its dawn.
const DEEP_NIGHT: String = "deep"
## A deep night that lasts this long lights the deep lamp of its place.
const DEEP_LAMP_SECONDS: float = 150.0
## No night is lost for nothing, what burned does not come back. After a lost last night the
## next one meets a horde thinner by THINNED, after any other by CALMED, up to so many times,
## and the moth keeps this share of its wounds.
const THINNED: float = 0.88
const THINNED_MAX: int = 5
## Twists make a night harder. After so many losses in a row it is offered without one.
const REST_TRIES: int = 2
const CALMED: float = 0.945
const CALMED_MAX: int = 8
## Until the first dawn a newcomer is helped more. The wick remembers: after every lost night
## the dead flame comes back twice more in the next one, up to RELIGHTS times, a survived
## night takes one loss off, a lost last night thins the next one more, and holding on to the
## end pays at least this share of the next node. Who wins does not notice any of it.
const FIRST_THINNED: float = 0.66
const RELIGHTS: int = 6
const RELIT: float = 0.6
const NEXT_NODE_SHARE: float = 1.5
## Seconds over which the stream of a deep night grows to its full strength.
const DEEP_RAMP: float = 90.0
const WOUNDS: float = 0.12
const WOUNDS_MAX: float = 0.48

## Set by the device, not saved: see NightParams.pack_from.
var pack_from: int = 0
var embers: int = 0
var total_embers: int = 0
var owned: Dictionary[String, bool] = {SkillTree.ROOT: true}
var nights: int = 0
## Place of the journey the player stands in now.
var place: int = Places.STONES
## Nights survived in the current place.
var depth: int:
	get:
		return place_depth[place]
	set(value):
		place_depth[place] = value
## Nights lost in the current place since the last survived one.
var tries: int:
	get:
		return place_tries[place]
	set(value):
		place_tries[place] = value
## The current place has seen its dawn.
var dawn_reached: bool:
	get:
		return place_dawn[place] == 1
	set(value):
		place_dawn[place] = 1 if value else 0
var place_depth: PackedInt32Array = PackedInt32Array()
var place_tries: PackedInt32Array = PackedInt32Array()
var place_dawn: PackedByteArray = PackedByteArray()
## Last nights lost per place. What burned in them does not come back, see build_params.
var place_lost: PackedInt32Array = PackedInt32Array()
## Longest deep night per place in seconds, and how many were played.
var place_deep: PackedFloat32Array = PackedFloat32Array()
var deep_nights: int = 0
## The way back, see WayBack: a bit per oath whose candle burns, and nights lost since the last
## one was lit there.
var place_candles: PackedByteArray = PackedByteArray()
var place_dusk: PackedInt32Array = PackedInt32Array()
## Twist of the last night that had one, so it is not offered twice in a row.
var last_modifier: String = ""
var best_seconds: float = 0.0
var best_kills: int = 0
var best_embers: int = 0
var total_kills: int = 0
var play_seconds: float = 0.0
## Bit per enemy type the player has met.
var seen_types: int = 0
var run_seed: int = 1
## What the nights of this place left behind and how often, and whether the last one still waits
## to be chosen from, see Keepsakes.
var keepsakes: Dictionary[String, int] = {}
var find_owed: bool = false
## Posts of the current place: x, y, tower type.
var towers: Array[Vector3]:
	get:
		return _layouts[place]

var _layouts: Array[Array] = []


func _init() -> void:
	place_depth.resize(Places.COUNT)
	place_tries.resize(Places.COUNT)
	place_dawn.resize(Places.COUNT)
	place_lost.resize(Places.COUNT)
	place_deep.resize(Places.COUNT)
	place_candles.resize(Places.COUNT)
	place_dusk.resize(Places.COUNT)
	for index: int in Places.COUNT:
		var layout: Array[Vector3] = []
		_layouts.append(layout)


static func from_dict(data: Dictionary) -> Progress:
	var progress: Progress = Progress.new()
	progress.embers = maxi(_int(data, "embers"), 0)
	progress.total_embers = maxi(_int(data, "total_embers"), progress.embers)
	progress.nights = maxi(_int(data, "nights"), 0)
	progress.best_seconds = maxf(_float(data, "best_seconds"), 0.0)
	progress.best_kills = maxi(_int(data, "best_kills"), 0)
	progress.best_embers = maxi(_int(data, "best_embers"), 0)
	progress.total_kills = maxi(_int(data, "total_kills"), 0)
	progress.play_seconds = maxf(_float(data, "play_seconds"), 0.0)
	progress.deep_nights = maxi(_int(data, "deep_nights"), 0)
	progress.seen_types = maxi(_int(data, "seen_types"), 0)
	progress.run_seed = _int(data, "run_seed") if data.has("run_seed") else 1
	var twist: Variant = data.get("last_modifier", "")
	progress.last_modifier = str(twist) if twist is String else ""
	var nodes: Variant = data.get("nodes", [])
	if nodes is Array:
		var list: Array = nodes
		for item: Variant in list:
			if item is String and SkillTree.has(str(item)):
				progress.owned[str(item)] = true
	var records: Variant = data.get("places", {})
	if records is Dictionary:
		var by_id: Dictionary = records
		for index: int in Places.COUNT:
			var record: Variant = by_id.get(Places.IDS[index])
			if record is Dictionary:
				var entry: Dictionary = record
				progress._read_place(index, entry)
	var here: int = Places.IDS.find(str(data.get("place", "")))
	if here >= 0 and progress.is_open(here):
		progress.place = here
	Keepsakes.read(progress, data)
	return progress


func _read_place(index: int, record: Dictionary) -> void:
	place_depth[index] = maxi(_int(record, "depth"), 0)
	place_tries[index] = maxi(_int(record, "tries"), 0)
	place_lost[index] = maxi(_int(record, "lost"), 0)
	place_deep[index] = maxf(_float(record, "deep"), 0.0)
	place_candles[index] = _int(record, "candles") & 7
	place_dusk[index] = maxi(_int(record, "dusk"), 0)
	var reached: Variant = record.get("dawn", false)
	place_dawn[index] = 1 if reached is bool and reached else 0
	var layout: Variant = record.get("towers", [])
	if layout is Array:
		var rows: Array = layout
		for row: Variant in rows:
			if row is Dictionary:
				var entry: Dictionary = row
				var type: int = _int(entry, "type")
				if type >= 0 and type < TowerTypes.COUNT:
					_layouts[index].append(Vector3(_float(entry, "x"), _float(entry, "y"), type))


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
	var records: Dictionary[String, Dictionary] = {}
	for index: int in Places.COUNT:
		var layout: Array[Dictionary] = []
		for tower: Vector3 in _layouts[index]:
			layout.append(
				{"x": snappedf(tower.x, 0.1), "y": snappedf(tower.y, 0.1), "type": int(tower.z)}
			)
		records[Places.IDS[index]] = {
			"depth": place_depth[index],
			"tries": place_tries[index],
			"lost": place_lost[index],
			"dawn": place_dawn[index] == 1,
			"deep": snappedf(place_deep[index], 0.01),
			"candles": place_candles[index],
			"dusk": place_dusk[index],
			"towers": layout,
		}
	return {
		"embers": embers,
		"total_embers": total_embers,
		"nodes": nodes,
		"nights": nights,
		"place": Places.IDS[place],
		"places": records,
		"last_modifier": last_modifier,
		"best_seconds": snappedf(best_seconds, 0.01),
		"best_kills": best_kills,
		"best_embers": best_embers,
		"total_kills": total_kills,
		"play_seconds": snappedf(play_seconds, 0.01),
		"deep_nights": deep_nights,
		"seen_types": seen_types,
		"run_seed": run_seed,
		"keepsakes": keepsakes.duplicate(),
		"find_owed": find_owed,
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


func dawn_count() -> int:
	var total: int = 0
	for index: int in Places.COUNT:
		total += place_dawn[index]
	return total


## A place opens when the one before it has seen its dawn.
func is_open(index: int) -> bool:
	if not Places.is_valid(index):
		return false
	return index == 0 or place_dawn[index - 1] == 1


## Walks to another place. The demo has a gate before the last one.
func travel(index: int, full_game: bool) -> bool:
	if not is_open(index) or not (full_game or Places.in_demo(index)):
		return false
	place = index
	return true


## Oaths that are sworn now, in the order of SkillTree.OATHS.
func oaths() -> PackedStringArray:
	var sworn: PackedStringArray = PackedStringArray()
	for id: String in SkillTree.OATHS:
		if owned.has("oath_" + id):
			sworn.append(id)
	return sworn


## The node and everything lit that stands on it.
func lit_above(id: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if not owned.has(id) or id == SkillTree.ROOT:
		return result
	result.append(id)
	# Nodes only need nodes listed before them, so one pass finds the whole branch.
	for other: String in SkillTree.ids():
		if not owned.has(other) or result.has(other):
			continue
		for needed: String in SkillTree.requires(other):
			if result.has(needed):
				result.append(other)
				break
	return result


## Puts a node and everything on it out and gives every ember back. Returns the embers.
func unlight(id: String) -> int:
	var back: int = 0
	for other: String in lit_above(id):
		back += SkillTree.cost(other)
		owned.erase(other)
	embers += back
	return back


## Puts the whole tree out, free of charge.
func unlight_all() -> int:
	var back: int = 0
	for id: String in SkillTree.ids():
		if owned.has(id):
			back += SkillTree.cost(id)
	owned = {SkillTree.ROOT: true}
	embers += back
	return back


## True when every node it needs is lit, so the node can be shown as reachable.
func is_reachable(id: String) -> bool:
	for needed: String in SkillTree.requires(id):
		if not owned.has(needed):
			return false
	return SkillTree.has(id)


## True when the tree shows the node. Before the first dawn that is what is lit, what can be
## lit next and one step further, so a new player is not met by the whole tree at once.
func is_in_sight(id: String) -> bool:
	if owned.has(id) or is_reachable(id) or dawn_count() > 0:
		return SkillTree.has(id)
	for needed: String in SkillTree.requires(id):
		if not (owned.has(needed) or is_reachable(needed)):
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
	if dawn_count() < SkillTree.dawns(id):
		return BuyCheck.NEEDS_DAWN
	if not SkillTree.oath(id).is_empty() and OathBook.is_barred(self, SkillTree.oath(id)):
		return BuyCheck.OTHER_OATH
	if embers < SkillTree.cost(id):
		return BuyCheck.POOR
	return BuyCheck.OK


func buy(id: String, full_game: bool) -> bool:
	if check_buy(id, full_game) != BuyCheck.OK:
		return false
	embers -= SkillTree.cost(id)
	owned[id] = true
	return true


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


## Cost of the cheapest node that could be lit next, 0 when there is none.
func _next_cost() -> int:
	var least: int = 0
	for id: String in SkillTree.ids():
		if check_buy(id, true) == BuyCheck.POOR:
			var cost: int = SkillTree.cost(id)
			least = cost if least == 0 else mini(least, cost)
	return least


## Enough nights were held here: the last one before the dawn can begin.
func is_last_night() -> bool:
	return not dawn_reached and depth >= Places.NIGHTS_TO_DAWN[place]


## Nights still to survive before the last night opens.
func nights_to_dawn() -> int:
	return maxi(Places.NIGHTS_TO_DAWN[place] - depth, 0)


func night_number() -> int:
	return nights + 1


## True when the next night was tried before: then the player picks a twist for it. Nobody is
## asked before the first night was survived, there is enough to learn until then.
func needs_choice() -> bool:
	if nights < 2 or (depth == 0 and dawn_count() == 0):
		return false
	return dawn_reached or tries > 0


## True when the night may be repeated as it was, see REST_TRIES.
func may_rest() -> bool:
	return tries >= REST_TRIES and not dawn_reached and not is_last_night()


## The two twists offered for the next night, always the same two for the same night.
func choices() -> PackedStringArray:
	if not needs_choice():
		return PackedStringArray()
	return NightModifiers.offer(("%d:twist:%d" % [run_seed, nights]).hash(), last_modifier, place)


## The rules of the next night. choice is the id of a twist, LAST_NIGHT, PLAIN_NIGHT or ""
## for what comes by itself.
func build_params(choice: String = "") -> NightParams:
	var params: NightParams = NightParams.new()
	for id: String in SkillTree.ids():
		if not owned.has(id):
			continue
		var effects: Dictionary = SkillTree.effects(id)
		for key: String in effects:
			var value: float = effects[key]
			params.apply(key, value)
	Keepsakes.lay_on(params, self)
	params.place = place
	params.pack_from = pack_from
	params.depth = Places.BASE_DEPTH[place] + depth
	params.seed_value = ("%d:%d" % [run_seed, nights]).hash()
	params.duration = NightParams.seconds_at(params.depth)
	if WayBack.prepare(params, self, choice):
		choice = WayBack.twist(place, params.candle)
	elif choice == DEEP_NIGHT and dawn_reached:
		params.endless = true
		params.depth = Places.LAST_DEPTH[place]
		params.duration = DEEP_RAMP
	elif is_last_night() and (choice.is_empty() or choice == LAST_NIGHT):
		params.final_night = true
		params.depth = Places.LAST_DEPTH[place]
		params.duration = Places.LAST_SECONDS[place]
		params.boss = Places.BOSS[place]
		if params.boss != EnemyTypes.NONE:
			params.horde_mult *= Places.BOSS_HORDE[place]
			params.boss_wounds = minf(float(place_lost[place]) * WOUNDS, WOUNDS_MAX)
		var thin: float = FIRST_THINNED if dawn_count() == 0 else THINNED
		params.horde_mult *= pow(thin, float(mini(place_lost[place], THINNED_MAX)))
	else:
		params.horde_mult *= pow(CALMED, float(mini(tries, CALMED_MAX)))
	if dawn_count() == 0:
		params.relights += mini(tries * 2, RELIGHTS)
		params.second_wind = maxf(params.second_wind, RELIT)
		params.hold_least = NEXT_NODE_SHARE * float(_next_cost())
	params.horde_mult *= Places.HORDE[place]
	params.flank_share = Places.FLANK[place]
	params.wind_power = NightParams.wind_at(params.depth)
	params.wind_angle = float(("%d:wind:%d" % [run_seed, nights]).hash() % 3600) / 3600.0 * TAU
	if place == Places.BRIDGE:
		# In the gorge the wind only blows along the bridge.
		params.wind_angle = 0.0 if params.wind_angle < PI else PI
	elif place == Places.LIGHTHOUSE:
		# The glass keeps the wind out.
		params.wind_power = 0.0
	NightModifiers.apply(params, choice)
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
	if result.endless:
		return _apply_deep(result)
	if not result.candle.is_empty():
		WayBack.settle(self, result)
		return records
	if result.seconds > best_seconds:
		best_seconds = result.seconds
		records.append("seconds")
	if result.kills > best_kills:
		best_kills = result.kills
		records.append("kills")
	if result.embers > best_embers:
		best_embers = result.embers
		records.append("embers")
	if not result.modifier.is_empty():
		last_modifier = result.modifier
	if result.survived:
		if result.final_night:
			dawn_reached = true
		# Before the dawn the nights stop growing once the last one is open.
		if dawn_reached or not is_last_night():
			depth += 1
		tries = maxi(tries - 1, 0) if dawn_count() == 0 else 0
	else:
		tries += 1
		if result.final_night:
			place_lost[place] += 1
	Keepsakes.settle(self, result)
	return records


## The last hill has seen its dawn: the story is told, the deep nights go on.
func is_finished() -> bool:
	return place_dawn[Places.COUNT - 1] == 1


func has_deep_lamp(index: int) -> bool:
	return place_deep[index] >= DEEP_LAMP_SECONDS


## Places whose deep lamp burns. All of them are what is left to do after the end.
func deep_lamps() -> int:
	var burning: int = 0
	for index: int in Places.COUNT:
		burning += 1 if has_deep_lamp(index) else 0
	return burning


## Minutes and seconds as a player reads them.
static func clock(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


## A deep night only counts against other deep nights of the place.
func _apply_deep(result: NightResult) -> PackedStringArray:
	deep_nights += 1
	if result.seconds <= place_deep[place]:
		return PackedStringArray()
	place_deep[place] = result.seconds
	return PackedStringArray(["seconds"])


## Marks enemy types as met. Returns the bits that are new.
func meet_types(bits: int) -> int:
	var fresh: int = bits & ~seen_types
	seen_types |= bits
	return fresh


## Keeps the towers that still fit the unlocked types and the slot count.
func set_towers(layout: Array[Vector3]) -> void:
	_layouts[place] = layout.duplicate()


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
