class_name MillSails
extends Node2D
## The shadow of the mill's sails on the field: two long lattice arms. Drawn once, NightView
## only turns the node, so they cost nothing while they move.

const HUB: float = 50.0
const TIP: float = 560.0
const HALF_NEAR: float = 16.0
const HALF_FAR: float = 74.0
const CLOTH: Color = Color(0.03, 0.015, 0.03, 0.34)
const BEAM: Color = Color(0.025, 0.012, 0.025, 0.72)


func _draw() -> void:
	var pen: Pen = Pen.new(self)
	for side: float in [1.0, -1.0]:
		_arm(pen, side)
	pen.draw_arc(Vector2.ZERO, HUB - 3.0, 0.0, TAU, 40, BEAM, 5.0, true)
	pen.flush()


## One arm: the spar, the cloth on its trailing side and the laths between them.
func _arm(pen: Pen, side: float) -> void:
	var cloth: PackedVector2Array = PackedVector2Array(
		[
			Vector2(HUB * side, 0.0),
			Vector2(TIP * side, 0.0),
			Vector2(TIP * side, HALF_FAR * side),
			Vector2((HUB + 26.0) * side, HALF_NEAR * side),
		]
	)
	pen.draw_colored_polygon(cloth, CLOTH)
	var torn: PackedVector2Array = PackedVector2Array(
		[
			Vector2((HUB + 60.0) * side, 0.0),
			Vector2(TIP * 0.8 * side, 0.0),
			Vector2(TIP * 0.8 * side, -HALF_FAR * 0.7 * side),
			Vector2((HUB + 70.0) * side, -HALF_NEAR * side),
		]
	)
	pen.draw_colored_polygon(torn, Color(CLOTH, CLOTH.a * 0.6))
	pen.draw_line(Vector2(HUB * side, 0.0), Vector2(TIP * side, 0.0), BEAM, 10.0, true)
	for lath: int in 15:
		var part: float = float(lath + 1) / 15.0
		var along: float = lerpf(HUB + 24.0, TIP, part)
		var wide: float = lerpf(HALF_NEAR, HALF_FAR, part)
		var back: float = wide * 0.7 if part < 0.8 else 0.0
		pen.draw_line(
			Vector2(along * side, wide * side), Vector2(along * side, -back * side), BEAM, 3.6, true
		)
	for rail: float in [0.5, 1.0]:
		pen.draw_line(
			Vector2((HUB + 26.0) * side, HALF_NEAR * rail * side),
			Vector2(TIP * side, HALF_FAR * rail * side),
			BEAM,
			3.2,
			true
		)
