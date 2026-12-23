class_name NightEffects
extends RefCounted
## Short effects of a night: sparks, puffs and blasts in one MultiMesh, bolts, and the marks of
## a backdraft, a surge and a turn of the front with their age. The view draws the marks.

enum { PUFF, SPARK, BLAST, BITE, GLINT, SHARD, SHOCK, FLASH }

## How far from the middle of a boss its sparks start.
const BURST_BODY: float = 80.0
## Seconds between two marks of a bite.
const BITE_EVERY: float = 0.22

## Bodies from this radius on die with a shock ring.
const HEAVY_BODY: float = 17.0

const COUNT: int = 1024
const SURGE_SECONDS: float = 3.5

var bolts: NightBolts = NightBolts.new()
var pulse_age: float = 2.0
var bite_age: float = 0.0
var pulse_reach: float = 200.0
var surge_age: float = SURGE_SECONDS
var surge_angle: float = 0.0
var turn_age: float = NightSigns.SECONDS
var turn_angle: float = 0.0

var _mesh: MultiMesh
var _next: int = 0
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(mesh: MultiMesh) -> void:
	_mesh = mesh
	_mesh.visible_instance_count = COUNT
	_rng.seed = 7
	clear()


func clear() -> void:
	bolts.clear()
	pulse_age = 2.0
	surge_age = SURGE_SECONDS
	turn_age = NightSigns.SECONDS
	for index: int in COUNT:
		_mesh.set_instance_custom_data(index, Color(-1.0, 0.0, 0.0, 0.0))


func step(delta: float) -> void:
	_time += delta
	pulse_age += delta / 0.55
	bite_age += delta
	surge_age += delta
	turn_age += delta
	bolts.step(delta)


## A spot on the body of a boss, seen from its middle.
func _near_boss() -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * BURST_BODY


## Where the ring of a backdraft runs now, as ground_light.gdshaderinc draws it, -1 without one.
func ring_at() -> float:
	return pulse_reach * (0.15 + 0.85 * sqrt(pulse_age)) if pulse_age < 1.0 else -1.0


func spawn(kind: int, at: Vector2, size: float) -> void:
	_mesh.set_instance_transform_2d(_next, Transform2D(0.0, at))
	_mesh.set_instance_custom_data(_next, Color(_time, float(kind), _rng.randf(), size))
	_next = (_next + 1) % COUNT


