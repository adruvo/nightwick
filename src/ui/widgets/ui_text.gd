class_name UiText
extends RefCounted
## Labels for screens that are built in code.

## A phone shows the 1920x1080 picture on a small glass: text read while playing grows by this
## much there.
const PHONE_GROWTH: float = 1.35


## A wrapping label with a translation key.
static func key(
	parent: Control, variation: StringName, text: String, middle: bool = false
) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if middle:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


## The same for text that is already translated.
static func plain(
	parent: Control, variation: StringName, text: String, middle: bool = false
) -> Label:
	var label: Label = key(parent, variation, text, middle)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


## Makes the text of a label of this theme variation larger on phones, nothing elsewhere.
static func grow_on_phone(
	label: Control, variation: StringName, factor: float = PHONE_GROWTH
) -> void:
	if not Mobile.is_phone():
		return
	var theme: Theme = ThemeDB.get_project_theme()
	var base: int = ThemeDB.fallback_font_size
	if theme != null and theme.has_font_size(&"font_size", variation):
		base = theme.get_font_size(&"font_size", variation)
	label.add_theme_font_size_override(&"font_size", roundi(float(base) * factor))


## The same for a control already in the tree, whatever variation it inherits its size from.
static func grow_in_tree_on_phone(control: Control, factor: float = PHONE_GROWTH) -> void:
	if not Mobile.is_phone():
		return
	var base: int = control.get_theme_font_size(&"font_size")
	control.add_theme_font_size_override(&"font_size", roundi(float(base) * factor))


## Grows every label and button under root on phones, the key hints left out: they grow on
## their own. Call when root is in the tree.
static func grow_all_on_phone(root: Node, factor: float = PHONE_GROWTH) -> void:
	if not Mobile.is_phone():
		return
	for child: Node in root.get_children():
		if child is HintBar:
			continue
		if child is Label or child is Button:
			grow_in_tree_on_phone(child as Control, factor)
		grow_all_on_phone(child, factor)


## A number that fits under a small thing: 26000 is 26k.
static func short(number: int) -> String:
	return str(number) if number < 10000 else "%dk" % (number / 1000)
