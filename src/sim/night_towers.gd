class_name NightTowers
extends NightShots
## Towers of one night: where they stand, when they fire and what they hit. A tower works
## only while it stands inside the light and only sees nightmares inside the light.

const RETRY_SECONDS: float = 0.08
## Share of the light edge a restored post keeps to.
const RESTORE_EDGE: float = 0.92
## Seconds between two marches, and how long fresh posts stay quick after a move.
const MARCH_WAIT: float = 1.5
## Where the posts of a march stand, as a share of the way to the edge.
const MARCH_STAND: float = 0.62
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
## At the mill the wind of the sails carries posts that marched under that oath: they are
## faster still and stay so twice as long.
const SAIL_HASTE: float = 1.5
## Seconds a post that walked strikes harder, and how far it must go to stand on fresh ice.
const KEEN_SECONDS: float = 5.0
const FRESH_GROUND: float = 26.0
const STOMP_REACH: float = 78.0
## Share of the flame below which the node Last Stand makes every post faster.
const LOW_FLAME: float = 0.35

var cooldown: PackedFloat32Array = PackedFloat32Array()
## False while the tower stands in the dark.
var active: PackedByteArray = PackedByteArray()
## Seconds the post still works faster after it was moved.
var fresh: PackedFloat32Array = PackedFloat32Array()
var march_wait: float = 0.0
## Seconds a post stays out after a snuffer touched it, and seconds it has stood on one spot
## of the ice.
var snuffed: PackedFloat32Array = PackedFloat32Array()
var stood: PackedFloat32Array = PackedFloat32Array()
## 1 while a thread of the weaver holds the post: it is silent until it walks.
var tied: PackedByteArray = PackedByteArray()
## How many neighbours keep the post warm, up to WARM_MOST.
var warm: PackedInt32Array = PackedInt32Array()

var shots_fired: int = 0
var ev_marched: bool = false

## Filled by _plan_march: where each post would stand.
var _spots: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	super()
	cooldown.resize(MAX_TOWERS)
	active.resize(MAX_TOWERS)
	fresh.resize(MAX_TOWERS)
	snuffed.resize(MAX_TOWERS)
	stood.resize(MAX_TOWERS)
	tied.resize(MAX_TOWERS)
	warm.resize(MAX_TOWERS)
	_spots.resize(MAX_TOWERS)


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
	if sim.params.feet_haste > 0.0:
		return NightFinds.FEET_FROM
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
	snuffed[index] = 0.0
	keen[index] = 0.0
	stood[index] = 0.0
	tied[index] = 0
	count += 1
	sim.finds.hand = index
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
	_leave(sim, index, at)
	cooldown[index] = TowerTypes.SETUP_SECONDS
	if sim.params.march_haste > 0.0:
		cooldown[index] = 0.0
		fresh[index] = FRESH_SECONDS
	sim.finds.set_down(sim, index)
	return true


## A post walks to another spot. It burns again if it was out, stands on fresh ice, and with
## the right nodes leaves fire behind and strikes harder for a while.
func _leave(sim: NightSim, index: int, to: Vector2) -> void:
	snuffed[index] = 0.0
	var gone: float = to.distance_to(position(index))
	if gone > FRESH_GROUND:
		stood[index] = 0.0
		tied[index] = 0
	if gone > NightFires.REACH:
		if sim.params.wake > 0.0:
			var strength: float = sim.params.wake * sim.params.damage_mult
			sim.fires.add(x[index], y[index], NightFires.WAKE_SECONDS, strength)
		keen[index] = KEEN_SECONDS
	x[index] = to.x
	y[index] = to.y


## A snuffer puts the post out.
func snuff(index: int) -> void:
	snuffed[index] = EnemyTypes.SNUFF_SECONDS


## How far a post has sunk into the ice, from 0 to 1, where it stops working.
func sunk(sim: NightSim, index: int) -> float:
	if not sim.terrain.is_ice or sim.params.rooted:
		return 0.0
	return clampf(stood[index] / Places.ICE_SINKS, 0.0, 1.0)


