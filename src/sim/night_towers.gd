class_name NightTowers
extends RefCounted
## Towers of one night: where they stand, when they fire and what they hit. A tower works
## only while it stands inside the light and only sees nightmares inside the light.

const MAX_TOWERS: int = 12
const RETRY_SECONDS: float = 0.08
const MAX_SHELLS: int = 32
## Share of the light edge a restored post keeps to.
const RESTORE_EDGE: float = 0.92
## Seconds between two marches, and how long fresh posts stay quick after a move.
const MARCH_WAIT: float = 1.5
const FRESH_SECONDS: float = 5.0
const RUSH_SECONDS: float = 8.0
## Extra speed of a post that arrived with a march, for FRESH_SECONDS.
const MARCH_RUSH: float = 1.5
## Least angle between two posts of a march, and from how many posts on one keeps the rear.
const MARCH_GAP: float = 0.6
const GUARD_FROM: int = 3
## Posts this close keep each other warm: every lit neighbour makes a post this much faster.
## A ring around the flame never gets it, posts that stand together on one side do.
const WARM_REACH: float = 125.0
const WARM_HASTE: float = 0.4
const WARM_MOST: int = 2
## The draught of the gorge fans every post that stands at the end it blows to.
const DRAUGHT_HASTE: float = 1.2
## Sparks jump this far.
const JUMP_REACH: float = 95.0
const JUMP_SHARE: float = 1.0

var count: int = 0
var type: PackedInt32Array = PackedInt32Array()
var x: PackedFloat32Array = PackedFloat32Array()
var y: PackedFloat32Array = PackedFloat32Array()
var cooldown: PackedFloat32Array = PackedFloat32Array()
## False while the tower stands in the dark.
var active: PackedByteArray = PackedByteArray()
## Where the tower last aimed, for drawing.
var aim_x: PackedFloat32Array = PackedFloat32Array()
var aim_y: PackedFloat32Array = PackedFloat32Array()
## Seconds since the last shot, for recoil and the beam.
var since_shot: PackedFloat32Array = PackedFloat32Array()

## Seconds the post still works faster after it was moved.
var fresh: PackedFloat32Array = PackedFloat32Array()
## Seconds the post still works faster because it arrived with a march.
var rush: PackedFloat32Array = PackedFloat32Array()
var march_wait: float = 0.0
## How many neighbours keep the post warm, up to WARM_MOST.
var warm: PackedInt32Array = PackedInt32Array()

var shell_count: int = 0
var shell_x: PackedFloat32Array = PackedFloat32Array()
var shell_y: PackedFloat32Array = PackedFloat32Array()
var shell_from_x: PackedFloat32Array = PackedFloat32Array()
var shell_from_y: PackedFloat32Array = PackedFloat32Array()
var shell_time: PackedFloat32Array = PackedFloat32Array()

var shots_fired: int = 0
## Events of the last step: tower index per shot, x and y per mortar blast.
var ev_shots: PackedInt32Array = PackedInt32Array()
var ev_blasts: PackedFloat32Array = PackedFloat32Array()
## Spark jumps: from x, from y, to x, to y.
var ev_jumps: PackedFloat32Array = PackedFloat32Array()
var ev_marched: bool = false

## Filled by _plan_march: where each post would stand.
var _spots: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	type.resize(MAX_TOWERS)
	x.resize(MAX_TOWERS)
	y.resize(MAX_TOWERS)
	cooldown.resize(MAX_TOWERS)
	active.resize(MAX_TOWERS)
	aim_x.resize(MAX_TOWERS)
	aim_y.resize(MAX_TOWERS)
	since_shot.resize(MAX_TOWERS)
	fresh.resize(MAX_TOWERS)
	rush.resize(MAX_TOWERS)
	warm.resize(MAX_TOWERS)
	_spots.resize(MAX_TOWERS)
	shell_x.resize(MAX_SHELLS)
	shell_y.resize(MAX_SHELLS)
	shell_from_x.resize(MAX_SHELLS)
	shell_from_y.resize(MAX_SHELLS)
	shell_time.resize(MAX_SHELLS)


func slots_free(sim: NightSim) -> int:
	return maxi(mini(sim.params.tower_slots, MAX_TOWERS) - count, 0)


## True when no post stands on the half of the light the horde presses on now.
func side_is_empty(sim: NightSim) -> bool:
	var way: Vector2 = Vector2.RIGHT.rotated(sim.director.front_angle)
	for index: int in count:
		if way.dot(position(index)) > 0.0:
			return false
	return true


