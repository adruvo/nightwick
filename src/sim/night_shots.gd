class_name NightShots
extends RefCounted
## The shooting half of the posts: what each kind of post aims at and what its shot does.
## NightTowers decides where posts stand and when they fire.

const MAX_TOWERS: int = 12
const MAX_SHELLS: int = 32
## Sparks jump this far.
const JUMP_REACH: float = 95.0
const JUMP_SHARE: float = 1.0
## Half the radius of the largest body: a line burns what it touches this far from its edge.
const WIDEST: float = 30.0
## Posts closer than one unit (squared) stand on the same spot.
const SAME_SPOT: float = 1.0

var count: int = 0
var type: PackedInt32Array = PackedInt32Array()
var x: PackedFloat32Array = PackedFloat32Array()
var y: PackedFloat32Array = PackedFloat32Array()
## Where the tower last aimed, for drawing.
var aim_x: PackedFloat32Array = PackedFloat32Array()
var aim_y: PackedFloat32Array = PackedFloat32Array()
## Seconds since the last shot, for recoil and the beam.
var since_shot: PackedFloat32Array = PackedFloat32Array()
## Seconds the post still works faster because it arrived with a march.
var rush: PackedFloat32Array = PackedFloat32Array()
## Seconds the post still hits harder after it walked.
var keen: PackedFloat32Array = PackedFloat32Array()

var shell_count: int = 0
var shell_x: PackedFloat32Array = PackedFloat32Array()
var shell_y: PackedFloat32Array = PackedFloat32Array()
var shell_from_x: PackedFloat32Array = PackedFloat32Array()
var shell_from_y: PackedFloat32Array = PackedFloat32Array()
var shell_time: PackedFloat32Array = PackedFloat32Array()

## Events of the last step: tower index per shot, x and y per mortar blast.
var ev_shots: PackedInt32Array = PackedInt32Array()
var ev_blasts: PackedFloat32Array = PackedFloat32Array()
## Spark jumps: from x, from y, to x, to y.
var ev_jumps: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	type.resize(MAX_TOWERS)
	x.resize(MAX_TOWERS)
	y.resize(MAX_TOWERS)
	aim_x.resize(MAX_TOWERS)
	aim_y.resize(MAX_TOWERS)
	since_shot.resize(MAX_TOWERS)
	rush.resize(MAX_TOWERS)
	keen.resize(MAX_TOWERS)
	shell_x.resize(MAX_SHELLS)
	shell_y.resize(MAX_SHELLS)
	shell_from_x.resize(MAX_SHELLS)
	shell_from_y.resize(MAX_SHELLS)
	shell_time.resize(MAX_SHELLS)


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


func _fire(sim: NightSim, index: int) -> bool:
	var hit: bool = false
	match type[index]:
		TowerTypes.SPARK:
			hit = _fire_spark(sim, index)
		TowerTypes.BELL:
			hit = _fire_bell(sim, index)
		TowerTypes.BEAM:
			hit = _fire_beam(sim, index)
		TowerTypes.MORTAR:
			hit = _fire_mortar(sim, index)
		TowerTypes.LENS:
			hit = _fire_lens(sim, index)
		TowerTypes.HORN:
			hit = _fire_horn(sim, index)
		TowerTypes.TORCH:
			hit = _fire_torch(sim, index)
		TowerTypes.WIRE:
			hit = _fire_wire(sim, index)
	return hit


## A shot that flies from a point. The shield of a shieldback stops what comes from ahead.
func _strike(sim: NightSim, index: int, amount: float, from_x: float, from_y: float) -> void:
	if sim.e_type[index] != EnemyTypes.SHELL or not is_shielded(sim, index, from_x, from_y):
		sim.damage(index, amount)
		return
	sim.damage(index, amount * EnemyTypes.SHELL_LEAK)
	sim.e_hit[index] = 0.35


## True when the point lies ahead of a shieldback on its way to the flame.
static func is_shielded(sim: NightSim, index: int, from_x: float, from_y: float) -> bool:
	if sim.e_stun[index] > 0.0:
		return false
	var dx: float = from_x - sim.e_x[index]
	var dy: float = from_y - sim.e_y[index]
	var away: float = sqrt(dx * dx + dy * dy) * maxf(sim.e_dist[index], 0.001)
	return -(dx * sim.e_x[index] + dy * sim.e_y[index]) > EnemyTypes.SHELL_AHEAD * away


