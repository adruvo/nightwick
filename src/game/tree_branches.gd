class_name TreeBranches
extends RefCounted
## The branches of the ember tree: bent wood, thick near the wick and thin at the tips. What burns
## glows from the inside, what can be lit next smoulders, the rest is black.

const STEPS: int = 14
const INK: Color = Color("08050a")
const BARK: Color = Color("33251f")
const BARK_LIGHT: Color = Color("6b4c38")
const BURNT: Color = Color("8a4a1c")


static func draw(
	item: Control, buttons: Dictionary[String, TreeNodeButton], progress: Progress
) -> void:
	var pen: Pen = Pen.new(item)
	# The wood of all branches first, so no branch cuts into the glow of another one.
	for layer: int in 3:
		for id: String in buttons:
			if not buttons[id].visible:
				continue
			for needed: String in SkillTree.requires(id):
				_branch(pen, layer, buttons[needed], buttons[id], progress)
	pen.flush()


static func _branch(
	pen: Pen, layer: int, one: TreeNodeButton, other: TreeNodeButton, progress: Progress
) -> void:
	var from: Vector2 = one.position + one.size * 0.5
	var to: Vector2 = other.position + other.size * 0.5
	var deep: float = SkillTree.position(other.node_id).length()
	var thick: float = clampf(17.0 - deep * 2.1, 5.0, 16.0)
	var thin: float = clampf(thick - 3.0, 4.0, 14.0)
	var lit: bool = progress.has_node(other.node_id)
	var near: bool = progress.has_node(one.node_id)
	var dark: float = 1.0 if near else 0.45
	var points: PackedVector2Array = _bend(from, to, other.node_id)
	match layer:
		0:
			_wood(pen, points, thick + 5.0, thin + 5.0, Color(INK, 0.9 * dark + 0.1))
		1:
			var bark: Color = BARK if near else BARK.darkened(0.45)
			_wood(pen, points, thick, thin, bark)
			var light: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in points:
				light.append(point + Vector2(-0.6, -thin * 0.28))
			pen.draw_polyline(light, Color(BARK_LIGHT, 0.75 * dark), 1.8, true)
		2:
			if lit:
				var calm: float = other.settled
				pen.draw_polyline(
					points, Color(Palette.EMBER, lerpf(0.4, 0.16, calm)), thin + 5.0, true
				)
				pen.draw_polyline(points, BURNT.lerp(Palette.EMBER, 1.0 - calm), thin * 0.5, true)
				pen.draw_polyline(
					points,
					Palette.ACCENT_BRIGHT.lerp(Palette.ACCENT.darkened(0.2), calm),
					2.2,
					true
				)
			elif near and other.look == TreeNodeButton.Look.OPEN:
				pen.draw_polyline(points, Color(Palette.EMBER, 0.55), 5.0, true)
				pen.draw_polyline(points, Palette.ACCENT_BRIGHT, 2.0, true)


static func _wood(
	pen: Pen, points: PackedVector2Array, thick: float, thin: float, color: Color
) -> void:
	for step: int in points.size() - 1:
		var part: float = float(step) / float(points.size() - 1)
		pen.draw_line(points[step], points[step + 1], color, lerpf(thick, thin, part), true)
		pen.draw_circle(points[step + 1], lerpf(thick, thin, part) * 0.5, color)


## A branch is never straight: it bows to one side and has a knee.
static func _bend(from: Vector2, to: Vector2, id: String) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var roll: float = float(posmod(hash(id), 1000)) / 1000.0
	var side: Vector2 = (to - from).orthogonal()
	var bow: float = 0.1 if roll > 0.5 else -0.1
	for step: int in STEPS + 1:
		var part: float = float(step) / float(STEPS)
		var off: float = bow * sin(part * PI) + 0.025 * sin(part * TAU * 1.5 + roll * 9.0)
		points.append(from.lerp(to, part) + side * off * minf(sin(part * PI) * 2.0, 1.0))
	return points