## Inside this distance the glare of the lantern blinds a post.
func nearest(sim: NightSim) -> float:
	return sim.params.light_radius * TowerTypes.GLARE


## True when a tower of the type may stand at the position. ignore is a tower index that
## does not count for spacing (the one being moved).
func can_place(sim: NightSim, tower_type: int, at: Vector2, ignore: int = -1) -> bool:
	if tower_type < 0 or tower_type >= TowerTypes.COUNT:
		return false
	if not sim.params.tower_unlocked[tower_type]:
		return false
	if ignore < 0 and slots_free(sim) <= 0:
		return false
	if ignore >= 0 and sim.params.rooted:
		return false
	if not is_ground(sim, at):
		return false
	for index: int in count:
		if index == ignore:
			continue
		if at.distance_to(Vector2(x[index], y[index])) < TowerTypes.MIN_SPACING:
			return false
	return true


## True when the spot is lit, outside of the glare and carries a post.
func is_ground(sim: NightSim, at: Vector2) -> bool:
	if at.length() < nearest(sim) or not sim.is_point_lit(at.x, at.y):
		return false
	return sim.terrain.can_stand(at)


## Returns the new tower index, or -1 when it cannot stand there.
func place(sim: NightSim, tower_type: int, at: Vector2) -> int:
	if not can_place(sim, tower_type, at):
		return -1
	var index: int = count
	type[index] = tower_type
	x[index] = at.x
	y[index] = at.y
	cooldown[index] = TowerTypes.SETUP_SECONDS
	active[index] = 1
	aim_x[index] = at.x * 2.0
	aim_y[index] = at.y * 2.0
	since_shot[index] = 10.0
	fresh[index] = 0.0
	rush[index] = 0.0
	count += 1
	return index


## Puts a saved post back. When tonight's light or ground does not allow its old place, it
## stands as close to it as it can.
func restore(sim: NightSim, tower_type: int, at: Vector2) -> int:
	if tower_type < 0 or tower_type >= TowerTypes.COUNT or slots_free(sim) <= 0:
		return -1
	var taken: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		taken.append(position(index))
	var spot: Vector2 = free_spot(sim, at, taken)
	return place(sim, tower_type, spot) if spot != Vector2.ZERO else -1


## The free spot closest to a wish: pulled into the light on the same side first, then
## further and further around. ZERO when there is none.
func free_spot(sim: NightSim, wish: Vector2, taken: PackedVector2Array) -> Vector2:
	var away: float = wish.length()
	if away < 1.0:
		return Vector2.ZERO
	var close: float = nearest(sim) + 2.0
	var edge: float = maxf(sim.light_towards(wish.x, wish.y) * RESTORE_EDGE, close)
	var start: Vector2 = wish / away * clampf(away, close, edge)
	if _is_free(sim, start, taken):
		return start
	for ring: int in range(1, 18):
		var gap: float = float(ring) * 13.0
		for step: int in 12:
			# Alternates left and right, starting from the spot towards the lantern's side.
			var turn: float = float((step + 1) / 2) * (1.0 if step % 2 == 0 else -1.0)
			var at: Vector2 = start + start.orthogonal().normalized().rotated(turn * 0.52) * gap
			if _is_free(sim, at, taken):
				return at
	return Vector2.ZERO


func _is_free(sim: NightSim, at: Vector2, taken: PackedVector2Array) -> bool:
	if not is_ground(sim, at):
		return false
	for other: Vector2 in taken:
		if at.distance_to(other) < TowerTypes.MIN_SPACING:
			return false
	return true


func move(sim: NightSim, index: int, at: Vector2) -> bool:
	if index < 0 or index >= count or not can_place(sim, type[index], at, index):
		return false
	x[index] = at.x
	y[index] = at.y
	cooldown[index] = TowerTypes.SETUP_SECONDS
	if sim.params.march_haste > 0.0:
		cooldown[index] = 0.0
		fresh[index] = FRESH_SECONDS
	return true


func can_march(sim: NightSim) -> bool:
	if count == 0 or march_wait > 0.0 or sim.params.rooted:
		return false
	return sim.oil >= sim.params.march_oil


