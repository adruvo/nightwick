class_name TreeNodeButton
extends Button
## One node of the ember tree: a round medallion with an icon and its price.

enum Look { LIT, OPEN, POOR, LOCKED, FULL_GAME }

const DIAMETER: float = 78.0
const OATH_COLORS: Dictionary[String, Color] = {
	"flame": Color("ff7a2f"),
	"march": Color("8fb7ff"),
	"ash": Color("d9a6ff"),
}

var node_id: String = ""
var look: Look = Look.LOCKED
var chosen: bool = false
## Smaller than DIAMETER when the tree has little room.
var diameter: float = DIAMETER

var _time: float = 0.0


func _ready() -> void:
	flat = true
	custom_minimum_size = Vector2(DIAMETER, DIAMETER)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


## Takes the room there is for one node.
func resize_to(wide: float) -> void:
	diameter = wide
	custom_minimum_size = Vector2(wide, wide)
	size = custom_minimum_size
	pivot_offset = size * 0.5


func _process(delta: float) -> void:
	if Juice.reduced_motion:
		return
	_time += delta
	if look == Look.OPEN or chosen:
		queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var radius: float = diameter * 0.5 - 3.0
	var fill: Color = Palette.SURFACE
	var ring: Color = Palette.OUTLINE
	var tint: Color = Palette.TEXT_DIM
	var pen: Pen = Pen.new(self)
	match look:
		Look.LIT:
			fill = Palette.ACCENT
			ring = Palette.ACCENT_BRIGHT
			tint = Palette.ACCENT_TEXT
			NightPainter.glow(pen, middle, radius * 2.0, Color(Palette.EMBER, 0.35))
		Look.OPEN:
			var beat: float = 0.5 + 0.5 * sin(_time * 4.0)
			fill = Palette.SURFACE_RAISED
			ring = Palette.ACCENT.lerp(Palette.ACCENT_BRIGHT, beat)
			tint = Palette.ACCENT_BRIGHT
			NightPainter.glow(pen, middle, radius * (1.7 + 0.2 * beat), Color(Palette.ACCENT, 0.22))
		Look.POOR:
			fill = Palette.SURFACE_RAISED
			ring = Palette.OUTLINE_BRIGHT
			tint = Palette.TEXT
		Look.LOCKED:
			fill = Palette.BACKGROUND
			ring = Color(Palette.OUTLINE, 0.7)
			tint = Color(Palette.TEXT_DIM, 0.45)
		Look.FULL_GAME:
			fill = Palette.BACKGROUND
			ring = Palette.NIGHT
			tint = Palette.NIGHT
	pen.draw_circle(middle, radius, fill)
	pen.draw_arc(middle, radius, 0.0, TAU, 48, ring, 3.5, true)
	NightPainter.icon(pen, SkillTree.icon(node_id), middle, diameter * 0.56, tint)
	if chosen or has_focus():
		var spin: float = _time * 0.8
		for part: int in 4:
			var from: float = spin + TAU * float(part) / 4.0
			pen.draw_arc(middle, radius + 7.0, from, from + 1.0, 10, Color.WHITE, 3.5, true)
	# Oath nodes carry a second ring in the colour of their oath.
	var oath: String = SkillTree.oath(node_id)
	if not oath.is_empty():
		pen.draw_arc(middle, radius - 6.0, 0.0, TAU, 40, Color(OATH_COLORS[oath], 0.9), 2.5)
	pen.flush()
	if look != Look.LIT:
		var font: Font = get_theme_font("font", "KeycapLabel")
		var text: String = str(SkillTree.cost(node_id))
		var color: Color = Palette.ACCENT if look == Look.OPEN else Palette.TEXT_DIM
		if look == Look.LOCKED:
			color = Color(Palette.TEXT_DIM, 0.5)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24).x
		var at: Vector2 = Vector2(middle.x - width * 0.5, size.y + 20.0)
		draw_string_outline(
			font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, 6, Palette.BACKGROUND_DEEP
		)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, color)
