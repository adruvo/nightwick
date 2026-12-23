class_name BossTraces
extends RefCounted
## What the Fifth Stone and the Last Ship leave on the ground, and the signs around them. The
## furrow, the shadow and the wake lie under the horde, the signs shine over it.

const EARTH: Color = Color(0.035, 0.02, 0.03)
const CLOD: Color = Color(0.3, 0.22, 0.18)
const FOAM: Color = Color(0.62, 0.86, 0.9)
const COURSE: Color = Color(0.95, 0.42, 0.3)
const FURROW: float = 25.0
## The keel of the ship under its middle, its size far out above the lantern, and where
## it begins to be smaller and is that far out.
const KEEL: float = 92.0
const FAR_SIZE: float = 0.68
const FAR_FROM: float = 60.0
const FAR_OUT: float = 165.0
## Tongues of fire between two stones.
const FIRES: float = 13.0


## Under the horde.
static func ground(ci: Pen, boss: NightBoss, time: float) -> void:
	if not boss.is_awake():
		return
	if boss is StoneBoss:
		_furrow(ci, boss as StoneBoss)
	elif boss is ShipBoss:
		_wake(ci, boss as ShipBoss, time)


## The path it dragged itself along, and where it will fall.
static func _furrow(ci: Pen, stone: StoneBoss) -> void:
	var way: Vector2 = Vector2.RIGHT.rotated(stone.angle)
	var side: Vector2 = way.orthogonal()
	var near: float = stone.position().length()
	var keep: float = stone.form() if stone.gait == StoneBoss.Gait.SINK else 1.0
	var length: float = stone.from - near
	var foot: Vector2 = Vector2(0.0, 34.0)
	if length > 6.0:
		var dark: Color = Color(EARTH, 0.72 * keep)
		var gone: Color = Color(EARTH, 0.0)
		var here: Vector2 = way * (near + 6.0) + foot
		var there: Vector2 = way * (stone.from + 26.0) + foot
		ci.draw_polygon(
			PackedVector2Array(
				[
					here - side * FURROW,
					here + side * FURROW,
					there + side * FURROW * 0.7,
					there - side * FURROW * 0.7
				]
			),
			PackedColorArray([dark, dark, gone, gone])
		)
		var clods: int = int(length / 15.0)
		for clod: int in clods:
			var part: float = (float(clod) + 0.5) / float(clods)
			var roll: float = fposmod(sin(float(clod) * 37.3) * 917.0, 1.0)
			var out: float = FURROW * (0.95 + 0.35 * roll) * (1.0 if clod % 2 == 0 else -1.0)
			var at: Vector2 = here.lerp(there, part) + side * out
			var tone: Color = Color(CLOD, 0.75 * keep * (1.0 - part * 0.8))
			ci.draw_circle(at, 3.0 + 4.0 * roll, tone)
	var lean: float = stone.lean()
	if stone.mood != NightBoss.Mood.DIVE:
		return
	# Its shadow creeps over the flame.
	ci.draw_set_transform(way * near * (1.0 - 0.85 * lean) + foot * 0.6, 0.0, Vector2(1.0, 0.6))
	ci.draw_circle(Vector2.ZERO, 34.0 + 34.0 * lean, Color(0.01, 0.0, 0.02, 0.35 + 0.35 * lean))
	ci.draw_set_transform(Vector2.ZERO)


## How large a boss is drawn: the ship is smaller when it is far out behind the lantern, so that its
## masts stay in the picture and it grows when it comes.
static func far_size(boss: NightBoss) -> float:
	if not boss is ShipBoss:
		return 1.0
	return lerpf(1.0, FAR_SIZE, smoothstep(FAR_FROM, FAR_OUT, -boss.position().y))


## Its middle in the picture: a small one stands on the same keel.
static func seat(boss: NightBoss) -> Vector2:
	return boss.position() + Vector2(0.0, KEEL * (1.0 - far_size(boss)))


