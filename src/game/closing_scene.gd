class_name ClosingScene
extends Control
## The end of the road, after the dawn on the last hill. The places behind wake up one after
## the other, then the player does the one thing the whole game was against: puts the flame
## out. After that the names roll up (CreditsRoll), then come the words of the end and the reason
## to come back, see Progress.deep_lamps.

signal continued
signal menu_requested

enum Step { ROAD, LIGHT, OUT, CREDITS, END }

## Seconds before a place on the road wakes up after the one before it.
const WAKE_EVERY: float = 0.55
const ROAD_SECONDS: float = 6.4
const LIGHT_SECONDS: float = 3.4
const OUT_SECONDS: float = 4.2
## Seeds of the cotton grass that drift through the morning.
const SEEDS: int = 46
const SUN: Color = Color("ffc46b")
const WINDOW: Vector2 = Vector2(146.0, 146.0)
## A phone puts the words at the right and leaves the lantern free at the left of them.
const PHONE_PANEL: float = 1240.0
const PHONE_LANTERN: Vector2 = Vector2(0.2, 0.6)

var progress: Progress
## The night behind this screen, its lantern goes out with the button.
var view: NightView
var step: Step = Step.ROAD

var _time: float = 0.0
var _clock: float = 0.0
var _woken: int = 0
var _words: Label
var _windows: Array[Control] = []
var _sun: Control
var _low: VBoxContainer
## Where the buttons go: under the words, side by side on a phone.
var _buttons: BoxContainer
var _button: Button
var _credits: CreditsRoll


func _ready() -> void:
	name = "ClosingScene"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sun = Control.new()
	_sun.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blend: CanvasItemMaterial = CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sun.material = blend
	_sun.draw.connect(_draw_sun)
	add_child(_sun)
	if view != null:
		view.show_gauges = false
	var edge: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 56)
	edge.add_theme_constant_override("margin_top", 48)
	edge.add_theme_constant_override("margin_bottom", 44)
	SafeArea.keep(edge)
	add_child(edge)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 20)
	edge.add_child(column)
	var strip: HBoxContainer = HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(strip)
	for place: int in Places.COUNT:
		var window: Control = Control.new()
		window.custom_minimum_size = WINDOW
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.draw.connect(_draw_window.bind(window, place))
		strip.add_child(window)
		_windows.append(window)
	_words = UiText.key(column, &"HeaderLabel", Places.DAWN_KEYS[Places.HILL], true)
	_words.add_theme_constant_override("outline_size", 14)
	_words.add_theme_color_override("font_outline_color", Color(Palette.BACKGROUND_DEEP, 0.8))
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(space)
	_low = VBoxContainer.new()
	_low.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_low.add_theme_constant_override("separation", 14)
	column.add_child(_low)
	_buttons = _low
	Juice.fade_in(self, 1.2)


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	match step:
		Step.ROAD:
			var woken: int = clampi(int((_clock - 1.0) / WAKE_EVERY), 0, Places.COUNT)
			if woken > _woken:
				_woken = woken
				Audio.play_sfx(&"kindle", 0.0)
			if _clock >= ROAD_SECONDS:
				_go_on()
		Step.LIGHT:
			if _clock >= LIGHT_SECONDS and _button == null:
				_offer_to_put_out()
		Step.OUT:
			if _clock >= OUT_SECONDS:
				_roll_credits()
	if not Juice.reduced_motion or _time < 6.0:
		_sun.queue_redraw()
	if not Juice.reduced_motion or _clock < delta * 2.0 or step == Step.ROAD:
		for window: Control in _windows:
			window.queue_redraw()


## A press hurries the words along, but nothing skips the button.
func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = event.is_action_pressed(&"ui_accept")
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		pressed = pressed or button.pressed
	if not pressed or _clock < 0.6:
		return
	if step == Step.ROAD:
		_go_on()
	elif step == Step.LIGHT and _button == null:
		_offer_to_put_out()
	elif step == Step.CREDITS:
		_credits.finish()


func _exit_tree() -> void:
	if view != null:
		view.show_gauges = true
		view.posts_rest = 0.0


## The button that waits now: first it puts the flame out, at the end it walks on.
func button() -> Button:
	return _button


func put_out() -> void:
	if step != Step.LIGHT:
		return
	_enter(Step.OUT, "CLOSING_REST")
	_button.queue_free()
	_button = null
	Audio.play_sfx(&"rest")
	if view != null:
		create_tween().tween_property(view, "out_amount", 1.0, 1.4)


func _go_on() -> void:
	_woken = Places.COUNT
	_enter(Step.LIGHT, "CLOSING_LIGHT")


func _enter(next: Step, words: String) -> void:
	step = next
	_clock = 0.0
	_words.text = words
	Juice.fade_in(_words, 0.9)


func _offer_to_put_out() -> void:
	_button = _add_button("CLOSING_PUT_OUT", true)
	_button.pressed.connect(put_out)
	Juice.fade_in(_button, 0.8)
	UiOverlay.focus(_button)


