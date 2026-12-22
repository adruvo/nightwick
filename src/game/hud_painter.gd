class_name HudPainter
extends RefCounted
## Small pictures of the interface: the wick of the night, the wind, the boss, the purse.

const IRON_TOP: Color = Color("2a2126")
const IRON_LOW: Color = Color("120d12")


## The iron frame around a night: hammered plates, a lit bevel along the window, brass corners.
static func frame(item: Control, inside: Rect2, bleed: float) -> void:
	var out: Rect2 = Rect2(Vector2.ZERO, item.size).grow(bleed)
	var plates: Array[Rect2] = [
		Rect2(out.position.x, inside.position.y, inside.position.x - out.position.x, item.size.y),
		Rect2(inside.end.x, inside.position.y, out.end.x - inside.end.x, item.size.y),
		Rect2(out.position.x, 0.0, out.size.x, inside.position.y),
	]
	item.draw_rect(Rect2(out.position, Vector2(out.size.x, bleed)), IRON_TOP)
	var grain: RID = ForgedBox.grain().get_rid()
	for plate: Rect2 in plates:
		var a: Vector2 = plate.position
		var b: Vector2 = plate.end
		item.draw_polygon(
			PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
			PackedColorArray([IRON_TOP, IRON_TOP, IRON_LOW, IRON_LOW])
		)
		RenderingServer.canvas_item_add_texture_rect(item.get_canvas_item(), plate, grain, true)
	var below: Vector2 = Vector2(0.0, bleed)
	for line: Vector3 in [
		Vector3(7.0, 16.0, 0.55), Vector3(0.0, 8.0, 1.0), Vector3(-7.0, 2.0, 0.6)
	]:
		var edge: Rect2 = inside.grow(-line.x)
		var way: PackedVector2Array = [
			Vector2(edge.position.x, inside.end.y) + below,
			edge.position,
			Vector2(edge.end.x, edge.position.y),
			Vector2(edge.end.x, inside.end.y) + below,
		]
		var color: Color = Color(0.0, 0.0, 0.0, line.z)
		if line.x == 0.0:
			color = Color("4b3a33")
		elif line.x < 0.0:
			color = Color(Palette.OUTLINE_BRIGHT, line.z)
		item.draw_polyline(way, color, line.y)
	var pen: Pen = Pen.new(item)
	for side: float in [0.0, 1.0]:
		_brace(
			pen,
			Vector2(inside.position.x + inside.size.x * side, inside.position.y),
			1.0 - 2.0 * side
		)
	var y: float = inside.position.y + 150.0
	while y < item.size.y:
		_rivet(pen, Vector2(inside.position.x, y), 4.5)
		_rivet(pen, Vector2(inside.end.x, y), 4.5)
		y += 150.0
	pen.flush()


## A brass fitting on an upper corner of the window. turn 1 on the left, -1 on the right.
static func _brace(pen: Pen, at: Vector2, turn: float) -> void:
	for layer: int in 2:
		var by: float = 3.0 if layer == 0 else 0.0
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in [
			Vector2(-9, -9),
			Vector2(66, -9),
			Vector2(76, 0),
			Vector2(66, 9),
			Vector2(24, 9),
			Vector2(9, 24),
			Vector2(9, 66),
			Vector2(0, 76),
			Vector2(-9, 66),
		]:
			var out: Vector2 = point + (point - Vector2(14, 14)).normalized() * by
			points.append(at + Vector2(out.x * turn, out.y))
		pen.draw_colored_polygon(points, Color("0b070b") if layer == 0 else Color("8a6233"))
	pen.draw_line(
		at + Vector2(-6.0 * turn, -7.0), at + Vector2(64.0 * turn, -7.0), Color("e0b26a"), 2.0
	)
	pen.draw_line(
		at + Vector2(-7.0 * turn, -6.0), at + Vector2(-7.0 * turn, 64.0), Color("c4924e"), 2.0
	)
	for spot: Vector2 in [Vector2(0, 0), Vector2(54, 0), Vector2(0, 54)]:
		_rivet(pen, at + Vector2(spot.x * turn, spot.y), 4.5)


static func _rivet(pen: Pen, at: Vector2, size: float) -> void:
	pen.draw_circle(at + Vector2(0.0, 1.5), size + 1.5, Color("0b070b"), true, -1.0, true)
	pen.draw_circle(at, size, Color("7a5a38"), true, -1.0, true)
	pen.draw_circle(at - Vector2(1.2, 1.4), size * 0.5, Color("e6c08a"), true, -1.0, true)


