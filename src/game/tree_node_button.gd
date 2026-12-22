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

## A lit node in a tree that mostly burns: an ember instead of a flame.
const EMBERED: Color = Color("4a2c12")
const EMBERED_RING: Color = Color("b07a2c")
const EMBERED_ICON: Color = Color("f0c069")

var node_id: String = ""
var look: Look = Look.LOCKED
var chosen: bool = false
## 0 to 1: how far what burns already steps back.
var settled: float = 0.0
## Share of the price the purse holds.
var saved: float = 0.0
## The next big goal of the player, see TreeGoal.
var goal: bool = false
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


## The medallion says at a glance what to do with the node. What can be lit now shines and
## carries its price on a tag, what is being saved for fills a ring, what burns already steps
## back the more of the tree burns, and what is far away is a small dark seed.
func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var radius: float = (diameter * 0.5 - 3.0) * _share()
	var fill: Color = Palette.SURFACE
	var ring: Color = Palette.OUTLINE
	var tint: Color = Palette.TEXT_DIM
	var pen: Pen = Pen.new(self)
	match look:
		Look.LIT:
			fill = Palette.ACCENT.lerp(EMBERED, settled)
			ring = Palette.ACCENT_BRIGHT.lerp(EMBERED_RING, settled)
			# Dark on bright, then bright on dark: halfway between the two nothing would be seen.
			tint = Palette.ACCENT_TEXT if settled < 0.55 else EMBERED_ICON
			var glow: Color = Color(Palette.EMBER, lerpf(0.35, 0.1, settled))
			NightPainter.glow(pen, middle, radius * 2.0, glow)
		Look.OPEN:
			var beat: float = 0.5 + 0.5 * sin(_time * 4.0)
			fill = Palette.SURFACE_RAISED
			ring = Palette.ACCENT.lerp(Palette.ACCENT_BRIGHT, beat)
			tint = Palette.ACCENT_BRIGHT
			var wide: float = radius * (1.9 + 0.3 * beat)
			NightPainter.glow(pen, middle, wide, Color(Palette.ACCENT, 0.3 + 0.2 * settled))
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
	# A coin of iron: its shadow, the rim with light from above, the coal in the middle.
	pen.draw_circle(middle + Vector2(0.0, 3.0), radius + 4.0, Color(0.0, 0.0, 0.0, 0.55))
	pen.draw_circle(middle, radius + 2.5, Color("0b070b"), true, -1.0, true)
	pen.draw_circle(middle, radius + 0.5, ring.darkened(0.45), true, -1.0, true)
	pen.draw_arc(middle, radius - 2.0, PI * 1.05, PI * 1.95, 24, ring, 4.5, true)
	pen.draw_circle(middle, radius - 4.5, Color("0b070b"), true, -1.0, true)
	pen.draw_circle(middle, radius - 6.0, fill.darkened(0.25), true, -1.0, true)
	if look == Look.LIT or look == Look.OPEN:
		var coal: Color = Palette.ACCENT_BRIGHT if look == Look.LIT else Palette.EMBER
		NightPainter.glow(
			pen,
			middle + Vector2(0.0, radius * 0.25),
			radius * 0.95,
			Color(coal, lerpf(0.85, 0.35, settled))
		)
	if look == Look.OPEN:
		pen.draw_arc(middle, radius + 1.0, 0.0, TAU, 48, ring, 3.5, true)
	if look == Look.POOR and saved > 0.0:
		var to: float = -PI * 0.5 + TAU * saved
		pen.draw_arc(middle, radius, -PI * 0.5, to, 48, Palette.ACCENT, 5.0, true)
	var icon_size: float = radius * 1.42
	NightPainter.icon(
		pen,
		SkillTree.icon(node_id),
		middle + Vector2(0.0, 2.0),
		icon_size,
		Color(0.0, 0.0, 0.0, 0.5 * tint.a if tint.get_luminance() > 0.3 else 0.0)
	)
	NightPainter.icon(pen, SkillTree.icon(node_id), middle, icon_size, tint)
	# Oath nodes carry a second ring in the colour of their oath.
	var oath: String = SkillTree.oath(node_id)
	if not oath.is_empty():
		pen.draw_arc(middle, radius - 6.0, 0.0, TAU, 40, Color(OATH_COLORS[oath], 0.9), 2.5)
	if goal:
		_draw_goal(pen, middle, radius)
	if chosen or has_focus():
		var spin: float = _time * 0.8
		for part: int in 4:
			var from: float = spin + TAU * float(part) / 4.0
			pen.draw_arc(middle, radius + 7.0, from, from + 1.0, 10, Color.WHITE, 3.5, true)
	if look != Look.LIT and (look != Look.LOCKED or chosen or goal or settled <= 0.0):
		_draw_price(pen, middle, radius)
	pen.flush()


## Share of the room the node takes: a busy tree gives it to what can be done now.
func _share() -> float:
	match look:
		Look.LIT:
			return lerpf(1.0, 0.8, settled)
		Look.OPEN:
			return lerpf(1.0, 1.12, settled)
		Look.LOCKED:
			return 1.0 if goal else lerpf(1.0, 0.72, settled)
	return 1.0


## Rays around the next big goal.
func _draw_goal(pen: Pen, middle: Vector2, radius: float) -> void:
	for ray: int in 12:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(ray) / 12.0)
		var far: float = 17.0 if ray % 2 == 0 else 11.0
		var from: Vector2 = middle + way * (radius + 6.0)
		pen.draw_line(from, middle + way * (radius + far), Palette.EMBER, 4.0, true)


func _draw_price(pen: Pen, middle: Vector2, radius: float) -> void:
	var font: Font = get_theme_font("font", "KeycapLabel")
	var text: String = UiText.short(SkillTree.cost(node_id))
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24).x
	var at: Vector2 = Vector2(middle.x - wide * 0.5, middle.y + radius + 24.0)
	var color: Color = Palette.TEXT if goal else Palette.TEXT_DIM
	if look == Look.LOCKED and not goal:
		color = Color(Palette.TEXT_DIM, 0.5)
	if look == Look.OPEN:
		color = Palette.ACCENT_TEXT
		var tag: Rect2 = Rect2(at.x - 10.0, at.y - 22.0, wide + 20.0, 29.0)
		pen.draw_rect(tag, Palette.ACCENT)
		pen.flush()
	else:
		pen.flush()
		draw_string_outline(
			font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, 8, Palette.BACKGROUND_DEEP
		)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, color)
