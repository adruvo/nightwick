class_name NightPainter
extends RefCounted
## Draws the lantern, the towers and the small icons with canvas primitives. Shared by the
## night view, the HUD buttons and the ember tree so everything looks like one world.

const IRON: Color = Palette.IRON
const IRON_LIGHT: Color = Palette.IRON_LIGHT
const FLAME_OUTER: Color = Color("ff8a2a")
const FLAME_INNER: Color = Color("fff1b8")

static var _glow: GradientTexture2D


## Soft round glow texture, white in the middle. Draw it with an additive material.
static func glow_texture() -> GradientTexture2D:
	if _glow == null:
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.35))
		_glow = GradientTexture2D.new()
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


static func glow(ci: Pen, at: Vector2, radius: float, color: Color) -> void:
	var rect: Rect2 = Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	ci.draw_texture_rect(glow_texture(), rect, false, color)


## Teardrop flame made of two polygons. height in the item's units.
static func flame(ci: Pen, base: Vector2, height: float, time: float, heat: float) -> void:
	var sway: float = sin(time * 9.0) * 0.08 + sin(time * 5.3 + 1.0) * 0.06
	_flame_shape(ci, base, height, sway, FLAME_OUTER.lerp(Color("ff5a1f"), 1.0 - heat))
	_flame_shape(ci, base + Vector2(0.0, -height * 0.04), height * 0.58, sway * 1.4, FLAME_INNER)


## The outline of a flame in one colour, for icons and torches.
static func flat_flame(ci: Pen, base: Vector2, height: float, color: Color) -> void:
	_flame_shape(ci, base, height, 0.0, color)


