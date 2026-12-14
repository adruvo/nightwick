class_name TwistPanel
extends Control
## Before a night that was tried before: two twists, pick one. Each changes how the night is
## played and pays for it. When the last night is open it waits here as a third card, and after
## the dawn of the place the deep night does.

## choice goes into Game.start_night, "" when the player went back.
signal finished(choice: String)

const CARD: Vector2 = Vector2(430.0, 510.0)

var progress: Progress

var _cards: Array[Button] = []
var _row: HBoxContainer
var _done: bool = false


func _ready() -> void:
	name = "TwistPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var title: Label = _label(column, &"HeaderLabel", "TWIST_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var text: Label = _label(column, &"DimLabel", "TWIST_TEXT")
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 26)
	column.add_child(_row)
	for id: String in progress.choices():
		var percent: int = roundi(NightModifiers.reward(id) * 100.0)
		var more: String = tr("TWIST_REWARD").format({"n": percent})
		var title_text: String = tr(NightModifiers.name_key(id))
		var words: String = tr(NightModifiers.desc_key(id))
		_row.add_child(_card(id, NightModifiers.icon(id), title_text, words, more))
	var last_open: bool = progress.is_last_night()
	if last_open:
		var again: bool = progress.place_lost[progress.place] > 0
		var words: String = tr("TWIST_LAST_AGAIN" if again else "TWIST_LAST_DESC")
		var more: String = tr("TWIST_LAST_REWARD")
		_row.add_child(_card(Progress.LAST_NIGHT, "dawn", tr("NIGHT_LAST"), words, more))
	if progress.dawn_reached:
		var best: int = int(progress.place_deep[progress.place])
		var more: String = tr("TWIST_DEEP_REWARD")
		if best > 0:
			more = tr("TWIST_DEEP_BEST").format({"time": "%d:%02d" % [best / 60, best % 60]})
		_row.add_child(
			_card(Progress.DEEP_NIGHT, "deep", tr("NIGHT_DEEP"), tr("TWIST_DEEP_DESC"), more)
		)
	var hints: HintBar = HintBar.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_BACK"])
	column.add_child(hints)
	var back: Button = Button.new()
	back.name = "Back"
	back.theme_type_variation = &"SmallButton"
	back.text = "COMMON_BACK"
	back.custom_minimum_size = Vector2(220.0, 64.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_finish.bind(""))
	column.add_child(back)
	UiOverlay.focus(_cards[-1] if last_open else _cards[0])
	Juice.fade_in(self, 0.18)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish("")


func cards() -> Array[Button]:
	return _cards


func _card(id: String, icon: String, title: String, text: String, reward: String) -> Button:
	var card: Button = Button.new()
	card.name = "Card_" + id
	card.custom_minimum_size = CARD
	card.pressed.connect(_finish.bind(id))
	card.mouse_entered.connect(card.grab_focus)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	card.add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var picture: Control = Control.new()
	picture.custom_minimum_size = Vector2(0.0, 120.0)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(_draw_icon.bind(picture, icon))
	column.add_child(picture)
	_plain(column, &"SubHeaderLabel", title)
	var words: Label = _plain(column, &"", text)
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_plain(column, &"AccentLabel", reward)
	_cards.append(card)
	return card


func _draw_icon(picture: Control, icon: String) -> void:
	var middle: Vector2 = picture.size * 0.5
	var pen: Pen = Pen.new(picture)
	NightPainter.glow(pen, middle, 96.0, Color(Palette.EMBER, 0.3))
	NightPainter.icon(pen, icon, middle, 96.0, Palette.ACCENT_BRIGHT)
	pen.flush()


func _plain(parent: Control, variation: StringName, text: String) -> Label:
	var label: Label = _label(parent, variation, text)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _label(parent: Control, variation: StringName, key: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _finish(choice: String) -> void:
	if _done:
		return
	_done = true
	Audio.play_ui(&"ui_back" if choice.is_empty() else &"ui_confirm")
	UiOverlay.close(self)
	finished.emit(choice)
