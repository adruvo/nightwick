class_name FloatingWords
extends Control
## Numbers and words that float up from a place in the night and fade.

const SECONDS: float = 0.9
const RISE: Vector2 = Vector2(0.0, -70.0)
const MOST: int = 48

var _pool: ObjectPool


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool = ObjectPool.new(_create, _reset, MOST)


## at is the middle of the word, inside this control.
func pop(text: String, at: Vector2, color: Color) -> void:
	var label: Label = _pool.acquire()
	label.text = text
	label.visible = true
	label.modulate = color
	label.reset_size()
	label.position = at - label.get_minimum_size() * 0.5
	var tween: Tween = label.create_tween()
	if not Juice.reduced_motion:
		tween.tween_property(label, "position", label.position + RISE, SECONDS).set_ease(
			Tween.EASE_OUT
		)
		tween.parallel()
	tween.tween_property(label, "modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_callback(_pool.release.bind(label))


func _create() -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = &"HintLabel"
	label.visible = false
	add_child(label)
	return label


func _reset(label: Label) -> void:
	label.visible = false