## Where the posts would stand after a march to a side: gathered in an arc, in the order
## they stand now, each on the closest free ground. The returned array is reused.
func plan_march(sim: NightSim, angle: float) -> PackedVector2Array:
	var order: Array[int] = []
	for index: int in count:
		order.append(index)
	var facing: float = sim.terrain.snap(angle)
	order.sort_custom(
		func(a: int, b: int) -> bool:
			return (
				angle_difference(facing, atan2(y[a], x[a]))
				< angle_difference(facing, atan2(y[b], x[b]))
			)
	)
	var taken: PackedVector2Array = PackedVector2Array()
	var edge: float = maxf(sim.light * sim.base_at(facing) * 0.62, nearest(sim) + 4.0)
	var gap: float = maxf(TowerTypes.MIN_SPACING * 1.12 / edge, MARCH_GAP)
	# From the third post on the one that stands farthest away keeps the rear, so a single
	# straggler from behind does not cost the night.
	var guard: int = -1
	if count >= GUARD_FROM:
		var away: float = INF
		for index: int in count:
			var along: float = cos(angle_difference(facing, atan2(y[index], x[index])))
			if along < away:
				away = along
				guard = index
		order.erase(guard)
		order.append(guard)
	var ranks: int = count - 1 if guard >= 0 else count
	for slot: int in count:
		var index: int = order[slot]
		var turn: float = (float(slot) - float(ranks - 1) * 0.5) * gap
		if index == guard:
			turn = PI
		var spot: Vector2 = free_spot(sim, Vector2.RIGHT.rotated(facing + turn) * edge, taken)
		if spot == Vector2.ZERO:
			spot = position(index)
		taken.append(spot)
		_spots[index] = spot
	return _spots


## Every post walks to one side at once. Costs oil, and all of them are silent while they
## set up. Returns false when it is not possible now.
func march(sim: NightSim, angle: float) -> bool:
	if not can_march(sim):
		return false
	plan_march(sim, angle)
	for index: int in count:
		x[index] = _spots[index].x
		y[index] = _spots[index].y
		cooldown[index] = sim.params.march_setup
		rush[index] = RUSH_SECONDS
		if sim.params.march_haste > 0.0:
			cooldown[index] = 0.0
			fresh[index] = FRESH_SECONDS
	sim.oil -= sim.params.march_oil
	march_wait = MARCH_WAIT
	ev_marched = true
	return true


func remove(index: int) -> bool:
	if index < 0 or index >= count:
		return false
	for next: int in range(index, count - 1):
		type[next] = type[next + 1]
		x[next] = x[next + 1]
		y[next] = y[next + 1]
		cooldown[next] = cooldown[next + 1]
		active[next] = active[next + 1]
		aim_x[next] = aim_x[next + 1]
		aim_y[next] = aim_y[next + 1]
		since_shot[next] = since_shot[next + 1]
		fresh[next] = fresh[next + 1]
		rush[next] = rush[next + 1]
	count -= 1
	return true


## Index of the tower under a point, -1 when none.
func at(point: Vector2, reach: float = 26.0) -> int:
	var best: int = -1
	var best_distance: float = reach
	for index: int in count:
		var distance: float = point.distance_to(Vector2(x[index], y[index]))
		if distance <= best_distance:
			best = index
			best_distance = distance
	return best


func position(index: int) -> Vector2:
	return Vector2(x[index], y[index])


func reach(sim: NightSim, index: int) -> float:
	var far: float = reach_of(sim, type[index])
	if rush[index] > 0.0 and sim.params.march_haste > 0.0:
		# With the oath of the march a post that just moved looks over the mist.
		far /= sim.terrain.sight
	return far


## Reach of a kind of post on this ground.
static func reach_of(sim: NightSim, tower_type: int) -> float:
	return TowerTypes.RANGE[tower_type] * sim.params.range_mult * sim.terrain.sight


## Layout as x, y, type triples, for the save file.
func layout() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for index: int in count:
		result.append(Vector3(x[index], y[index], float(type[index])))
	return result


