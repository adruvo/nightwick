extends Node
## Eyes and hands of the scripted playtest: keys, mouse, waiting and screenshots. The
## walks themselves are in autoplay.gd and the autoplay_*.gd files next to it.

const OUT_DIR: String = "res://out/autoplay"
const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"

## Scenario name from --autoplay=NAME: smoke, places, first, crowd or flash.
## The dearest node and the purse of a player per dawn, close to what the bot has then.
const DEAREST: PackedInt32Array = [4000, 4500, 6000, 10000, 16000, 24000, 34000, 48000, 60000]
const PURSE: PackedInt32Array = [900, 3400, 5200, 9000, 17000, 27000, 41000, 46000, 66000]

var argument: String = "smoke"

var _shot_index: int = 0
var _failed: bool = false
var _errors: ErrorWatch = ErrorWatch.new()


## Counts script and shader errors: a walk that reaches its end over broken code has not passed.
class ErrorWatch:
	extends Logger
	var count: int = 0

	func _log_error(
		_function: String,
		_file: String,
		_line: int,
		_code: String,
		_rationale: String,
		_editor_notify: bool,
		error_type: int,
		_backtraces: Array[ScriptBacktrace]
	) -> void:
		if error_type in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER]:
			count += 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save.
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	var language: String = DevTools.argument(DevTools.user_arguments(), "--lang")
	Settings.set_language("en" if language.is_empty() else language)
	Save.use_path(SAVE_PATH)
	await _play(argument)
	if has_failed():
		get_tree().quit(1)


## Overridden by the walk.
func _play(_scenario: String) -> void:
	pass


func has_failed() -> bool:
	if _errors.count > 0:
		fail("%d script or shader errors, see the log" % _errors.count)
		_errors.count = 0
	return _failed


func shots() -> int:
	return _shot_index


func current_game() -> Game:
	var scene: Node = get_tree().current_scene
	if scene is Game:
		var game: Game = scene
		return game
	fail("the game scene is not open")
	return null


## Waits until the check is true or real seconds run out.
func wait_until(check: Callable, real_seconds: float) -> void:
	# Slow machines (software rendering in CI) get four times the patience.
	var deadline: int = Time.get_ticks_msec() + int(real_seconds * 4000.0)
	while Time.get_ticks_msec() < deadline:
		var done: bool = check.call()
		if done:
			return
		await get_tree().process_frame
	fail("timed out waiting")


## Canvas position to the window position mouse events use.
func window_point(canvas_point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * canvas_point


func mouse_move(canvas_point: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = window_point(canvas_point)
	event.global_position = event.position
	Input.parse_input_event(event)
	await wait(0.1)


func mouse_click(canvas_point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = window_point(canvas_point)
		event.global_position = event.position
		Input.parse_input_event(event)
		await wait(0.06)


## Real seconds, whatever the time scale is.
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait(0.06)
	await wait(0.12)


func pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait(0.06)
	await wait(0.12)


func hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await wait(seconds)
	Input.action_release(action)


## Lights everything that fits one oath.
func grow(progress: Progress, oath: String) -> void:
	progress.unlight_all()
	progress.embers = 10000000
	var most: int = DEAREST[clampi(progress.dawn_count(), 0, DEAREST.size() - 1)]
	for node: String in SkillTree.ids():
		var of: String = SkillTree.oath(node)
		if SkillTree.cost(node) > most:
			continue
		if (of.is_empty() or of == oath) and SkillTree.dawns(node) <= progress.dawn_count():
			progress.buy(node, true)
	progress.embers = PURSE[clampi(progress.dawn_count(), 0, PURSE.size() - 1)]


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_shot_index += 1
	var file: String = "%s/%02d_%s.png" % [OUT_DIR, _shot_index, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		fail("cannot save %s" % file)


func expect_scene(scene_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != scene_name:
		fail("expected scene %s, got %s" % [scene_name, scene.name if scene != null else "null"])


func expect_node(node_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.find_child(node_name, true, false) == null:
		fail("expected node %s on screen" % node_name)


func fail(message: String) -> void:
	_failed = true
	printerr("AUTOPLAY FAIL: %s" % message)