## Foam at the bow and along the side, and the course of its run.
static func _wake(ci: Pen, ship: ShipBoss, time: float) -> void:
	var at: Vector2 = ship.position() + Vector2(0.0, KEEL)
	var far: float = far_size(ship)
	var beat: float = time * 1.6
	var aground: bool = ship.mood == NightBoss.Mood.BARE
	for ring: int in 3:
		var part: float = fposmod(beat * 0.22 + float(ring) / 3.0, 1.0)
		var tone: Color = Color(FOAM, 0.34 * (1.0 - part) * smoothstep(0.0, 0.2, part))
		ci.draw_set_transform(at, 0.0, Vector2(1.0, 0.26) * far)
		ci.draw_arc(Vector2.ZERO, 122.0 + 46.0 * part, 0.0, TAU, 40, tone, 7.0 - 3.0 * part)
	ci.draw_set_transform(Vector2.ZERO)
	if aground:
		return
	if ship.mood == NightBoss.Mood.DIVE or ship.is_diving_soon():
		_course(ci, ship, time)


## The line of its run: a dark lane with a hot edge, right through the flame.
static func _course(ci: Pen, ship: ShipBoss, time: float) -> void:
	var way: Vector2 = Vector2.RIGHT.rotated(ship.angle)
	var side: Vector2 = way.orthogonal() * 30.0
	var from: Vector2 = way * NightBoss.FARTHEST
	var to: Vector2 = way * 30.0
	var dark: Color = Color(0.02, 0.05, 0.09, 0.4)
	ci.draw_colored_polygon(
		PackedVector2Array([from - side, from + side, to + side * 0.8, to - side * 0.8]), dark
	)
	var step: float = 34.0
	var slide: float = 0.0 if Juice.reduced_motion else fposmod(time * 46.0, step)
	var far: float = NightBoss.FARTHEST - slide
	while far > 52.0:
		# Arrows that run ahead of it.
		var tip: Vector2 = way * (far - 13.0)
		var tone: Color = Color(COURSE, 0.75 * clampf((far - 40.0) / 60.0, 0.0, 1.0))
		ci.draw_line(way * far + side * 0.6, tip, tone, 3.6)
		ci.draw_line(way * far - side * 0.6, tip, tone, 3.6)
		far -= step


## Light behind them, under the nightmares. True when it was one of these two.
static func aura(ci: Pen, boss: NightBoss, time: float) -> bool:
	var at: Vector2 = boss.position()
	if boss is StoneBoss:
		var stone: StoneBoss = boss
		if boss.mood == NightBoss.Mood.BARE:
			var beat: float = 0.85 + 0.15 * sin(time * 4.0)
			NightPainter.glow(ci, at, 175.0, Color(1.0, 0.5, 0.18, 0.36 * beat))
		else:
			var heat: float = 1.0 - boss.shroud
			NightPainter.glow(ci, at, 110.0, Color(1.0, 0.45, 0.16, 0.34 * heat * stone.form()))
			NightPainter.glow(ci, at, 130.0, Color(0.42, 0.42, 0.85, 0.16 * stone.form()))
		return true
	if boss is ShipBoss:
		at = seat(boss)
		var ship: ShipBoss = boss
		var warm: float = 1.0 - boss.shroud
		NightPainter.glow(ci, at, 230.0, Color(0.24, 0.62, 0.7, 0.2 * (1.0 - warm)))
		NightPainter.glow(ci, at, 210.0, Color(1.0, 0.56, 0.24, 0.3 * warm))
		if ship.in_beam:
			NightPainter.glow(ci, at + Vector2(0.0, 20.0), 170.0, Color(1.0, 0.82, 0.5, 0.2))
		return true
	return false


## Signs over the horde. True when it was one of these two.
static func signs(ci: Pen, boss: NightBoss, reach: float, time: float) -> bool:
	if boss is StoneBoss:
		_stone_signs(ci, boss as StoneBoss, reach, time)
		return true
	if boss is ShipBoss:
		_ship_signs(ci, boss as ShipBoss, reach)
		return true
	return false


