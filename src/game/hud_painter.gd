class_name HudPainter
extends RefCounted
## Small pictures of the interface: the wick of the night, the wind, the boss, the purse.


## The night as a wick from moon to sun, burnt as far as it has gone. behind is the colour of
## the card it lies on, it cuts the moon to a crescent.
static func wick(item: Control, share: float, sun: Color, behind: Color, zoom: float = 1.0) -> void:
	var pen: Pen = Pen.new(item)
	var middle: float = item.size.y * 0.5
	var from: Vector2 = Vector2(34.0 * zoom, middle)
	var to: Vector2 = Vector2(item.size.x - 36.0 * zoom, middle)
	var now: Vector2 = from.lerp(to, clampf(share, 0.0, 1.0))
	pen.draw_line(from, to, Palette.OUTLINE, 8.0 * zoom, true)
	pen.draw_line(from, now, Palette.NIGHT.lerp(Palette.ACCENT, share), 8.0 * zoom, true)
	pen.draw_circle(now, 10.0 * zoom, Palette.ACCENT_BRIGHT, true, -1.0, true)
	pen.draw_circle(Vector2(14.0 * zoom, middle), 12.0 * zoom, Palette.NIGHT, true, -1.0, true)
	var cut: Vector2 = Vector2(19.0, -4.0) * zoom + Vector2(0.0, middle)
	pen.draw_circle(cut, 10.0 * zoom, behind, true, -1.0, true)
	var at: Vector2 = Vector2(item.size.x - 14.0 * zoom, middle - 3.0 * zoom)
	NightPainter.icon(pen, "dawn", at, 32.0 * zoom, sun)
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
	pen.draw_rect(area, Color(Palette.BACKGROUND_DEEP, 0.8))
	var left: Rect2 = Rect2(area.position, Vector2(area.size.x * share, area.size.y))
	pen.draw_rect(left, Palette.EMBER if bare else Palette.NIGHT)
	var mark: float = 1.0 - NightBoss.ROUND_SHARE
	while mark > 0.0:
		var x: float = area.size.x * mark
		pen.draw_line(Vector2(x, 4.0), Vector2(x, area.end.y), Palette.BACKGROUND_DEEP, 3.0)
		mark -= NightBoss.ROUND_SHARE
	pen.draw_rect(area, Palette.OUTLINE_BRIGHT, false, 2.0)
	pen.flush()


static func embers(item: Control) -> void:
	var pen: Pen = Pen.new(item)
	var middle: Vector2 = item.size * 0.5
	NightPainter.icon(pen, "ember", middle, 40.0, Palette.EMBER)
	NightPainter.icon(pen, "ember", middle + Vector2(0.0, -1.0), 27.0, Palette.ACCENT_BRIGHT)
	pen.flush()
