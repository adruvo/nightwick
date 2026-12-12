class_name EndScreen
extends Control
## The first dawn. In the demo it is also the friendly end: thank you, wishlist, keep
## playing. In the full game it leads on into the deep night.

signal continued
signal menu_requested

var progress: Progress
var demo: bool = false

var _continue: Button


func _ready() -> void:
	name = "EndScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(900.0, 0.0)
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title: Label = _text(column, &"TitleLabel", "DAWN_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text(column, &"", "DAWN_TEXT").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var stats: Label = _text(column, &"AccentLabel", "")
	stats.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.text = (
		tr("DAWN_STATS")
		. format(
			{
				"nights": progress.nights,
				"kills": progress.total_kills,
				"minutes": int(progress.play_seconds / 60.0),
			}
		)
	)
	column.add_child(HSeparator.new())
	var more: Label = _text(column, &"DimLabel", "DEMO_END_TEXT" if demo else "DAWN_FULL_TEXT")
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)
	if demo:
		var wishlist: Button = _button(buttons, "DEMO_WISHLIST", true)
		wishlist.name = "Wishlist"
		wishlist.pressed.connect(_on_wishlist)
	_continue = _button(buttons, "DEMO_KEEP_PLAYING" if demo else "DAWN_CONTINUE", not demo)
	_continue.name = "Continue"
	_continue.pressed.connect(continued.emit)
	_button(buttons, "PAUSE_TO_MENU", false).pressed.connect(menu_requested.emit)
	var first: Control = buttons.get_child(0)
	UiOverlay.focus(first)
	Juice.fade_in(self, 0.8)


func continue_button() -> Button:
	return _continue


func _text(parent: Control, variation: StringName, key: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _button(parent: Control, key: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.custom_minimum_size = Vector2(250.0, 84.0)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	return button


## No store call in the slice: the page opens only once a real store address is set.
func _on_wishlist() -> void:
	if GameConfig.STORE_URL.is_empty():
		Events.toast_requested.emit("DEMO_WISHLIST_SOON")
	else:
		OS.shell_open(GameConfig.STORE_URL)