## The night as a wick from moon to sun, burnt as far as it has gone, with the flame on it. behind
## is the colour of the card it lies on, it cuts the moon to a crescent.
static func wick(item: Control, share: float, sun: Color, behind: Color, zoom: float = 1.0) -> void:
	var pen: Pen = Pen.new(item)
	var middle: float = item.size.y * 0.5 + 4.0 * zoom
	var from: Vector2 = Vector2(36.0 * zoom, middle)
	var to: Vector2 = Vector2(item.size.x - 40.0 * zoom, middle)
	var now: Vector2 = from.lerp(to, clampf(share, 0.0, 1.0))
	pen.draw_line(from, to, Color("0b070b"), 11.0 * zoom, true)
	pen.draw_line(now, to, Color("a58e70"), 6.5 * zoom, true)
	pen.draw_line(from, now, Color("3a2a26"), 6.5 * zoom, true)
	# The twist of the thread: pale where it still waits, glowing where it has burnt.
	var x: float = from.x + 4.0 * zoom
	while x < to.x - 3.0 * zoom:
		var burnt: bool = x < now.x
		var near: float = clampf(1.0 - (now.x - x) / (70.0 * zoom), 0.15, 1.0)
		var color: Color = Color(Palette.EMBER, near) if burnt else Color("5e4a38")
		var slant: Vector2 = Vector2(2.6, -2.8) * zoom
		pen.draw_line(Vector2(x, middle) - slant, Vector2(x, middle) + slant, color, 1.8 * zoom)
		x += 8.0 * zoom
	NightPainter.glow(pen, now, 26.0 * zoom, Color(1.0, 0.6, 0.2, 0.55))
	NightPainter.flat_flame(pen, now + Vector2(0.0, 1.0) * zoom, 25.0 * zoom, Palette.EMBER)
	NightPainter.flat_flame(pen, now + Vector2(0.0, 1.0) * zoom, 15.0 * zoom, Palette.ACCENT_BRIGHT)
	middle = item.size.y * 0.5
	pen.draw_circle(Vector2(14.0 * zoom, middle), 13.0 * zoom, Palette.NIGHT, true, -1.0, true)
	var cut: Vector2 = Vector2(20.0, -4.0) * zoom + Vector2(0.0, middle)
	pen.draw_circle(cut, 11.0 * zoom, behind, true, -1.0, true)
	var at: Vector2 = Vector2(item.size.x - 16.0 * zoom, middle - 3.0 * zoom)
	NightPainter.icon(pen, "dawn", at, 38.0 * zoom, sun)
	pen.flush()


