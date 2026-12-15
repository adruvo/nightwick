class_name JourneyScreen
extends Control
## The road: every place of the journey as a small scene on a painted path that runs from
## the dark to the sunrise. Choosing a place dresses the world behind the map, pressing it
## walks there.

signal place_shown(place: int)
signal travelled
signal closed
signal unlock_requested

const CARD_WIDTH: float = 520.0
const MEDAL: float = 270.0

var progress: Progress
var full_game: bool = true
var demo: bool = false

var _road: Control
var _stops: Array[Button] = []
var _chosen: int = 0
var _time: float = 0.0
var _name: Label
var _rule: Label
var _state: Label
var _go: Button
var _candles: Label


func _ready() -> void:
	name = "JourneyScreen"
	SafeArea.keep(self)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -400)
	add_child(dim)
	_road = Control.new()
	_road.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_road.offset_right = -CARD_WIDTH - 40.0
	_road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_road.draw.connect(_draw_road)
	_road.resized.connect(_layout)
	add_child(_road)
	for place: int in Places.COUNT:
		_add_stop(place)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "MAP_TITLE"
	title.position = Vector2(48.0, 28.0)
	add_child(title)
	_build_card()
	_layout()
	# After a dawn the road leads on: show the next place first.
	var first: int = progress.place
	if progress.dawn_reached and progress.is_open(first + 1) and not _has_dawn(first + 1):
		first += 1
	choose(first)
	UiOverlay.focus(_stops[first])
	Juice.fade_in(self, 0.3)


func _process(delta: float) -> void:
	if Juice.reduced_motion:
		return
	_time += delta
	_road.queue_redraw()
	_stops[_chosen].queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		closed.emit()


func chosen() -> int:
	return _chosen


func stop(place: int) -> Button:
	return _stops[place]


func go_button() -> Button:
	return _go


## Shows a place in the card and in the world behind the map.
func choose(place: int) -> void:
	_chosen = place
	for other: Button in _stops:
		other.queue_redraw()
	_name.text = Places.NAME_KEYS[place]
	_rule.text = Places.RULE_KEYS[place]
	_go.visible = true
	if _behind_gate(place):
		_state.text = tr("DEMO_PLACE_TEXT" if demo else "UNLOCK_TEXT")
		_go.text = "DEMO_WISHLIST" if demo else "UNLOCK_BUY"
	elif not progress.is_open(place):
		_state.text = tr("MAP_LOCKED")
		_go.visible = false
	else:
		_state.text = _state_line(place)
		_go.text = "MAP_STAY" if place == progress.place else "MAP_GO"
	var open: bool = progress.is_open(place) and not _behind_gate(place)
	_state.modulate = Palette.ACCENT if open else Palette.TEXT_DIM
	_tell_candles(place)
	place_shown.emit(place)


func _has_dawn(place: int) -> bool:
	return progress.place_dawn[place] == 1


func _state_line(place: int) -> String:
	var survived: int = progress.place_depth[place]
	if progress.is_finished():
		return _deep_line(place)
	if _has_dawn(place):
		return tr("MAP_DAWN_DEEP").format({"n": survived})
	var left: int = Places.NIGHTS_TO_DAWN[place] - survived
	if left <= 0:
		return tr("MAP_LAST_OPEN")
	return tr("MAP_NIGHTS_LEFT").format({"n": left})


## After the end of the road every place has one thing left: the lamp of its deep night.
func _deep_line(place: int) -> String:
	if progress.has_deep_lamp(place):
		var longest: String = Progress.clock(progress.place_deep[place])
		return tr("MAP_LAMP_LIT").format({"time": longest})
	var told: Dictionary[String, Variant] = {
		"time": Progress.clock(Progress.DEEP_LAMP_SECONDS),
		"n": progress.deep_lamps(),
		"all": Places.COUNT,
	}
	return tr("MAP_LAMP_WAITS").format(told)


