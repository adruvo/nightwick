class_name NightSigns
extends RefCounted
## The signs the dark gives before something happens: the arc of a surge and the eyes that
## open on the side the horde turns to. Drawn on the additive layer of NightView.

## The eyes stay until the horde has turned.
const SECONDS: float = SpawnDirector.FRONT_WARN
## Screen border the eyes stay away from: the lanes of the HUD at the sides.
const MARGIN: Vector2 = Vector2(NightHud.LANE + NightHud.BORDER + 70.0, 70.0)


## Cold arc at the edge of the light on the side a surge comes from.
static func surge(ci: Pen, away: float, angle: float, age: float, seconds: float) -> void:
	var fade: float = 1.0 - age / seconds
	var blink: float = 0.55 + 0.45 * sin(age * 14.0)
	var color: Color = Color(0.56, 0.6, 1.0, fade * blink)
	ci.draw_arc(Vector2.ZERO, away, angle - 0.4, angle + 0.4, 24, color, 4.0, true)
	var forward: Vector2 = Vector2.RIGHT.rotated(angle)
	var side: Vector2 = forward.orthogonal()
	for step: int in 3:
		var tip: Vector2 = forward * (away + 16.0 + float(step) * 16.0)
		var wing: Vector2 = forward * 11.0
		ci.draw_line(tip + wing + side * 11.0, tip, color, 3.5, true)
		ci.draw_line(tip + wing - side * 11.0, tip, color, 3.5, true)


## Two cold eyes open in the dark where the horde will come from next. room is half of the
## screen without the HUD: the eyes must never hide behind the tray or the ember purse.
static func turn(ci: Pen, edge: float, angle: float, age: float, room: Vector2) -> void:
	var open: float = clampf(age * 3.0, 0.0, 1.0)
	var fade: float = open * clampf((SECONDS - age) * 2.0, 0.0, 1.0)
	var forward: Vector2 = Vector2.RIGHT.rotated(angle)
	var away: float = edge
	if absf(forward.x) > 0.001:
		away = minf(away, room.x / absf(forward.x))
	if absf(forward.y) > 0.001:
		away = minf(away, room.y / absf(forward.y))
	var middle: Vector2 = forward * away
	var pulse: float = 0.75 + 0.25 * sin(age * 9.0)
	NightPainter.glow(ci, middle, 74.0, Color(0.36, 0.36, 1.0, 0.4 * fade * pulse))
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = middle + Vector2(19.0 * side, 0.0)
		var lid: PackedVector2Array = PackedVector2Array()
		for step: int in 13:
			var at: float = TAU * float(step) / 12.0
			var point: Vector2 = Vector2(cos(at) * 14.0, sin(at) * 7.5 * open)
			lid.append(eye + point.rotated(0.32 * side))
		ci.draw_colored_polygon(lid, Color(0.62, 0.7, 1.0, 0.95 * fade))
		ci.draw_polyline(lid, Color(0.62, 0.7, 1.0, 0.95 * fade), 2.0, true)
		NightPainter.glow(ci, eye, 26.0, Color(0.5, 0.6, 1.0, 0.7 * fade * pulse))
