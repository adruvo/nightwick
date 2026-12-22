class_name PlacePainter
extends RefCounted
## What stands in a place and how its darkness and dawn are coloured. Stones, reeds and the
## rails of the bridge are drawn with canvas primitives on top of the ground shader.

const NIGHT: Array[Color] = [
	Color("120f20"),
	Color("0a1a1d"),
	Color("0f1220"),
	Color("1a1012"),
	Color("08121f"),
	Color("06151c"),
	Color("151013"),
	Color("10122a")
]
const MIST: Array[Color] = [
	Color("6f69a3"),
	Color("3d8a86"),
	Color("6c7796"),
	Color("6a5f86"),
	Color("4f86ad"),
	Color("3f7f92"),
	Color("7d6a70"),
	Color("6a6cc0")
]
const HORDE: Array[Color] = [
	Color("7c7ccf"),
	Color("4fbdb0"),
	Color("8d9be0"),
	Color("d07a5c"),
	Color("6fd0d8"),
	Color("58c4c4"),
	Color("c98a6a"),
	Color("9a8cf0")
]
const SUN_LOW: Array[Color] = [
	Color("ffbd95"),
	Color("ff9fb6"),
	Color("ff8a66"),
	Color("ff8e58"),
	Color("ff9cb4"),
	Color("ffb27a"),
	Color("ffc27a"),
	Color("ff9a6a")
]
const SUN_HIGH: Array[Color] = [
	Color("ffeed4"),
	Color("ffe9e2"),
	Color("ffe2b4"),
	Color("ffd9a6"),
	Color("fdeef2"),
	Color("fff0d2"),
	Color("f7ffd8"),
	Color("fff3d0")
]
## What the first light does to the colours of the ground, and the colour of its long shadows.
const SUN_TINT: Array[Color] = [
	Color(1.08, 0.98, 0.74),
	Color(1.1, 1.05, 0.95),
	Color(1.2, 0.95, 0.75),
	Color(1.05, 1.1, 0.62),
	Color(0.95, 0.74, 0.72),
	Color(1.0, 1.0, 0.95),
	Color(1.3, 1.05, 0.55),
	Color(1.0, 1.1, 0.62)
]
const SUN_SHADE: Array[Color] = [
	Color("4a5a9c"),
	Color("3f6d94"),
	Color("6a5596"),
	Color("5a4a86"),
	Color("5478c0"),
	Color("3d6fa6"),
	Color("7a5a94"),
	Color("4d62ac")
]
## Screen direction the sun comes from.
const SUN_FROM: Array[Vector2] = [
	Vector2(0.0, -1.0),
	Vector2(-0.8, -0.6),
	Vector2(1.0, -0.15),
	Vector2(0.7, -0.7),
	Vector2(-1.0, -0.1),
	Vector2(0.9, -0.4),
	Vector2(-0.5, -0.9),
	Vector2(1.0, 0.0),
]
const ROCK_DARK: Color = Color("17131f")
const ROCK: Color = Color("3a3340")
const ROCK_WARM: Color = Color("a37550")


## Index into the tables above. Open ground looks like the ring of stones.
static func look(place: int) -> int:
	return clampi(place, 0, Places.COUNT - 1)


## Direction the morning sun of a place comes from, length 1, and the colour of its light.
static func sun_at(place: int) -> Vector2:
	return SUN_FROM[look(place)].normalized()


static func sun_light(place: int) -> Color:
	return SUN_LOW[look(place)].lerp(SUN_HIGH[look(place)], 0.45)


## Colours and ground of a place for one of the ground shaders.
static func dress(target: ShaderMaterial, place: int) -> void:
	var at: int = look(place)
	target.set_shader_parameter("place", at)
	target.set_shader_parameter("pools", Places.POOLS_AT)
	target.set_shader_parameter("deck_half", Places.DECK_HALF)
	var west: Vector2 = Places.PLANKS_WEST
	var east: Vector2 = Places.PLANKS_EAST
	target.set_shader_parameter("planks", Vector4(west.x, west.y, east.x, east.y))
	target.set_shader_parameter("night_color", NIGHT[at])
	target.set_shader_parameter("mist_color", MIST[at])
	target.set_shader_parameter("horde_color", HORDE[at])
	target.set_shader_parameter("sun_low", SUN_LOW[at])
	target.set_shader_parameter("sun_high", SUN_HIGH[at])
	target.set_shader_parameter("sun_from", SUN_FROM[at])
	target.set_shader_parameter("sun_tint", SUN_TINT[at])
	target.set_shader_parameter("sun_shade", SUN_SHADE[at])