## The credits climb through the morning under the road of windows. The posts rest now: they
## fade, so nothing of them stands behind the words that follow.
func _roll_credits() -> void:
	step = Step.CREDITS
	_clock = 0.0
	_words.text = ""
	if view != null:
		create_tween().tween_property(view, "posts_rest", 1.0, 2.0)
	_credits = CreditsRoll.new()
	_credits.nights = progress.nights
	_credits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_credits.offset_top = WINDOW.y + 90.0
	add_child(_credits)
	Juice.fade_in(_credits, 0.8)
	_credits.finished.connect(_show_end)


func credits() -> CreditsRoll:
	return _credits


func _show_end() -> void:
	if _credits != null:
		_credits.queue_free()
	_enter(Step.END, "CLOSING_TITLE")
	var phone: bool = Mobile.is_phone()
	if view != null:
		view.posts_rest = 1.0
		# The lantern stays in the picture above the words, on a phone beside them.
		view.slide_to(PHONE_LANTERN if phone else Vector2(view.anchor.x, 0.38), 1.2)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(980.0, 0.0)
	_low.add_child(panel)
	if phone:
		_low.size_flags_horizontal = Control.SIZE_SHRINK_END
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 20)
		_low.add_child(row)
		_buttons = row
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 12)
	panel.add_child(lines)
	var told: Dictionary[String, int] = {
		"nights": progress.nights,
		"kills": progress.total_kills,
		"minutes": int(progress.play_seconds / 60.0),
	}
	UiText.plain(lines, &"AccentLabel", tr("DAWN_STATS").format(told), true)
	UiText.key(lines, &"", "CLOSING_THANKS", true)
	lines.add_child(HSeparator.new())
	var lamps: Dictionary[String, Variant] = {
		"time": Progress.clock(Progress.DEEP_LAMP_SECONDS),
		"n": progress.deep_lamps(),
		"all": Places.COUNT,
	}
	UiText.plain(lines, &"DimLabel", tr("CLOSING_DEEP").format(lamps), true)
	UiText.key(lines, &"", "CLOSING_BACK", true)
	if phone:
		# Wider, so the larger words of a phone do not make the panel taller than the screen.
		panel.custom_minimum_size.x = PHONE_PANEL
		for line: Node in lines.get_children():
			if line is Label:
				UiText.grow_in_tree_on_phone(line as Label)
	_button = _add_button("CLOSING_GO_ON", true)
	_button.pressed.connect(continued.emit)
	_add_button("PAUSE_TO_MENU", false).pressed.connect(menu_requested.emit)
	UiOverlay.focus(_button)
	Juice.fade_in(_low, 0.9)


func _add_button(key: String, primary: bool) -> Button:
	var made: Button = Button.new()
	made.text = key
	made.custom_minimum_size = Vector2(420.0, 76.0)
	made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if primary:
		made.theme_type_variation = &"PrimaryButton"
	_buttons.add_child(made)
	return made


## The sun comes up where the road leads to, and seeds drift in its light.
func _draw_sun() -> void:
	var pen: Pen = Pen.new(_sun)
	pen.unordered = true
	var area: Vector2 = _sun.size
	var risen: float = smoothstep(0.0, 6.0, _time)
	# It follows the road when the picture moves up.
	var road: float = view.anchor.y if view != null else 0.5
	var at: Vector2 = Vector2(area.x * 1.02, area.y * (road + 0.12 - 0.12 * risen))
	for ray: int in 9:
		var angle: float = PI + (float(ray) - 4.0) * 0.2 + 0.03 * sin(_time * 0.3 + float(ray))
		var way: Vector2 = Vector2.RIGHT.rotated(angle)
		var wide: Vector2 = way.orthogonal() * area.x * (0.035 + 0.02 * float(ray % 3))
		var far: Vector2 = at + way * area.x * 1.05
		var dim: Color = Color(SUN, 0.0)
		pen.draw_polygon(
			PackedVector2Array([at, far - wide, far + wide]),
			PackedColorArray([Color(SUN, 0.1 * risen), dim, dim])
		)
	NightPainter.glow(pen, at, area.x * 0.75, Color(SUN, 0.16 * risen))
	NightPainter.glow(pen, at, area.x * 0.22, Color(1.0, 0.93, 0.75, 0.5 * risen))
	for seed_index: int in SEEDS:
		var roll: float = fposmod(float(seed_index) * 0.618, 1.0)
		var pace: float = 14.0 + 22.0 * fposmod(float(seed_index) * 0.382, 1.0)
		var x: float = fposmod(area.x * roll - _time * pace, area.x)
		var y: float = area.y * fposmod(roll * 7.0, 1.0) + 16.0 * sin(_time * 0.7 + roll * 20.0)
		var glint: float = 0.5 + 0.35 * sin(_time * 1.6 + roll * 30.0)
		NightPainter.glow(
			pen, Vector2(x, y), 9.0 + 5.0 * roll, Color(1.0, 0.92, 0.74, glint * risen)
		)
	pen.flush()


## One place of the road as a small window, dark until it wakes up.
func _draw_window(window: Control, place: int) -> void:
	var look: JourneyPainter.Look = JourneyPainter.Look.FOG
	if place < _woken:
		look = JourneyPainter.Look.DAWN
	var pen: Pen = Pen.new(window)
	JourneyPainter.stop(pen, window.size, place, look, false, _time)
	pen.flush()
