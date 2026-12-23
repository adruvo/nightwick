class_name NightPosts
extends RefCounted
## Draws what belongs to the posts and the lantern gauges: glow and beams, shells in the
## air, the ghost of a post that is being placed and the preview of a march.

## Rings around a boss stand this many collision radii from its centre: outside the body.
const REACH_PER_RADIUS: float = 2.2
## The hint ring around a boss stands this far outside the boss rings.
const HINT_OUTSIDE: float = 16.0
## Middle and half axes of the gauges on the ground.
const GAUGE_AT: Vector2 = Vector2(0.0, 20.0)
const GAUGE: Vector2 = Vector2(62.0, 30.0)
## The gap between the two gauges, radians, and how many steps a full one has.
const GAUGE_GAP: float = 0.36
const GAUGE_STEPS: float = 240.0
## Steps of a whole ring at the foot of a post.
const RING_STEPS: float = 64.0
## Light of what sleeps in the dark.
const COLD: Color = Color(0.62, 0.8, 1.0)
## The dark of the round under it comes in this many steps, each painted once.
const BED_STEPS: float = 16.0

static var _beds: Dictionary[int, ArrayMesh] = {}
static var _hearths: Dictionary[int, ArrayMesh] = {}
static var _moon: ArrayMesh
static var _rails: ArrayMesh
static var _round: ArrayMesh
static var _rings: Dictionary[Vector3i, ArrayMesh] = {}
## The two fills as they were painted last, and what they showed then.
static var _fills: Array[ArrayMesh] = [null, null]
static var _fill_step: PackedInt32Array = [-1, -1]
static var _fill_color: PackedColorArray = [Color.BLACK, Color.BLACK]


## The two gauges lie on the ground around the feet of the keeper: the flame on the left, the
## oil on the right, both empty from the back and their signs stand in front.
static func gauges(ci: Pen, sim: NightSim) -> void:
	var flame_share: float = clampf(sim.flame / maxf(sim.params.flame_max, 1.0), 0.0, 1.0)
	var oil_share: float = clampf(sim.oil / maxf(sim.params.oil_max, 1.0), 0.0, 1.0)
	var flame_color: Color = Palette.negative().lerp(
		Color("ffe9a8"), smoothstep(0.1, 0.6, flame_share)
	)
	var oil_color: Color = Palette.EMBER if sim.flaring else Color("ff9d2e")
	if _rails == null:
		_rails = Pen.stamp(_paint_rails)
	ci.draw_stamp(_rails, Vector2.ZERO)
	_fill(ci, 0, flame_share, flame_color)
	_fill(ci, 1, oil_share, oil_color)
	NightPainter.icon(ci, "flame", GAUGE_AT + Vector2(-13.0, GAUGE.y + 1.0), 21.0, flame_color)
	NightPainter.icon(ci, "oil", GAUGE_AT + Vector2(13.0, GAUGE.y + 1.0), 19.0, oil_color)


static func _paint_rails(pen: Pen) -> void:
	for side: float in [1.0, -1.0]:
		var bow: PackedVector2Array = _bow(side, GAUGE_GAP, 1.0)
		pen.draw_polyline(bow, Color(0.03, 0.02, 0.05, 0.82), 11.0, true)
		pen.draw_polyline(bow, Color(0.36, 0.27, 0.2, 0.9), 8.4, true)
		pen.draw_polyline(bow, Color(0.05, 0.035, 0.07, 1.0), 6.2, true)


## What is left in a gauge. Painted anew only when it shows another picture.
static func _fill(ci: Pen, gauge: int, share: float, color: Color) -> void:
	var step: int = ceili(share * GAUGE_STEPS)
	if step <= GAUGE_STEPS / 100.0:
		return
	if _fill_step[gauge] != step or _fill_color[gauge] != color:
		_fill_step[gauge] = step
		_fill_color[gauge] = color
		_fills[gauge] = Pen.stamp(_paint_fill.bind(gauge, step / GAUGE_STEPS, color))
	ci.draw_stamp(_fills[gauge], Vector2.ZERO)


static func _paint_fill(pen: Pen, gauge: int, share: float, color: Color) -> void:
	var bow: PackedVector2Array = _bow(1.0 if gauge == 0 else -1.0, GAUGE_GAP, share)
	pen.draw_polyline(bow, color.darkened(0.25), 5.4, true)
	pen.draw_polyline(bow, color.lightened(0.15), 2.6, true)


