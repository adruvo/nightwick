extends Node
## Changes scenes with a fade and hosts the global overlay (fade, toasts).
## Knows scene paths, nothing about game rules.

signal scene_changed(path: String)

const MAIN_MENU: String = "res://src/ui/main_menu/main_menu.tscn"
const GAME: String = "res://src/game/game.tscn"
const IRIS: Shader = preload("res://src/ui/widgets/iris.gdshader")
const FADE_SECONDS: float = 0.34
const OVERLAY_LAYER: int = 100

var is_transitioning: bool = false

var _layer: CanvasLayer
var _fade: ColorRect
var _iris: ShaderMaterial = ShaderMaterial.new()
var _toast: Toast


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = OVERLAY_LAYER
	add_child(_layer)
	_toast = Toast.new()
	_layer.add_child(_toast)
	_fade = ColorRect.new()
	_fade.color = Palette.BACKGROUND_DEEP
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iris.shader = IRIS
	_fade.material = _iris
	_fade.visible = false
	_layer.add_child(_fade)
	add_child(FlashGuard.new())
	Events.toast_requested.connect(_toast.show_message)
	DevTools.attach_if_requested(self)


func go_to_menu() -> void:
	go_to(MAIN_MENU)


func go_to_game() -> void:
	go_to(GAME)


## Fades out, swaps the scene, fades in. Calls made during a transition are ignored.
func go_to(path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	var root: Window = get_tree().root
	root.gui_disable_input = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0)
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Cannot open scene %s: %s" % [path, error_string(error)])
	await get_tree().scene_changed
	await _fade_to(0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.gui_disable_input = false
	is_transitioning = false
	scene_changed.emit(path)


## Text of the toast on screen, "" when none is shown.
func toast_text() -> String:
	return _toast.current_text()


func quit_game() -> void:
	Settings.save()
	Save.save_game()
	Platform.backend.shutdown()
	get_tree().quit()


## The iris closes to 1 and opens to 0. Calm motion and the no-flash mode only dim.
func _fade_to(shut: float) -> void:
	var calm: bool = Juice.reduced_motion or Juice.no_flash
	_fade.visible = true
	_iris.set_shader_parameter("plain", 1.0 if calm else 0.0)
	_iris.set_shader_parameter("ratio", _fade.size.x / maxf(_fade.size.y, 1.0))
	_close_to(1.0 - shut)
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var seconds: float = FADE_SECONDS * (0.5 if Juice.reduced_motion else 1.0)
	tween.tween_method(_close_to, 1.0 - shut, shut, seconds)
	await tween.finished
	_fade.visible = shut > 0.0


func _close_to(shut: float) -> void:
	_iris.set_shader_parameter("shut", shut)
