class_name Keepsakes
extends RefCounted
## What the night leaves behind. From the turning mill on every night that was held for a while,
## won or lost, leaves two things in the ash and the player takes one of them. It changes how the
## hands play until the dawn of the place and burns out in it, so no night is played for nothing
## and every place grows a small build of its own. The same thing may be taken again and is stronger
## then. What the rules do with them is in NightFinds.

## The first place where the night leaves something: before it nearly every night lights a node.
const FROM: int = Places.MILL
## Share of the night that has to be held for it, so nobody collects by walking away.
const HELD: float = 0.2
## Id, the sign it is drawn with, how often it can be taken, and what it does to NightParams. needs
## is a node without which it would be useless. small ones only make a number larger: they were all
## there was before 0.15.0, a save may hold them, and they lie there when nothing better is left.
const TABLE: Array[Dictionary] = [
	{"id": "mirror", "icon": "mirror", "most": 2, "fx": {"back_flare": 0.5}},
	{"id": "rim", "icon": "rim", "most": 2, "fx": {"rim_haste": 0.6}},
	{"id": "soot", "icon": "soot", "most": 2, "fx": {"feet_haste": 0.6}},
	{"id": "glove", "icon": "glove", "most": 2, "fx": {"hand_haste": 1.2}},
	{"id": "whistle", "icon": "whistle", "most": 2, "fx": {"land_stomp": 1.0}},
	{"id": "fuse", "icon": "fuse", "most": 2, "fx": {"rested_flare": 1.5}},
	{"id": "valve", "icon": "pulse", "most": 2, "fx": {"pulse_haste": 0.8}, "needs": "pulse"},
	{"id": "eye", "icon": "eye", "most": 2, "fx": {"close_damage": 0.6}},
	{"id": "pane", "small": true, "icon": "glass", "most": 3, "fx": {"radius_add": 8.0}},
	{"id": "flint", "small": true, "icon": "damage", "most": 3, "fx": {"damage_mult": 1.06}},
	{"id": "bellows", "small": true, "icon": "rate", "most": 3, "fx": {"rate_mult": 1.05}},
	{"id": "wick", "small": true, "icon": "flame", "most": 3, "fx": {"flame_add": 3.0}},
	{"id": "flask", "small": true, "icon": "oil", "most": 3, "fx": {"oil_add": 25.0}},
	{"id": "sight", "small": true, "icon": "range", "most": 3, "fx": {"range_mult": 1.06}},
	{"id": "sieve", "small": true, "icon": "ember", "most": 3, "fx": {"ember_mult": 1.12}},
	{"id": "feather", "small": true, "icon": "wind", "most": 2, "fx": {"draft_mult": 1.5}},
	{"id": "cowl", "small": true, "icon": "candle", "most": 3, "fx": {"flare_drain_mult": 0.88}},
	{"id": "salt", "small": true, "icon": "horde", "most": 3, "fx": {"horde_mult": 0.96}},
	{"id": "match", "small": true, "icon": "spark", "most": 1, "fx": {"second_wind": 0.3}},
]


static func ids() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for row: Dictionary in TABLE:
		all.append(str(row["id"]))
	return all


static func has(id: String) -> bool:
	return not _row(id).is_empty()


static func icon(id: String) -> String:
	return str(_row(id).get("icon", ""))


static func most(id: String) -> int:
	var count: int = _row(id).get("most", 0)
	return count


## True for one that only makes a number larger.
static func is_small(id: String) -> bool:
	return _row(id).get("small", false)


static func effects(id: String) -> Dictionary:
	var fx: Dictionary = _row(id).get("fx", {})
	return fx


static func name_key(id: String) -> String:
	return "KEEP_%s" % id.to_upper()


static func desc_key(id: String) -> String:
	return "KEEP_%s_DESC" % id.to_upper()


## How often the thing was taken in this place.
static func count(progress: Progress, id: String) -> int:
	return progress.keepsakes.get(id, 0)


## The two things the last night left, always the same two for the same night. Empty when it left
## nothing or one of them was taken.
static func offer(progress: Progress) -> PackedStringArray:
	if not progress.find_owed:
		return PackedStringArray()
	var left: PackedStringArray = _left(progress, false)
	if left.size() < 2:
		left.append_array(_left(progress, true))
	var rng: SimRng = SimRng.new(("%d:keep:%d" % [progress.run_seed, progress.nights]).hash())
	var picked: PackedStringArray = PackedStringArray()
	while picked.size() < 2 and not left.is_empty():
		var index: int = rng.pick_index(left.size())
		picked.append(left[index])
		left.remove_at(index)
	return picked


static func _left(progress: Progress, small: bool) -> PackedStringArray:
	var left: PackedStringArray = PackedStringArray()
	for row: Dictionary in TABLE:
		var id: String = row["id"]
		var needs: String = row.get("needs", "")
		if is_small(id) != small or count(progress, id) >= most(id):
			continue
		if needs.is_empty() or progress.has_node(needs):
			left.append(id)
	return left


## Takes one of the two. False when it is not offered.
static func take(progress: Progress, id: String) -> bool:
	if not offer(progress).has(id):
		return false
	progress.keepsakes[id] = count(progress, id) + 1
	progress.find_owed = false
	return true


## After a night on the road to the dawn: it left something, or its dawn burned what was kept.
static func settle(progress: Progress, result: NightResult) -> void:
	if progress.dawn_reached:
		if result.final_night:
			progress.keepsakes.clear()
		progress.find_owed = false
	elif progress.place >= FROM and (result.survived or result.held >= HELD):
		progress.find_owed = true
		progress.find_owed = not offer(progress).is_empty()


## What is kept works on the way to the dawn it was found for, nowhere else.
static func lay_on(params: NightParams, progress: Progress) -> void:
	if progress.dawn_reached or progress.place < FROM:
		return
	for id: String in progress.keepsakes:
		var fx: Dictionary = effects(id)
		for step: int in count(progress, id):
			for key: String in fx:
				var value: float = fx[key]
				params.apply(key, value)


## The kept thing whose rule is told tonight, "" when none has one.
static func tonight(progress: Progress) -> String:
	var ruled: PackedStringArray = PackedStringArray()
	if progress.dawn_reached or progress.place < FROM:
		return ""
	for id: String in progress.keepsakes:
		if not is_small(id):
			ruled.append(id)
	return "" if ruled.is_empty() else ruled[progress.nights % ruled.size()]


## What the save file told, only things that exist and never more of them than there are.
static func read(progress: Progress, data: Dictionary) -> void:
	var kept: Variant = data.get("keepsakes")
	if kept is Dictionary:
		var by_id: Dictionary = kept
		for id: String in ids():
			var raw: Variant = by_id.get(id, 0)
			if raw is int or raw is float:
				var number: float = raw
				if int(number) > 0:
					progress.keepsakes[id] = mini(int(number), most(id))
	var owed: Variant = data.get("find_owed", false)
	progress.find_owed = owed is bool and owed and not progress.dawn_reached


static func _row(id: String) -> Dictionary:
	for row: Dictionary in TABLE:
		if str(row["id"]) == id:
			return row
	return {}
