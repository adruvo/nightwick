class_name NightHints
extends RefCounted
## Picks the one hint that matters most right now. Remembers what the player already did, so
## nothing is explained twice in a session.

var has_flared: bool = false
var has_pulsed: bool = false
var has_marched: bool = false
var has_warmed: bool = false
var has_kindled: bool = false
var has_mirrored: bool = false
## The player has walked a post to another place, with a drag or a march.
var has_moved: bool = false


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
	if aiming:
		return TranslationServer.translate(&"TUTORIAL_MARCH_AIM")
	var moth: Array[StringName] = _moth_hint(sim)
	if not moth.is_empty():
		return _with_key(moth)
	var key: String = _post_hint(sim, held)
	if not key.is_empty():
		return TranslationServer.translate(key)
	var lantern: Array[StringName] = _lantern_hint(sim, progress)
	if not lantern.is_empty():
		return _with_key(lantern)
	key = _calm_hint(sim, progress)
	return TranslationServer.translate(key) if not key.is_empty() else ""


func _moth_hint(sim: NightSim) -> Array[StringName]:
	if sim.boss == null or not sim.boss.is_awake():
		return []
	if sim.boss is StagBoss:
		return _stag_hint(sim.boss)
	if sim.boss.mood == NightBoss.Mood.BARE:
		return [&"TUTORIAL_MOTH_BARE", &"march"]
	return [&"TUTORIAL_MOTH", &"flare"]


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
	return "" if has_moved or sim.params.rooted else _move_hint(sim)


## The one thing the game stands on: shown until the player has done it.
static func _move_hint(sim: NightSim) -> String:
	if sim.director.front_warning:
		return "TUTORIAL_TURN"
	if sim.lit_count() >= 2 and sim.towers.side_is_empty(sim):
		return "TUTORIAL_SIDE"
	return ""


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
	if progress.nights <= 1 and not has_flared and sim.lit_count() >= 3:
		return [&"TUTORIAL_FLARE", &"flare"]
	if sim.params.pulse_unlocked and not has_pulsed and sim.pulse_ready():
		if sim.count_within(sim.light * 0.6) >= 3:
			return [&"TUTORIAL_PULSE", &"action_secondary"]
	if not has_marched and sim.towers.count >= 2 and sim.towers.can_march(sim):
		if sim.director.front_warning or sim.towers.side_is_empty(sim):
			return [&"TUTORIAL_MARCH", &"march"]
	return []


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
	match sim.terrain.place:
		Places.STONES:
			if progress.nights in [2, 3] and not has_kindled:
				return "TUTORIAL_STONES"
		Places.FEN:
			if progress.depth <= 1 and not has_mirrored:
				return "TUTORIAL_FEN"
		Places.BRIDGE:
			if progress.depth <= 1:
				return "TUTORIAL_BRIDGE"
		Places.MILL:
			if progress.depth <= 1:
				return "TUTORIAL_MILL"
		Places.ICE:
			if progress.depth <= 1:
				return "TUTORIAL_ICE"
	return ""


func _with_key(hint: Array[StringName]) -> String:
	var glyph: String = InputHints.glyph(hint[1])
	if glyph.is_empty():
		return TranslationServer.translate(String(hint[0]) + "_TOUCH")
	return String(TranslationServer.translate(hint[0])).format({"key": glyph})
