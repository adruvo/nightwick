class_name HudButton
extends Button
## Square HUD button with a drawn icon, a key hint, a selected ring and a fill that shows a
## cooldown or a reserve.

var icon_name: String = "spark"
## Input action whose glyph is shown in the corner, empty for none.
var action: StringName = &""
## Extra text in the corner when there is no action glyph (for example "1").
var corner_text: String = "":
	set(value):
		if value != corner_text:
			corner_text = value
			queue_redraw()
var selected: bool = false:
	set(value):
		if value != selected:
			selected = value
			queue_redraw()
## 0..1, drawn as a rising fill behind the icon. Below zero hides it.
var fill: float = -1.0:
	set(value):
		if absf(value - fill) > 0.01 or (value != fill and value in [0.0, 1.0]):
			fill = value
			queue_redraw()
var fill_color: Color = Palette.ACCENT:
	set(value):
		if value != fill_color:
			fill_color = value
			queue_redraw()
var icon_color: Color = Palette.TEXT:
	set(value):
		if value != icon_color:
			icon_color = value
			queue_redraw()


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(98.0, 98.0)
	Events.input_device_changed.connect(_on_device_changed)


func _draw() -> void:
	var inner: Rect2 = Rect2(Vector2(6.0, 6.0), size - Vector2(12.0, 12.0))
	if fill >= 0.0:
		var height: float = inner.size.y * clampf(fill, 0.0, 1.0)
		var bar: Rect2 = Rect2(
			Vector2(inner.position.x, inner.end.y - height), Vector2(inner.size.x, height)
		)
		draw_rect(bar, Color(fill_color, 0.3))
	var tint: Color = icon_color if not disabled else Palette.TEXT_DIM.darkened(0.3)
	var pen: Pen = Pen.new(self)
	NightPainter.icon(pen, icon_name, size * 0.5 + Vector2(0.0, -4.0), size.y * 0.5, tint)
	pen.flush()
	if selected:
		draw_rect(Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)), Palette.ACCENT, false, 4.0)
	var glyph: String = corner_text
	if action != &"":
		var shown: String = InputHints.glyph(action)
		if not shown.is_empty():
			glyph = shown
	if not glyph.is_empty():
		var font: Font = get_theme_font("font", "KeycapLabel")
		var at: Vector2 = Vector2(10.0, size.y - 10.0)
		draw_string(font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, Palette.TEXT_DIM)


func _on_device_changed(_device: int) -> void:
	queue_redraw()
