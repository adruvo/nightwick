class_name NightIcons
extends RefCounted
## The second half of the drawn icons and posts: twists, the march, the late posts. Called by
## NightPainter.icon for every name it does not know itself.


## s is the size of the icon divided by 40.
static func draw(ci: Pen, name: String, at: Vector2, s: float, color: Color) -> void:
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
		"candle":
			ci.draw_rect(Rect2(at + Vector2(-6.0, -2.0) * s, Vector2(12.0, 19.0) * s), color)
			ci.draw_line(
				at + Vector2(-13.0, 17.0) * s, at + Vector2(13.0, 17.0) * s, color, 3.4 * s
			)
			ci.draw_circle(at + Vector2(0.0, -10.0) * s, 4.4 * s, color, true, -1.0, true)
			ci.draw_line(at + Vector2(0.0, -10.0) * s, at + Vector2(0.0, -19.0) * s, color, 3.4 * s)
		"rooted":
			ci.draw_line(at + Vector2(0.0, 5.0) * s, at + Vector2(0.0, -9.0) * s, color, 4.0 * s)
			ci.draw_circle(at + Vector2(0.0, -12.0) * s, 5.0 * s, color, true, -1.0, true)
			for root: Vector2 in [Vector2(-13.0, 13.0), Vector2(0.0, 17.0), Vector2(13.0, 13.0)]:
				ci.draw_line(at + Vector2(0.0, 3.0) * s, at + root * s, color, 3.0 * s, true)
			ci.draw_line(at + Vector2(-17.0, 5.0) * s, at + Vector2(17.0, 5.0) * s, color, 2.4 * s)
		"lens":
			ci.draw_arc(at + Vector2(0.0, -3.0) * s, 11.0 * s, 0.0, TAU, 28, color, 3.4 * s, true)
			ci.draw_line(at + Vector2(0.0, 8.0) * s, at + Vector2(0.0, 17.0) * s, color, 4.0 * s)
			ci.draw_line(at + Vector2(-5.0, 1.0) * s, at + Vector2(4.0, -8.0) * s, color, 2.6 * s)
		"horn":
			var bow: PackedVector2Array = PackedVector2Array()
			for step: int in 9:
				var part: float = float(step) / 8.0
				bow.append(at + Vector2(-13.0 + 21.0 * part, 11.0 - 15.0 * part * part) * s)
			for step: int in 8:
				ci.draw_line(bow[step], bow[step + 1], color, (3.0 + float(step)) * s, true)
			for ring: float in [0.0, 1.0]:
				var wave: Vector2 = at + Vector2(8.0, -4.0) * s
				ci.draw_arc(wave, (9.0 + 5.0 * ring) * s, -1.2, 0.45, 10, color, 2.2 * s, true)
		"wake":
			for step: int in 3:
				var foot: Vector2 = (
					at + Vector2(-12.0 + 11.0 * float(step), 11.0 - 9.0 * float(step)) * s
				)
				ci.draw_circle(foot, (2.6 + 1.0 * float(step)) * s, color)
				ci.draw_line(
					foot, foot + Vector2(1.5, -9.0 - 2.0 * float(step)) * s, color, 3.0 * s, true
				)
		"deep":
			# The moon with no morning behind it.
			ci.draw_arc(at, 14.0 * s, 0.9, TAU - 0.9, 30, color, 3.4 * s, true)
			ci.draw_arc(
				at + Vector2(9.0, 0.0) * s, 11.0 * s, 1.3, TAU - 1.3, 24, color, 3.0 * s, true
			)
			for star: Vector2 in [Vector2(14.0, -10.0), Vector2(17.0, 3.0), Vector2(11.0, 12.0)]:
				ci.draw_circle(at + star * s, 1.9 * s, color)
		"torch":
			# A basket of fire on a pole.
			ci.draw_line(at + Vector2(0.0, 17.0) * s, at + Vector2(0.0, 1.0) * s, color, 4.0 * s)
			ci.draw_line(at + Vector2(-9.0, -3.0) * s, at + Vector2(-4.0, 3.0) * s, color, 3.0 * s)
			ci.draw_line(at + Vector2(9.0, -3.0) * s, at + Vector2(4.0, 3.0) * s, color, 3.0 * s)
			ci.draw_line(at + Vector2(-5.0, 3.0) * s, at + Vector2(5.0, 3.0) * s, color, 3.0 * s)
			NightPainter.flat_flame(ci, at + Vector2(0.0, -1.0) * s, 17.0 * s, color)
		"wire":
			# Two posts and the wire that hangs between them.
			for side: float in [-1.0, 1.0]:
				var head: Vector2 = at + Vector2(14.0 * side, -8.0) * s
				ci.draw_line(head + Vector2(0.0, 21.0) * s, head, color, 4.0 * s)
				ci.draw_circle(head, 4.0 * s, color)
			for row: int in 2:
				var wire: PackedVector2Array = PackedVector2Array()
				for step: int in 9:
					var part: float = float(step) / 4.0 - 1.0
					var sag: float = 5.0 * (1.0 - part * part)
					wire.append(at + Vector2(14.0 * part, -6.0 + 9.0 * float(row) + sag) * s)
				ci.draw_polyline(wire, color, 2.4 * s, true)
		_:
			_twist(ci, name, at, s, color)