## Lit nightmare in reach chosen by a score. mode 0: closest to the lantern, 1: closest to
## the tower, 2: farthest from the lantern, 3: the toughest.
func _target(sim: NightSim, index: int, mode: int) -> int:
	var tower_x: float = x[index]
	var tower_y: float = y[index]
	var far: float = reach(sim, index)
	var range_squared: float = far ** 2
	var own_squared: float = range_squared * sim.params.own_light * sim.params.own_light
	var best: int = -1
	var best_score: float = INF
	var hps: PackedFloat32Array = sim.e_hp
	var lits: PackedByteArray = sim.e_lit
	var dists: PackedFloat32Array = sim.e_dist
	var types: PackedInt32Array = sim.e_type
	var count_near: int = sim.grid.gather(sim, tower_x, tower_y, far, range_squared)
	var near: PackedInt32Array = sim.grid.found
	for at: int in count_near:
		var enemy: int = near[at]
		if hps[enemy] <= 0.0:
			continue
		var squared: float = 0.0
		if mode == 1 or lits[enemy] == 0:
			var dx: float = sim.e_x[enemy] - tower_x
			var dy: float = sim.e_y[enemy] - tower_y
			squared = dx * dx + dy * dy
			if lits[enemy] == 0:
				if own_squared <= 0.0 or squared > own_squared:
					continue
				if EnemyTypes.IS_BOSS[types[enemy]] == 1:
					continue
		var score: float = dists[enemy]
		if mode == 1:
			score = squared
		elif mode == 2:
			score = -score
		elif mode == 3:
			score = -hps[enemy]
		if EnemyTypes.IS_BOSS[types[enemy]] == 1:
			# It is bare for a few seconds only: every post in reach turns to it.
			score = -INF
		# Of two that are worth the same the one that came first is taken.
		if score < best_score or best < 0 or (score == best_score and enemy < best):
			best_score = score
			best = enemy
	return best


func _fire_spark(sim: NightSim, index: int) -> bool:
	var target: int = _target(sim, index, 0)
	if target < 0:
		return false
	aim_x[index] = sim.e_x[target]
	aim_y[index] = sim.e_y[target]
	var amount: float = _force(sim, index)
	_strike(sim, target, amount, x[index], y[index])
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
	var near: int = sim.grid.gather(sim, from_x, from_y, JUMP_REACH, best_squared)
	for at: int in near:
		var enemy: int = sim.grid.found[at]
		if enemy == from or enemy == first or sim.e_hp[enemy] <= 0.0:
			continue
		var dx: float = sim.e_x[enemy] - from_x
		var dy: float = sim.e_y[enemy] - from_y
		var squared: float = dx * dx + dy * dy
		if squared > best_squared or EnemyTypes.IS_BOSS[sim.e_type[enemy]] == 1:
			continue
		if squared < best_squared or (best >= 0 and enemy < best):
			best = enemy
			best_squared = squared
	if best < 0:
		return -1
	ev_jumps.append(from_x)
	ev_jumps.append(from_y)
	ev_jumps.append(sim.e_x[best])
	ev_jumps.append(sim.e_y[best])
	_strike(sim, best, amount, from_x, from_y)
	return best


func _fire_bell(sim: NightSim, index: int) -> bool:
	var far: float = reach(sim, index)
	var slowed: int = sim.grid.gather(sim, x[index], y[index], far, far ** 2)
	for at: int in slowed:
		sim.e_slow[sim.grid.found[at]] = TowerTypes.BELL_SECONDS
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
	var amount: float = _force(sim, index)
	_burn_line(sim, index, Vector2(dx, dy), range_now, amount)
	return true


## Hits everything lit on a line from the post.
func _burn_line(sim: NightSim, index: int, way: Vector2, length: float, amount: float) -> void:
	var tower_x: float = x[index]
	var tower_y: float = y[index]
	var wide: float = TowerTypes.BEAM_WIDTH * sim.params.beam_wide
	var lits: PackedByteArray = sim.e_lit
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	var count_near: int = sim.grid.gather_line(sim, position(index), way, length, wide + WIDEST)
	var near: PackedInt32Array = sim.grid.found
	for at: int in count_near:
		var enemy: int = near[at]
		if lits[enemy] == 0:
			continue
		var ex: float = xs[enemy] - tower_x
		var ey: float = ys[enemy] - tower_y
		var along: float = ex * way.x + ey * way.y
		if along < 0.0 or along > length:
			continue
		var across: float = absf(ex * way.y - ey * way.x)
		if across <= wide + EnemyTypes.RADIUS[types[enemy]] * 0.5:
			_strike(sim, enemy, amount, tower_x, tower_y)


## One heavy ray at the toughest nightmare in reach.
func _fire_lens(sim: NightSim, index: int) -> bool:
	var target: int = _target(sim, index, 3)
	if target < 0:
		return false
	var at: Vector2 = position(index)
	var to: Vector2 = Vector2(sim.e_x[target], sim.e_y[target])
	var amount: float = _force(sim, index)
	if sim.params.lens_line and at.distance_to(to) > 1.0:
		var way: Vector2 = (to - at).normalized()
		var length: float = reach(sim, index)
		_burn_line(sim, index, way, length, amount)
		to = at + way * length
	else:
		_strike(sim, target, amount, at.x, at.y)
	aim_x[index] = to.x
	aim_y[index] = to.y
	return true


