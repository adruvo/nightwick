class_name JourneyPainter
extends RefCounted
## Paints the places of the journey: on the map as landmarks with their weather, in the closing
## scene as round windows.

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
const INK: Color = Color("0b070b")
## Night, morning and fog over the painted landmarks, in the order of Look.
const TINTS: Array[Color] = [Color(0.8, 0.8, 1.0), Color(1.1, 1.02, 0.94), Color(0.27, 0.26, 0.4)]


## One place on the map: its landmark, its weather and how far the player got there.
static func place(ci: Pen, area: Vector2, at: int, look: Look, chosen: bool, time: float) -> void:
	var foot: Vector2 = area * 0.5 + Vector2(0.0, 44.0)
	var side: float = area.x * 0.92
	if chosen:
		_chosen_ring(ci, foot + Vector2(0.0, 6.0), area.x * 0.5, time)
	_behind(ci, at, foot, side, look, time)
	PictureSheet.draw_land(ci, at, foot, side, TINTS[look])
	if at == Places.MILL:
		_sails(ci, foot + Vector2(-0.043, -0.43) * side, side * 0.25, TINTS[look], time)
	_weather(ci, at, foot, side, look, time)
	var seal: Vector2 = foot + Vector2(side * 0.4, 8.0)
	if look == Look.DAWN:
		ci.draw_circle(seal, 25.0, INK, true, -1.0, true)
		ci.draw_circle(seal, 22.0, Color("7a4a24"), true, -1.0, true)
		ci.draw_arc(seal, 21.0, 0.0, TAU, 32, Palette.ACCENT_BRIGHT, 2.4, true)
		PictureSheet.draw(ci, "dawn", seal, 34.0, Color.WHITE)
	elif look == Look.OPEN:
		NightPainter.glow(ci, foot, side * 0.5, Color(Palette.EMBER, 0.3))


