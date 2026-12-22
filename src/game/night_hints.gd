class_name NightHints
extends RefCounted
## Picks the one hint that matters most right now and what in the night it talks about.
## Remembers what the player already did, so nothing is explained twice in a session.

const BOSS_HINTS: Array[StringName] = [
	&"TUTORIAL_MOTH",
	&"TUTORIAL_MOTH_BARE",
	&"TUTORIAL_STAG",
	&"TUTORIAL_STAG_NOW",
	&"TUTORIAL_STAG_FULL",
	&"TUTORIAL_WEAVER",
	&"TUTORIAL_WEAVER_TIED",
	&"TUTORIAL_BOSS_BARE",
	&"TUTORIAL_NIGHT",
	&"TUTORIAL_NIGHT_WAIT",
]
const POST_HINTS: Array[StringName] = [
	&"TUTORIAL_LIGHT",
	&"TUTORIAL_WARM",
	&"TUTORIAL_ICE",
	&"TUTORIAL_SINKS",
	&"TUTORIAL_SNUFFED",
	&"TUTORIAL_LEFT",
]

const PLACE_HINTS: Dictionary[int, String] = {
	Places.FEN: "TUTORIAL_FEN",
	Places.BRIDGE: "TUTORIAL_BRIDGE",
	Places.MILL: "TUTORIAL_MILL",
	Places.ICE: "TUTORIAL_ICE",
	Places.LIGHTHOUSE: "TUTORIAL_LIGHTHOUSE",
	Places.WOOD: "TUTORIAL_WOOD",
	Places.HILL: "TUTORIAL_HILL",
}
## Whisperers in the dark from which the hint speaks of them.
const WHISPERS_FROM: int = 3

var has_flared: bool = false
var has_pulsed: bool = false
var has_marched: bool = false
var has_warmed: bool = false
var has_kindled: bool = false
var has_mirrored: bool = false
## The player has walked a post to another place, with a drag or a march.
var has_moved: bool = false
## Key of the hint that pick chose last.
var shown: StringName = &""


## Takes note of what happened in the last step of the night.
func watch(sim: NightSim) -> void:
	has_flared = has_flared or sim.flaring
	has_pulsed = has_pulsed or sim.ev_pulse
	has_marched = has_marched or sim.towers.ev_marched
	has_moved = has_moved or has_marched
	if sim.towers.count >= 2 and sim.towers.warm[0] > 0:
		has_warmed = true
	has_kindled = has_kindled or not sim.terrain.ev_kindled.is_empty()
	has_mirrored = has_mirrored or sim.mirror > 0.0


## The hint as translated text, "" for none. held: a post is being carried, aiming: the
## player points a march.
func pick(sim: NightSim, progress: Progress, held: bool, aiming: bool) -> String:
	shown = &""
	if aiming:
		shown = &"TUTORIAL_MARCH_AIM"
		return TranslationServer.translate(&"TUTORIAL_MARCH_AIM")
	var moth: Array[StringName] = _moth_hint(sim)
	if not moth.is_empty():
		return _with_key(moth)
	var key: String = _post_hint(sim, held)
	if not key.is_empty():
		shown = key
		return TranslationServer.translate(key)
	var lantern: Array[StringName] = _lantern_hint(sim, progress)
	if not lantern.is_empty():
		return _with_key(lantern)
	key = _calm_hint(sim, progress)
	shown = key
	return TranslationServer.translate(key) if not key.is_empty() else ""


## Where in the night the last hint points, and how big that thing is (z).
func target(sim: NightSim) -> Vector3:
	var way: Vector2 = Vector2.RIGHT.rotated(sim.director.front_angle)
	var edge: float = sim.light_towards(way.x, way.y)
	if sim.director.front_warning and shown in [&"TUTORIAL_TURN", &"TUTORIAL_MARCH"]:
		way = Vector2.RIGHT.rotated(sim.director.next_front_angle)
		edge = sim.light_towards(way.x, way.y)
	if sim.boss != null and shown in BOSS_HINTS:
		# Around the whole body and its rings, never across its face.
		return _on(sim.boss.position(), NightPosts.boss_reach(sim.boss) + NightPosts.HINT_OUTSIDE)
	if sim.towers.count > 0 and shown in POST_HINTS:
		return _on(_post_in_trouble(sim), 24.0)
	var at: Vector3 = _on(way * edge)
	match shown:
		&"TUTORIAL_PLACE", &"TUTORIAL_PLACE_TOUCH", &"TUTORIAL_SLOT", &"TUTORIAL_DROP":
			at = _on(_free_spot(sim, way * edge * 0.75), 20.0)
		&"TUTORIAL_GLOOM":
			at = _nearest(sim, EnemyTypes.GLOOM, way * edge)
		&"TUTORIAL_WHISPER":
			at = _nearest(sim, EnemyTypes.WHISPER, way * edge)
		&"TUTORIAL_WISP":
			at = _nearest(sim, EnemyTypes.WISP, way * edge)
		&"TUTORIAL_HOWLER":
			at = _nearest(sim, EnemyTypes.HOWLER, way * edge)
		&"TUTORIAL_NIGHT_NOW":
			at = _on(Vector2.ZERO, 66.0)
		&"TUTORIAL_PULSE":
			at = _on(way * edge * 0.45)
		&"TUTORIAL_EMBERS":
			if sim.embers.count > 0:
				at = Vector3(sim.embers.x[0], sim.embers.y[0], 16.0)
		&"TUTORIAL_WIND":
			var lee: Vector2 = -Vector2.RIGHT.rotated(sim.wind_angle)
			at = _on(lee * sim.light_towards(lee.x, lee.y))
		_:
			at = _ground_target(sim, way * edge)
	return at


