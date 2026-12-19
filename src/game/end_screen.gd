class_name EndScreen
extends Control
## A dawn. Every place has its own words. After the second one the demo says goodbye: thank
## you, wishlist, keep playing. A phone offers the unlock there, the full game walks on.

signal continued
signal menu_requested
signal unlock_requested

const TITLE_KEYS: PackedStringArray = [
	"DAWN_TITLE_0",
	"DAWN_TITLE_1",
	"DAWN_TITLE_2",
	"DAWN_TITLE_3",
	"DAWN_TITLE_4",
	"DAWN_TITLE_5",
	"DAWN_TITLE_6",
	"DAWN_TITLE_7"
]

## Where the lantern stands behind this screen, as a share of the width.
const VIEW_X: float = 0.29
## A phone shows the panel on a small glass: wider, with larger words.
const PHONE_PANEL: float = 1080.0

var progress: Progress
var demo: bool = false
var full_game: bool = true

var _continue: Button


func _ready() -> void:
	name = "EndScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The words stand at the side, the place itself lies in the morning light next to them.
	var side: MarginContainer = MarginContainer.new()
	side.add_theme_constant_override("margin_right", 56)
	SafeArea.keep(side)
	add_child(side)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 0.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	# The gate: the next place is only in the full game.
	var next: int = progress.place + 1
	var gate: bool = not full_game and Places.is_valid(next) and not Places.in_demo(next)
	var last: bool = not Places.is_valid(next)
	var name_line: Label = UiText.key(column, &"SectionLabel", Places.NAME_KEYS[progress.place])
	name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_line.uppercase = true
	var title: Label = UiText.key(column, &"TitleLabel", TITLE_KEYS[progress.place])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 66)
	var words: Label = UiText.key(column, &"", Places.DAWN_KEYS[progress.place])
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var stats: Label = UiText.key(column, &"AccentLabel", "")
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
	var key: String = "DAWN_LAST_TEXT" if last else "DAWN_ROAD_TEXT"
	if gate:
		key = "DEMO_END_TEXT" if demo else "UNLOCK_TEXT"
	var more: Label = UiText.key(column, &"DimLabel", key)
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons: VBoxContainer = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	column.add_child(buttons)
	if gate and demo:
		var wishlist: Button = _button(buttons, "DEMO_WISHLIST", true)
		wishlist.name = "Wishlist"
		wishlist.pressed.connect(_on_wishlist)
	elif gate:
		var unlock: Button = _button(buttons, "UNLOCK_BUY", true)
		unlock.name = "Unlock"
		unlock.pressed.connect(unlock_requested.emit)
	var on: String = "DEMO_KEEP_PLAYING" if gate or last else "DAWN_CONTINUE"
	_continue = _button(buttons, on, not gate)
	_continue.name = "Continue"
	_continue.pressed.connect(continued.emit)
	_button(buttons, "PAUSE_TO_MENU", false).pressed.connect(menu_requested.emit)
	if Mobile.is_phone():
		panel.custom_minimum_size.x = PHONE_PANEL
		UiText.grow_all_on_phone(column)
		title.add_theme_font_size_override("font_size", 80)
	var first: Control = buttons.get_child(0)
	UiOverlay.focus(first)
	Juice.fade_in(self, 0.8)


func continue_button() -> Button:
	return _continue


func _button(parent: Control, key: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.custom_minimum_size = Vector2(250.0, 76.0)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	return button


## The store page opens only once the game has its own app id, see StorePage.
func _on_wishlist() -> void:
	if StorePage.open(Platform.backend) == StorePage.Answer.SOON:
		Events.toast_requested.emit("DEMO_WISHLIST_SOON")
