extends Node
## Plays sounds through pooled players on the SFX and UI buses and one music player, and keeps
## the three loops of the night (fire, drone, horde) at the levels NightMix asks for.
## Buttons get hover and click sounds automatically. No game rules here.

## What a phone does with its vibrator next to a sound.
const HAPTICS: Dictionary[StringName, Haptics.Kind] = {
	&"place": Haptics.Kind.LIGHT,
	&"pulse": Haptics.Kind.HEAVY,
	&"buy": Haptics.Kind.LIGHT,
	&"surge": Haptics.Kind.MEDIUM,
	&"night_lost": Haptics.Kind.HEAVY,
	&"night_won": Haptics.Kind.MEDIUM,
	&"dawn": Haptics.Kind.HEAVY,
}
const SFX_PLAYERS: int = 12
const UI_PLAYERS: int = 4
const MUSIC_FADE_SECONDS: float = 0.6

var _streams: Dictionary[StringName, AudioStream] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_ui: int = 0
var _music: AudioStreamPlayer
var _ui_quiet_until_msec: int = 0
var _last_played: Dictionary[StringName, int] = {}
var _mix: NightMix = NightMix.new()
var _layers: Array[AudioStreamPlayer] = []
var _loops_task: int = -1
var _followed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(&"Music")
	_ensure_bus(&"SFX")
	_ensure_bus(&"UI")
	for index: int in SFX_PLAYERS:
		_sfx_players.append(_make_player(&"SFX"))
	for index: int in UI_PLAYERS:
		_ui_players.append(_make_player(&"UI"))
	_music = _make_player(&"Music")
	for layer: int in NightMix.LAYERS:
		var player: AudioStreamPlayer = _make_player(&"Music")
		player.volume_db = NightMix.SILENT
		_layers.append(player)
	# Twelve voices at once can add up past full scale: the limiter keeps that clean.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, limiter)
	# UI sounds generated in code. The game sounds come from NightSounds below.
	register(&"ui_hover", SfxSynth.hover())
	register(&"ui_click", SfxSynth.click())
	register(&"ui_confirm", SfxSynth.confirm())
	register(&"ui_back", SfxSynth.back())
	register(&"ui_error", SfxSynth.error())
	register(&"pickup", SfxSynth.pickup())
	NightSounds.register_all(register)
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	if _loops_task >= 0 and WorkerThreadPool.is_task_completed(_loops_task):
		_finish_loops()
	_mix.step(delta)
	if not _followed:
		_mix.rest(delta)
	_followed = false
	for layer: int in NightMix.LAYERS:
		_layers[layer].volume_db = _mix.volume_db(layer)
	_layers[NightMix.Layer.HORDE].pitch_scale = _mix.horde_pitch()


func _exit_tree() -> void:
	if _loops_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_loops_task)
		_loops_task = -1


## Starts the loops of the night. They take a moment to build, so a worker thread does it.
func play_night_loops() -> void:
	if _loops_task >= 0 or _layers[0].playing:
		return
	_loops_task = WorkerThreadPool.add_task(NightSounds.loops)


## Call every frame of a night. Without it the loops fall back to the quiet mix.
func follow_night(delta: float, horde: int, flame: float, flaring: bool) -> void:
	_mix.follow(delta, horde, flame, flaring)
	_followed = true


## The ember tick climbs a scale while embers keep arriving.
func play_ember() -> void:
	var now: int = Time.get_ticks_msec()
	var last: int = _last_played.get(&"ember", -100000)
	if now - last < 45:
		return
	_last_played[&"ember"] = now
	_next_sfx = _play(_sfx_players, _next_sfx, &"ember", 0.0, _mix.ember_pitch())


func register(sound: StringName, stream: AudioStream) -> void:
	_streams[sound] = stream


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func play_sfx(sound: StringName, pitch_variation: float = 0.0) -> void:
	_next_sfx = _play(_sfx_players, _next_sfx, sound, pitch_variation)
	if HAPTICS.has(sound):
		Haptics.play(HAPTICS[sound])


## Like play_sfx, but drops the sound when the same one played less than gap seconds ago.
## For sounds that can fire many times a frame (kills, embers).
func play_sfx_limited(sound: StringName, gap: float, pitch_variation: float = 0.0) -> bool:
	var now: int = Time.get_ticks_msec()
	var last: int = _last_played.get(sound, -100000)
	if now - last < int(gap * 1000.0):
		return false
	_last_played[sound] = now
	play_sfx(sound, pitch_variation)
	return true


func play_ui(sound: StringName) -> void:
	if Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	_next_ui = _play(_ui_players, _next_ui, sound, 0.0)


## Silences UI sounds briefly, used when a screen moves focus by itself.
func quiet_ui(seconds: float = 0.15) -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func play_music(stream: AudioStream) -> void:
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", 0.0, MUSIC_FADE_SECONDS)


func stop_music() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_music, "volume_db", -40.0, MUSIC_FADE_SECONDS)
	tween.tween_callback(_music.stop)


func _play(
	players: Array[AudioStreamPlayer],
	next: int,
	sound: StringName,
	pitch_variation: float,
	pitch: float = 1.0
) -> int:
	if not _streams.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return next
	var player: AudioStreamPlayer = players[next]
	player.stream = _streams[sound]
	player.pitch_scale = pitch + randf_range(-pitch_variation, pitch_variation)
	player.play()
	return (next + 1) % players.size()


func _finish_loops() -> void:
	WorkerThreadPool.wait_for_task_completion(_loops_task)
	_loops_task = -1
	var loops: Array[AudioStreamWAV] = NightSounds.loops()
	for layer: int in NightMix.LAYERS:
		_layers[layer].stream = loops[layer]
		_layers[layer].play()


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node
		button.focus_entered.connect(play_ui.bind(&"ui_hover"))
		button.mouse_entered.connect(play_ui.bind(&"ui_hover"))
		button.pressed.connect(play_ui.bind(&"ui_click"))
