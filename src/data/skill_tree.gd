class_name SkillTree
extends RefCounted
## The ember tree: every node the player can light between nights. Plain data and lookups.
## Name and description keys are NODE_<ID> and NODE_<ID>_DESC in locale/strings.csv.
##
## Node fields: id, x, y (tree units, lantern at 0,0), cost, req (ids that must be lit),
## fx (NightParams effect key to value), icon, full (true: not in the demo), oath (id of
## the oath the node belongs to), dawns (places that must have seen their dawn).

const ROOT: String = "wick"
## The three oaths. Only one can be sworn at a time, and giving one back costs nothing.
const OATHS: PackedStringArray = ["flame", "march", "ash"]
const NODES: Array[Dictionary] = [
	{"id": "wick", "x": 0.0, "y": 0.0, "cost": 0, "req": [], "fx": {}, "icon": "flame"},
	# Flame: the lantern itself.
	{
		"id": "flame_1",
		"x": -0.6,
		"y": -1.15,
		"cost": 14,
		"req": ["wick"],
		"fx": {"radius_add": 26.0},
		"icon": "flame"
	},
	{
		"id": "flame_2",
		"x": -0.6,
		"y": -2.3,
		"cost": 120,
		"req": ["flame_1"],
		"fx": {"radius_add": 30.0},
		"icon": "flame"
	},
	{
		"id": "flame_3",
		"x": -1.75,
		"y": -2.95,
		"cost": 2400,
		"req": ["flame_2"],
		"fx": {"radius_add": 40.0},
		"icon": "flame"
	},
	{
		"id": "glass_1",
		"x": -1.75,
		"y": -1.05,
		"cost": 28,
		"req": ["flame_1"],
		"fx": {"flame_add": 6.0},
		"icon": "glass"
	},
	{
		"id": "glass_2",
		"x": -2.85,
		"y": -1.55,
		"cost": 420,
		"req": ["glass_1"],
		"fx": {"flame_add": 10.0},
		"icon": "glass"
	},
	{
		"id": "rekindle",
		"x": -2.85,
		"y": -2.65,
		"cost": 1500,
		"req": ["glass_2"],
		"fx": {"flame_regen_add": 0.2},
		"icon": "glass"
	},
	# Oil: what the player does with the lantern.
	{
		"id": "pulse",
		"x": -1.2,
		"y": 0.2,
		"cost": 10,
		"req": ["wick"],
		"fx": {"pulse_unlock": 1.0},
		"icon": "pulse"
	},
	{
		"id": "pulse_2",
		"x": -2.35,
		"y": -0.25,
		"cost": 110,
		"req": ["pulse"],
		"fx": {"pulse_cooldown_mult": 0.65},
		"icon": "pulse"
	},
	{
		"id": "pulse_3",
		"x": -3.45,
		"y": -0.55,
		"cost": 1400,
		"req": ["pulse_2"],
		"fx": {"pulse_damage_add": 6.0, "pulse_push_add": 60.0},
		"icon": "pulse"
	},
	{
		"id": "oil_1",
		"x": -2.25,
		"y": 0.95,
		"cost": 36,
		"req": ["pulse"],
		"fx": {"oil_add": 50.0},
		"icon": "oil"
	},
	{
		"id": "oil_2",
		"x": -3.35,
		"y": 0.6,
		"cost": 170,
		"req": ["oil_1"],
		"fx": {"flare_drain_mult": 0.7},
		"icon": "oil"
	},
	{
		"id": "flare_1",
		"x": -3.35,
		"y": 1.75,
		"cost": 650,
		"req": ["oil_1"],
		"fx": {"flare_power_add": 0.25},
		"icon": "oil"
	},
	# Embers: collecting.
	{
		"id": "ember_1",
		"x": -0.6,
		"y": 1.2,
		"cost": 8,
		"req": ["wick"],
		"fx": {"collect_mult": 1.7},
		"icon": "ember"
	},
	{
		"id": "draft_1",
		"x": -1.5,
		"y": 2.05,
		"cost": 30,
		"req": ["ember_1"],
		"fx": {"draft_mult": 2.5},
		"icon": "ember"
	},
	{
		"id": "auto",
		"x": -1.5,
		"y": 3.1,
		"cost": 160,
		"req": ["draft_1"],
		"fx": {"auto_collect": 1.0},
		"icon": "ember"
	},
	{
		"id": "ember_2",
		"x": -0.3,
		"y": 2.35,
		"cost": 80,
		"req": ["ember_1"],
		"fx": {"ember_mult": 1.25},
		"icon": "ember"
	},
	{
		"id": "ember_3",
		"x": -0.3,
		"y": 3.4,
		"cost": 1800,
		"req": ["ember_2"],
		"fx": {"ember_mult": 1.3},
		"icon": "ember"
	},
	# Horde: more nightmares, more embers.
	{
		"id": "horde_1",
		"x": 0.85,
		"y": 1.3,
		"cost": 70,
		"req": ["wick"],
		"fx": {"horde_mult": 1.3},
		"icon": "horde"
	},
	{
		"id": "horde_2",
		"x": 1.45,
		"y": 2.35,
		"cost": 600,
		"req": ["horde_1"],
		"fx": {"horde_mult": 1.3},
		"icon": "horde"
	},
	{
		"id": "horde_3",
		"x": 2.5,
		"y": 3.0,
		"cost": 3000,
		"req": ["horde_2"],
		"fx": {"horde_mult": 1.3},
		"icon": "horde"
	},
	# Towers.
	{
		"id": "slot_2",
		"x": 1.2,
		"y": 0.1,
		"cost": 16,
		"req": ["wick"],
		"fx": {"slots_add": 1.0},
		"icon": "slot"
	},
	{
		"id": "bell",
		"x": 2.25,
		"y": 1.05,
		"cost": 60,
		"req": ["slot_2"],
		"fx": {"unlock_tower": 1.0},
		"icon": "bell"
	},
	{
		"id": "slot_3",
		"x": 2.35,
		"y": 0.0,
		"cost": 90,
		"req": ["slot_2"],
		"fx": {"slots_add": 1.0},
		"icon": "slot"
	},
	{
		"id": "beam",
		"x": 3.45,
		"y": 0.5,
		"cost": 200,
		"req": ["slot_3"],
		"fx": {"unlock_tower": 2.0},
		"icon": "beam"
	},
	{
		"id": "slot_4",
		"x": 3.45,
		"y": -0.55,
		"cost": 800,
		"req": ["slot_3"],
		"fx": {"slots_add": 1.0},
		"icon": "slot"
	},
	{
		"id": "mortar",
		"x": 4.5,
		"y": 0.0,
		"cost": 700,
		"req": ["beam"],
		"fx": {"unlock_tower": 3.0},
		"icon": "mortar"
	},
	{
		"id": "slot_5",
		"x": 4.5,
		"y": -1.05,
		"cost": 4000,
		"req": ["slot_4"],
		"fx": {"slots_add": 1.0},
		"icon": "slot"
	},
	{
		"id": "dmg_1",
		"x": 1.6,
		"y": -1.0,
		"cost": 35,
		"req": ["slot_2"],
		"fx": {"damage_mult": 1.3},
		"icon": "damage"
	},
	{
		"id": "dmg_2",
		"x": 2.7,
		"y": -1.5,
		"cost": 480,
		"req": ["dmg_1"],
		"fx": {"damage_mult": 1.5},
		"icon": "damage"
	},
	{
		"id": "rate_1",
		"x": 1.6,
		"y": -2.15,
		"cost": 48,
		"req": ["dmg_1"],
		"fx": {"rate_mult": 1.25},
		"icon": "rate"
	},
	{
		"id": "rate_2",
		"x": 2.7,
		"y": -2.65,
		"cost": 1300,
		"req": ["rate_1"],
		"fx": {"rate_mult": 1.35},
		"icon": "rate"
	},
	{
		"id": "range_1",
		"x": 3.8,
		"y": -1.95,
		"cost": 380,
		"req": ["dmg_2"],
		"fx": {"range_mult": 1.2},
		"icon": "range"
	},
	# Handling the night: no new numbers, other ways to play it.
	{
		"id": "drill",
		"x": 2.5,
		"y": 2.05,
		"cost": 240,
		"req": ["bell"],
		"fx": {"march_free": 0.35},
		"icon": "march"
	},
	{
		"id": "watch",
		"x": 0.5,
		"y": -3.2,
		"cost": 90,
		"req": ["flame_2"],
		"fx": {"front_warn_add": 3.0},
		"icon": "eye"
	},
	# Oath of the flame: the lantern is the weapon.
	{
		"id": "oath_flame",
		"x": -4.55,
		"y": 1.2,
		"cost": 150,
		"req": ["oil_1"],
		"fx": {"cone_burn": 7.5},
		"icon": "flame",
		"oath": "flame"
	},
	{
		"id": "flame_oil",
		"x": -4.65,
		"y": 0.05,
		"cost": 320,
		"req": ["oath_flame"],
		"fx": {"cone_oil": 2.0},
		"icon": "oil",
		"oath": "flame"
	},
	{
		"id": "flame_after",
		"x": -4.65,
		"y": -1.1,
		"cost": 700,
		"req": ["flame_oil"],
		"fx": {"afterglow": 2.5},
		"icon": "dawn",
		"oath": "flame"
	},
	{
		"id": "flame_burst",
		"x": -4.3,
		"y": -2.2,
		"cost": 1500,
		"req": ["flame_after"],
		"fx": {"flashover": 14.0},
		"icon": "pulse",
		"oath": "flame"
	},
	# Oath of the march: posts that never stand still.
	{
		"id": "oath_march",
		"x": 3.45,
		"y": 1.65,
		"cost": 150,
		"req": ["bell"],
		"fx": {"march_haste": 1.0},
		"icon": "march",
		"oath": "march"
	},
	{
		"id": "march_jump",
		"x": 4.55,
		"y": 1.2,
		"cost": 320,
		"req": ["oath_march"],
		"fx": {"spark_jumps": 4},
		"icon": "spark",
		"oath": "march"
	},
	{
		"id": "march_brittle",
		"x": 5.6,
		"y": 0.7,
		"cost": 700,
		"req": ["march_jump"],
		"fx": {"brittle": 2.0},
		"icon": "bell",
		"oath": "march"
	},
	{
		"id": "march_light",
		"x": 5.65,
		"y": -0.5,
		"cost": 1500,
		"req": ["march_brittle"],
		"fx": {"own_light": 1.0},
		"icon": "slot",
		"oath": "march"
	},
	# Oath of ash: the embers fight.
	{
		"id": "oath_ash",
		"x": -2.6,
		"y": 2.6,
		"cost": 150,
		"req": ["draft_1"],
		"fx": {"ember_burn": 0.44},
		"icon": "ember",
		"oath": "ash"
	},
	{
		"id": "ash_trap",
		"x": -3.7,
		"y": 3.05,
		"cost": 320,
		"req": ["oath_ash"],
		"fx": {"ember_trap": 1.1},
		"icon": "damage",
		"oath": "ash"
	},
	{
		"id": "ash_feed",
		"x": -4.75,
		"y": 2.6,
		"cost": 700,
		"req": ["ash_trap"],
		"fx": {"ember_heal": 0.008},
		"icon": "flame",
		"oath": "ash"
	},
	{
		"id": "ash_burst",
		"x": -4.8,
		"y": 3.75,
		"cost": 1500,
		"req": ["ash_feed"],
		"fx": {"ember_burst": 120},
		"icon": "pulse",
		"oath": "ash"
	},
	# Deep night: after the first dawn, full game only.
	{
		"id": "deep_flame",
		"x": -0.6,
		"y": -3.55,
		"cost": 5000,
		"req": ["watch"],
		"fx": {"radius_add": 50.0, "flame_add": 10.0},
		"icon": "flame",
		"full": true,
		"dawns": 1
	},
	{
		"id": "deep_posts",
		"x": 1.6,
		"y": -3.55,
		"cost": 6000,
		"req": ["watch"],
		"fx": {"slots_add": 1.0, "damage_mult": 1.3},
		"icon": "slot",
		"full": true,
		"dawns": 1
	},
	{
		"id": "deep_horde",
		"x": 2.75,
		"y": -3.75,
		"cost": 8000,
		"req": ["deep_posts"],
		"fx": {"horde_mult": 1.4, "ember_mult": 1.2},
		"icon": "horde",
		"full": true,
		"dawns": 1
	},
]