## The ground around the keeper in a great horde: a round of warm light over the bodies, so the
## keeper is found at once. amount is how crowded the night is.
static func clearing(ci: Pen, amount: float) -> void:
	if amount <= 0.0:
		return
	if _round == null:
		_round = Pen.stamp(_paint_round)
	ci.draw_stamp(_round, GAUGE_AT, 1.0, Color(1.0, 1.0, 1.0, amount))


static func _paint_round(pen: Pen) -> void:
	pen.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, GAUGE.y / GAUGE.x))
	pen.draw_circle(Vector2.ZERO, GAUGE.x, Color(0.16, 0.075, 0.03, 0.62), true, -1.0, true)
	pen.draw_arc(Vector2.ZERO, GAUGE.x + 9.0, 0.0, TAU, 48, Color(1.0, 0.8, 0.42, 0.75), 3.4)


## The ground under every post: a dark round over the bodies with a bright rim, the clearer the
## thicker the crowd, so its foot and its state are seen in any horde. Gold burns, cold sleeps.
static func beds(
	ci: Pen, sim: NightSim, shown: PackedVector2Array, held: int, amount: float
) -> void:
	var step: int = roundi(amount * BED_STEPS)
	for index: int in sim.towers.count:
		if index == held:
			continue
		if sim.towers.active[index] == 1:
			if step > 0:
				if not _hearths.has(step):
					_hearths[step] = Pen.stamp(_paint_hearth.bind(float(step) / BED_STEPS))
				ci.draw_stamp(_hearths[step], shown[index] + Vector2(0.0, 8.0))
			continue
		if not _beds.has(step):
			_beds[step] = Pen.stamp(_paint_bed.bind(float(step) / BED_STEPS))
		ci.draw_stamp(_beds[step], shown[index] + Vector2(0.0, 8.0))


static func _paint_hearth(pen: Pen, amount: float) -> void:
	_paint_back(pen, amount)
	pen.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
	pen.draw_circle(Vector2.ZERO, 34.0, Color(0.1, 0.045, 0.015, 0.8 * amount))
	pen.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(0.05, 0.02, 0.01, 0.8 * amount), 8.0)
	pen.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(1.0, 0.76, 0.32, amount), 4.4)


## The dark behind a figure in a crowd: bodies sink into it, the figure stands before it.
static func _paint_back(pen: Pen, amount: float) -> void:
	for step: int in 5:
		var part: float = float(step) / 4.0
		pen.draw_set_transform(Vector2(0.0, -26.0), 0.0, Vector2(1.0, 1.35))
		pen.draw_circle(
			Vector2.ZERO, lerpf(36.0, 20.0, part), Color(0.02, 0.012, 0.03, 0.2 * amount)
		)
	pen.draw_set_transform(Vector2.ZERO)


static func _paint_bed(pen: Pen, amount: float) -> void:
	_paint_back(pen, amount)
	pen.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
	pen.draw_circle(Vector2.ZERO, 34.0, Color(0.03, 0.045, 0.12, 0.72 * amount))
	pen.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(COLD, 0.35 + 0.6 * amount), 4.0)


## A moon over every post that sleeps, above all bodies. The player looks for it to bring the
## light back, so it is there in an empty night too and larger in a thick one.
static func moons(
	ci: Pen, sim: NightSim, shown: PackedVector2Array, held: int, amount: float, time: float
) -> void:
	for index: int in sim.towers.count:
		if index == held or sim.towers.active[index] == 1:
			continue
		if _moon == null:
			_moon = Pen.stamp(_paint_moon)
		var large: float = lerpf(0.85, 1.25, amount)
		var float_up: float = 0.0 if Juice.reduced_motion else 1.6 * sin(time * 2.0 + float(index))
		var head: Vector2 = PostFigures.head(sim.towers.type[index])
		ci.draw_stamp(_moon, shown[index] + head + Vector2(0.0, -23.0 * large + float_up), large)


static func _paint_moon(pen: Pen) -> void:
	var night: Color = Color(0.07, 0.09, 0.22)
	pen.draw_circle(Vector2.ZERO, 13.5, Color(0.02, 0.02, 0.05, 0.9))
	pen.draw_circle(Vector2.ZERO, 11.5, COLD)
	pen.draw_circle(Vector2.ZERO, 9.4, night)
	pen.draw_circle(Vector2.ZERO, 6.4, Color(0.93, 0.97, 1.0))
	pen.draw_circle(Vector2(3.2, -1.8), 5.4, night)