func step(sim: NightSim) -> void:
	ev_shots.clear()
	ev_blasts.clear()
	ev_jumps.clear()
	var dt: float = sim.dt
	march_wait = maxf(march_wait - dt, 0.0)
	_share_warmth()
	for index: int in count:
		since_shot[index] += dt
		var lit: bool = sim.is_point_lit(x[index], y[index], 2.0)
		active[index] = 1 if lit else 0
		if not lit:
			# With a light of its own it stays awake and sees what is close.
			if sim.params.own_light <= 0.0:
				continue
			active[index] = 1
		# A post inside the flare cone works faster.
		var haste: float = 1.0
		if fresh[index] > 0.0:
			fresh[index] -= dt
			haste += sim.params.march_haste
		if rush[index] > 0.0:
			rush[index] -= dt
			haste += MARCH_RUSH
		haste += float(warm[index]) * WARM_HASTE
		if sim.terrain.draught > 0.0 and sim.base_at(atan2(y[index], x[index])) > 1.0:
			haste += DRAUGHT_HASTE
		if sim.flaring:
			var glare: float = sim.flare_at(atan2(y[index], x[index]))
			haste += sim.params.flare_power * NightSim.FLARE_HASTE * glare
		cooldown[index] -= dt * haste
		if cooldown[index] > 0.0:
			continue
		if _fire(sim, index):
			var tower_type: int = type[index]
			cooldown[index] = TowerTypes.INTERVAL[tower_type] / sim.params.rate_mult
			since_shot[index] = 0.0
			shots_fired += 1
			ev_shots.append(index)
		else:
			cooldown[index] = RETRY_SECONDS
	_step_shells(sim)


func _share_warmth() -> void:
	for index: int in count:
		warm[index] = 0
	for index: int in count:
		for other: int in range(index + 1, count):
			if not are_close(index, other):
				continue
			warm[index] = mini(warm[index] + active[other], WARM_MOST)
			warm[other] = mini(warm[other] + active[index], WARM_MOST)


## True when two posts stand close enough to keep each other warm.
func are_close(index: int, other: int) -> bool:
	var dx: float = x[index] - x[other]
	var dy: float = y[index] - y[other]
	return dx * dx + dy * dy <= WARM_REACH * WARM_REACH


func _fire(sim: NightSim, index: int) -> bool:
	match type[index]:
		TowerTypes.SPARK:
			return _fire_spark(sim, index)
		TowerTypes.BELL:
			return _fire_bell(sim, index)
		TowerTypes.BEAM:
			return _fire_beam(sim, index)
		TowerTypes.MORTAR:
			return _fire_mortar(sim, index)
	return false


## Lit nightmare in reach chosen by a score. mode 0: closest to the lantern, 1: closest to
## the tower, 2: farthest from the lantern.
func _target(sim: NightSim, index: int, mode: int) -> int:
	var tower_x: float = x[index]
	var tower_y: float = y[index]
	var range_squared: float = reach(sim, index) ** 2
	var own_squared: float = range_squared * sim.params.own_light * sim.params.own_light
	var best: int = -1
	var best_score: float = INF
	var hps: PackedFloat32Array = sim.e_hp
	var lits: PackedByteArray = sim.e_lit
	var dists: PackedFloat32Array = sim.e_dist
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	for enemy: int in sim.e_count:
		if hps[enemy] <= 0.0:
			continue
		if lits[enemy] == 0 and own_squared <= 0.0:
			continue
		var to_lantern: float = dists[enemy]
		var dx: float = xs[enemy] - tower_x
		var dy: float = ys[enemy] - tower_y
		var squared: float = dx * dx + dy * dy
		if squared > range_squared or (lits[enemy] == 0 and squared > own_squared):
			continue
		if lits[enemy] == 0 and types[enemy] == EnemyTypes.MOTH:
			continue
		var score: float = to_lantern
		if mode == 1:
			score = squared
		elif mode == 2:
			score = -to_lantern
		if types[enemy] == EnemyTypes.MOTH:
			# It is bare for a few seconds only: every post in reach turns to it.
			score = -INF
		if score < best_score or best < 0:
			best_score = score
			best = enemy
	return best


func _fire_spark(sim: NightSim, index: int) -> bool:
	var target: int = _target(sim, index, 0)
	if target < 0:
		return false
	aim_x[index] = sim.e_x[target]
	aim_y[index] = sim.e_y[target]
	var amount: float = TowerTypes.DAMAGE[TowerTypes.SPARK] * sim.params.damage_mult
	sim.damage(target, amount)
	var from: int = target
	for jump: int in sim.params.spark_jumps:
		amount *= JUMP_SHARE
		from = _jump(sim, target, from, amount)
		if from < 0:
			break
	return true