static var _index: Dictionary[String, int] = {}


static func count() -> int:
	return NODES.size()


static func ids() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for node: Dictionary in NODES:
		var id: String = node["id"]
		result.append(id)
	return result


static func has(id: String) -> bool:
	return _lookup().has(id)


static func cost(id: String) -> int:
	var value: int = _node(id).get("cost", 0)
	return value


static func requires(id: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var raw: Array = _node(id).get("req", [])
	for item: String in raw:
		result.append(item)
	return result


static func effects(id: String) -> Dictionary:
	var fx: Dictionary = _node(id).get("fx", {})
	return fx


static func position(id: String) -> Vector2:
	var node: Dictionary = _node(id)
	var x: float = node.get("x", 0.0)
	var y: float = node.get("y", 0.0)
	return Vector2(x, y)


static func icon(id: String) -> String:
	var value: String = _node(id).get("icon", "")
	return value


## True for nodes that are only in the full game.
static func full_only(id: String) -> bool:
	var value: bool = _node(id).get("full", false)
	return value


## Oath the node belongs to, "" for the common tree.
static func oath(id: String) -> String:
	var value: String = _node(id).get("oath", "")
	return value


## Dawns the player must have reached before the node can be lit.
static func dawns(id: String) -> int:
	var value: int = _node(id).get("dawns", 0)
	return value


static func name_key(id: String) -> String:
	return "NODE_%s" % id.to_upper()


static func desc_key(id: String) -> String:
	return "NODE_%s_DESC" % id.to_upper()


static func _node(id: String) -> Dictionary:
	var index: int = _lookup().get(id, -1)
	if index < 0:
		return {}
	return NODES[index]


static func _lookup() -> Dictionary[String, int]:
	if _index.is_empty():
		# Filled aside first: the balance runs ask from many threads at once.
		var index_of: Dictionary[String, int] = {}
		for index: int in NODES.size():
			var id: String = NODES[index]["id"]
			index_of[id] = index
		_index = index_of
	return _index