## What the hint about a place means on its ground.
func _ground_target(sim: NightSim, front: Vector2) -> Vector3:
	match shown:
		&"TUTORIAL_STONES":
			return _closest(sim.terrain.stones, front)
		&"TUTORIAL_FEN":
			return _closest(sim.terrain.pools, front)
		&"TUTORIAL_BRIDGE":
			var planks: Vector2 = Places.PLANKS_EAST if front.x > 0.0 else Places.PLANKS_WEST
			return Vector3((planks.x + planks.y) * 0.5, 0.0, 34.0)
		&"TUTORIAL_MILL":
			return _on(Vector2.RIGHT.rotated(sim.terrain.sail_angle) * sim.light * 0.8)
	return _on(front)


static func _on(at: Vector2, room: float = 10.0) -> Vector3:
	return Vector3(at.x, at.y, room)


static func _free_spot(sim: NightSim, wish: Vector2) -> Vector2:
	var taken: PackedVector2Array = PackedVector2Array()
	for index: int in sim.towers.count:
		taken.append(sim.towers.position(index))
	var spot: Vector2 = sim.towers.free_spot(sim, wish, taken)
	return spot if spot != Vector2.ZERO else wish


static func _closest(things: PackedVector3Array, to: Vector2) -> Vector3:
	var best: Vector3 = Vector3(to.x, to.y, 10.0)
	var least: float = INF
	for thing: Vector3 in things:
		var away: float = to.distance_squared_to(Vector2(thing.x, thing.y))
		if away < least:
			least = away
			best = thing
	return best


static func _nearest(sim: NightSim, type: int, otherwise: Vector2) -> Vector3:
	var best: int = -1
	for index: int in sim.e_count:
		if sim.e_type[index] == type and (best < 0 or sim.e_dist[index] < sim.e_dist[best]):
			best = index
	if best < 0:
		return _on(otherwise)
	return Vector3(sim.e_x[best], sim.e_y[best], EnemyTypes.RADIUS[type] + 8.0)


## The post that is out, in the dark or sinks, else the first one.
static func _post_in_trouble(sim: NightSim) -> Vector2:
	for index: int in sim.towers.count:
		var silent: bool = not sim.towers.is_awake(sim, index) or sim.towers.active[index] == 0
		if silent or sim.towers.sunk(sim, index) > 0.5:
			return sim.towers.position(index)
	return sim.towers.position(0)


func _moth_hint(sim: NightSim) -> Array[StringName]:
	if sim.boss == null or not sim.boss.is_awake():
		return []
	if sim.boss is StagBoss:
		return _stag_hint(sim.boss)
	if sim.boss is WeaverBoss:
		return _weaver_hint(sim.boss)
	if sim.boss is VastBoss:
		return _night_hint(sim.boss)
	if sim.boss.mood == NightBoss.Mood.BARE:
		return [&"TUTORIAL_MOTH_BARE", &"march"]
	return [&"TUTORIAL_MOTH", &"flare"]


func _weaver_hint(weaver: NightBoss) -> Array[StringName]:
	if weaver.mood == NightBoss.Mood.BARE:
		return [&"TUTORIAL_BOSS_BARE", &"march"]
	if weaver.mood == NightBoss.Mood.DIVE:
		return [&"TUTORIAL_WEAVER_TIED", &"march"]
	return [&"TUTORIAL_WEAVER"]


func _night_hint(night: NightBoss) -> Array[StringName]:
	if night.mood == NightBoss.Mood.BARE:
		return [&"TUTORIAL_BOSS_BARE", &"march"]
	if night.wants_pulse():
		return [&"TUTORIAL_NIGHT_NOW", &"action_secondary"]
	if night.mood == NightBoss.Mood.DIVE:
		return [&"TUTORIAL_NIGHT_WAIT"]
	return [&"TUTORIAL_NIGHT"]


func _stag_hint(stag: NightBoss) -> Array[StringName]:
	if stag.mood == NightBoss.Mood.BARE:
		return [&"TUTORIAL_STAG_FULL", &"march"]
	return [&"TUTORIAL_STAG_NOW" if stag.wants_flare() else &"TUTORIAL_STAG", &"flare"]