## Everything that stands in the place. day is the sunrise, 0 to 1.
static func draw(
	ci: Pen, terrain: Terrain, light: float, time: float, day: float, still: bool
) -> void:
	for stone: Vector3 in terrain.stones:
		_cast(
			ci, Vector2(stone.x, stone.y + stone.z * 0.4), stone.z * 0.9, light, day, terrain.place
		)
	for index: int in terrain.stones.size():
		var stone: Vector3 = terrain.stones[index]
		var glow: float = minf(terrain.shine[index] / 2.0, 1.0)
		var heat: float = maxf(terrain.heat[index], glow)
		_stone(ci, stone, index, light, heat, time, day)
	if not terrain.pools.is_empty():
		for index: int in terrain.pools.size():
			_reeds(ci, terrain.pools[index], index, light, 0.0 if still else 2.5, day)
	if terrain.is_bridge:
		_rails(ci, light, day)
	if terrain.place == Places.WOOD:
		_trunks(ci, light, day)


## How bright something at a point is drawn: warm near the flame, cold outside.
static func _shade(at: Vector2, light: float, day: float) -> float:
	var near: float = clampf(1.25 - at.length() / maxf(light, 1.0), 0.0, 1.0)
	return clampf(maxf(near, day), 0.0, 1.0)


## The long shadow of something tall: away from the lantern at night, from the sun by day.
static func _cast(
	ci: Pen, foot: Vector2, wide: float, light: float, day: float, place: int
) -> void:
	var lit: float = clampf(1.3 - foot.length() / maxf(light, 1.0), 0.0, 1.0)
	var turned: float = smoothstep(0.05, 0.5, day)
	var away: Vector2 = foot.normalized().slerp(-sun_at(place), turned)
	var long: float = lerpf(wide * 5.5, wide * 9.0, turned)
	var side: Vector2 = away.orthogonal() * wide
	var end: Vector2 = foot + Vector2(away.x, away.y * 0.75) * long
	var dark: Color = Color(0.02, 0.01, 0.04, maxf(0.62 * lit * (1.0 - turned), 0.5 * turned))
	var gone: Color = Color(dark, 0.0)
	ci.draw_polygon(
		PackedVector2Array([foot - side, foot + side, end + side * 1.25, end - side * 1.25]),
		PackedColorArray([dark, dark, gone, gone])
	)