## The spark leaps on to the closest other nightmare. Returns it, -1 when none is near.
func _jump(sim: NightSim, first: int, from: int, amount: float) -> int:
	var best: int = -1
	var best_squared: float = JUMP_REACH * JUMP_REACH
	var from_x: float = sim.e_x[from]
	var from_y: float = sim.e_y[from]
	var hps: PackedFloat32Array = sim.e_hp
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	for enemy: int in sim.e_count:
		if enemy == from or enemy == first or hps[enemy] <= 0.0:
			continue
		var dx: float = xs[enemy] - from_x
		var dy: float = ys[enemy] - from_y
		var squared: float = dx * dx + dy * dy
		if squared < best_squared and types[enemy] != EnemyTypes.MOTH:
			best = enemy
			best_squared = squared
	if best < 0:
		return -1
	ev_jumps.append(from_x)
	ev_jumps.append(from_y)
	ev_jumps.append(sim.e_x[best])
	ev_jumps.append(sim.e_y[best])
	sim.damage(best, amount)
	return best


func _fire_bell(sim: NightSim, index: int) -> bool:
	var tower_x: float = x[index]
	var tower_y: float = y[index]
	var range_squared: float = reach(sim, index) ** 2
	var slowed: int = 0
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var slows: PackedFloat32Array = sim.e_slow
	for enemy: int in sim.e_count:
		var dx: float = xs[enemy] - tower_x
		var dy: float = ys[enemy] - tower_y
		if dx * dx + dy * dy <= range_squared:
			slows[enemy] = TowerTypes.BELL_SECONDS
			slowed += 1
	return slowed > 0


func _fire_beam(sim: NightSim, index: int) -> bool:
	var target: int = _target(sim, index, 1)
	if target < 0:
		return false
	var tower_x: float = x[index]
	var tower_y: float = y[index]
	var dx: float = sim.e_x[target] - tower_x
	var dy: float = sim.e_y[target] - tower_y
	var length: float = sqrt(dx * dx + dy * dy)
	if length < 0.001:
		return false
	dx /= length
	dy /= length
	var range_now: float = reach(sim, index)
	aim_x[index] = tower_x + dx * range_now
	aim_y[index] = tower_y + dy * range_now
	var amount: float = TowerTypes.DAMAGE[TowerTypes.BEAM] * sim.params.damage_mult
	var lits: PackedByteArray = sim.e_lit
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	for enemy: int in sim.e_count:
		if lits[enemy] == 0:
			continue
		var ex: float = xs[enemy] - tower_x
		var ey: float = ys[enemy] - tower_y
		var along: float = ex * dx + ey * dy
		if along < 0.0 or along > range_now:
			continue
		var across: float = absf(ex * dy - ey * dx)
		if across <= TowerTypes.BEAM_WIDTH + EnemyTypes.RADIUS[types[enemy]] * 0.5:
			sim.damage(enemy, amount)
	return true


func _fire_mortar(sim: NightSim, index: int) -> bool:
	if shell_count >= MAX_SHELLS:
		return false
	var target: int = _target(sim, index, 2)
	if target < 0:
		return false
	# Lead the target: it keeps walking to the lantern while the shell flies.
	var lead: float = sim.e_speed[target] * TowerTypes.MORTAR_FLIGHT
	var distance: float = maxf(sim.e_dist[target], 0.001)
	var scale: float = maxf(distance - lead, 0.0) / distance
	aim_x[index] = sim.e_x[target] * scale
	aim_y[index] = sim.e_y[target] * scale
	shell_x[shell_count] = aim_x[index]
	shell_y[shell_count] = aim_y[index]
	shell_from_x[shell_count] = x[index]
	shell_from_y[shell_count] = y[index]
	shell_time[shell_count] = TowerTypes.MORTAR_FLIGHT
	shell_count += 1
	return true


func _step_shells(sim: NightSim) -> void:
	var index: int = shell_count - 1
	while index >= 0:
		shell_time[index] -= sim.dt
		if shell_time[index] <= 0.0:
			_blast(sim, shell_x[index], shell_y[index])
			var last: int = shell_count - 1
			shell_x[index] = shell_x[last]
			shell_y[index] = shell_y[last]
			shell_from_x[index] = shell_from_x[last]
			shell_from_y[index] = shell_from_y[last]
			shell_time[index] = shell_time[last]
			shell_count = last
		index -= 1


func _blast(sim: NightSim, at_x: float, at_y: float) -> void:
	ev_blasts.append(at_x)
	ev_blasts.append(at_y)
	var amount: float = TowerTypes.DAMAGE[TowerTypes.MORTAR] * sim.params.damage_mult
	var blast_squared: float = TowerTypes.MORTAR_BLAST * TowerTypes.MORTAR_BLAST
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	for enemy: int in sim.e_count:
		var dx: float = xs[enemy] - at_x
		var dy: float = ys[enemy] - at_y
		if dx * dx + dy * dy <= blast_squared:
			sim.damage(enemy, amount)