static func _flame_shape(ci: Pen, base: Vector2, height: float, sway: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var width: float = height * 0.36
	for step: int in 13:
		var turn: float = float(step) / 12.0
		var angle: float = lerpf(-PI * 0.5 - 2.55, -PI * 0.5 + 2.55, turn)
		var lift: float = (1.0 + cos(angle + PI * 0.5)) * 0.5
		var x: float = sin(angle + PI * 0.5) * width * (0.35 + 0.65 * (1.0 - lift))
		var y: float = -lift * height
		x += sway * height * lift * lift
		points.append(base + Vector2(x, y + height * 0.12))
	ci.draw_colored_polygon(points, color)


## The lantern: iron foot, glass, cap and the flame. scale 1 is about 44 units tall.
static func lantern(ci: Pen, at: Vector2, scale: float, time: float, heat: float) -> void:
	var s: float = scale
	ci.draw_circle(at + Vector2(0.0, 9.0 * s), 17.0 * s, Color(0.0, 0.0, 0.0, 0.35))
	var foot: PackedVector2Array = PackedVector2Array(
		[
			at + Vector2(-13.0, 12.0) * s,
			at + Vector2(13.0, 12.0) * s,
			at + Vector2(9.0, 5.0) * s,
			at + Vector2(-9.0, 5.0) * s,
		]
	)
	ci.draw_colored_polygon(foot, IRON)
	var glass: Rect2 = Rect2(at + Vector2(-8.5, -17.0) * s, Vector2(17.0, 22.0) * s)
	ci.draw_rect(glass, Color(1.0, 0.75, 0.4, 0.22 + 0.2 * heat))
	if heat > 0.0:
		flame(ci, at + Vector2(0.0, 3.0) * s, (13.0 + 7.0 * heat) * s, time, heat)
	for side: float in [-1.0, 1.0]:
		var from: Vector2 = at + Vector2(9.5 * side, 5.0) * s
		ci.draw_line(from, at + Vector2(9.5 * side, -17.0) * s, IRON_LIGHT, 2.2 * s)
	var cap: PackedVector2Array = PackedVector2Array(
		[
			at + Vector2(-12.0, -17.0) * s,
			at + Vector2(12.0, -17.0) * s,
			at + Vector2(6.0, -25.0) * s,
			at + Vector2(-6.0, -25.0) * s,
		]
	)
	ci.draw_colored_polygon(cap, IRON)
	ci.draw_arc(at + Vector2(0.0, -28.0) * s, 4.0 * s, 0.0, TAU, 16, IRON_LIGHT, 1.8 * s, true)


## A tower body. aim is the direction it faces, kick 1 right after a shot, fading to 0.
static func tower(
	ci: Pen, type: int, at: Vector2, scale: float, lit: bool, aim: Vector2, kick: float
) -> void:
	var s: float = scale
	var dim: float = 1.0 if lit else 0.45
	var iron: Color = IRON.lightened(0.08) * Color(dim, dim, dim, 1.0)
	var trim: Color = IRON_LIGHT * Color(dim, dim, dim, 1.0)
	var hot: Color = Palette.ACCENT if lit else Color(0.35, 0.32, 0.4)
	# A worked stone plinth with a ring of brass: the posts are the pieces of the player and
	# must read as such in a horde of hundreds, awake (warm rim) or asleep (cold rim).
	var foot: Vector2 = at + Vector2(0.0, 5.0 * s)
	ci.draw_circle(foot + Vector2(0.0, 2.5 * s), 17.0 * s, Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_circle(foot, 15.5 * s, Color(0.16, 0.13, 0.2) * Color(dim, dim, dim, 1.0))
	ci.draw_circle(
		foot + Vector2(0.0, -1.5 * s), 13.0 * s, Color(0.24, 0.2, 0.28) * Color(dim, dim, dim, 1.0)
	)
	var rim: Color = Color(1.0, 0.72, 0.32, 0.9) if lit else Color(0.5, 0.55, 0.8, 0.55)
	ci.draw_arc(foot, 15.5 * s, 0.0, TAU, 28, rim, 2.2 * s, true)
	ci.draw_circle(at + Vector2(0.0, 5.0 * s), 9.0 * s, Color(0.0, 0.0, 0.0, 0.3))
	match type:
		TowerTypes.SPARK:
			ci.draw_line(at + Vector2(0.0, 6.0) * s, at + Vector2(0.0, -12.0) * s, trim, 4.0 * s)
			ci.draw_circle(at + Vector2(0.0, 6.0) * s, 6.0 * s, iron)
			ci.draw_circle(at + Vector2(0.0, -14.0) * s, (5.0 + 2.0 * kick) * s, hot)
			ci.draw_circle(at + Vector2(0.0, -14.0) * s, 2.4 * s, Color.WHITE if lit else trim)
		TowerTypes.BELL:
			ci.draw_line(at + Vector2(-9.0, 6.0) * s, at + Vector2(-9.0, -14.0) * s, trim, 2.5 * s)
			ci.draw_line(at + Vector2(9.0, 6.0) * s, at + Vector2(9.0, -14.0) * s, trim, 2.5 * s)
			ci.draw_line(
				at + Vector2(-11.0, -14.0) * s, at + Vector2(11.0, -14.0) * s, trim, 3.0 * s
			)
			var swing: float = sin(kick * 9.0) * kick * 3.0
			var bell: PackedVector2Array = PackedVector2Array(
				[
					at + Vector2(-3.0 + swing, -12.0) * s,
					at + Vector2(3.0 + swing, -12.0) * s,
					at + Vector2(7.0 + swing * 2.0, 1.0) * s,
					at + Vector2(-7.0 + swing * 2.0, 1.0) * s,
				]
			)
			ci.draw_colored_polygon(bell, hot.darkened(0.15))
			ci.draw_circle(at + Vector2(swing * 2.4, 3.0) * s, 2.2 * s, trim)
		TowerTypes.BEAM:
			ci.draw_circle(at + Vector2(0.0, 5.0) * s, 8.0 * s, iron)
			var forward: Vector2 = aim.normalized() if aim.length() > 0.001 else Vector2.UP
			var side: Vector2 = forward.orthogonal()
			var crystal: PackedVector2Array = PackedVector2Array(
				[
					at + (forward * 13.0 + Vector2(0.0, -5.0)) * s,
					at + (side * 6.0 + Vector2(0.0, -5.0)) * s,
					at + (-forward * 7.0 + Vector2(0.0, -5.0)) * s,
					at + (-side * 6.0 + Vector2(0.0, -5.0)) * s,
				]
			)
			ci.draw_colored_polygon(crystal, hot.lightened(0.2 + 0.3 * kick))
			ci.draw_polyline(crystal, trim, 1.4 * s, true)
		TowerTypes.MORTAR:
			var lean: Vector2 = aim.normalized() * 4.0 if aim.length() > 0.001 else Vector2.ZERO
			ci.draw_circle(at + Vector2(0.0, 4.0) * s, 10.0 * s, iron)
			var mouth: Vector2 = at + (Vector2(0.0, -6.0 + 3.0 * kick) + lean) * s
			ci.draw_line(at + Vector2(0.0, 2.0) * s, mouth, trim, 11.0 * s)
			ci.draw_circle(mouth, 5.5 * s, iron)
			ci.draw_circle(mouth, 3.2 * s, hot.darkened(0.2))
		_:
			NightIcons.late_tower(ci, type, at, s, aim, [iron, trim, hot], kick)


## Small monochrome icon for tree nodes and buttons, centred on at.
static func icon(ci: Pen, name: String, at: Vector2, size: float, color: Color) -> void:
	var s: float = size / 40.0
	match name:
		"flame", "dawn":
			if name == "dawn":
				for ray: int in 7:
					var angle: float = PI + PI * float(ray) / 6.0
					var from: Vector2 = (
						at + Vector2(0.0, 8.0) * s + Vector2.RIGHT.rotated(angle) * 13.0 * s
					)
					var to: Vector2 = (
						at + Vector2(0.0, 8.0) * s + Vector2.RIGHT.rotated(angle) * 19.0 * s
					)
					ci.draw_line(from, to, color, 2.6 * s, true)
				ci.draw_arc(at + Vector2(0.0, 8.0) * s, 9.0 * s, PI, TAU, 16, color, 3.4 * s, true)
				ci.draw_line(
					at + Vector2(-19.0, 10.0) * s, at + Vector2(19.0, 10.0) * s, color, 2.6 * s
				)
			else:
				_flame_shape(ci, at + Vector2(0.0, 13.0) * s, 30.0 * s, 0.0, color)
		"glass":
			ci.draw_rect(
				Rect2(at + Vector2(-9.0, -11.0) * s, Vector2(18.0, 24.0) * s), color, false, 3.0 * s
			)
			ci.draw_line(
				at + Vector2(-12.0, -14.0) * s, at + Vector2(12.0, -14.0) * s, color, 4.0 * s
			)
			ci.draw_line(
				at + Vector2(-12.0, 15.0) * s, at + Vector2(12.0, 15.0) * s, color, 4.0 * s
			)
		"pulse":
			ci.draw_circle(at, 4.5 * s, color)
			ci.draw_arc(at, 10.0 * s, 0.0, TAU, 24, color, 2.6 * s, true)
			ci.draw_arc(at, 16.5 * s, 0.0, TAU, 32, Color(color, 0.6), 2.2 * s, true)
		"oil":
			var drop: PackedVector2Array = PackedVector2Array()
			for step: int in 17:
				var angle: float = TAU * float(step) / 16.0
				var radius: float = 10.0
				var point: Vector2 = Vector2(sin(angle), -cos(angle)) * radius
				if point.y < 0.0:
					point.x *= 1.0 + point.y / 14.0
					point.y *= 1.7
				drop.append(at + (point + Vector2(0.0, 5.0)) * s)
			ci.draw_colored_polygon(drop, color)
		"ember":
			ci.draw_circle(at + Vector2(-6.0, 5.0) * s, 6.0 * s, color)
			ci.draw_circle(at + Vector2(7.0, -2.0) * s, 4.2 * s, color)
			ci.draw_circle(at + Vector2(-2.0, -10.0) * s, 2.8 * s, color)
		"horde":
			for eye: Vector2 in [Vector2(-9.0, -6.0), Vector2(8.0, -9.0), Vector2(-2.0, 8.0)]:
				ci.draw_circle(at + (eye + Vector2(-3.2, 0.0)) * s, 2.5 * s, color)
				ci.draw_circle(at + (eye + Vector2(3.2, 0.0)) * s, 2.5 * s, color)
		"slot":
			ci.draw_line(at + Vector2(0.0, 14.0) * s, at + Vector2(0.0, -6.0) * s, color, 4.0 * s)
			ci.draw_circle(at + Vector2(0.0, -9.0) * s, 5.5 * s, color)
			ci.draw_line(at + Vector2(9.0, 4.0) * s, at + Vector2(17.0, 4.0) * s, color, 3.0 * s)
			ci.draw_line(at + Vector2(13.0, 0.0) * s, at + Vector2(13.0, 8.0) * s, color, 3.0 * s)
		"spark":
			ci.draw_line(at + Vector2(0.0, 14.0) * s, at + Vector2(0.0, -4.0) * s, color, 4.0 * s)
			ci.draw_circle(at + Vector2(0.0, -8.0) * s, 6.0 * s, color)
		"bell":
			var bell: PackedVector2Array = PackedVector2Array(
				[
					at + Vector2(-5.0, -13.0) * s,
					at + Vector2(5.0, -13.0) * s,
					at + Vector2(12.0, 8.0) * s,
					at + Vector2(-12.0, 8.0) * s,
				]
			)
			ci.draw_colored_polygon(bell, color)
			ci.draw_circle(at + Vector2(0.0, 12.0) * s, 3.2 * s, color)
		"beam":
			var prism: PackedVector2Array = PackedVector2Array(
				[
					at + Vector2(-12.0, 10.0) * s,
					at + Vector2(0.0, -12.0) * s,
					at + Vector2(12.0, 10.0) * s
				]
			)
			ci.draw_colored_polygon(prism, color)
			ci.draw_line(
				at + Vector2(6.0, -2.0) * s, at + Vector2(20.0, -9.0) * s, color, 2.6 * s, true
			)
		"mortar":
			ci.draw_circle(at + Vector2(-2.0, 7.0) * s, 9.0 * s, color)
			ci.draw_line(at + Vector2(-2.0, 5.0) * s, at + Vector2(9.0, -10.0) * s, color, 9.0 * s)
			ci.draw_circle(at + Vector2(15.0, -15.0) * s, 2.6 * s, color)
		"damage":
			var blade: PackedVector2Array = PackedVector2Array(
				[
					at + Vector2(3.0, -16.0) * s,
					at + Vector2(-8.0, 2.0) * s,
					at + Vector2(-1.0, 2.0) * s,
					at + Vector2(-4.0, 16.0) * s,
					at + Vector2(9.0, -4.0) * s,
					at + Vector2(1.0, -4.0) * s,
				]
			)
			ci.draw_colored_polygon(blade, color)
		"rate":
			for row: float in [-8.0, 0.0, 8.0]:
				var tail: Vector2 = at + Vector2(-13.0 + absf(row) * 0.4, row) * s
				ci.draw_line(tail, at + Vector2(9.0, row) * s, color, 3.2 * s)
				ci.draw_circle(at + Vector2(11.0, row) * s, 3.2 * s, color)
		"range":
			ci.draw_arc(at, 15.0 * s, 0.0, TAU, 32, color, 2.6 * s, true)
			ci.draw_arc(at, 7.5 * s, 0.0, TAU, 20, color, 2.6 * s, true)
			ci.draw_circle(at, 2.4 * s, color)
		_:
			NightIcons.draw(ci, name, at, s, color)


## Icon name for a tower type.
static func tower_icon(type: int) -> String:
	match type:
		TowerTypes.BELL:
			return "bell"
		TowerTypes.BEAM:
			return "beam"
		TowerTypes.MORTAR:
			return "mortar"
		TowerTypes.LENS:
			return "lens"
		TowerTypes.HORN:
			return "horn"
		TowerTypes.TORCH:
			return "torch"
		TowerTypes.WIRE:
			return "wire"
	return "spark"