## One place as a round window into it.
static func stop(ci: Pen, area: Vector2, at: int, look: Look, time: float) -> void:
	var middle: Vector2 = area * 0.5
	var radius: float = area.x * 0.5 - 14.0
	if radius < 10.0:
		return
	var high: Color = SKY_HIGH[at]
	var low: Color = SKY_LOW[at]
	if look == Look.DAWN:
		high = PlacePainter.SUN_LOW[at].darkened(0.35)
		low = PlacePainter.SUN_HIGH[at].darkened(0.08)
	elif look == Look.FOG:
		high = FOG.darkened(0.3)
		low = FOG.lightened(0.08)
	ci.draw_circle(middle, radius + 9.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
	_sky(ci, middle, radius, high, low)
	if look == Look.DAWN:
		var sun: Vector2 = middle + Vector2(radius * 0.42, -radius * 0.36)
		NightPainter.glow(ci, sun, radius * 0.9, Color(1.0, 0.86, 0.6, 0.6))
		ci.draw_circle(sun, radius * 0.16, Color("fff6dc"), true, -1.0, true)
	_hill(ci, middle, radius, 0.36, 0.08, low.darkened(0.62))
	var foot: Vector2 = middle + Vector2(0.0, radius * 0.46)
	var side: float = radius * 1.5
	PictureSheet.draw_land(ci, at, foot, side, TINTS[look])
	if at == Places.MILL:
		_sails(ci, foot + Vector2(-0.043, -0.43) * side, side * 0.25, TINTS[look], time)
	if look == Look.FOG:
		_fog(ci, middle, radius, time)
	var ring: Color = Palette.OUTLINE if look == Look.FOG else Palette.OUTLINE_BRIGHT
	ci.draw_arc(middle, radius + 2.0, 0.0, TAU, 72, ring, 6.0, true)


## Four arcs of light that turn on the ground around the chosen place.
static func _chosen_ring(ci: Pen, at: Vector2, wide: float, time: float) -> void:
	NightPainter.glow(ci, at, wide * 1.25, Color(Palette.ACCENT, 0.4))
	ci.draw_set_transform(at, 0.0, Vector2(1.0, 0.36))
	for part: int in 4:
		var from: float = time * 0.5 + TAU * float(part) / 4.0
		ci.draw_arc(Vector2.ZERO, wide, from, from + 1.16, 24, INK, 15.0, true)
		ci.draw_arc(Vector2.ZERO, wide, from + 0.02, from + 1.14, 24, Color.WHITE, 8.0, true)
	ci.draw_set_transform(Vector2.ZERO)


## What stands behind a landmark: northern lights, the beam of the tower, smoke.
static func _behind(ci: Pen, at: int, foot: Vector2, side: float, look: Look, time: float) -> void:
	if look == Look.FOG:
		return
	var strong: float = 1.0 if look == Look.OPEN else 0.45
	match at:
		Places.ICE:
			for band: int in 3:
				var veil: PackedVector2Array = PackedVector2Array()
				for step: int in 17:
					var part: float = float(step) / 16.0 * 2.0 - 1.0
					var wave: float = sin(part * 4.0 + time * 0.6 + float(band) * 1.7) * 0.05
					var down: float = -0.86 + 0.07 * float(band) + wave
					veil.append(foot + Vector2(part * 0.56, down) * side)
				var green: Color = Color("6ff0c0").lerp(Color("8fa0ff"), float(band) * 0.4)
				ci.draw_polyline(veil, Color(green, 0.16 * strong), 26.0, true)
				ci.draw_polyline(veil, Color(green, 0.34 * strong), 5.0, true)
		Places.LIGHTHOUSE:
			var lamp: Vector2 = foot + Vector2(-0.043, -0.634) * side
			for turn: float in [0.0, PI]:
				var way: Vector2 = Vector2.RIGHT.rotated(turn + 0.22 * sin(time * 0.5))
				var wide: Vector2 = way.orthogonal() * side * 0.13
				var far: Vector2 = lamp + way * side * 0.8
				var bright: Color = Color(1.0, 0.88, 0.6, 0.5 * strong)
				ci.draw_polygon(
					PackedVector2Array([lamp, far - wide, far + wide]),
					PackedColorArray([bright, Color(bright, 0.0), Color(bright, 0.0)])
				)
		Places.WOOD:
			for puff: int in 8:
				var part: float = fposmod(time * 0.06 + float(puff) / 8.0, 1.0)
				var over: Vector2 = Vector2(0.12 + 0.05 * sin(part * 5.0) + 0.1 * part, -0.3)
				var from: Vector2 = foot + (over - Vector2(0.0, 0.55 * part)) * side
				var haze: Color = Color(
					0.72, 0.62, 0.66, 0.42 * (1.0 - part) * minf(part * 6.0, 1.0)
				)
				NightPainter.glow(ci, from, (0.05 + 0.11 * part) * side, haze)


## What falls and drifts in front of it, seen from far: rain, snow, wind, mist, sparks. In the
## morning only the gentle kinds stay.
static func _weather(ci: Pen, at: int, foot: Vector2, side: float, look: Look, time: float) -> void:
	if look == Look.FOG:
		for bank: int in 8:
			var row: float = float(bank % 4)
			var drift: float = sin(time * 0.25 + float(bank) * 2.1) * 0.07
			var off: Vector2 = Vector2(-0.36 + 0.24 * row + drift, -0.02 - 0.24 * float(bank / 4))
			NightPainter.glow(ci, foot + off * side, side * 0.3, Color(FOG.lightened(0.24), 0.5))
		return
	var night: bool = look == Look.OPEN
	match at:
		Places.STONES, Places.MILL:
			for drop: int in 26 if night else 0:
				var spot: Vector2 = _falling(drop, time * 1.5, 0.16)
				var fall: Vector2 = foot + spot * side
				var rain: Color = Color(0.72, 0.8, 1.0, 0.55)
				ci.draw_line(fall, fall + Vector2(-2.6, 15.0), rain, 1.8)
		Places.ICE:
			for flake: int in 30 if night else 14:
				var spot: Vector2 = _falling(flake, time * 0.2, 0.05)
				spot.x += 0.03 * sin(time + float(flake))
				ci.draw_circle(
					foot + spot * side, 2.2 + float(flake % 3) * 0.6, Color(1, 1, 1, 0.85)
				)
		Places.FEN:
			for bank: int in 5:
				var drift: float = fposmod(time * 0.03 + float(bank) * 0.2, 1.0)
				var off: Vector2 = Vector2(drift * 1.1 - 0.55, -0.04 + 0.05 * float(bank % 2))
				var seen: float = 0.4 * sin(drift * PI)
				NightPainter.glow(ci, foot + off * side, side * 0.2, Color(0.72, 0.9, 0.86, seen))
		Places.BRIDGE:
			for gust: int in 5:
				var part: float = fposmod(time * 0.34 + float(gust) * 0.37, 1.0)
				var high: float = -0.12 - 0.13 * float(gust)
				var from: Vector2 = foot + Vector2(part * 1.2 - 0.62, high) * side
				var seen: Color = Color(0.86, 0.88, 1.0, 0.55 * sin(part * PI))
				ci.draw_line(from, from + Vector2(side * 0.17, 2.0), seen, 2.6, true)
		Places.WOOD:
			for spark: int in 9:
				var spot: Vector2 = _falling(spark, -time * 0.16, 0.08)
				ci.draw_circle(foot + spot * side, 2.4, Color(1.0, 0.56, 0.18, 0.9))
		Places.HILL:
			for star: int in 12 if night else 0:
				var spot: Vector2 = Vector2(
					fposmod(float(star) * 0.7549, 1.0) - 0.5,
					-0.5 - 0.4 * fposmod(float(star) * 0.5698, 1.0)
				)
				var beat: float = 0.6 + 0.4 * sin(time * 1.6 + float(star) * 2.3)
				ci.draw_circle(foot + spot * side, 2.6, Color(0.92, 0.94, 1.0, beat))


## Where something that falls over a landmark is, as a share of its size.
static func _falling(index: int, time: float, slant: float) -> Vector2:
	var row: float = fposmod(float(index) * 0.7549, 1.0)
	var down: float = fposmod(time + float(index) * 0.5698, 1.0)
	return Vector2(row - 0.5 - slant * down, -0.86 + 0.86 * down)


## The four sails of the mill in front of its cap.
static func _sails(ci: Pen, hub: Vector2, long: float, tint: Color, time: float) -> void:
	var wood: Color = Color("6b4a30") * tint
	var cloth: Color = Color("d9c39c") * tint
	for arm: int in 4:
		var way: Vector2 = Vector2.RIGHT.rotated(time * 0.4 + 0.5 + TAU * float(arm) / 4.0)
		var side: Vector2 = way.orthogonal() * long * 0.26
		var near: Vector2 = hub + way * long * 0.26
		var far: Vector2 = hub + way * long
		var sail: PackedVector2Array = PackedVector2Array([near, far, far + side, near + side])
		ci.draw_polyline(sail + PackedVector2Array([near]), INK, 5.0, true)
		ci.draw_colored_polygon(sail, cloth)
		for lath: int in range(1, 4):
			var at: Vector2 = near.lerp(far, float(lath) / 4.0)
			ci.draw_line(at, at + side, wood, 1.6, true)
		ci.draw_line(hub, far, INK, 6.0, true)
		ci.draw_line(hub, far, wood, 3.0, true)
	ci.draw_circle(hub, 6.0, INK, true, -1.0, true)
	ci.draw_circle(hub, 3.8, wood.lightened(0.3), true, -1.0, true)


## The lamp of the deep night at the foot of a window, see Progress.has_deep_lamp.
static func deep_lamp(ci: Pen, area: Vector2, lit: bool, time: float) -> void:
	var at: Vector2 = Vector2(area.x * 0.5, area.y - 20.0)
	ci.draw_circle(at, 23.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
	ci.draw_arc(at, 22.0, 0.0, TAU, 32, Palette.ACCENT if lit else Palette.OUTLINE, 3.5, true)
	if lit:
		NightPainter.glow(ci, at, 46.0 + 3.0 * sin(time * 5.0), Color(Palette.EMBER, 0.6))
	PictureSheet.draw(ci, "deep", at, 34.0, Color.WHITE if lit else Color(0.4, 0.38, 0.5))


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
		PictureSheet.draw(ci, "candle", at, 27.0, Color.WHITE if lit else Color(0.42, 0.4, 0.52))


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
