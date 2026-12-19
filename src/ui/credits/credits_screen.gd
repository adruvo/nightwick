class_name CreditsScreen
extends Control
## The credits opened from the main menu: the same roll as at the end of the road, over the
## dark. It starts again when it is over. Back, Escape, B or a tap on Back close it.

signal closed

var _roll: CreditsRoll
var _back: Button
var _closing: bool = false


func _ready() -> void:
	name = "CreditsScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var edge: MarginContainer = MarginContainer.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 80)
	edge.add_theme_constant_override("margin_top", 40)
	edge.add_theme_constant_override("margin_bottom", 40)
	add_child(edge)
	SafeArea.keep(edge)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	edge.add_child(column)
	_roll = CreditsRoll.new()
	_roll.nights = Progress.from_save(Save.data).nights
	# Opened on purpose: the first names are there at once, not after a long empty screen.
	_roll.start_at = 0.3
	_roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roll.finished.connect(_roll.restart)
	column.add_child(_roll)
	var footer: HBoxContainer = HBoxContainer.new()
	column.add_child(footer)
	var hints: HintBar = HintBar.new()
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	hints.set_hints([&"ui_cancel"], ["HINT_BACK"])
	_back = Button.new()
	_back.name = "Back"
	_back.text = "RECORDS_CLOSE"
	_back.custom_minimum_size = Vector2(240.0, 72.0)
	UiText.grow_in_tree_on_phone(_back)
	_back.pressed.connect(close)
	footer.add_child(_back)
	UiOverlay.focus(_back)
	Juice.fade_in(self, 0.16)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func roll() -> CreditsRoll:
	return _roll


func back_button() -> Button:
	return _back


func close() -> void:
	if _closing:
		return
	_closing = true
	UiOverlay.close(self)
	closed.emit()