## The icons of the six late twists.
static func _twist(ci: Pen, name: String, at: Vector2, s: float, color: Color) -> void:
	match name:
		"still":
			# Embers that lie on a flat line, no wind above them.
			ci.draw_line(
				at + Vector2(-17.0, 12.0) * s, at + Vector2(17.0, 12.0) * s, color, 3.0 * s
			)
			for ember: Vector2 in [Vector2(-9.0, 7.0), Vector2(1.0, 7.0), Vector2(10.0, 7.0)]:
				ci.draw_circle(at + ember * s, 3.6 * s, color, true, -1.0, true)
			ci.draw_line(
				at + Vector2(-12.0, -8.0) * s, at + Vector2(12.0, -8.0) * s, color, 2.6 * s, true
			)
			ci.draw_line(at + Vector2(-6.0, -14.0) * s, at + Vector2(6.0, -2.0) * s, color, 2.6 * s)
		"well":
			# A drop of oil over an empty bowl.
			var drop: PackedVector2Array = PackedVector2Array()
			for step: int in 17:
				var turn: float = TAU * float(step) / 16.0
				var wide: float = 6.0 * (1.0 - 0.5 * (1.0 - cos(turn)) * 0.5)
				drop.append(at + Vector2(sin(turn) * wide, -6.0 - cos(turn) * 9.0) * s)
			ci.draw_polyline(drop, color, 2.8 * s, true)
			ci.draw_arc(at + Vector2(0.0, 4.0) * s, 14.0 * s, 0.2, PI - 0.2, 16, color, 3.2 * s)
		"restless":
			# Two arrows that chase each other around the flame.
			ci.draw_circle(at, 4.0 * s, color, true, -1.0, true)
			for half: float in [0.0, PI]:
				ci.draw_arc(at, 14.0 * s, half + 0.3, half + 2.5, 14, color, 3.0 * s, true)
				var tip: Vector2 = at + Vector2.RIGHT.rotated(half + 2.5) * 14.0 * s
				var along: Vector2 = Vector2.RIGHT.rotated(half + 2.5 - PI * 0.5)
				for wing: float in [-1.0, 1.0]:
					var feather: Vector2 = (along + along.orthogonal() * wing * 0.8) * 7.0 * s
					ci.draw_line(tip, tip + feather, color, 3.0 * s, true)
		"eclipse":
			# The sun with the moon sliding over it.
			ci.draw_arc(at, 14.0 * s, 0.0, TAU, 30, color, 3.0 * s, true)
			ci.draw_circle(at + Vector2(5.0, -3.0) * s, 11.5 * s, color, true, -1.0, true)
			for ray: int in 8:
				var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(ray) / 8.0)
				ci.draw_line(at + way * 17.0 * s, at + way * 21.0 * s, color, 2.4 * s, true)
		"hungry":
			# A flame with a bite taken out of its side.
			NightPainter.flat_flame(ci, at + Vector2(0.0, 6.0) * s, 30.0 * s, color)
			ci.draw_arc(at + Vector2(9.0, -2.0) * s, 6.0 * s, 1.6, 4.7, 10, color, 2.6 * s, true)
		"tides":
			# Three waves, the middle one high.
			for row: int in 3:
				var wave: PackedVector2Array = PackedVector2Array()
				var high: float = 7.0 if row == 1 else 3.5
				for step: int in 13:
					var part: float = float(step) / 12.0
					var y: float = -10.0 + 10.0 * float(row) - sin(part * TAU) * high * 0.5
					wave.append(at + Vector2(-17.0 + 34.0 * part, y) * s)
				ci.draw_polyline(wave, color, 2.8 * s, true)
		_:
			ci.draw_circle(at, 8.0 * s, color)