## How hot it is, once the light reaches it.
static func _stone_signs(ci: Pen, stone: StoneBoss, reach: float, time: float) -> void:
	var at: Vector2 = stone.position()
	if stone.is_closing():
		_ring_of_fire(ci, stone.closed(), time)
		return
	if stone.mood == NightBoss.Mood.BARE:
		ci.draw_arc(at, reach, 0.0, TAU, 48, Color(1.0, 0.75, 0.35, 0.5), 2.5, true)
		return
	if stone.gait != StoneBoss.Gait.WALK or not stone.wants_flare():
		return
	var left: float = TAU * stone.shroud
	ci.draw_arc(at, reach, 0.0, TAU, 48, Color(0.6, 0.55, 1.0, 0.14), 4.0, true)
	ci.draw_arc(at, reach, -PI * 0.5, left - PI * 0.5, 48, Color(0.72, 0.68, 1.0, 0.8), 4.0, true)
	if stone.mood == NightBoss.Mood.DIVE:
		var call: float = 0.5 + 0.5 * sin(time * 6.0)
		var tone: Color = Color(COURSE, 0.35 + 0.5 * call)
		ci.draw_arc(at, reach + 9.0, 0.0, TAU, 48, tone, 3.5)


## The four old stones answer: fire runs from each to the next until the ring is closed.
static func _ring_of_fire(ci: Pen, closed: float, time: float) -> void:
	var stones: PackedVector3Array = Places.STONES_AT
	for index: int in stones.size():
		var part: float = clampf(closed - float(index + 1), 0.0, 1.0)
		if closed < float(index + 1):
			return
		var from: Vector2 = Vector2(stones[index].x, stones[index].y)
		var next: Vector3 = stones[(index + 1) % stones.size()]
		NightPainter.glow(ci, from, 90.0, Color(1.0, 0.5, 0.16, 0.5))
		_flame(ci, from + Vector2(0.0, -34.0), 58.0, time + float(index))
		var turn: float = angle_difference(from.angle(), Vector2(next.x, next.y).angle())
		var steps: int = int(FIRES * part)
		for step: int in range(1, steps):
			var share: float = float(step) / FIRES
			var far: float = lerpf(from.length(), Vector2(next.x, next.y).length(), share)
			var at: Vector2 = Vector2.RIGHT.rotated(from.angle() + turn * share) * far
			if step % 3 == 0:
				NightPainter.glow(ci, at, 46.0, Color(1.0, 0.42, 0.12, 0.34))
			var high: float = 26.0 + 9.0 * sin(float(step * 7 + index))
			_flame(ci, at, high, time + float(step) * 0.7)


## A tongue of fire that stands at a place.
static func _flame(ci: Pen, foot: Vector2, high: float, time: float) -> void:
	var lick: float = high * (0.9 + 0.1 * sin(time * 9.0))
	var bend: float = high * 0.14 * sin(time * 5.0)
	var wide: float = high * 0.24
	for layer: int in 2:
		var part: float = 1.0 - 0.45 * float(layer)
		var color: Color = Color(1.0, 0.36, 0.08, 0.8) if layer == 0 else Color(1.0, 0.8, 0.4, 0.85)
		ci.draw_fan(
			PackedVector2Array(
				[
					foot + Vector2(0.0, wide * 0.4 * part),
					foot + Vector2(-wide * part, -wide * 0.4 * part),
					foot + Vector2(-wide * 0.6 * part + bend * 0.4, -lick * 0.5 * part),
					foot + Vector2(bend, -lick * part),
					foot + Vector2(wide * 0.6 * part + bend * 0.4, -lick * 0.45 * part),
					foot + Vector2(wide * part, -wide * 0.4 * part)
				]
			),
			color
		)


## One mark for each lantern: the player counts them.
static func _ship_signs(ci: Pen, ship: ShipBoss, reach: float) -> void:
	var far: float = far_size(ship)
	var at: Vector2 = seat(ship)
	reach *= far
	if ship.mood == NightBoss.Mood.BARE:
		ci.draw_arc(at, reach, 0.0, TAU, 56, Color(1.0, 0.75, 0.35, 0.5), 2.5, true)
		return
	var lit: float = (1.0 - ship.shroud) * float(ShipBoss.LANTERNS)
	var wide: float = PI * 0.17
	for lantern: int in ShipBoss.LANTERNS:
		var middle: float = PI * 0.5 - (float(lantern) - 2.0) * (wide + 0.07)
		var from: float = middle + wide * 0.5
		ci.draw_arc(at, reach, from, from - wide, 10, Color(0.5, 0.8, 0.85, 0.3), 5.0, true)
		var part: float = clampf(lit - float(lantern), 0.0, 1.0)
		if part > 0.0:
			var tone: Color = Color(1.0, 0.76, 0.38, 0.95)
			ci.draw_arc(at, reach, from, from - wide * part, 10, tone, 5.0, true)