## The horizon of a place in a long window of the bar: the moon goes over it, the sky pales and at
## the end the sun stands on the hills. share is how much of the night has gone. Behind an
## announcement it is veiled, so that the words can be read.
static func horizon(item: Control, place: int, share: float, veiled: bool) -> void:
	var area: Rect2 = Rect2(Vector2(0.0, 9.0), item.size - Vector2(0.0, 20.0))
	if area.size.x < 60.0:
		return
	var pen: Pen = Pen.new(item)
	pen.draw_rect(area.grow(3.0), Color("6d5342"))
	pen.draw_rect(area.grow(1.0), Color("0b070b"))
	var early: float = smoothstep(0.55, 1.0, share)
	var high: Color = JourneyPainter.SKY_HIGH[place].lerp(Color("5b3a5e"), early)
	var low: Color = JourneyPainter.SKY_LOW[place].darkened(0.25)
	low = low.lerp(PlacePainter.SUN_LOW[place].darkened(0.12), early)
	var a: Vector2 = area.position
	var b: Vector2 = area.end
	pen.draw_polygon(
		PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
		PackedColorArray([high, high, low, low])
	)
	for star: int in roundi(area.size.x / 26.0):
		var spot: Vector2 = Vector2(
			fposmod(float(star) * 0.7549, 1.0), 0.08 + 0.5 * fposmod(float(star) * 0.5698, 1.0)
		)
		var seen: float = (0.35 + 0.5 * fposmod(float(star) * 0.27, 1.0)) * (1.0 - early)
		pen.draw_circle(a + spot * area.size, 1.6, Color(0.86, 0.9, 1.0, seen), true, -1.0, true)
	var floor_y: float = b.y
	# The moon crosses the sky and sets, the sun comes up at the other end.
	var moon: Vector2 = Vector2(
		lerpf(a.x + 40.0, b.x - 40.0, share), a.y + 24.0 + 60.0 * pow(absf(share - 0.45) * 1.5, 2.0)
	)
	if moon.y < b.y - 12.0:
		NightPainter.glow(pen, moon, 34.0, Color(0.75, 0.8, 1.0, 0.4))
		pen.draw_circle(moon, 11.0, Color("dfe4ff").darkened(0.3 * early), true, -1.0, true)
		pen.draw_circle(moon + Vector2(5.0, -3.0), 8.6, high.lerp(low, 0.3), true, -1.0, true)
	if early > 0.0:
		var sun: Vector2 = Vector2(b.x - 90.0, lerpf(b.y + 14.0, b.y - 30.0, early))
		NightPainter.glow(pen, sun, 60.0, Color(1.0, 0.7, 0.4, 0.6 * early))
		if sun.y < b.y - 6.0:
			pen.draw_circle(sun, 13.0, Color("ffedc4"), true, -1.0, true)
	for row: int in 2:
		var hills: PackedVector2Array = PackedVector2Array(
			[Vector2(b.x, floor_y), Vector2(a.x, floor_y)]
		)
		for step: int in 25:
			var part: float = float(step) / 24.0
			var bend: float = sin(
				part * (9.0 + 5.0 * float(row)) + float(place) * 1.3 + float(row) * 2.0
			)
			var tall: float = (20.0 - 8.0 * float(row)) + bend * (7.0 - 2.0 * float(row))
			hills.append(Vector2(a.x + part * area.size.x, floor_y - tall))
		pen.draw_colored_polygon(hills, low.darkened(0.5 + 0.22 * float(row)))
	var tint: Color = Color(0.62, 0.6, 0.86).lerp(Color(1.05, 0.95, 0.88), early)
	var foot: Vector2 = Vector2(a.x + area.size.x * 0.3, floor_y - 5.0)
	PictureSheet.draw_land(pen, place, foot, area.size.y * 1.08, tint)
	if veiled:
		pen.draw_rect(area, Color(0.04, 0.03, 0.05, 0.8))
	pen.flush()


## Arrow that points where the wind pushes the light.
static func wind(item: Control, angle: float) -> void:
	var pen: Pen = Pen.new(item)
	var middle: Vector2 = item.size * 0.5
	var way: Vector2 = Vector2.RIGHT.rotated(angle)
	var side: Vector2 = way.orthogonal()
	pen.draw_line(middle - way * 15.0, middle + way * 12.0, Palette.ACCENT, 4.0, true)
	for turn: float in [-1.0, 1.0]:
		var wing: Vector2 = middle + way * 4.0 + side * 9.0 * turn
		pen.draw_line(middle + way * 15.0, wing, Palette.ACCENT, 4.0, true)
	pen.flush()


## Health of the boss. Each fall can only take so much: the marks show the rounds left.
static func boss_bar(item: Control, share: float, bare: bool) -> void:
	var pen: Pen = Pen.new(item)
	var area: Rect2 = Rect2(Vector2(0.0, 4.0), item.size - Vector2(0.0, 8.0))
	pen.draw_rect(area, Color("0b070b"))
	pen.draw_rect(area.grow(-2.0), Color("6d5342"))
	area = area.grow(-4.5)
	pen.draw_rect(area, Color("120c12"))
	var color: Color = Palette.EMBER if bare else Palette.NIGHT
	var a: Vector2 = area.position
	var b: Vector2 = a + Vector2(area.size.x * share, area.size.y)
	if share > 0.0:
		pen.draw_polygon(
			PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
			PackedColorArray(
				[
					color.lightened(0.25),
					color.lightened(0.35),
					color.darkened(0.3),
					color.darkened(0.45)
				]
			)
		)
	var mark: float = 1.0 - NightBoss.ROUND_SHARE
	while mark > 0.0:
		var x: float = a.x + area.size.x * mark
		pen.draw_line(Vector2(x, 2.0), Vector2(x, area.end.y + 3.0), Color("0b070b"), 6.0)
		pen.draw_line(Vector2(x, 2.0), Vector2(x, area.end.y + 3.0), Color("c4924e"), 2.4)
		mark -= NightBoss.ROUND_SHARE
	pen.flush()


static func embers(item: Control) -> void:
	var pen: Pen = Pen.new(item)
	var middle: Vector2 = item.size * 0.5
	NightPainter.icon(pen, "ember", middle, 66.0, Palette.EMBER)
	NightPainter.icon(pen, "ember", middle + Vector2(0.0, -1.0), 46.0, Palette.ACCENT_BRIGHT)
	pen.flush()