## The posts after the mortar. colors: iron, trim and the hot part.
static func late_tower(
	ci: Pen, type: int, at: Vector2, s: float, aim: Vector2, colors: Array[Color], kick: float
) -> void:
	var forward: Vector2 = aim.normalized() if aim.length() > 0.001 else Vector2.UP
	if type == TowerTypes.LENS:
		for foot: Vector2 in [Vector2(-9.0, 8.0), Vector2(9.0, 8.0), Vector2(0.0, 10.0)]:
			ci.draw_line(at + foot * s, at + Vector2(0.0, -4.0) * s, colors[0], 3.2 * s, true)
		var eye: Vector2 = at + Vector2(0.0, -9.0) * s + forward * 2.0 * s
		ci.draw_circle(eye, 10.5 * s, colors[1])
		ci.draw_circle(eye, 8.4 * s, colors[2].darkened(0.35))
		ci.draw_circle(eye, (4.6 + 3.0 * kick) * s, colors[2].lightened(0.35 + 0.4 * kick))
		ci.draw_arc(eye, 6.6 * s, 3.5, 4.9, 8, Color(1.0, 1.0, 1.0, 0.7), 1.6 * s, true)
		return
	if type == TowerTypes.TORCH:
		_torch(ci, at, s, colors)
		return
	if type == TowerTypes.WIRE:
		_wire(ci, at, s, colors, kick)
		return
	ci.draw_circle(at + Vector2(0.0, 5.0) * s, 8.0 * s, colors[0])
	ci.draw_line(at + Vector2(0.0, 5.0) * s, at + Vector2(0.0, -6.0) * s, colors[1], 4.0 * s)
	var root: Vector2 = at + Vector2(0.0, -7.0) * s - forward * (9.0 + 3.0 * kick) * s
	var side: Vector2 = forward.orthogonal()
	var bell: PackedVector2Array = PackedVector2Array(
		[
			root - side * 2.0 * s,
			root + forward * 14.0 * s - side * 4.0 * s,
			root + forward * 23.0 * s - side * 10.0 * s,
			root + forward * 23.0 * s + side * 10.0 * s,
			root + forward * 14.0 * s + side * 4.0 * s,
			root + side * 2.0 * s,
		]
	)
	ci.draw_colored_polygon(bell, colors[2].darkened(0.22))
	ci.draw_line(bell[2], bell[3], colors[2].lightened(0.3), 3.4 * s, true)
	ci.draw_line(bell[1], bell[4], colors[1], 2.4 * s, true)


## A basket of iron straps on three legs with pitch burning in it.
static func _torch(ci: Pen, at: Vector2, s: float, colors: Array[Color]) -> void:
	for foot: Vector2 in [Vector2(-8.0, 9.0), Vector2(8.0, 9.0), Vector2(0.0, 11.0)]:
		ci.draw_line(at + foot * s, at + Vector2(0.0, -5.0) * s, colors[0], 3.0 * s, true)
	var rim: Vector2 = at + Vector2(0.0, -10.0) * s
	if colors[2] == Palette.ACCENT:
		NightPainter.flat_flame(ci, rim + Vector2(0.0, 2.0) * s, 25.0 * s, NightPainter.FLAME_OUTER)
		NightPainter.flat_flame(ci, rim + Vector2(0.0, 1.0) * s, 14.0 * s, NightPainter.FLAME_INNER)
	for strap: float in [-9.0, -3.0, 3.0, 9.0]:
		ci.draw_line(
			rim + Vector2(strap, -2.0) * s,
			at + Vector2(strap * 0.35, -3.0) * s,
			colors[1],
			2.2 * s,
			true
		)
	ci.draw_line(rim + Vector2(-9.5, -2.0) * s, rim + Vector2(9.5, -2.0) * s, colors[1], 2.6 * s)


## A squat reel with a coil that glows.
static func _wire(ci: Pen, at: Vector2, s: float, colors: Array[Color], kick: float) -> void:
	ci.draw_circle(at + Vector2(0.0, 6.0) * s, 8.0 * s, colors[0])
	ci.draw_line(at + Vector2(0.0, 7.0) * s, at + Vector2(0.0, -15.0) * s, colors[1], 4.4 * s)
	for turn: int in 3:
		var y: float = -11.0 + 5.0 * float(turn)
		ci.draw_line(
			at + Vector2(-7.0, y) * s,
			at + Vector2(7.0, y + 1.6) * s,
			colors[2].lightened(0.35 * kick),
			3.0 * s,
			true
		)
	for side: float in [-1.0, 1.0]:
		ci.draw_line(
			at + Vector2(8.0 * side, -14.0) * s,
			at + Vector2(8.0 * side, 2.0) * s,
			colors[1],
			2.4 * s
		)
	ci.draw_circle(at + Vector2(0.0, -16.0) * s, 3.0 * s, colors[1])
