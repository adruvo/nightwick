class_name NightTraces
extends RefCounted
## What the night leaves on the ground around the posts: cracks in the ice, posts that were
## put out, burning tracks and cinders. Called by NightView.

const CRACK: Color = Color("d8f2ff")
const WATER: Color = Color("04121f")
const MARKS_APART: float = 230.0
## The glass of the lighthouse is painted anew in so many steps from the night to the day.
const DAY_STEPS: float = 24.0

static var _lens: ArrayMesh
static var _lens_day: int = -1


## Cracks grow under a post that stands too long on the ice, then it sinks.
static func ice(ci: Pen, sim: NightSim, shown: PackedVector2Array) -> void:
	var towers: NightTowers = sim.towers
	var first: float = Places.ICE_CRACKS / Places.ICE_SINKS
	for index: int in towers.count:
		var sunk: float = towers.sunk(sim, index)
		if sunk < first:
			continue
		var grown: float = (sunk - first) / (1.0 - first)
		var at: Vector2 = shown[index] + Vector2(0.0, 6.0)
		if sunk >= 1.0:
			ci.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
			ci.draw_circle(Vector2.ZERO, 25.0, CRACK)
			ci.draw_circle(Vector2.ZERO, 21.0, WATER)
			ci.draw_set_transform(Vector2.ZERO)
		for arm: int in 7:
			var angle: float = TAU * float(arm) / 7.0 + float(index)
			var from: Vector2 = at
			var length: float = (16.0 + 9.0 * float((arm * 5 + index) % 3)) * (0.4 + grown)
			for part: int in 2:
				var bend: float = 0.45 if (arm + part) % 2 == 0 else -0.45
				var way: Vector2 = Vector2.RIGHT.rotated(angle + bend * float(part))
				var to: Vector2 = from + Vector2(way.x, way.y * 0.7) * length
				ci.draw_line(from, to, Color(CRACK, 0.5 + 0.5 * grown), 2.6 - float(part), true)
				from = to


## A thin thread of smoke over every post that a snuffer put out.
static func smoke(ci: Pen, sim: NightSim, shown: PackedVector2Array, time: float) -> void:
	for index: int in sim.towers.count:
		var left: float = sim.towers.snuffed[index]
		if left <= 0.0:
			continue
		var at: Vector2 = shown[index] + PostFigures.head(sim.towers.type[index])
		var thread: PackedVector2Array = PackedVector2Array()
		for step: int in 9:
			var up: float = float(step) * 5.0
			thread.append(at + Vector2(sin(time * 2.4 + up * 0.14) * up * 0.16, -up))
		ci.draw_polyline(thread, Color(0.72, 0.76, 0.86, 0.7), 2.4, true)
		var share: float = TAU * (1.0 - left / EnemyTypes.SNUFF_SECONDS)
		var ring: Color = Color(0.62, 0.95, 0.82, 0.8)
		NightPosts.foot_ring(ci, shown[index], ring, share / TAU)


## The old glass of the lighthouse: a bow of cut lenses that turns with the beam.
static func lens(ci: Pen, terrain: Terrain, day: float) -> void:
	if not terrain.has_beam:
		return
	var step: int = roundi(day * DAY_STEPS)
	if _lens == null or step != _lens_day:
		_lens_day = step
		_lens = Pen.stamp(_paint_lens.bind(float(step) / DAY_STEPS))
	ci.draw_stamp(_lens, Vector2.ZERO, 1.0, Color.WHITE, terrain.beam_angle)


static func _paint_lens(pen: Pen, day: float) -> void:
	var brass: Color = Color("8a6a3c").lerp(Color("e8c890"), day * 0.5)
	for rib: int in 9:
		var off: float = (float(rib) - 4.0) / 4.0 * Places.BEAM_HALF * 0.92
		var way: Vector2 = Vector2.RIGHT.rotated(off)
		var bright: float = 1.0 - absf(float(rib) - 4.0) / 6.0
		var glass: Color = Color(1.0, 0.86, 0.6, 0.35 + 0.5 * bright)
		pen.draw_line(way * 53.0, way * 61.0, glass, 10.0, true)
		pen.draw_line(way * 51.0, way * 63.0, brass, 2.0, true)
	for ring: float in [51.0, 63.0]:
		pen.draw_arc(Vector2.ZERO, ring, -Places.BEAM_HALF, Places.BEAM_HALF, 30, brass, 2.6, true)