## Throws everything lit in reach back towards the dark.
func _fire_horn(sim: NightSim, index: int) -> bool:
	var far: float = reach(sim, index)
	var amount: float = _force(sim, index)
	var thrown: int = 0
	for at: int in sim.grid.gather(sim, x[index], y[index], far, far ** 2):
		var enemy: int = sim.grid.found[at]
		if sim.e_lit[enemy] == 0 or EnemyTypes.IS_BOSS[sim.e_type[enemy]] == 1:
			continue
		sim.throw_one(enemy, TowerTypes.HORN_STUN, amount)
		if sim.params.horn_slow > 0.0:
			sim.e_slow[enemy] = maxf(sim.e_slow[enemy], sim.params.horn_slow)
		thrown += 1
	aim_x[index] = x[index] * 2.0
	aim_y[index] = y[index] * 2.0
	return thrown > 0


## The torch does not shoot. With the node Pitch everything in its light burns.
func _fire_torch(sim: NightSim, index: int) -> bool:
	if sim.params.torch_burn <= 0.0:
		return false
	var far: float = Terrain.torch_reach(sim.params)
	var amount: float = sim.params.torch_burn * sim.params.damage_mult
	amount *= TowerTypes.INTERVAL[TowerTypes.TORCH]
	return sim.grid.damage_round(sim, x[index], y[index], far, amount) > 0


## The posts a wire post is joined to now: the closest ones in reach, but never one on its own
## spot. A march that finds no free ground can leave two posts there, and a wire without a length
## has no direction either. -1 for none.
func wire_end(sim: NightSim, index: int, nth: int = 0) -> int:
	var far: float = reach(sim, index) ** 2
	var first: int = -1
	for turn: int in nth + 1:
		var best: int = -1
		var best_squared: float = far
		for other: int in count:
			if other == index or other == first:
				continue
			var squared: float = position(index).distance_squared_to(position(other))
			if squared <= best_squared and squared > SAME_SPOT:
				best = other
				best_squared = squared
		if turn == nth:
			return best
		first = best
	return -1


## A glowing wire to the closest other post burns whatever crosses it.
func _fire_wire(sim: NightSim, index: int) -> bool:
	var burned: int = 0
	var amount: float = _force(sim, index)
	for nth: int in mini(sim.params.wire_ends, 2):
		var end: int = wire_end(sim, index, nth)
		if end < 0:
			break
		burned += _burn_between(sim, position(index), position(end), amount)
	return burned > 0


func _burn_between(sim: NightSim, from: Vector2, to: Vector2, amount: float) -> int:
	var length: float = maxf(from.distance_to(to), 0.001)
	var way: Vector2 = (to - from) / length
	var burned: int = 0
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	var wide: float = TowerTypes.WIRE_WIDTH + WIDEST
	var count_near: int = sim.grid.gather_line(sim, from, way, length, wide)
	for at: int in count_near:
		var enemy: int = sim.grid.found[at]
		var ex: float = xs[enemy] - from.x
		var ey: float = ys[enemy] - from.y
		var along: float = ex * way.x + ey * way.y
		if along < 0.0 or along > length:
			continue
		var across: float = absf(ex * way.y - ey * way.x)
		if across <= TowerTypes.WIRE_WIDTH + EnemyTypes.RADIUS[types[enemy]] * 0.5:
			sim.damage(enemy, amount)
			if sim.params.wire_hold:
				sim.e_slow[enemy] = maxf(
					sim.e_slow[enemy], TowerTypes.INTERVAL[TowerTypes.WIRE] * 2.0
				)
			burned += 1
	return burned


## Damage of one hit of a post now.
func _force(sim: NightSim, index: int) -> float:
	var amount: float = TowerTypes.DAMAGE[type[index]] * sim.params.damage_mult
	return amount * (1.0 + sim.params.strike) if keen[index] > 0.0 else amount


func _fire_mortar(sim: NightSim, index: int) -> bool:
	var target: int = _target(sim, index, 2)
	if target < 0 or not _lob(sim, index, target):
		return false
	if sim.params.mortar_twin:
		# The second shell goes to the thick of it.
		target = _target(sim, index, 0)
		_lob(sim, index, target)
	return true


func _lob(sim: NightSim, index: int, target: int) -> bool:
	if shell_count >= MAX_SHELLS:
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
	sim.grid.damage_round(sim, at_x, at_y, TowerTypes.MORTAR_BLAST, amount)
	if sim.params.cinder > 0.0:
		var strength: float = sim.params.cinder * sim.params.damage_mult
		sim.fires.add(at_x, at_y, NightFires.CINDER_SECONDS, strength)
