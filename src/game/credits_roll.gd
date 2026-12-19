class_name CreditsRoll
extends Control
## Who made the game and what it is made with, rolling up over the morning at the end of the
## road and in CreditsScreen of the main menu. A press ends it at once. The licence of the
## engine closes it.

signal finished

## Units per second the names climb.
const SPEED: float = 96.0
const WIDTH: float = 1100.0
## Role, then the names that go with it. Names are not translated.
const PEOPLE: Array[Array] = [
	["CREDITS_MADE", "Adruvo"],
	["CREDITS_ENGINE", "Godot Engine"],
	["CREDITS_STEAM", "GodotSteam - GP Garcia, Chris Ridenour and contributors"],
	[
		"CREDITS_FONTS",
		"Outfit - The Outfit Project Authors",
		"Grenze Gotisch - The Grenze Gotisch Project Authors",
	],
]

## Nights the player carried the lantern, told near the end.
var nights: int = 0
## Where the names start, as a share of the height from the top: 1 is just under the lower edge.
var start_at: float = 1.0

var _lines: VBoxContainer
var _done: bool = false
var _started: bool = false


func _ready() -> void:
	name = "CreditsRoll"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines = VBoxContainer.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", 8)
	_lines.custom_minimum_size = Vector2(WIDTH, 0.0)
	add_child(_lines)
	_line(&"TitleLabel", "Nightwick", false)
	_gap(70.0)
	for group: Array in PEOPLE:
		for index: int in group.size():
			var words: String = group[index]
			if index == 0:
				_line(&"SectionLabel", words, true)
			else:
				_line(&"CoachLabel", words, false)
		_gap(44.0)
	if nights > 0:
		_line(&"SectionLabel", "CREDITS_CARRIED", true)
		_line(&"CoachLabel", tr("CREDITS_YOU").format({"n": nights}), false)
	_gap(120.0)
	_line(&"SectionLabel", "CREDITS_LICENSES", true)
	var license: Label = _line(&"DimLabel", Engine.get_license_text(), false)
	license.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Dim grey reads poorly on the sunlit grass.
	license.add_theme_color_override("font_color", Palette.TEXT_DIM.lerp(Palette.TEXT, 0.5))


func _process(delta: float) -> void:
	if not _started:
		# The first frame after the layout: the names start just under the lower edge.
		_started = true
		_lines.position.y = size.y * start_at
	_lines.position.x = (size.x - WIDTH) * 0.5
	_lines.position.y -= SPEED * delta
	if _lines.position.y + _lines.size.y < 0.0:
		finish()


## Ends the roll; it can be called any number of times.
func finish() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	finished.emit()


## Rolls the names again from the lower edge.
func restart() -> void:
	start_at = 1.0
	_done = false
	_started = false
	set_process(true)


func is_done() -> bool:
	return _done


func _line(variation: StringName, text: String, translated: bool) -> Label:
	var label: Label = UiText.key(_lines, variation, text, true)
	if not translated:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_constant_override("outline_size", 12)
	label.add_theme_color_override("font_outline_color", Color(Palette.BACKGROUND_DEEP, 0.85))
	UiText.grow_in_tree_on_phone(label)
	return label


func _gap(height: float) -> void:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_child(gap)
