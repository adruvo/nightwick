class_name NightIcons
extends RefCounted
## The second half of the drawn icons: twists, the march and the watch. Called by
## NightPainter.icon for every name it does not know itself.


## s is the size of the icon divided by 40.
static func draw(ci: CanvasItem, name: String, at: Vector2, s: float, color: Color) -> void:
	match name:
		"march":
			# Three posts that walk the same way.
			for post: Vector2 in [Vector2(-12.0, 7.0), Vector2(-7.0, -8.0), Vector2(2.0, 9.0)]:
				ci.draw_circle(at + post * s, 4.2 * s, color, true, -1.0, true)
			ci.draw_line(at + Vector2(-1.0, 0.0) * s, at + Vector2(16.0, 0.0) * s, color, 3.2 * s)
			for side: float in [-1.0, 1.0]:
				var wing: Vector2 = at + Vector2(9.0, 8.0 * side) * s
				ci.draw_line(at + Vector2(17.0, 0.0) * s, wing, color, 3.2 * s, true)
		"eye":
			var lid: PackedVector2Array = PackedVector2Array()
			for step: int in 25:
				var turn: float = TAU * float(step) / 24.0
				var high: float = sin(turn) * 10.0 * absf(sin(turn))
				lid.append(at + Vector2(cos(turn) * 17.0, high) * s)
			ci.draw_polyline(lid, color, 2.8 * s, true)
			ci.draw_circle(at, 5.0 * s, color, true, -1.0, true)
		"wind":
			for row: int in 3:
				var y: float = -9.0 + 9.0 * float(row)
				var to: float = [8.0, 14.0, 3.0][row]
				ci.draw_line(
					at + Vector2(-16.0, y) * s, at + Vector2(to, y) * s, color, 3.0 * s, true
				)
				var curl: Vector2 = at + Vector2(to, y - 4.0) * s
				ci.draw_arc(curl, 4.0 * s, -PI * 0.9, PI * 0.5, 12, color, 3.0 * s, true)
		"gloom":
			# A light with a wedge bitten out of it.
			ci.draw_arc(at, 14.0 * s, 0.45, TAU - 0.45, 30, color, 3.2 * s, true)
			for side: float in [-0.45, 0.45]:
				var edge: Vector2 = at + Vector2.RIGHT.rotated(side) * 14.0 * s
				ci.draw_line(at + Vector2(-3.0, 0.0) * s, edge, color, 3.0 * s, true)
			ci.draw_circle(at + Vector2(13.0, 0.0) * s, 3.4 * s, color, true, -1.0, true)
		"fronts":
			ci.draw_circle(at, 4.6 * s, color, true, -1.0, true)
			for side: float in [-1.0, 1.0]:
				var from: Vector2 = at + Vector2(18.0 * side, 0.0) * s
				var tip: Vector2 = at + Vector2(8.0 * side, 0.0) * s
				ci.draw_line(from, tip, color, 3.2 * s, true)
				for turn: float in [-1.0, 1.0]:
					ci.draw_line(
						tip, at + Vector2(13.0 * side, 6.0 * turn) * s, color, 3.2 * s, true
					)
		"rooted":
			ci.draw_line(at + Vector2(0.0, 5.0) * s, at + Vector2(0.0, -9.0) * s, color, 4.0 * s)
			ci.draw_circle(at + Vector2(0.0, -12.0) * s, 5.0 * s, color, true, -1.0, true)
			for root: Vector2 in [Vector2(-13.0, 13.0), Vector2(0.0, 17.0), Vector2(13.0, 13.0)]:
				ci.draw_line(at + Vector2(0.0, 3.0) * s, at + root * s, color, 3.0 * s, true)
			ci.draw_line(at + Vector2(-17.0, 5.0) * s, at + Vector2(17.0, 5.0) * s, color, 2.4 * s)
		_:
			ci.draw_circle(at, 8.0 * s, color)
