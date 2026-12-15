class_name NightNotes
extends HBoxContainer
## Announcements of a night in the bar above it: what just happened, two at most, the newest on
## the right. They never leave the bar, so they cannot cover the field.

const MOST: int = 2
const SECONDS: float = 3.0
## Three lines of it fit into the bar.
const TEXT_SIZE: int = 24


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 24)


## text is already translated or a translation key. strong is for the big moments.
func say(text: String, strong: bool = false) -> void:
	for shown: Node in get_children():
		# The same news again only starts over.
		if shown.get_meta(&"text") == text:
			_drop(shown)
	while get_child_count() >= MOST:
		_drop(get_child(0))
	var card: PanelContainer = PanelContainer.new()
	card.set_meta(&"text", text)
	card.theme_type_variation = &"NotePanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.theme_type_variation = &"CoachLabel"
	label.modulate = Palette.ACCENT_BRIGHT if strong else Color.WHITE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", TEXT_SIZE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	card.add_child(label)
	add_child(card)
	card.modulate.a = 0.0
	var tween: Tween = card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.16)
	tween.tween_interval(SECONDS)
	tween.tween_property(card, "modulate:a", 0.0, 0.35)
	tween.tween_callback(card.queue_free)


## Texts on screen, oldest first.
func texts() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for card: Node in get_children():
		found.append(str(card.get_meta(&"text")))
	return found


func clear() -> void:
	for card: Node in get_children():
		_drop(card)


func _drop(card: Node) -> void:
	remove_child(card)
	card.queue_free()
