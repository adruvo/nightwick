class_name UiText
extends RefCounted
## Labels for screens that are built in code.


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


## A number that fits under a small thing: 26000 is 26k.
static func short(number: int) -> String:
	return str(number) if number < 10000 else "%dk" % (number / 1000)