static func _stone(
	ci: Pen, stone: Vector3, index: int, light: float, heat: float, time: float, day: float
) -> void:
	var at: Vector2 = Vector2(stone.x, stone.y)
	var r: float = stone.z
	var tall: float = r * (2.9 + 0.35 * float(index % 3))
	var lean: float = (float((index * 7) % 5) - 2.0) * 0.07 * r
	var lit: float = _shade(at, light, day)
	# The side that looks at the lantern is warm, the other one stays in the night.
	var warm_side: float = -1.0 if at.x > 0.0 else 1.0
	ci.draw_set_transform(at + Vector2(0.0, r * 0.45), 0.0, Vector2(1.0, 0.5))
	ci.draw_circle(Vector2.ZERO, r * 1.2, Color(0.0, 0.0, 0.0, 0.5))
	ci.draw_set_transform(Vector2.ZERO)
	var base: Vector2 = at + Vector2(0.0, r * 0.6)
	var left: PackedVector2Array = PackedVector2Array(
		[
			base + Vector2(-r * 0.95, 0.0),
			base + Vector2(-r * 0.86 + lean * 0.4, -tall * 0.45),
			base + Vector2(-r * 0.62 + lean, -tall * 0.86),
			base + Vector2(-r * 0.1 + lean, -tall),
			base + Vector2(r * 0.08, -tall * 0.5),
			base + Vector2(0.0, r * 0.22),
		]
	)
	var right: PackedVector2Array = PackedVector2Array(
		[
			base + Vector2(r * 0.95, -r * 0.05),
			base + Vector2(r * 0.8 + lean * 0.4, -tall * 0.5),
			base + Vector2(r * 0.5 + lean, -tall * 0.92),
			base + Vector2(-r * 0.1 + lean, -tall),
			base + Vector2(r * 0.08, -tall * 0.5),
			base + Vector2(0.0, r * 0.22),
		]
	)
	var cold: Color = ROCK_DARK.lerp(ROCK, 0.45 + 0.5 * lit)
	var warm: Color = ROCK.lerp(ROCK_WARM, clampf(lit * 0.95 + heat * 0.35, 0.0, 1.0))
	ci.draw_colored_polygon(left, warm if warm_side < 0.0 else cold)
	ci.draw_colored_polygon(right, cold if warm_side < 0.0 else warm)
	var ridge: PackedVector2Array = PackedVector2Array([left[2], left[3], right[2]])
	ci.draw_polyline(ridge, warm.lightened(0.18), 1.6, true)
	ci.draw_line(left[3], left[4], Color(0.0, 0.0, 0.0, 0.25), 1.4, true)
	# The carved sign: a flame in a ring. It fills with light while the flare warms it.
	var sign_at: Vector2 = base + Vector2(lean * 0.6 - r * 0.02, -tall * 0.52)
	var beat: float = 0.85 + 0.15 * sin(time * 5.0 + float(index))
	var carved: Color = Color(0.05, 0.04, 0.07, 0.75).lerp(Color(1.0, 0.82, 0.45, 1.0), heat * beat)
	ci.draw_arc(sign_at, r * 0.42, 0.0, TAU, 20, carved, 2.2, true)
	ci.draw_line(sign_at + Vector2(0.0, r * 0.24), sign_at - Vector2(0.0, r * 0.26), carved, 2.6)
	ci.draw_line(sign_at, sign_at + Vector2(r * 0.18, -r * 0.14), carved, 2.0)
	ci.draw_line(sign_at, sign_at + Vector2(-r * 0.18, -r * 0.14), carved, 2.0)


static func _reeds(
	ci: Pen, pool: Vector3, seed_value: int, light: float, air: float, day: float
) -> void:
	for index: int in 22:
		var roll: float = fposmod(sin(float(index * 37 + seed_value * 101)) * 4375.5, 1.0)
		var angle: float = float(index) * 0.96 + roll
		if index % 4 == 0:
			_lily(ci, pool, angle, roll, light, day)
		# Reeds grow in clumps, not all around.
		if sin(angle * 2.0 + float(seed_value) * 1.7) < 0.05:
			continue
		var foot: Vector2 = (
			Vector2(pool.x, pool.y) + Vector2.RIGHT.rotated(angle) * (pool.z + 2.0 + roll * 9.0)
		)
		var lit: float = _shade(foot, light, day)
		var tint: Color = Color("1b2c2a").lerp(Color("a99a4c"), lit * 0.8)
		for blade: int in 3:
			var off: float = (float(blade) - 1.0) * 4.5
			var tip: Vector2 = foot + Vector2(off * 1.8, -20.0 - roll * 16.0 + absf(off))
			ci.draw_reed(foot + Vector2(off * 0.4, 0.0), tip, tint, 1.8, 0.0, air, float(index))
			if blade == 1:
				var cattail: Color = Color("3d2418").lerp(tint, 0.35)
				ci.draw_reed(tip, tip + Vector2(0.4, 8.0), cattail, 4.2, air, air, float(index))


static func _lily(
	ci: Pen, pool: Vector3, angle: float, roll: float, light: float, day: float
) -> void:
	var at: Vector2 = (
		Vector2(pool.x, pool.y) + Vector2.RIGHT.rotated(angle) * pool.z * (0.35 + 0.45 * roll)
	)
	var lit: float = _shade(at, light, day)
	var leaf: Color = Color("12302c").lerp(Color("6d7f3c"), lit * 0.75)
	ci.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
	var edge: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for step: int in 13:
		var turn: float = angle + 0.3 + (TAU - 0.6) * float(step) / 12.0
		edge.append(Vector2.RIGHT.rotated(turn) * (6.0 + 4.0 * roll))
	ci.draw_colored_polygon(edge, leaf)
	ci.draw_set_transform(Vector2.ZERO)


