class_name NightTowers
extends RefCounted
## Towers of one night: where they stand, when they fire and what they hit. A tower works
## only while it stands inside the light and only sees nightmares inside the light.

const MAX_TOWERS: int = 12
const RETRY_SECONDS: float = 0.08
const MAX_SHELLS: int = 32
## Share of the light edge a restored post keeps to.
const RESTORE_EDGE: float = 0.92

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


func _init() -> void:
	type.resize(MAX_TOWERS)
	x.resize(MAX_TOWERS)
	y.resize(MAX_TOWERS)
	cooldown.resize(MAX_TOWERS)
	active.resize(MAX_TOWERS)
	aim_x.resize(MAX_TOWERS)
	aim_y.resize(MAX_TOWERS)
	since_shot.resize(MAX_TOWERS)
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
	if at.length() < nearest(sim) or not sim.is_point_lit(at.x, at.y):
		return false
	for index: int in count:
		if index == ignore:
			continue
		if at.distance_to(Vector2(x[index], y[index])) < TowerTypes.MIN_SPACING:
			return false
	return true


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
	count += 1
	return index


## Puts a saved post back. When tonight's light does not reach its old place, it stands as
## far out on the same side as the light allows.
func restore(sim: NightSim, tower_type: int, at: Vector2) -> int:
	var spot: Vector2 = at
	var away: float = at.length()
	if away > 1.0:
		var close: float = nearest(sim) + 1.0
		var edge: float = maxf(sim.light_towards(at.x, at.y) * RESTORE_EDGE, close)
		spot = at / away * clampf(away, close, edge)
	for step: int in 12:
		var turn: float = float((step + 1) / 2) * (0.3 if step % 2 == 0 else -0.3)
		var index: int = place(sim, tower_type, spot.rotated(turn))
		if index >= 0:
			return index
	return -1


func move(sim: NightSim, index: int, at: Vector2) -> bool:
	if index < 0 or index >= count or not can_place(sim, type[index], at, index):
		return false
	x[index] = at.x
	y[index] = at.y
	cooldown[index] = TowerTypes.SETUP_SECONDS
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
	return TowerTypes.RANGE[type[index]] * sim.params.range_mult


## Layout as x, y, type triples, for the save file.
func layout() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for index: int in count:
		result.append(Vector3(x[index], y[index], float(type[index])))
	return result


func step(sim: NightSim) -> void:
	ev_shots.clear()
	ev_blasts.clear()
	var dt: float = sim.dt
	for index: int in count:
		since_shot[index] += dt
		var lit: bool = sim.is_point_lit(x[index], y[index], 2.0)
		active[index] = 1 if lit else 0
		if not lit:
			continue
		# A post inside the flare cone works faster.
		var haste: float = 1.0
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
	var best: int = -1
	var best_score: float = INF
	for enemy: int in sim.e_count:
		if sim.e_lit[enemy] == 0 or sim.e_hp[enemy] <= 0.0:
			continue
		var to_lantern: float = sim.e_dist[enemy]
		var dx: float = sim.e_x[enemy] - tower_x
		var dy: float = sim.e_y[enemy] - tower_y
		var squared: float = dx * dx + dy * dy
		if squared > range_squared:
			continue
		var score: float = to_lantern
		if mode == 1:
			score = squared
		elif mode == 2:
			score = -to_lantern
		if score < best_score:
			best_score = score
			best = enemy
	return best


func _fire_spark(sim: NightSim, index: int) -> bool:
	var target: int = _target(sim, index, 0)
	if target < 0:
		return false
	aim_x[index] = sim.e_x[target]
	aim_y[index] = sim.e_y[target]
	sim.damage(target, TowerTypes.DAMAGE[TowerTypes.SPARK] * sim.params.damage_mult)
	return true


func _fire_bell(sim: NightSim, index: int) -> bool:
	var tower_x: float = x[index]
	var tower_y: float = y[index]
	var range_squared: float = reach(sim, index) ** 2
	var slowed: int = 0
	for enemy: int in sim.e_count:
		var dx: float = sim.e_x[enemy] - tower_x
		var dy: float = sim.e_y[enemy] - tower_y
		if dx * dx + dy * dy <= range_squared:
			sim.e_slow[enemy] = TowerTypes.BELL_SECONDS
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
	for enemy: int in sim.e_count:
		if sim.e_lit[enemy] == 0:
			continue
		var ex: float = sim.e_x[enemy] - tower_x
		var ey: float = sim.e_y[enemy] - tower_y
		var along: float = ex * dx + ey * dy
		if along < 0.0 or along > range_now:
			continue
		var across: float = absf(ex * dy - ey * dx)
		if across <= TowerTypes.BEAM_WIDTH + EnemyTypes.RADIUS[sim.e_type[enemy]] * 0.5:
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
	for enemy: int in sim.e_count:
		var dx: float = sim.e_x[enemy] - at_x
		var dy: float = sim.e_y[enemy] - at_y
		if dx * dx + dy * dy <= blast_squared:
			sim.damage(enemy, amount)