## True when nothing keeps the post from working except perhaps the dark.
func is_awake(sim: NightSim, index: int) -> bool:
	return snuffed[index] <= 0.0 and tied[index] == 0 and sunk(sim, index) < 1.0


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
	var stand: float = NightFinds.stand(sim.params, MARCH_STAND)
	var edge: float = maxf(sim.light * sim.base_at(facing) * stand, nearest(sim) + 4.0)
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
		_leave(sim, index, _spots[index])
		cooldown[index] = sim.params.march_setup
		rush[index] = RUSH_SECONDS
		if sim.params.march_haste > 0.0:
			cooldown[index] = 0.0
			fresh[index] = FRESH_SECONDS
	if sim.params.stomp:
		_stomp(sim)
	sim.oil -= sim.params.march_oil
	march_wait = MARCH_WAIT
	ev_marched = true
	return true


## Every post that lands after a march throws back what is close to it.
func _stomp(sim: NightSim) -> void:
	for enemy: int in sim.e_count:
		if EnemyTypes.IS_BOSS[sim.e_type[enemy]] == 1:
			continue
		for index: int in count:
			var dx: float = sim.e_x[enemy] - x[index]
			var dy: float = sim.e_y[enemy] - y[index]
			if dx * dx + dy * dy <= STOMP_REACH * STOMP_REACH:
				sim.throw_one(enemy, TowerTypes.HORN_STUN, sim.params.pulse_damage)
				break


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
		snuffed[next] = snuffed[next + 1]
		keen[next] = keen[next + 1]
		stood[next] = stood[next + 1]
		tied[next] = tied[next + 1]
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
	_share_warmth(sim.params.warm_wide)
	var anger: float = 0.0
	if sim.flame < sim.params.flame_max * LOW_FLAME:
		anger = sim.params.last_stand
	for index: int in count:
		since_shot[index] += dt
		var lit: bool = sim.is_point_lit(x[index], y[index], 2.0)
		active[index] = 1 if lit else 0
		keen[index] = maxf(keen[index] - dt, 0.0)
		stood[index] += dt
		if not is_awake(sim, index):
			snuffed[index] = maxf(snuffed[index] - dt, 0.0)
			active[index] = 0
			continue
		if not lit:
			# With a light of its own it stays awake and sees what is close.
			if sim.params.own_light <= 0.0:
				continue
			active[index] = 1
		# A post inside the flare cone works faster.
		var haste: float = 1.0 + anger
		if fresh[index] > 0.0:
			fresh[index] -= dt
			haste += sim.params.march_haste
		if rush[index] > 0.0:
			rush[index] -= dt
			haste += MARCH_RUSH
			if sim.terrain.has_sails and sim.params.march_haste > 0.0:
				rush[index] += dt * 0.5
				haste += SAIL_HASTE
		haste += float(warm[index]) * WARM_HASTE
		haste += sim.finds.haste(sim, index)
		if sim.terrain.draught > 0.0 and sim.base_at(atan2(y[index], x[index])) > 1.0:
			haste += DRAUGHT_HASTE
		if sim.flaring:
			var glare: float = sim.flare_at(atan2(y[index], x[index]))
			haste += sim.params.flare_power * NightSim.FLARE_HASTE * glare
			if type[index] == TowerTypes.LENS:
				haste += TowerTypes.LENS_HASTE * glare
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


func _share_warmth(wider: float) -> void:
	for index: int in count:
		warm[index] = 0
	for index: int in count:
		for other: int in range(index + 1, count):
			if not are_close(index, other, wider):
				continue
			warm[index] = mini(warm[index] + active[other], WARM_MOST)
			warm[other] = mini(warm[other] + active[index], WARM_MOST)


## True when two posts stand close enough to keep each other warm.
func are_close(index: int, other: int, wider: float = 1.0) -> bool:
	var dx: float = x[index] - x[other]
	var dy: float = y[index] - y[other]
	return dx * dx + dy * dy <= WARM_REACH * WARM_REACH * wider * wider
