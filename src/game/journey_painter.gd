class_name JourneyPainter
extends RefCounted
## Paints the journey map: the road with its lamps and a round vignette for every place.

enum Look { OPEN, DAWN, FOG }

const FOG: Color = Color("1d1930")
const SKY_LOW: Array[Color] = [
	Color("4a3768"),
	Color("1d575c"),
	Color("4a577f"),
	Color("7c4338"),
	Color("2d5d85"),
	Color("2a6a7c"),
	Color("6a4a44"),
	Color("5a53a0")
]
const SKY_HIGH: Array[Color] = [
	Color("100c1f"),
	Color("07161b"),
	Color("0c1020"),
	Color("170c14"),
	Color("060d1a"),
	Color("05131b"),
	Color("140c10"),
	Color("0b0c22")
]
const ROAD_STEPS: int = 72


## The road runs through all places and on towards a pale light at its end.
static func road(ci: Pen, area: Vector2, progress: Progress, time: float) -> void:
	if area.x < 10.0:
		return
	var points: PackedVector2Array = _road_points(area)
	ci.draw_polyline(points, Color(0.0, 0.0, 0.0, 0.45), 34.0, true)
	ci.draw_polyline(points, Color("2c2440"), 24.0, true)
	ci.draw_polyline(points, Color("3c3156"), 14.0, true)
	# Lamps burn as far as the player has walked.
	var reached: float = 0.0
	for place: int in Places.COUNT:
		if progress.is_open(place):
			reached = Places.MAP_AT[place].x * area.x + 4.0
	for index: int in range(3, points.size(), 5):
		var at: Vector2 = points[index] + Vector2(0.0, -26.0 if index % 2 == 0 else 26.0)
		ci.draw_line(at + Vector2(0.0, 12.0), at, Palette.IRON_LIGHT, 3.0, true)
		if points[index].x <= reached:
			var beat: float = 0.9 + 0.1 * sin(time * 6.0 + float(index))
			NightPainter.glow(ci, at, 36.0 * beat, Color(Palette.EMBER, 0.5))
			ci.draw_circle(at, 4.5, Palette.ACCENT_BRIGHT, true, -1.0, true)
		else:
			ci.draw_circle(at, 3.5, Palette.OUTLINE, true, -1.0, true)


static func _road_points(area: Vector2) -> PackedVector2Array:
	var curve: Curve2D = Curve2D.new()
	var bend: Vector2 = Vector2(area.x * 0.11, 0.0)
	curve.add_point(Vector2(-60.0, area.y * 0.86), Vector2.ZERO, bend)
	for place: int in Places.COUNT:
		curve.add_point(Places.MAP_AT[place] * area, -bend, bend)
	curve.add_point(Vector2(area.x + 60.0, area.y * 0.3), -bend, Vector2.ZERO)
	var points: PackedVector2Array = PackedVector2Array()
	var length: float = curve.get_baked_length()
	for index: int in ROAD_STEPS + 1:
		points.append(curve.sample_baked(length * float(index) / float(ROAD_STEPS), true))
	return points