## Waymarks of the last hill. They come towards the lantern and fall behind.
static func waymarks(ci: Pen, terrain: Terrain, walked: float, light: float, day: float) -> void:
	if not terrain.walks:
		return
	var first: int = int(floorf((walked - 760.0) / MARKS_APART))
	for mark: int in range(first, first + 7):
		var x: float = float(mark) * MARKS_APART - walked
		var side: float = 1.0 if posmod(mark, 2) == 0 else -1.0
		var foot: Vector2 = Vector2(x, side * (84.0 + 10.0 * float(posmod(mark, 3))))
		var lit: float = clampf(1.2 - foot.length() / maxf(light, 1.0), 0.0, 1.0)
		var tone: Color = Color("24222e").lerp(Color("b59877"), maxf(lit, day))
		var lean: float = float(posmod(mark * 5, 7) - 3) * 0.9
		ci.draw_set_transform(foot, 0.0, Vector2(1.0, 0.45))
		ci.draw_circle(Vector2.ZERO, 15.0, Color(0.0, 0.0, 0.0, 0.45))
		ci.draw_set_transform(Vector2.ZERO)
		var body: PackedVector2Array = PackedVector2Array(
			[
				foot + Vector2(-10.0, 3.0),
				foot + Vector2(-8.0 + lean, -34.0),
				foot + Vector2(lean, -42.0),
				foot + Vector2(8.0 + lean, -33.0),
				foot + Vector2(10.0, 3.0),
			]
		)
		ci.draw_colored_polygon(body, tone)
		ci.draw_line(body[2], body[3], tone.lightened(0.25), 2.4, true)
		ci.draw_line(body[3], body[4], tone.darkened(0.35), 3.4, true)
		# The sign of the road: a small flame that points the way up.
		var sign_at: Vector2 = foot + Vector2(lean * 0.6, -19.0)
		ci.draw_line(
			sign_at - Vector2(5.0, 0.0), sign_at + Vector2(5.0, 0.0), tone.darkened(0.6), 2.2
		)
		ci.draw_line(
			sign_at + Vector2(1.0, -4.0), sign_at + Vector2(5.0, 0.0), tone.darkened(0.6), 2.2
		)
		ci.draw_line(
			sign_at + Vector2(1.0, 4.0), sign_at + Vector2(5.0, 0.0), tone.darkened(0.6), 2.2
		)


## Fire in the tracks of posts and where a shell fell, on the additive layer: embers in the ground
## with low red tongues. In a great horde they burn lower still, a post is never taken for a fire.
static func fires(ci: Pen, fires_now: NightFires, time: float, crowd: float) -> void:
	var low: float = 1.0 - 0.45 * crowd
	for index: int in fires_now.count:
		var at: Vector2 = Vector2(fires_now.x[index], fires_now.y[index])
		var left: float = clampf(fires_now.left[index] / 1.5, 0.0, 1.0)
		var beat: float = 0.85 + 0.15 * sin(time * 9.0 + float(index) * 2.0)
		NightPainter.glow(ci, at, NightFires.REACH, Color(1.0, 0.22, 0.06, 0.5 * left * beat * low))
		for tongue: int in 6:
			var angle: float = TAU * float(tongue) / 6.0 + float(index)
			var foot: Vector2 = at + Vector2(cos(angle) * 23.0, sin(angle) * 15.0)
			var high: float = (12.0 + 3.0 * sin(time * 5.0 + float(tongue) * 1.9)) * left * low
			var lean: float = 3.0 * sin(time * 6.0 + float(tongue))
			_tongue(ci, foot, Vector2(lean, -high), Color(1.0, 0.26, 0.06, 0.6 * left))
			_tongue(ci, foot, Vector2(lean, -high) * 0.55, Color(1.0, 0.5, 0.18, 0.6 * left * low))


## One flame: round at the foot, a thin bent tip.
static func _tongue(ci: Pen, foot: Vector2, tip: Vector2, color: Color) -> void:
	var wide: float = absf(tip.y) * 0.32
	(
		ci
		. draw_fan(
			PackedVector2Array(
				[
					foot + Vector2(0.0, wide * 0.5),
					foot + Vector2(-wide, -wide * 0.4),
					foot + Vector2(-wide * 0.6, tip.y * 0.5),
					foot + tip,
					foot + Vector2(wide * 0.75, tip.y * 0.4),
					foot + Vector2(wide, -wide * 0.4),
				]
			),
			color
		)
	)
