class_name SaveMigrations
extends RefCounted
## Save format versions and the chain that upgrades old files step by step.
##
## To change the format: bump CURRENT_VERSION, add _vN_to_vN+1, add it to migrate(),
## add test/fixtures/saves/vN+1.json and a test. Never edit an old step.
##
## v1: {version, progress: {...}}, one arena: depth, dawn_reached, towers, node first_dawn.
## v2: the journey. progress.place and progress.places: {id: {depth, tries, dawn, towers}}.
## v3: deep nights. progress.deep_nights and the best time per place: {..., deep}.

const CURRENT_VERSION: int = 3
## What the node of the first dawn cost in v1. It is gone, its embers come back.
const V1_DAWN_NODE: String = "first_dawn"
const V1_DAWN_COST: int = 6000


static func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"progress": {},
	}


## Version stored in the data, 0 when missing or not a whole number.
static func version_of(data: Dictionary) -> int:
	var raw: Variant = data.get("version", 0)
	if raw is int:
		var whole: int = raw
		return whole
	if raw is float:
		var number: float = raw
		if number == floor(number):
			return int(number)
	return 0


static func can_migrate(data: Dictionary) -> bool:
	var version: int = version_of(data)
	return version >= 1 and version <= CURRENT_VERSION


## Returns upgraded data at CURRENT_VERSION, or an empty dictionary when the version is
## unknown (missing, zero, or newer than this build).
static func migrate(data: Dictionary) -> Dictionary:
	if not can_migrate(data):
		return {}
	var result: Dictionary = data.duplicate(true)
	var version: int = version_of(result)
	while version < CURRENT_VERSION:
		match version:
			1:
				result = _v1_to_v2(result)
			2:
				result = _v2_to_v3(result)
		version += 1
		result["version"] = version
	return _fill_missing(result, defaults())


## The one arena becomes the first place. Its dawn stays reached, its depth stays, and the
## node that called the dawn is paid back.
static func _v1_to_v2(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get("progress")
	if not raw is Dictionary:
		return data
	var progress: Dictionary = raw
	var first: Dictionary = {
		"depth": progress.get("depth", 0),
		"tries": 0,
		"dawn": progress.get("dawn_reached", false),
		"towers": progress.get("towers", []),
	}
	for key: String in ["depth", "dawn_reached", "towers"]:
		progress.erase(key)
	progress["place"] = "stones"
	progress["places"] = {"stones": first}
	var nodes: Variant = progress.get("nodes", [])
	if nodes is Array:
		var list: Array = nodes
		if list.has(V1_DAWN_NODE):
			list.erase(V1_DAWN_NODE)
			for key: String in ["embers", "total_embers"]:
				var had: Variant = progress.get(key, 0)
				var number: float = had if had is float or had is int else 0.0
				progress[key] = int(number) + V1_DAWN_COST
	return data


## No deep night was played yet.
static func _v2_to_v3(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get("progress")
	if not raw is Dictionary:
		return data
	var progress: Dictionary = raw
	if progress.is_empty():
		return data
	progress["deep_nights"] = 0
	var places: Variant = progress.get("places")
	if places is Dictionary:
		var by_id: Dictionary = places
		for id: Variant in by_id:
			if by_id[id] is Dictionary:
				var record: Dictionary = by_id[id]
				record["deep"] = 0.0
	return data


## Adds keys that exist in the template but not in the data. Keeps everything else.
static func _fill_missing(data: Dictionary, template: Dictionary) -> Dictionary:
	for key: Variant in template:
		if not data.has(key):
			data[key] = template[key]
		elif data[key] is Dictionary and template[key] is Dictionary:
			var child: Dictionary = data[key]
			var child_template: Dictionary = template[key]
			data[key] = _fill_missing(child, child_template)
	return data