## One place as a round window into it.
static func stop(ci: Pen, area: Vector2, place: int, look: Look, chosen: bool, time: float) -> void:
	var middle: Vector2 = area * 0.5
	var radius: float = area.x * 0.5 - 14.0
	if radius < 10.0:
		return
	var high: Color = SKY_HIGH[place]
	var low: Color = SKY_LOW[place]
	if look == Look.DAWN:
		high = PlacePainter.SUN_LOW[place].darkened(0.45)
		low = PlacePainter.SUN_HIGH[place].darkened(0.12)
	elif look == Look.FOG:
		high = FOG.darkened(0.3)
		low = FOG.lightened(0.08)
	ci.draw_circle(middle, radius + 9.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
	_sky(ci, middle, radius, high, low)
	var tone: Color = low.darkened(0.7)
	var s: float = radius / 110.0
	match place:
		Places.STONES:
			_stones(ci, middle, radius, tone)
		Places.FEN:
			_fen(ci, middle, radius, tone, low.lerp(Color.WHITE, 0.14), time)
		Places.BRIDGE:
			_bridge(ci, middle, s, tone.darkened(0.15))
		Places.MILL:
			_mill(ci, middle, radius, tone.darkened(0.2), time)
		Places.ICE:
			_ice(ci, middle, radius, tone, low.lerp(Color.WHITE, 0.35), time)
		Places.LIGHTHOUSE:
			_lighthouse(ci, middle, radius, tone, low.lerp(Color.WHITE, 0.25), time)
		Places.WOOD:
			_wood(ci, middle, radius, tone, low.lerp(Color.WHITE, 0.3), time)
		Places.HILL:
			_last_hill(ci, middle, radius, tone, low.lerp(Color.WHITE, 0.5))
	if look == Look.DAWN:
		NightPainter.icon(ci, "dawn", middle + Vector2(0.0, -46.0 * s), 64.0 * s, Color("fff3cf"))
	elif look == Look.OPEN:
		var flame: Vector2 = middle + Vector2(0.0, (-10.0 if place == Places.BRIDGE else 16.0) * s)
		NightPainter.glow(ci, flame, 88.0 * s, Color(Palette.EMBER, 0.55))
		NightPainter.lantern(ci, flame, s, time, 0.8)
	else:
		_fog(ci, middle, radius, time)
	var ring: Color = Palette.OUTLINE if look == Look.FOG else Palette.OUTLINE_BRIGHT
	if chosen:
		ring = Palette.ACCENT_BRIGHT
		for part: int in 4:
			var from: float = time * 0.5 + TAU * float(part) / 4.0
			ci.draw_arc(middle, radius + 11.0, from, from + 1.1, 18, Color.WHITE, 4.0, true)
	ci.draw_arc(middle, radius + 2.0, 0.0, TAU, 72, ring, 6.0, true)


## The lamp of the deep night at the foot of a window, see Progress.has_deep_lamp.
static func deep_lamp(ci: Pen, area: Vector2, lit: bool, time: float) -> void:
	var at: Vector2 = Vector2(area.x * 0.5, area.y - 20.0)
	ci.draw_circle(at, 23.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
	ci.draw_arc(at, 22.0, 0.0, TAU, 32, Palette.ACCENT if lit else Palette.OUTLINE, 3.5, true)
	if lit:
		NightPainter.glow(ci, at, 46.0 + 3.0 * sin(time * 5.0), Color(Palette.EMBER, 0.6))
	NightPainter.icon(ci, "deep", at, 28.0, Palette.ACCENT_BRIGHT if lit else Palette.TEXT_DIM)


## The three candles of the way back over a window, one in the colour of each oath.
static func candles(ci: Pen, area: Vector2, progress: Progress, place: int, time: float) -> void:
	for row: int in SkillTree.OATHS.size():
		var oath: String = SkillTree.OATHS[row]
		var turn: float = -PI * 0.5 + (float(row) - 1.0) * 0.32
		var at: Vector2 = area * 0.5 + Vector2.RIGHT.rotated(turn) * (area.x * 0.5 - 6.0)
		var lit: bool = WayBack.has_candle(progress, place, oath)
		var color: Color = TreeNodeButton.OATH_COLORS[oath]
		ci.draw_circle(at, 17.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
		ci.draw_arc(at, 16.0, 0.0, TAU, 28, color if lit else Palette.OUTLINE, 3.0, true)
		if lit:
			var beat: float = 34.0 + 3.0 * sin(time * 6.0 + float(row))
			NightPainter.glow(ci, at, beat, Color(color, 0.6))
		var dim: Color = Color(Palette.TEXT_DIM, 0.6)
		NightPainter.icon(ci, "candle", at, 21.0, color.lightened(0.35) if lit else dim)


static func _stones(ci: Pen, middle: Vector2, radius: float, tone: Color) -> void:
	var s: float = radius / 110.0
	_hill(ci, middle, radius, 0.34, 0.12, tone)
	var rows: Array[Vector3] = [
		Vector3(-64.0, 34.0, 40.0),
		Vector3(-33.0, 26.0, 58.0),
		Vector3(35.0, 27.0, 54.0),
		Vector3(67.0, 36.0, 36.0)
	]
	for row: Vector3 in rows:
		var foot: Vector2 = middle + Vector2(row.x, row.y) * s
		var tall: float = row.z * s
		var wide: float = tall * 0.24
		var body: PackedVector2Array = PackedVector2Array(
			[
				foot + Vector2(-wide, tall * 0.2),
				foot + Vector2(-wide * 0.85, -tall * 0.75),
				foot + Vector2(-wide * 0.1, -tall),
				foot + Vector2(wide * 0.75, -tall * 0.8),
				foot + Vector2(wide, tall * 0.2),
			]
		)
		ci.draw_colored_polygon(body, tone.darkened(0.3))


static func _fen(
	ci: Pen, middle: Vector2, radius: float, tone: Color, water: Color, time: float
) -> void:
	var s: float = radius / 110.0
	_hill(ci, middle, radius, 0.16, 0.05, tone)
	for row: int in 4:
		var half: float = (60.0 - 10.0 * float(row)) * s
		var drift: float = sin(time * 0.8 + float(row)) * 5.0 * s
		var from: Vector2 = middle + Vector2(-half + drift, (44.0 + 12.0 * float(row)) * s)
		ci.draw_line(from, from + Vector2(half * 2.0, 0.0), Color(water, 0.7), 4.0 * s, true)
	for reed: int in 8:
		var x: float = -84.0 + 9.0 * float(reed) + (96.0 if reed > 3 else 0.0)
		var foot: Vector2 = middle + Vector2(x, 40.0) * s
		var sway: float = sin(time * 1.2 + float(reed)) * 2.0
		var tip: Vector2 = foot + Vector2(sway, -42.0 - 10.0 * float(reed % 3)) * s
		ci.draw_line(foot, tip, tone.darkened(0.35), 3.0 * s, true)
		ci.draw_line(tip, tip + Vector2(0.0, 12.0 * s), tone.darkened(0.35), 6.5 * s, true)


static func _bridge(ci: Pen, middle: Vector2, s: float, tone: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var root: Vector2 = middle + Vector2(side * 98.0, 8.0) * s
		var end: Vector2 = middle + Vector2(side * 30.0, 8.0) * s
		ci.draw_line(root, end, tone, 13.0 * s, true)
		for post: int in 4:
			var at: Vector2 = middle + Vector2(side * (34.0 + 17.0 * float(post)), 2.0) * s
			ci.draw_line(at, at + Vector2(0.0, -12.0 * s), tone, 5.0 * s, true)
		var pier: Vector2 = middle + Vector2(side * 46.0, 8.0) * s
		ci.draw_line(pier, pier + Vector2(0.0, 84.0 * s), tone, 16.0 * s, true)
		var brace: Vector2 = middle + Vector2(side * 74.0, 46.0) * s
		ci.draw_arc(brace, 24.0 * s, PI, TAU, 20, tone, 8.0 * s, true)
	for board: int in 5:
		var at: Vector2 = middle + Vector2(-25.0 + 11.0 * float(board), 9.0 + 3.0 * (board % 2)) * s
		ci.draw_line(at, at + Vector2(7.0, 0.6) * s, tone.lightened(0.18), 4.0 * s, true)


static func _mill(ci: Pen, middle: Vector2, radius: float, tone: Color, time: float) -> void:
	var s: float = radius / 110.0
	_hill(ci, middle, radius, 0.36, 0.14, tone)
	var foot: Vector2 = middle + Vector2(44.0, 30.0) * s
	var tower: PackedVector2Array = PackedVector2Array(
		[
			foot + Vector2(-19.0, 14.0) * s,
			foot + Vector2(-11.0, -44.0) * s,
			foot + Vector2(0.0, -56.0) * s,
			foot + Vector2(11.0, -44.0) * s,
			foot + Vector2(19.0, 14.0) * s,
		]
	)
	ci.draw_colored_polygon(tower, tone.darkened(0.35))
	var hub: Vector2 = foot + Vector2(0.0, -42.0) * s
	for arm: int in 4:
		var way: Vector2 = Vector2.RIGHT.rotated(time * 0.35 + TAU * float(arm) / 4.0)
		var side: Vector2 = way.orthogonal()
		ci.draw_line(hub, hub + way * 44.0 * s, tone.darkened(0.35), 3.0 * s, true)
		for lath: int in 5:
			var at: Vector2 = hub + way * (14.0 + 7.0 * float(lath)) * s
			ci.draw_line(at, at + side * 9.0 * s, tone.darkened(0.35), 2.2 * s, true)
		ci.draw_line(
			hub + way * 12.0 * s + side * 9.0 * s,
			hub + way * 44.0 * s + side * 9.0 * s,
			tone.darkened(0.35),
			2.0 * s,
			true
		)


static func _ice(
	ci: Pen, middle: Vector2, radius: float, tone: Color, bright: Color, time: float
) -> void:
	var s: float = radius / 110.0
	# Northern lights over a flat white plain.
	for band: int in 3:
		var veil: PackedVector2Array = PackedVector2Array()
		for step: int in 13:
			var part: float = float(step) / 12.0 * 2.0 - 1.0
			var wave: float = sin(part * 4.0 + time * 0.6 + float(band) * 1.7) * 8.0
			veil.append(middle + Vector2(part * 78.0, -62.0 + 15.0 * float(band) + wave) * s)
		var green: Color = Color("6ff0c0").lerp(Color("8fa0ff"), float(band) * 0.4)
		ci.draw_polyline(veil, Color(green, 0.2), 15.0 * s, true)
		ci.draw_polyline(veil, Color(green, 0.4), 3.0 * s, true)
	_hill(ci, middle, radius, 0.22, 0.03, tone.lerp(bright, 0.28))
	for crack: int in 5:
		var from: Vector2 = middle + Vector2(-70.0 + 34.0 * float(crack), 32.0) * s
		var to: Vector2 = from + Vector2(-26.0 + 13.0 * float(crack), 34.0) * s
		ci.draw_line(from, to, Color(bright, 0.6), 2.0 * s, true)
	# Two dead pines at the shore.
	for tree: Vector2 in [Vector2(-62.0, 26.0), Vector2(66.0, 27.0)]:
		var foot: Vector2 = middle + tree * s
		ci.draw_line(foot, foot + Vector2(0.0, -46.0) * s, tone.darkened(0.4), 3.4 * s, true)
		for twig: int in 4:
			var at: Vector2 = foot + Vector2(0.0, -14.0 - 9.0 * float(twig)) * s
			var wide: float = 14.0 - 3.0 * float(twig)
			ci.draw_line(at, at + Vector2(-wide, 6.0) * s, tone.darkened(0.4), 2.4 * s, true)
			ci.draw_line(at, at + Vector2(wide, 6.0) * s, tone.darkened(0.4), 2.4 * s, true)


## A broken tower in the sea, its light still sweeps.
static func _lighthouse(
	ci: Pen, middle: Vector2, radius: float, tone: Color, water: Color, time: float
) -> void:
	var s: float = radius / 110.0
	var lamp: Vector2 = middle + Vector2(-38.0, -40.0) * s
	var sweep: float = 0.16 * sin(time * 0.6)
	var beam: PackedVector2Array = PackedVector2Array(
		[
			lamp,
			lamp + Vector2(112.0, -22.0).rotated(sweep) * s,
			lamp + Vector2(114.0, 30.0).rotated(sweep) * s,
		]
	)
	ci.draw_colored_polygon(beam, Color(1.0, 0.86, 0.55, 0.24))
	_hill(ci, middle, radius, 0.3, 0.0, tone.lerp(water, 0.2))
	for row: int in 4:
		var half: float = (74.0 - 12.0 * float(row)) * s
		var from: Vector2 = (
			middle
			+ Vector2(-half + sin(time + float(row)) * 5.0 * s, (42.0 + 12.0 * float(row)) * s)
		)
		ci.draw_line(from, from + Vector2(half * 2.0, 0.0), Color(water, 0.4), 3.0 * s, true)
	var foot: Vector2 = middle + Vector2(-38.0, 42.0) * s
	var tower: PackedVector2Array = PackedVector2Array(
		[
			foot + Vector2(-20.0, 0.0) * s,
			foot + Vector2(-11.0, -72.0) * s,
			foot + Vector2(11.0, -72.0) * s,
			foot + Vector2(20.0, 0.0) * s,
		]
	)
	ci.draw_colored_polygon(tower, tone.darkened(0.3))
	for band: float in [-20.0, -46.0]:
		ci.draw_line(
			foot + Vector2(-16.0 - band * 0.1, band) * s,
			foot + Vector2(16.0 + band * 0.1, band) * s,
			tone.lerp(water, 0.35),
			8.0 * s
		)
	ci.draw_line(lamp + Vector2(-15.0, 10.0) * s, lamp + Vector2(15.0, 10.0) * s, tone, 4.0 * s)
	ci.draw_circle(lamp, 6.0 * s, Color(1.0, 0.9, 0.65))
	ci.draw_line(
		lamp + Vector2(-9.0, -9.0) * s, lamp + Vector2(5.0, -15.0) * s, tone, 4.0 * s, true
	)


## Black trunks and a kiln that smokes.
static func _wood(
	ci: Pen, middle: Vector2, radius: float, tone: Color, haze: Color, time: float
) -> void:
	var s: float = radius / 110.0
	for puff: int in 7:
		var part: float = fposmod(time * 0.05 + float(puff) / 7.0, 1.0)
		var at: Vector2 = middle + Vector2(46.0 + 18.0 * sin(part * 5.0), 26.0 - 100.0 * part) * s
		NightPainter.glow(ci, at, (16.0 + 26.0 * part) * s, Color(haze, 0.4 * (1.0 - part)))
	_hill(ci, middle, radius, 0.3, 0.06, tone)
	for tree: int in 7:
		var x: float = [-82.0, -60.0, -38.0, -14.0, 18.0, 70.0, 86.0][tree]
		var tall: float = [52.0, 84.0, 64.0, 92.0, 70.0, 78.0, 46.0][tree]
		var foot: Vector2 = middle + Vector2(x, 34.0) * s
		ci.draw_line(foot, foot + Vector2(2.0, -tall) * s, tone.darkened(0.45), 5.0 * s, true)
		for twig: int in 3:
			var at: Vector2 = foot + Vector2(1.0, -tall * (0.45 + 0.17 * float(twig))) * s
			var side: float = 1.0 if (tree + twig) % 2 == 0 else -1.0
			ci.draw_line(
				at, at + Vector2(11.0 * side, -10.0) * s, tone.darkened(0.45), 2.4 * s, true
			)
	var kiln: PackedVector2Array = PackedVector2Array()
	for step: int in 13:
		var turn: float = PI + PI * float(step) / 12.0
		kiln.append(middle + Vector2(44.0 + 25.0 * cos(turn), 42.0 + 25.0 * sin(turn)) * s)
	ci.draw_colored_polygon(kiln, tone.darkened(0.3))
	for spark: int in 3:
		ci.draw_circle(
			middle + Vector2(34.0 + 10.0 * float(spark), 36.0) * s,
			2.4 * s,
			Color(Palette.EMBER, 0.9)
		)


## The road winds up a round hill, above it there is nothing but the sky.
static func _last_hill(ci: Pen, middle: Vector2, radius: float, tone: Color, bright: Color) -> void:
	var s: float = radius / 110.0
	for star: int in 14:
		var at: Vector2 = Vector2.RIGHT.rotated(PI + PI * fposmod(float(star) * 0.382, 1.0))
		ci.draw_circle(
			middle + at * (48.0 + 44.0 * fposmod(float(star) * 0.618, 1.0)) * s, 1.4 * s, bright
		)
	_hill(ci, middle, radius, 0.5, 0.62, tone)
	var road: PackedVector2Array = PackedVector2Array()
	for step: int in 15:
		var part: float = float(step) / 14.0
		road.append(middle + Vector2(sin(part * 7.0) * 46.0 * (1.0 - part), 92.0 - 76.0 * part) * s)
	for step: int in 14:
		ci.draw_line(
			road[step], road[step + 1], tone.lerp(bright, 0.45), (9.0 - 0.5 * float(step)) * s, true
		)


## A circle that fades from one colour at the top to another at the bottom.
static func _sky(ci: Pen, middle: Vector2, radius: float, high: Color, low: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	for step: int in 64:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(step) / 64.0)
		points.append(middle + way * radius)
		colors.append(high.lerp(low, way.y * 0.5 + 0.5))
	ci.draw_polygon(points, colors)


## Ground that fills the lower part of the circle, height down from the middle.
static func _hill(
	ci: Pen, middle: Vector2, radius: float, height: float, bump: float, color: Color
) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var start: float = asin(height)
	for step: int in 33:
		var angle: float = lerpf(start, PI - start, float(step) / 32.0)
		points.append(middle + Vector2.RIGHT.rotated(angle) * radius)
	var left: Vector2 = points[32]
	var right: Vector2 = points[0]
	for step: int in range(1, 16):
		var part: float = float(step) / 16.0
		var rise: float = sin(part * PI) * bump * radius
		points.append(left.lerp(right, part) - Vector2(0.0, rise))
	ci.draw_colored_polygon(points, color)


static func _fog(ci: Pen, middle: Vector2, radius: float, time: float) -> void:
	# Soft banks that overlap, each a flat glow.
	for bank: int in 9:
		var row: float = float(bank % 3) - 1.0
		var drift: float = sin(time * 0.3 + float(bank) * 2.1) * radius * 0.12
		var x: float = (float(bank / 3) - 1.0) * radius * 0.5 + drift
		var at: Vector2 = middle + Vector2(x, row * radius * 0.36 + radius * 0.1)
		NightPainter.glow(ci, at, radius * 0.5, Color(FOG.lightened(0.3), 0.5))
	ci.draw_circle(middle, radius, Color(FOG, 0.35), true, -1.0, true)
