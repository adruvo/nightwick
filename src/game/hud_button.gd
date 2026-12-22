class_name HudButton
extends Button
## Square HUD button with a drawn icon, a key hint, a selected ring and a fill that shows a
## cooldown or a reserve.

const POST_SHADER: Shader = preload("res://src/game/shaders/post_icon.gdshader")

var icon_name: String = "spark"
## A post shown as it stands in the night, -1 shows the drawn icon.
var post: int = -1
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
	if post >= 0:
		_show_post()


## The figure itself is the picture: the button shows what it builds.
func _show_post() -> void:
	var picture: ColorRect = ColorRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = POST_SHADER
	look.set_shader_parameter("type", post)
	look.set_shader_parameter("beat", float(post) + 0.4)
	look.set_shader_parameter("soft", 0.6)
	picture.material = look
	add_child(picture)


func _draw() -> void:
	var inner: Rect2 = Rect2(Vector2(7.0, 7.0), size - Vector2(14.0, 14.0))
	var pen: Pen = Pen.new(self)
	var middle: Vector2 = size * 0.5 + Vector2(0.0, -5.0)
	if post < 0:
		_draw_vessel(pen, inner)
		NightPainter.glow(
			pen, middle, size.y * 0.55, Color(icon_color.lerp(Palette.EMBER, 0.4), 0.34)
		)
	if selected:
		var beat: Color = Color(Palette.EMBER, 0.85)
		NightPainter.glow(pen, Vector2(size.x * 0.5, size.y), size.x * 0.75, beat)
	if post < 0:
		# A painted sign keeps its colours: what is not ready yet is only darker.
		var waits: bool = disabled or icon_color == Palette.TEXT_DIM
		var tint: Color = Color(0.5, 0.48, 0.58) if waits else Color.WHITE
		var high: float = size.y * 0.74
		PictureSheet.draw(pen, icon_name, middle, high, tint)
	pen.flush()
	if selected:
		var ring: PackedVector2Array = ForgedBox.corners(
			Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0), 8.0
		)
		ring.append(ring[0])
		draw_polyline(ring, Palette.ACCENT, 4.0, true)
	_draw_key()


## The reserve as glowing oil that rises in the plate.
func _draw_vessel(pen: Pen, inner: Rect2) -> void:
	if fill < 0.0:
		return
	pen.draw_rect(inner, Color(0.03, 0.02, 0.04, 0.75))
	var high: float = inner.size.y * clampf(fill, 0.0, 1.0)
	if high < 1.0:
		return
	var a: Vector2 = Vector2(inner.position.x, inner.end.y - high)
	var b: Vector2 = inner.end
	var top: Color = Color(fill_color.lerp(Palette.EMBER, 0.5).darkened(0.62), 0.9)
	var low: Color = Color(fill_color.lerp(Palette.EMBER, 0.7).darkened(0.84), 0.92)
	pen.draw_polygon(
		PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
		PackedColorArray([top, top, low, low])
	)
	pen.draw_line(a, Vector2(b.x, a.y), Color(fill_color.lightened(0.3), 0.9), 2.5)


func _draw_key() -> void:
	var glyph: String = corner_text
	if action != &"":
		var shown: String = InputHints.glyph(action)
		if not shown.is_empty():
			glyph = shown
	if glyph.is_empty():
		return
	var font: Font = get_theme_font("font", "KeycapLabel")
	var at: Vector2 = Vector2(10.0, size.y - 10.0)
	draw_string_outline(
		font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, 8, Palette.BACKGROUND_DEEP
	)
	draw_string(font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, Palette.TEXT)


func _on_device_changed(_device: int) -> void:
	queue_redraw()