static func _rails(ci: Pen, light: float, day: float) -> void:
	for side: float in [-1.0, 1.0]:
		var y: float = side * (Places.DECK_HALF - 3.0)
		var x: float = -690.0
		while x < 690.0:
			var next: float = x + 46.0
			var gap: bool = _in_gap(x) or _in_gap(next)
			var at: Vector2 = Vector2(x, y)
			var lit: float = _shade(at, light, day)
			var stone: Color = ROCK_DARK.lerp(Color("b08a68"), lit * 0.8 + 0.12)
			if not gap:
				# A low wall with a lit top, broken here and there.
				if int(absf(x) / 46.0) % 5 != 3:
					ci.draw_line(at, Vector2(next, y), stone.darkened(0.45), 10.0)
					ci.draw_line(at + Vector2(0.0, -4.0), Vector2(next, y - 4.0), stone, 4.0, true)
			if not _in_gap(x):
				ci.draw_rect(
					Rect2(at + Vector2(-5.0, -14.0), Vector2(10.0, 18.0)), stone.darkened(0.3)
				)
				ci.draw_rect(Rect2(at + Vector2(-6.5, -17.0), Vector2(13.0, 5.0)), stone)
			x = next
		# A slack rope is all that guards the planks.
		for planks: Vector2 in [Places.PLANKS_WEST, Places.PLANKS_EAST]:
			var rope: PackedVector2Array = PackedVector2Array()
			for step: int in 9:
				var part: float = float(step) / 8.0
				var sag: float = sin(part * PI) * 9.0
				rope.append(Vector2(lerpf(planks.x - 6.0, planks.y + 6.0, part), y - 11.0 + sag))
			var lit: float = _shade(rope[4], light, day)
			ci.draw_polyline(rope, Color("3a2c24").lerp(Color("c79a63"), lit * 0.8), 2.4, true)


## Burned trunks around the clearing, black against the smoke. Nothing here stops a post.
static func _trunks(ci: Pen, light: float, day: float) -> void:
	for index: int in 34:
		var roll: float = fposmod(sin(float(index * 53 + 11)) * 4375.5, 1.0)
		var angle: float = float(index) * 2.399
		var away: float = 345.0 + 13.0 * float(index) + 40.0 * roll
		var foot: Vector2 = Vector2.RIGHT.rotated(angle) * away
		foot.y *= 0.72
		if absf(foot.y) < 250.0 and absf(foot.x) < 300.0:
			continue
		var lit: float = _shade(foot, light * 1.2, day * 0.55)
		var bark: Color = Color("0b090b").lerp(Color("6d5346"), lit)
		var tall: float = 74.0 + 66.0 * roll
		var top: Vector2 = foot + Vector2(14.0 * (roll - 0.5), -tall)
		var wide: float = 6.0 + 5.0 * roll
		var trunk: PackedVector2Array = PackedVector2Array(
			[
				foot + Vector2(-wide, 3.0),
				top + Vector2(-wide * 0.35, 6.0),
				top + Vector2(0.0, -5.0),
				top + Vector2(wide * 0.45, 3.0),
				foot + Vector2(wide, 3.0),
			]
		)
		ci.draw_colored_polygon(trunk, bark)
		var warm: Vector2 = Vector2(-wide * 0.6 if foot.x > 0.0 else wide * 0.6, 0.0)
		ci.draw_line(foot + warm, top + warm * 0.4, bark.lightened(0.22), 2.2, true)
		for twig: int in 3:
			var from: Vector2 = foot.lerp(top, 0.45 + 0.17 * float(twig))
			var side: float = 1.0 if (twig + index) % 2 == 0 else -1.0
			var to: Vector2 = from + Vector2(side * (14.0 + 12.0 * roll), -12.0 - 5.0 * float(twig))
			ci.draw_line(from, to, bark, 3.0, true)
			ci.draw_line(to, to + Vector2(side * 5.0, -9.0), bark, 1.8, true)


static func _in_gap(x: float) -> bool:
	for planks: Vector2 in [Places.PLANKS_WEST, Places.PLANKS_EAST]:
		if x > planks.x - 8.0 and x < planks.y + 8.0:
			return true
	return false