## Who waits here on the way back and which candles are still dark.
func _tell_candles(place: int) -> void:
	_candles.visible = progress.is_finished() and _has_dawn(place)
	if not _candles.visible:
		return
	var told: Dictionary[String, Variant] = {
		"boss": tr(EnemyTypes.NAME_KEYS[WayBack.BOSS[place]]),
		"here": WayBack.candles_at(progress, place),
		"n": WayBack.candles(progress),
		"all": WayBack.ALL,
	}
	_candles.text = tr("MAP_CANDLES").format(told)


func _behind_gate(place: int) -> bool:
	return not full_game and not Places.in_demo(place)


func _on_stop(place: int) -> void:
	if place != _chosen:
		choose(place)
		return
	_on_go()


func _on_go() -> void:
	if _behind_gate(_chosen):
		if not demo:
			unlock_requested.emit()
		elif GameConfig.STORE_URL.is_empty():
			Events.toast_requested.emit("DEMO_WISHLIST_SOON")
		else:
			OS.shell_open(GameConfig.STORE_URL)
		return
	if not progress.travel(_chosen, full_game):
		Audio.play_ui(&"ui_error")
		return
	Audio.play_ui(&"ui_confirm")
	travelled.emit()


func _add_stop(place: int) -> void:
	var button: Button = Button.new()
	button.name = "Place_" + Places.IDS[place]
	button.flat = true
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.draw.connect(_draw_stop.bind(button, place))
	button.focus_entered.connect(choose.bind(place))
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(_on_stop.bind(place))
	_road.add_child(button)
	_stops.append(button)


func _layout() -> void:
	if _stops.is_empty() or _road.size.x <= 0.0:
		return
	var wide: float = minf(MEDAL, _road.size.x / 5.0)
	for place: int in _stops.size():
		_stops[place].size = Vector2(wide, wide)
		_stops[place].position = Places.MAP_AT[place] * _road.size - _stops[place].size * 0.5
	_road.queue_redraw()


func _build_card() -> void:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -CARD_WIDTH - 40.0
	card.offset_right = -40.0
	card.offset_top = 40.0
	card.offset_bottom = -40.0
	add_child(card)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	_name = UiText.key(column, &"SubHeaderLabel", "", true)
	column.add_child(HSeparator.new())
	_rule = UiText.key(column, &"", "", true)
	_state = UiText.key(column, &"AccentLabel", "", true)
	_state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_candles = UiText.plain(column, &"", "", true)
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	_go = Button.new()
	_go.name = "Go"
	_go.theme_type_variation = &"PrimaryButton"
	_go.custom_minimum_size = Vector2(0.0, 92.0)
	_go.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_go.pressed.connect(_on_go)
	column.add_child(_go)
	var back: Button = Button.new()
	back.name = "Back"
	back.theme_type_variation = &"SmallButton"
	back.text = "MAP_TREE"
	back.custom_minimum_size = Vector2(0.0, 64.0)
	back.pressed.connect(closed.emit)
	column.add_child(back)
	var hints: HintBar = HintBar.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_BACK"])
	column.add_child(hints)


func _draw_road() -> void:
	var pen: Pen = Pen.new(_road)
	JourneyPainter.road(pen, _road.size, progress, _time)
	pen.flush()


func _draw_stop(button: Button, place: int) -> void:
	var look: JourneyPainter.Look = JourneyPainter.Look.OPEN
	if _behind_gate(place) or not progress.is_open(place):
		look = JourneyPainter.Look.FOG
	elif _has_dawn(place):
		look = JourneyPainter.Look.DAWN
	var pen: Pen = Pen.new(button)
	JourneyPainter.stop(pen, button.size, place, look, place == _chosen, _time)
	if progress.is_finished():
		JourneyPainter.deep_lamp(pen, button.size, progress.has_deep_lamp(place), _time)
		JourneyPainter.candles(pen, button.size, progress, place, _time)
	pen.flush()