## A bow on the ground from the front to the back on one side, share of the way.
static func _bow(side: float, gap: float, share: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 25:
		var turn: float = PI * 0.5 + side * (gap + (PI - gap * 1.6) * share * float(step) / 24.0)
		points.append(GAUGE_AT + Vector2(cos(turn) * GAUGE.x, sin(turn) * GAUGE.y))
	return points


## A ring on the ground around the foot of a post. share of a full turn.
static func foot_ring(
	ci: Pen, at: Vector2, color: Color, share: float, reach: float = 24.0, wide: float = 2.6
) -> void:
	var key: Vector3i = Vector3i(
		ceili(share * RING_STEPS), roundi(reach * 10.0), roundi(wide * 10.0)
	)
	if key.x <= 0:
		return
	if not _rings.has(key):
		_rings[key] = Pen.stamp(_paint_ring.bind(key.x / RING_STEPS, reach, wide))
	ci.draw_stamp(_rings[key], at, 1.0, color)


static func _paint_ring(pen: Pen, share: float, reach: float, wide: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 33:
		var turn: float = -PI * 0.5 + TAU * share * float(step) / 32.0
		points.append(Vector2(cos(turn) * reach, 8.0 + sin(turn) * reach * 0.55))
	pen.draw_polyline(points, Color.WHITE, wide, true)


## Light on the posts, beams and mortar shells, on the additive layer.
## crowd is how full the night is: a figure in a thick one is seen by its line, not by its light.
static func glow(
	ci: Pen, sim: NightSim, shown: PackedVector2Array, held: int, crowd: float
) -> void:
	var calm: float = 1.0 - 0.55 * crowd
	var towers: NightTowers = sim.towers
	_warmth(ci, sim, shown, held)
	for index: int in towers.count:
		if index == held or towers.active[index] == 0:
			continue
		var at: Vector2 = shown[index]
		var kick: float = clampf(1.0 - towers.since_shot[index] / 0.2, 0.0, 1.0)
		var type: int = towers.type[index]
		var top: Vector2 = at + PostFigures.head(type)
		var own: Color = PostFigures.LIGHTS[clampi(type, 0, PostFigures.LIGHTS.size() - 1)]
		var beat: float = 0.9 + 0.1 * sin(sim.time * 5.0 + float(index) * 2.1)
		NightPainter.glow(
			ci, top, (30.0 + 22.0 * kick) * beat, Color(own, (0.34 + 0.5 * kick) * calm)
		)
		NightPainter.glow(ci, at + Vector2(0.0, 7.0), 34.0, Color(own, (0.16 + 0.2 * kick) * calm))
		# Fresh from a march: the post burns brighter until the rush is over.
		var rush: float = towers.rush[index] / NightTowers.RUSH_SECONDS
		if rush > 0.0:
			foot_ring(ci, at, Color(1.0, 0.8, 0.45, 0.8), rush, 27.0)
		if sim.over:
			# The night is done: no shot hangs in the daylight.
			continue
		if towers.type[index] == TowerTypes.WIRE:
			_wires(ci, sim, shown, index, kick)
		if towers.type[index] == TowerTypes.BEAM and towers.since_shot[index] < 0.16:
			var aim: Vector2 = Vector2(towers.aim_x[index], towers.aim_y[index])
			ci.draw_line(top, aim, Color(1.0, 0.26, 0.06, 0.4), 15.0)
			ci.draw_line(top, aim, Color(1.0, 0.5, 0.16, 0.6), 7.0)
			ci.draw_line(top, aim, Color(1.0, 0.93, 0.75, 0.95), 2.6)
			NightPainter.glow(ci, aim, 26.0, Color(1.0, 0.5, 0.2, 0.8))
		if towers.type[index] == TowerTypes.LENS and towers.since_shot[index] < 0.3:
			var aim: Vector2 = Vector2(towers.aim_x[index], towers.aim_y[index])
			var left_over: float = 1.0 - towers.since_shot[index] / 0.3
			ci.draw_line(top, aim, Color(0.3, 0.8, 0.72, 0.4 * left_over), 30.0 * left_over)
			ci.draw_line(top, aim, Color(0.75, 1.0, 0.92, 0.6 * left_over), 12.0 * left_over)
			ci.draw_line(top, aim, Color(1.0, 1.0, 0.92, left_over), 4.0)
	for index: int in 0 if sim.over else towers.shell_count:
		var turn: float = 1.0 - towers.shell_time[index] / TowerTypes.MORTAR_FLIGHT
		var from: Vector2 = Vector2(towers.shell_from_x[index], towers.shell_from_y[index])
		var to: Vector2 = Vector2(towers.shell_x[index], towers.shell_y[index])
		from += PostFigures.head(TowerTypes.MORTAR)
		# A burning pot with a tail of sparks.
		for spark: int in 6:
			var before: float = maxf(turn - 0.045 * float(spark), 0.0)
			var at: Vector2 = from.lerp(to, before) + Vector2(0.0, -sin(before * PI) * 85.0)
			var left: float = 1.0 - float(spark) / 6.0
			NightPainter.glow(ci, at, 19.0 * left + 3.0, Color(1.0, 0.42 + 0.4 * left, 0.2, left))
		var mark: Color = Color(1.0, 0.5, 0.2, 0.25)
		ci.draw_arc(to, TowerTypes.MORTAR_BLAST * 0.5, 0.0, TAU, 24, mark, 1.5)


## The glowing wires of a post. They sag a little and flare up when something crosses them.
static func _wires(
	ci: Pen, sim: NightSim, shown: PackedVector2Array, index: int, kick: float
) -> void:
	for nth: int in mini(sim.params.wire_ends, 2):
		var end: int = sim.towers.wire_end(sim, index, nth)
		if end < 0:
			return
		var from: Vector2 = shown[index] + PostFigures.head(TowerTypes.WIRE)
		var to: Vector2 = shown[end] + Vector2(0.0, -20.0)
		var wire: PackedVector2Array = PackedVector2Array()
		for step: int in 11:
			var part: float = float(step) / 10.0
			wire.append(from.lerp(to, part) + Vector2(0.0, 11.0 * sin(part * PI)))
		ci.draw_polyline(wire, Color(1.0, 0.36, 0.12, 0.3 + 0.4 * kick), 9.0, true)
		ci.draw_polyline(wire, Color(1.0, 0.78, 0.45, 0.8 + 0.2 * kick), 2.2 + 1.6 * kick, true)


## A thread of warm light between posts that stand close enough to speed each other up.
static func _warmth(ci: Pen, sim: NightSim, shown: PackedVector2Array, held: int) -> void:
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		for other: int in range(index + 1, towers.count):
			if index == held or other == held or not towers.are_close(index, other):
				continue
			if towers.active[index] == 0 or towers.active[other] == 0:
				continue
			thread(ci, shown[index], shown[other])


static func thread(ci: Pen, one: Vector2, other: Vector2) -> void:
	var from: Vector2 = one + Vector2(0.0, 4.0)
	var to: Vector2 = other + Vector2(0.0, 4.0)
	var way: Vector2 = (to - from).normalized() * 15.0
	ci.draw_line(from + way, to - way, Color(1.0, 0.55, 0.2, 0.16), 8.0, true)
	ci.draw_line(from + way, to - way, Color(1.0, 0.78, 0.45, 0.5), 1.8, true)


## The post under the pointer before it is placed or dropped.
static func ghost(ci: Pen, at: Vector2, ok: bool, reach: float) -> void:
	var good: Color = Palette.ACCENT_BRIGHT if ok else Palette.negative()
	foot_ring(ci, at, good, 1.0, 25.0, 3.0)
	if reach > 0.0:
		var segments: int = 28
		for index: int in segments:
			var from: float = TAU * float(index) / float(segments)
			var to: float = from + TAU / float(segments) * 0.6
			ci.draw_arc(at, reach, from, to, 4, Color(good, 0.75), 2.0, true)
	if not ok:
		ci.draw_line(at + Vector2(-9.0, -9.0), at + Vector2(9.0, 9.0), good, 3.0)
		ci.draw_line(at + Vector2(9.0, -9.0), at + Vector2(-9.0, 9.0), good, 3.0)


## Where every post would stand after a march, with a line from where it stands now.
static func march(
	ci: Pen, figures: PostFigures, sim: NightSim, spots: PackedVector2Array, ok: bool
) -> void:
	var color: Color = Palette.ACCENT_BRIGHT if ok else Palette.negative()
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		var from: Vector2 = towers.position(index)
		var to: Vector2 = spots[index]
		if from.distance_to(to) > 16.0:
			var way: Vector2 = (to - from).normalized()
			ci.draw_dashed_line(from + way * 16.0, to - way * 18.0, Color(color, 0.8), 2.4, 9.0)
		figures.add(towers.type[index], to, ok, to, 0.0)
		foot_ring(ci, to, Color(color, 0.9), 1.0)


## Radius of the rings around a boss: just outside its body, so they never cross its face.
static func boss_reach(boss: NightBoss) -> float:
	return EnemyTypes.RADIUS[boss.kind()] * REACH_PER_RADIUS


## Light behind a boss. Drawn under the nightmares: the boss stays an ink silhouette in front
## of it instead of being washed out by it.
static func boss_aura(ci: Pen, boss: NightBoss, time: float) -> void:
	if not boss.is_awake():
		return
	if BossTraces.aura(ci, boss, time):
		return
	var at: Vector2 = boss.position()
	if boss is VastBoss:
		if boss.mood != NightBoss.Mood.BARE:
			NightPainter.glow(ci, at, 190.0, Color(0.4, 0.38, 0.95, 0.2))
			return
		# Choked, the light it swallowed shines out behind it and it stands dark against it.
		var gasp: float = 0.8 + 0.2 * sin(time * 2.3)
		NightPainter.glow(ci, at, 270.0, Color(1.0, 0.58, 0.24, 0.34 * gasp))
		NightPainter.glow(ci, at, 150.0, Color(1.0, 0.8, 0.5, 0.3 * gasp))
		return
	if boss is WeaverBoss and boss.mood == NightBoss.Mood.CIRCLE:
		NightPainter.glow(ci, at, 130.0, Color(0.6, 0.55, 0.9, 0.18))
		return
	if boss is StagBoss and not boss.wants_flare():
		var stag: StagBoss = boss
		_stag_aura(ci, stag, at, time)
		return
	if boss.mood == NightBoss.Mood.BARE:
		var beat: float = 0.6 + 0.4 * sin(time * 7.0)
		NightPainter.glow(ci, at, 150.0, Color(1.0, 0.55, 0.2, 0.34 * beat))
		return
	NightPainter.glow(ci, at, 150.0, Color(0.45, 0.4, 1.0, 0.24))


## Rings around a boss: how much of its shroud is left, and the line of its attack.
static func boss(ci: Pen, boss: NightBoss, time: float) -> void:
	if not boss.is_awake():
		return
	var at: Vector2 = boss.position()
	var reach: float = boss_reach(boss)
	if BossTraces.signs(ci, boss, reach, time):
		return
	if boss is VastBoss and boss.mood != NightBoss.Mood.BARE:
		var vast: VastBoss = boss
		_breath(ci, vast, at, reach, time)
		return
	if boss is WeaverBoss and boss.mood == NightBoss.Mood.CIRCLE:
		# Before it throws its threads it draws them tight.
		if boss.is_diving_soon():
			var tight: float = 0.5 + 0.5 * sin(time * 12.0)
			ci.draw_arc(at, reach - 10.0 * tight, 0.0, TAU, 48, Color(0.85, 0.82, 1.0, 0.7), 3.0)
		return
	if boss is StagBoss and not boss.wants_flare():
		if boss.mood == NightBoss.Mood.BARE:
			ci.draw_arc(at, reach, 0.0, TAU, 48, Color(1.0, 0.78, 0.4, 0.5), 2.5, true)
		return
	if boss.mood == NightBoss.Mood.BARE:
		ci.draw_arc(at, reach, 0.0, TAU, 48, Color(1.0, 0.75, 0.35, 0.5), 2.5, true)
		return
	var left: float = TAU * boss.shroud
	ci.draw_arc(at, reach, 0.0, TAU, 48, Color(0.6, 0.55, 1.0, 0.14), 4.0, true)
	ci.draw_arc(at, reach, -PI * 0.5, left - PI * 0.5, 48, Color(0.72, 0.68, 1.0, 0.8), 4.0, true)
	if boss is StagBoss:
		# Only now it can be filled: the ring calls for the flare.
		var call: float = 0.5 + 0.5 * sin(time * 10.0)
		ci.draw_arc(
			at, reach + 8.0 + 6.0 * call, 0.0, TAU, 48, Color(1.0, 0.8, 0.45, 0.6 * call), 3.0
		)
	if boss.mood == NightBoss.Mood.DIVE or boss.is_diving_soon():
		var blink: float = 0.45 + 0.35 * sin(time * 12.0)
		var way: Vector2 = at.normalized()
		ci.draw_dashed_line(
			way * 50.0, at - way * (reach + 3.0), Color(0.75, 0.6, 1.0, blink), 3.5, 16.0
		)


## The Hollow Stag: a cold breath while it prowls, a lamp on legs once it has light inside.
static func _stag_aura(ci: Pen, stag: StagBoss, at: Vector2, time: float) -> void:
	if stag.mood != NightBoss.Mood.BARE:
		NightPainter.glow(ci, at, 130.0, Color(0.4, 0.7, 0.95, 0.16))
		return
	# Warm, not white: the lamp lights the snow around it, the bones stay readable in front.
	var beat: float = 0.75 + 0.25 * sin(time * 9.0)
	NightPainter.glow(ci, at, 150.0, Color(1.0, 0.46, 0.12, 0.4 * beat))
	if stag.pinned:
		return
	# Sparks of the stolen light trail behind it.
	for spark: int in 7:
		var behind: float = stag.angle - 0.07 * float(spark + 1) * stag.heading()
		var off: Vector2 = Vector2.RIGHT.rotated(behind) * at.length()
		NightPainter.glow(ci, off, 24.0 - 3.0 * float(spark), Color(1.0, 0.6, 0.26, 0.3))


## Threads of the weaver: from its body to every post that is tied, and turns around the post.
static func threads(ci: Pen, sim: NightSim, shown: PackedVector2Array, time: float) -> void:
	if sim.boss == null or not sim.boss is WeaverBoss:
		return
	var from: Vector2 = sim.boss.position()
	for index: int in sim.towers.count:
		if sim.towers.tied[index] == 0:
			continue
		var at: Vector2 = shown[index] + Vector2(0.0, -4.0)
		var way: Vector2 = at - from
		var side: Vector2 = way.normalized().orthogonal()
		for strand: int in 2:
			var thread_line: PackedVector2Array = PackedVector2Array()
			for step: int in 13:
				var part: float = float(step) / 12.0
				var shiver: float = sin(time * 17.0 + part * 9.0 + float(strand) * 2.0) * 2.4
				var bow: float = (float(strand) - 0.5) * 22.0 * sin(part * PI)
				thread_line.append(from + way * part + side * (bow + shiver * sin(part * PI)))
			ci.draw_polyline(thread_line, Color(0.1, 0.08, 0.18, 0.7), 5.0, true)
			ci.draw_polyline(thread_line, Color(0.88, 0.86, 1.0, 0.9), 1.8, true)
		for loop: int in 4:
			var y: float = 6.0 - 7.0 * float(loop)
			ci.draw_line(
				at + Vector2(-13.0, y * 1.6),
				at + Vector2(13.0, y * 1.6 - 5.0),
				Color(0.88, 0.86, 1.0),
				2.2,
				true
			)
		foot_ring(ci, shown[index], Color(0.88, 0.86, 1.0, 0.8), 1.0)


## The Night breathes in: light runs from the lantern into it and a ring closes. Only a closed
## ring calls for the backdraft, the same ring stands around the lantern.
static func _breath(ci: Pen, vast: VastBoss, at: Vector2, reach: float, time: float) -> void:
	if vast.mood != NightBoss.Mood.DIVE:
		if vast.is_diving_soon():
			var blink: float = 0.5 + 0.5 * sin(time * 11.0)
			ci.draw_arc(at, reach, 0.0, TAU, 56, Color(0.75, 0.75, 1.0, 0.25 + 0.5 * blink), 4.0)
		return
	var drawn: float = minf(vast.breath / VastBoss.FULL_AT, 1.0)
	var now: bool = vast.wants_pulse()
	var side: Vector2 = at.normalized().orthogonal()
	for spark: int in 18:
		var part: float = fposmod(time * 0.9 + float(spark) * 0.382, 1.0)
		var wide: float = (float((spark * 7) % 11) - 5.0) * 15.0 * (1.0 - part * 0.7)
		var mote: Vector2 = at * (0.12 + 0.88 * part * part) + side * wide
		NightPainter.glow(ci, mote, 20.0 - 9.0 * part, Color(1.0, 0.72, 0.36, 0.75))
	var beat: float = 0.6 + 0.4 * sin(time * 16.0)
	var ring: Color = Color(1.0, 0.86, 0.55, beat) if now else Color(0.75, 0.75, 1.0, 0.9)
	for where: Vector3 in [Vector3(at.x, at.y, reach), Vector3(0.0, 0.0, 62.0)]:
		var middle: Vector2 = Vector2(where.x, where.y)
		ci.draw_arc(middle, where.z, 0.0, TAU, 56, Color(0.6, 0.6, 1.0, 0.2), 5.0, true)
		ci.draw_arc(
			middle, where.z, -PI * 0.5, TAU * drawn - PI * 0.5, 56, ring, 8.0 if now else 5.0, true
		)