## Hints about posts, the side of the horde and the wind.
func _post_hint(sim: NightSim, held: bool) -> String:
	if held:
		return "TUTORIAL_DROP"
	if sim.towers.count == 0:
		var touch: bool = InputHints.device == InputGlyphs.Device.TOUCH
		return "TUTORIAL_PLACE_TOUCH" if touch else "TUTORIAL_PLACE"
	if sim.towers.slots_free(sim) > 0 and sim.time < 20.0:
		return "TUTORIAL_SLOT"
	if sim.terrain.is_ice and _sinks(sim):
		return "TUTORIAL_SINKS"
	if _is_snuffed(sim) and sim.kills_by_type[EnemyTypes.SNUFFER] < 3:
		return "TUTORIAL_SNUFFED"
	if sim.terrain.walks and _left_behind(sim) and sim.time > 4.0:
		return "TUTORIAL_LEFT"
	return "" if has_moved or sim.params.rooted else _move_hint(sim)


## The one thing the game stands on: shown until the player has done it.
static func _move_hint(sim: NightSim) -> String:
	if sim.director.front_warning:
		return "TUTORIAL_TURN"
	if sim.lit_count() >= 2 and sim.towers.side_is_empty(sim):
		return "TUTORIAL_SIDE"
	return ""


static func _left_behind(sim: NightSim) -> bool:
	for index: int in sim.towers.count:
		if sim.towers.active[index] == 0 and sim.towers.x[index] < 0.0:
			return true
	return false


static func _sinks(sim: NightSim) -> bool:
	for index: int in sim.towers.count:
		if sim.towers.stood[index] > Places.ICE_CRACKS:
			return true
	return false


static func _is_snuffed(sim: NightSim) -> bool:
	for index: int in sim.towers.count:
		if sim.towers.snuffed[index] > 0.0:
			return true
	return false


## Hints that name a lantern control: the text key and the action, or nothing.
func _lantern_hint(sim: NightSim, progress: Progress) -> Array[StringName]:
	if sim.glooms_at_edge > 0 and sim.kills_by_type[EnemyTypes.GLOOM] == 0:
		return [&"TUTORIAL_GLOOM", &"flare"]
	if sim.kills_by_type[EnemyTypes.WHISPER] == 0 and _waiting(sim) >= WHISPERS_FROM:
		return [&"TUTORIAL_WHISPER"]
	if sim.alive[EnemyTypes.WISP] > 0 and sim.kills_by_type[EnemyTypes.WISP] == 0:
		return [&"TUTORIAL_WISP", &"flare"]
	if sim.alive[EnemyTypes.HOWLER] > 0 and sim.kills_by_type[EnemyTypes.HOWLER] == 0:
		return [&"TUTORIAL_HOWLER"]
	if progress.nights <= 1 and not has_flared and sim.lit_count() >= 3:
		return [&"TUTORIAL_FLARE", &"flare"]
	if sim.params.pulse_unlocked and not has_pulsed and sim.pulse_ready():
		if sim.count_within(sim.light * 0.6) >= 3:
			return [&"TUTORIAL_PULSE", &"action_secondary"]
	if not has_marched and sim.towers.count >= 2 and sim.towers.can_march(sim):
		if sim.director.front_warning or sim.towers.side_is_empty(sim):
			return [&"TUTORIAL_MARCH", &"march"]
	return []


static func _waiting(sim: NightSim) -> int:
	var waiting: int = 0
	for index: int in sim.e_count:
		waiting += 1 if sim.e_type[index] == EnemyTypes.WHISPER else 0
	return waiting


## What a place or the weather asks for, in the first quiet seconds.
func _calm_hint(sim: NightSim, progress: Progress) -> String:
	if progress.nights == 0 and sim.time < 14.0:
		return "TUTORIAL_LIGHT"
	if not has_warmed and sim.towers.count >= 2 and sim.time < 16.0:
		return "TUTORIAL_WARM"
	if progress.nights <= 1 and sim.embers.count >= 4 and not sim.params.auto_collect:
		return "TUTORIAL_EMBERS"
	if sim.params.final_night and sim.time < 8.0 and sim.boss == null:
		return "TUTORIAL_LAST_NIGHT"
	if progress.depth == NightParams.WIND_DEPTH and sim.time < 7.0:
		if progress.place == Places.STONES:
			return "TUTORIAL_WIND"
	return _place_hint(sim, progress) if sim.time < 16.0 else ""


func _place_hint(sim: NightSim, progress: Progress) -> String:
	var place: int = sim.terrain.place
	if place == Places.STONES:
		return "TUTORIAL_STONES" if progress.nights in [2, 3] and not has_kindled else ""
	if progress.depth > 1 or not PLACE_HINTS.has(place) or (has_mirrored and place == Places.FEN):
		return ""
	return PLACE_HINTS[place]


func _with_key(hint: Array[StringName]) -> String:
	shown = hint[0]
	if hint.size() == 1:
		return TranslationServer.translate(hint[0])
	var glyph: String = InputHints.glyph(hint[1])
	if glyph.is_empty():
		return TranslationServer.translate(String(hint[0]) + "_TOUCH")
	return String(TranslationServer.translate(hint[0])).format({"key": glyph})