## Turns the events of the last sim step into effects. Call after every step. posts are
## the places where the view shows the posts now.
func consume(night: NightSim, posts: PackedVector2Array) -> void:
	var kills: PackedFloat32Array = night.ev_kills
	var heavy: bool = kills.size() > 24
	for index: int in range(0, kills.size(), 3):
		var at: Vector2 = Vector2(kills[index], kills[index + 1])
		var type: int = int(kills[index + 2])
		if type == EnemyTypes.NIGHT:
			# Its end has a picture of its own, NightFall, that bursts a moment later.
			continue
		var body: float = EnemyTypes.RADIUS[type]
		# Many at once would add up to one white blot: then only every third one puffs.
		var shown: bool = not heavy or index % 9 == 0
		if shown:
			spawn(FLASH, at, body * 3.4)
			spawn(PUFF, at, body * 4.5)
		if not heavy or type >= EnemyTypes.HULK:
			# The body bursts into hot slivers, more of them the larger it was.
			for shard: int in 3 + int(body / 7.0):
				spawn(SHARD, at, 10.0 + body * 0.55)
			for spark: int in 2:
				spawn(SPARK, at, 9.0 + body * 0.3)
		if shown and body >= HEAVY_BODY:
			spawn(SHOCK, at, body * (7.0 if EnemyTypes.IS_BOSS[type] == 1 else 4.2))
	var towers: NightTowers = night.towers
	for tower: int in towers.ev_shots:
		var from: Vector2 = towers.position(tower)
		match towers.type[tower]:
			TowerTypes.SPARK:
				bolts.zap(
					from + PostFigures.head(TowerTypes.SPARK),
					Vector2(towers.aim_x[tower], towers.aim_y[tower])
				)
			TowerTypes.BELL, TowerTypes.HORN:
				bolts.ring(from, towers.reach(night, tower))
			TowerTypes.WIRE:
				spawn(SPARK, Vector2(towers.aim_x[tower], towers.aim_y[tower]), 14.0)
			TowerTypes.LENS:
				spawn(BLAST, Vector2(towers.aim_x[tower], towers.aim_y[tower]), 54.0)
	var jumps: PackedFloat32Array = towers.ev_jumps
	for index: int in range(0, jumps.size(), 4):
		bolts.zap(
			Vector2(jumps[index], jumps[index + 1]), Vector2(jumps[index + 2], jumps[index + 3])
		)
	_show_tricks(night, posts)
	var blasts: PackedFloat32Array = towers.ev_blasts
	for index: int in range(0, blasts.size(), 2):
		var at: Vector2 = Vector2(blasts[index], blasts[index + 1])
		spawn(BLAST, at, TowerTypes.MORTAR_BLAST * 2.3)
		for spark: int in 5:
			spawn(SPARK, at, 14.0)
	if night.ev_bite > 0.0 and bite_age > BITE_EVERY:
		# Bites come in every step of a bad moment: one mark at a time leaves the keeper in sight.
		bite_age = 0.0
		spawn(BITE, Vector2(0.0, 6.0), 110.0 + minf(night.ev_bite, 4.0) * 10.0)
	if night.embers.ev_collected > 0.0:
		spawn(GLINT, Vector2(0.0, -44.0), 50.0)
	if night.ev_pulse or night.ev_rekindled:
		pulse_age = 0.0
		pulse_reach = night.light * 1.15
	if night.ev_front and night.time > 1.0:
		turn_age = 0.0
		turn_angle = night.ev_front_angle
	if night.ev_surge:
		surge_age = 0.0
		surge_angle = night.ev_surge_angle


## What the place, the oaths and the moth did in this step.
func _show_tricks(night: NightSim, posts: PackedVector2Array) -> void:
	for index: int in night.terrain.ev_kindled:
		var stone: Vector3 = night.terrain.stones[index]
		var at: Vector2 = Vector2(stone.x, stone.y)
		bolts.ring(at, Terrain.KINDLED_RADIUS)
		for spark: int in 10:
			spawn(SPARK, at + Vector2(0.0, -20.0), 16.0)
	if night.towers.ev_marched:
		for index: int in night.towers.count:
			spawn(PUFF, posts[index], 46.0)
	if night.embers.ev_burst:
		pulse_age = 0.0
		pulse_reach = night.light * NightEmbers.BURST_REACH
	for landed: Vector3 in night.finds.ev_landed:
		bolts.ring(Vector2(landed.x, landed.y), landed.z)
		spawn(PUFF, Vector2(landed.x, landed.y), 70.0)
	if night.ev_flashover or night.finds.ev_burst:
		var way: Vector2 = Vector2.RIGHT.rotated(night.aim_angle)
		for step: int in range(1, 6):
			spawn(BLAST, way * night.light * 0.32 * float(step), 60.0 + 26.0 * float(step))
	if night.boss == null:
		return
	if night.boss.ev_dead and not (night.boss is VastBoss):
		boss_burst(night.boss.position(), 1.0)
	elif night.boss.ev_bare:
		# It happens every few seconds of the fight: a burst, but not a flash over the whole body.
		boss_burst(night.boss.position(), 0.6)


## A boss that changes its phase or falls: two rings and a burst, a flash only when it falls.
## scale makes it larger.
func boss_burst(at: Vector2, scale: float) -> void:
	if scale >= 1.0:
		spawn(FLASH, at, 130.0 * scale)
	spawn(SHOCK, at, 380.0 * scale)
	spawn(SHOCK, at, 620.0 * scale)
	# All from one point they would add up to a white sun: they fly off the whole body.
	for spark: int in int(24.0 * scale):
		spawn(SPARK, at + _near_boss(), 26.0 * scale)
	for shard: int in int(18.0 * scale):
		spawn(SHARD, at + _near_boss(), 40.0 * scale)
	spawn(PUFF, at, 300.0 * scale)
