class_name FlashGuard
extends CanvasLayer
## The no flash mode: the last layer of the picture. It compares what is about to be shown
## with what was shown a frame ago, in about 2300 cells, and lets no cell get brighter or
## darker faster than RATE: where the new picture differs too much, only a part of it is laid
## over the old one. So it covers everything at once: the flare, hits, the dawn,
## screens that open. Off means it costs nothing.

const SHADER: Shader = preload("res://src/game/shaders/flash_guard.gdshader")
const MEMORY_SHADER: Shader = preload("res://src/game/shaders/flash_memory.gdshader")
const TOP_LAYER: int = 120
const CELLS: Vector2i = Vector2i(64, 36)
## Last picture, small, to measure with.
const MEMORY: Vector2i = Vector2i(480, 270)
## Most change of relative luminance per second. WCAG counts a swing of 0.1 up and down again
## as a flash and allows three a second. tools\autoplay.cmd flash measures the result.
const RATE: float = 0.2
## A menu that opens would hang half transparent for seconds, so a new screen may come in
## faster. It spends one of SCREENS, and one comes back every SCREEN_WAIT seconds: at most
## two pairs a second, whatever the player presses.
const SCREEN_RATE: float = 3.0
const SCREEN_SECONDS: float = 0.4
const SCREENS: float = 2.0
const SCREEN_WAIT: float = 0.6
const LONGEST_FRAME: float = 0.05

static var _screens: float = SCREENS
static var _screen_left: float = 0.0

var _memory: SubViewport
var _full: SubViewport
var _sheet: ColorRect
var _look: ShaderMaterial
var _frames: int = 0


func _ready() -> void:
	name = "FlashGuard"
	layer = TOP_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.setting_changed.connect(_on_setting_changed)
	set_active(Juice.no_flash)


## Called when a whole screen opens or closes.
static func screen_changes() -> void:
	if _screens >= 1.0:
		_screens -= 1.0
		_screen_left = SCREEN_SECONDS


## Luminance a place on the screen may change in the next seconds.
static func allowance(seconds: float) -> float:
	var rate: float = SCREEN_RATE if _screen_left > 0.0 else RATE
	_screen_left -= seconds
	_screens = minf(_screens + seconds / SCREEN_WAIT, SCREENS)
	return rate * seconds


func is_active() -> bool:
	return _sheet != null and _sheet.visible


func set_active(on: bool) -> void:
	if on and _sheet == null:
		_build()
	if _sheet == null:
		return
	if on and not _sheet.visible:
		_frames = 0
	_sheet.visible = on
	for memory: SubViewport in [_memory, _full]:
		memory.render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		)


func _process(delta: float) -> void:
	if not is_active():
		return
	var area: Vector2 = get_viewport().get_visible_rect().size
	_sheet.size = area
	var window: Vector2i = get_tree().root.size
	if _full.size != window:
		_full.size = window
		_frames = 0
	var pixels: float = float(window.x)
	_look.set_shader_parameter("coarse", maxf(log(pixels / float(MEMORY.x)) / log(2.0), 0.0))
	_frames += 1
	# The first frames have nothing to compare with.
	var step: float = allowance(minf(delta, LONGEST_FRAME))
	if _frames <= 3:
		step = 10.0
	_look.set_shader_parameter("step_now", step)


func _build() -> void:
	var shrink: ShaderMaterial = ShaderMaterial.new()
	shrink.shader = MEMORY_SHADER
	shrink.set_shader_parameter("memory", Vector2(MEMORY))
	_memory = _add_memory(MEMORY, shrink)
	_full = _add_memory(get_tree().root.size, null)
	_look = ShaderMaterial.new()
	_look.shader = SHADER
	_look.set_shader_parameter("last_picture", _memory.get_texture())
	_look.set_shader_parameter("last_full", _full.get_texture())
	_look.set_shader_parameter("cell", Vector2.ONE / Vector2(CELLS))
	_sheet = ColorRect.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.material = _look
	_sheet.visible = false
	add_child(_sheet)


## A copy of the last picture. Viewports are painted before the window they belong to, so
## it always holds what was shown a frame ago.
func _add_memory(pixels: Vector2i, look: ShaderMaterial) -> SubViewport:
	var memory: SubViewport = SubViewport.new()
	memory.size = pixels
	memory.disable_3d = true
	memory.gui_disable_input = true
	add_child(memory)
	var picture: TextureRect = TextureRect.new()
	picture.texture = get_tree().root.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.material = look
	memory.add_child(picture)
	return memory


func _on_setting_changed(_key: StringName) -> void:
	set_active(Juice.no_flash)
