class_name SkillTree
extends RefCounted
## The ember tree: every node the player can light between nights. Plain data and lookups.
## Name and description keys are NODE_<ID> and NODE_<ID>_DESC in locale/strings.csv.
##
## Node fields: id, x, y (tree units, lantern at 0,0), cost, req (ids that must be lit),
## fx (NightParams effect key to value), icon, full (true: not in the demo).

const ROOT: String = "wick"
const DAWN: String = "first_dawn"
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
		"cost": 180,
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
		"cost": 150,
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
		"cost": 240,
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
		"cost": 220,
		"req": ["draft_1"],
		"fx": {"auto_collect": 1.0},
		"icon": "ember"
	},
	{
		"id": "ember_2",
		"x": -0.3,
		"y": 2.35,
		"cost": 110,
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
		"fx": {"ember_mult": 1.4},
		"icon": "ember"
	},
	# Horde: more nightmares, more embers.
	{
		"id": "horde_1",
		"x": 0.85,
		"y": 1.3,
		"cost": 55,
		"req": ["wick"],
		"fx": {"horde_mult": 1.3, "ember_mult": 1.1},
		"icon": "horde"
	},
	{
		"id": "horde_2",
		"x": 1.45,
		"y": 2.35,
		"cost": 600,
		"req": ["horde_1"],
		"fx": {"horde_mult": 1.3, "ember_mult": 1.1},
		"icon": "horde"
	},
	{
		"id": "horde_3",
		"x": 2.5,
		"y": 3.0,
		"cost": 3000,
		"req": ["horde_2"],
		"fx": {"horde_mult": 1.4, "ember_mult": 1.1},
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
		"cost": 80,
		"req": ["slot_2"],
		"fx": {"unlock_tower": 1.0},
		"icon": "bell"
	},
	{
		"id": "slot_3",
		"x": 2.35,
		"y": 0.0,
		"cost": 130,
		"req": ["slot_2"],
		"fx": {"slots_add": 1.0},
		"icon": "slot"
	},
	{
		"id": "beam",
		"x": 3.45,
		"y": 0.5,
		"cost": 260,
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
		"cost": 45,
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
		"cost": 70,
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
	# Dawn: the end of the demo arc.
	{
		"id": "first_dawn",
		"x": 0.5,
		"y": -3.4,
		"cost": 6000,
		"req": ["flame_2", "rate_1"],
		"fx": {"dawn": 1.0},
		"icon": "dawn"
	},
	# Deep night: full game only.
	{
		"id": "deep_flame",
		"x": -0.75,
		"y": -3.75,
		"cost": 9000,
		"req": ["first_dawn"],
		"fx": {"radius_add": 50.0, "flame_add": 10.0},
		"icon": "flame",
		"full": true
	},
	{
		"id": "deep_posts",
		"x": 1.75,
		"y": -3.6,
		"cost": 10000,
		"req": ["first_dawn"],
		"fx": {"slots_add": 1.0, "damage_mult": 1.3},
		"icon": "slot",
		"full": true
	},
	{
		"id": "deep_horde",
		"x": 3.0,
		"y": -3.65,
		"cost": 14000,
		"req": ["deep_posts"],
		"fx": {"horde_mult": 1.8, "ember_mult": 1.3},
		"icon": "horde",
		"full": true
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
		for index: int in NODES.size():
			var id: String = NODES[index]["id"]
			_index[id] = index
	return _index
