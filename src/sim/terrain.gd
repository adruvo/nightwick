class_name Terrain
extends RefCounted
## What the ground of a place does to the light, the posts and the horde: standing stones
## that throw shadows and can be kindled, pools that carry the light and throw the flare
## back, a bridge with two ways in and loose planks, sails, ice, a beam, smoke and a road
## that leaves everything behind. NONE is flat open ground.

## The draught of a bridge is felt again every so many ticks, and it turns when the other end
## is pressed this much harder.
const DRAUGHT_TICKS: int = 20
const DRAUGHT_TURNS: float = 1.35
## Extra room a post keeps from stone and water.
const POST_ROOM: float = 13.0
## Light reaches this much further over water.
const WATER_STRETCH: float = 0.32
const WATER_SLOW: float = 0.62
## Strength of the cone the water throws back.
const MIRROR: float = 0.65
## Seconds of a full flare that kindle a stone and how long and far it then shines.
const KINDLE_SECONDS: float = 0.7
const KINDLED_SECONDS: float = 14.0
const KINDLED_RADIUS: float = 105.0
const DECK_ROOM: float = Places.DECK_HALF - POST_ROOM
const EAST: float = 0.0
const WEST: float = PI

var place: int = Places.NONE
var stones: PackedVector3Array = PackedVector3Array()
var pools: PackedVector3Array = PackedVector3Array()
var is_bridge: bool = false
## Share of the radius the light leans towards the side the horde comes from.
var draught: float = 0.0
## The sails of the mill: the direction of one arm, the other one is opposite. Their shadow
## turns with them, and shade is what it leaves of the light per direction.
var has_sails: bool = false
var sail_angle: float = 0.0
var shade: PackedFloat32Array = PackedFloat32Array()
## Posts crack the ice when they stand too long.
var is_ice: bool = false
## The drowned light: one beam that turns after the pointer.
var has_beam: bool = false
var beam_angle: float = 0.0
## The charcoal wood: smoke per direction, 0 to 1. Empty anywhere else.
var smoke: PackedFloat32Array = PackedFloat32Array()
## The last hill: the lantern walks, the ground and what stands on it falls behind.
var walks: bool = false
var walked: float = 0.0
## Share of their reach that posts see here.
var sight: float = 1.0
## Distance to the stone that stops the light, per direction. INF where nothing stands.
var block: PackedFloat32Array = PackedFloat32Array()
## Share of extra reach per direction, from the water.
var stretch: PackedFloat32Array = PackedFloat32Array()
## Per stone: 0..1 on the way to being kindled, and the seconds it still shines.
var heat: PackedFloat32Array = PackedFloat32Array()
var shine: PackedFloat32Array = PackedFloat32Array()
## Things besides the lantern that give light now, kindled stones and torches, and where they
## are: x, y, reach.
var lamps: int = 0
var lamp_at: PackedVector3Array = PackedVector3Array()
## Stones kindled in the last step.
var ev_kindled: PackedInt32Array = PackedInt32Array()

## What the stones of the place alone do, see cast_shadow.
var _own_block: PackedFloat32Array = PackedFloat32Array()
var _walker: Vector2 = Vector2.ZERO
var _draught_side: float = EAST
var _sail_way: float = 1.0
var _sail_speed: float = Places.SAIL_SPEED
## Ring around the lantern in which stones stand, to skip the loop for everything else.
var _near: float = INF
var _far: float = 0.0


func _init(place_id: int = Places.NONE, sectors: int = 64) -> void:
	place = place_id
	if place == Places.STONES:
		stones = Places.STONES_AT
	elif place == Places.FEN:
		pools = Places.POOLS_AT
	is_bridge = place == Places.BRIDGE
	has_sails = place == Places.MILL
	is_ice = place == Places.ICE
	has_beam = place == Places.LIGHTHOUSE
	walks = place == Places.HILL
	if place == Places.WOOD:
		smoke.resize(sectors)
	# One more for a boss that burns.
	lamp_at.resize(stones.size() + NightShots.MAX_TOWERS + 1)
	shade.resize(sectors)
	shade.fill(1.0)
	sight = Places.SIGHT[place] if Places.is_valid(place) else 1.0
	draught = Places.DRAUGHT if is_bridge else 0.0
	block.resize(sectors)
	block.fill(INF)
	stretch.resize(sectors)
	stretch.fill(0.0)
	heat.resize(stones.size())
	shine.resize(stones.size())
	for sector: int in sectors:
		var angle: float = float(sector) * TAU / float(sectors)
		for stone: Vector3 in stones:
			var away: float = Vector2(stone.x, stone.y).length()
			if absf(_off(angle, stone)) <= asin(stone.z / away):
				block[sector] = minf(block[sector], away)
		for pool: Vector3 in pools:
			var width: float = asin(pool.z / Vector2(pool.x, pool.y).length())
			var off: float = absf(_off(angle, pool)) / width
			if off < 1.0:
				stretch[sector] = maxf(stretch[sector], WATER_STRETCH * sqrt(1.0 - off * off))
	_own_block = block.duplicate()
	for stone: Vector3 in stones:
		var away: float = Vector2(stone.x, stone.y).length()
		_near = minf(_near, away - stone.z - 14.0)
		_far = maxf(_far, away + stone.z + 14.0)


## Warms the stones the flare points at and lets kindled ones burn down.
func step(sim: NightSim) -> void:
	ev_kindled.clear()
	lamps = 0
	for index: int in stones.size():
		if shine[index] > 0.0:
			shine[index] = maxf(shine[index] - sim.dt, 0.0)
		var stone: Vector3 = stones[index]
		var glow: float = sim.flare_at(atan2(stone.y, stone.x))
		if glow > 0.6:
			heat[index] += sim.dt / KINDLE_SECONDS
			if heat[index] >= 1.0:
				heat[index] = 1.0
				if shine[index] <= 0.0:
					ev_kindled.append(index)
				shine[index] = KINDLED_SECONDS
		elif shine[index] <= 0.0:
			heat[index] = maxf(heat[index] - sim.dt * 0.5, 0.0)
		if shine[index] > 0.0:
			lamp_at[lamps] = Vector3(stone.x, stone.y, KINDLED_RADIUS)
			lamps += 1
	_light_torches(sim)
	if sim.boss != null and sim.boss.lamp() > 0.0:
		var at: Vector2 = sim.boss.position()
		lamp_at[lamps] = Vector3(at.x, at.y, sim.boss.lamp())
		lamps += 1
	if walks:
		_leave_behind(sim)


## A stone takes fire by itself.
func kindle(index: int) -> void:
	heat[index] = 1.0
	shine[index] = KINDLED_SECONDS
	ev_kindled.append(index)


## A stone that walks throws a shadow too. ZERO for none.
func cast_shadow(at: Vector2, thick: float) -> void:
	if at == _walker:
		return
	_walker = at
	block = _own_block.duplicate()
	if at == Vector2.ZERO:
		return
	var away: float = at.length()
	var wide: float = asin(minf(thick / away, 1.0))
	var turn: float = TAU / float(block.size())
	for sector: int in block.size():
		if absf(angle_difference(at.angle(), float(sector) * turn)) <= wide:
			block[sector] = minf(block[sector], away)


## A torch that burns is a small lantern of its own.
func _light_torches(sim: NightSim) -> void:
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		if towers.type[index] != TowerTypes.TORCH or not towers.is_awake(sim, index):
			continue
		lamp_at[lamps] = Vector3(towers.x[index], towers.y[index], torch_reach(sim.params))
		lamps += 1


static func torch_reach(params: NightParams) -> float:
	return TowerTypes.RANGE[TowerTypes.TORCH] * params.torch_wide


## The lantern takes a step: posts, embers and fires stay where they are on the ground. Posts
## that would pass through the lantern slip around it.
func _leave_behind(sim: NightSim) -> void:
	var step_back: float = Places.WALK * sim.dt
	walked += step_back
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		var at: Vector2 = Vector2(towers.x[index] - step_back, towers.y[index])
		if at.length() < Places.WALK_ROOM:
			var side: float = 1.0 if at.y >= 0.0 else -1.0
			at.y = side * sqrt(maxf(Places.WALK_ROOM * Places.WALK_ROOM - at.x * at.x, 0.0))
		towers.x[index] = at.x
		towers.y[index] = at.y
	for index: int in sim.embers.count:
		sim.embers.x[index] -= step_back
	for index: int in sim.fires.count:
		sim.fires.x[index] -= step_back


## True where the light changes its shape all the time.
func turns_light() -> bool:
	return has_sails or has_beam or not smoke.is_empty()


## What the place does to the light in one step.
func turn_light(sim: NightSim) -> void:
	if has_sails:
		turn_sails(sim.dt)
	elif has_beam:
		turn_beam(sim.aim_angle, sim.dt)
	elif not smoke.is_empty():
		_clear_smoke(sim.dt)


## The beam follows the pointer, but the old glass is heavy.
func turn_beam(aim: float, dt: float) -> void:
	var most: float = Places.BEAM_TURN * dt
	beam_angle = fposmod(beam_angle + clampf(angle_difference(beam_angle, aim), -most, most), TAU)
	var sector_turn: float = TAU / float(shade.size())
	for sector: int in shade.size():
		var off: float = absf(angle_difference(beam_angle, float(sector) * sector_turn))
		var inside: float = 1.0 - smoothstep(0.78, 1.12, off / Places.BEAM_HALF)
		shade[sector] = lerpf(Places.BEAM_BESIDE, Places.BEAM_INSIDE, inside)


## Something died here: its smoke stays in the air. In a great horde each one leaves less.
func add_smoke(at_x: float, at_y: float, share: float) -> void:
	if smoke.is_empty():
		return
	var middle: int = int(fposmod(atan2(at_y, at_x), TAU) / TAU * float(smoke.size()) + 0.5)
	for off: int in range(-4, 5):
		var sector: int = posmod(middle + off, smoke.size())
		var part: float = 1.0 - absf(float(off)) / 5.0
		smoke[sector] = minf(smoke[sector] + Places.SMOKE_KILL * share * part, 1.0)


## A backdraft blows a part of the smoke away.
func blow_smoke() -> void:
	for sector: int in smoke.size():
		smoke[sector] *= Places.SMOKE_BLOWN


func _clear_smoke(dt: float) -> void:
	for sector: int in smoke.size():
		smoke[sector] = maxf(smoke[sector] - Places.SMOKE_CLEARS * dt, 0.0)
		shade[sector] = 1.0 - Places.SMOKE_SHADE * smoke[sector]


## 1 when the sails turn clockwise on the screen, -1 the other way.
func sail_heading() -> float:
	return _sail_way


## A backdraft throws the sails around: they turn the other way from now on.
func push_sails() -> void:
	_sail_way = -_sail_way


## Where the arm will stand in so many seconds if nobody pushes it.
func sail_in(seconds: float) -> float:
	return sail_angle + _sail_way * Places.SAIL_SPEED * seconds


func set_sails(angle: float) -> void:
	sail_angle = angle
	turn_sails(0.0)


func turn_sails(dt: float) -> void:
	if not has_sails:
		return
	_sail_speed = move_toward(_sail_speed, _sail_way * Places.SAIL_SPEED, dt * 0.12)
	sail_angle = fposmod(sail_angle + _sail_speed * dt, TAU)
	var sector_turn: float = 2.0 * TAU / float(shade.size())
	for sector: int in shade.size():
		# Two arms: the same shadow every half turn.
		var off: float = angle_difference(sail_angle * 2.0, float(sector) * sector_turn)
		var edge: float = absf(off) * 0.5 / Places.SAIL_HALF
		shade[sector] = 1.0 - Places.SAIL_SHADE * (1.0 - smoothstep(0.8, 1.2, edge))


## The end of the bridge the light leans to: where more of the horde is close.
func draught_side(sim: NightSim) -> float:
	if sim.ticks <= 1:
		_draught_side = snap(sim.director.front_angle)
	if sim.ticks % DRAUGHT_TICKS != 0:
		return _draught_side
	var east: float = 0.0
	var west: float = 0.0
	var near: float = sim.light * 2.0
	var xs: PackedFloat32Array = sim.e_x
	var dists: PackedFloat32Array = sim.e_dist
	for index: int in sim.e_count:
		var distance: float = dists[index]
		if distance > near or distance < 1.0:
			continue
		if xs[index] > 0.0:
			east += 1.0 / distance
		else:
			west += 1.0 / distance
	var here: float = east if _draught_side == EAST else west
	if east + west - here > here * DRAUGHT_TURNS:
		_draught_side = WEST if _draught_side == EAST else EAST
	return _draught_side


## True when a kindled stone or a torch lights the point.
func lamp_lit(x: float, y: float, slack: float = 0.0) -> bool:
	for index: int in lamps:
		var lamp: Vector3 = lamp_at[index]
		var dx: float = x - lamp.x
		var dy: float = y - lamp.y
		var reach: float = lamp.z + slack
		if dx * dx + dy * dy <= reach * reach:
			return true
	return false


## True when the ground carries a post.
func can_stand(at: Vector2) -> bool:
	for stone: Vector3 in stones:
		if at.distance_to(Vector2(stone.x, stone.y)) < stone.z + POST_ROOM:
			return false
	for pool: Vector3 in pools:
		if at.distance_to(Vector2(pool.x, pool.y)) < pool.z + POST_ROOM * 0.5:
			return false
	if is_bridge:
		return absf(at.y) <= DECK_ROOM and not _over_planks(at.x, POST_ROOM)
	return true


func is_water(x: float, y: float) -> bool:
	for pool: Vector3 in pools:
		var dx: float = x - pool.x
		var dy: float = y - pool.y
		if dx * dx + dy * dy <= pool.z * pool.z:
			return true
	return false


## True on the loose planks, where a backdraft throws nightmares off the bridge.
func on_planks(x: float, y: float) -> bool:
	return is_bridge and absf(y) <= Places.DECK_HALF and _over_planks(x, 0.0)


## How strongly a flare in this direction is thrown back by water, 0 for none.
func mirror_for(aim: float) -> float:
	for pool: Vector3 in pools:
		var width: float = asin(pool.z / Vector2(pool.x, pool.y).length())
		if absf(_off(aim, pool)) <= width * 0.9:
			return MIRROR
	return 0.0


## The side a direction means here: anything on open ground, one of two on a bridge.
func snap(angle: float) -> float:
	if not is_bridge:
		return angle
	return EAST if cos(angle) >= 0.0 else WEST


## Where a nightmare steps out of the dark. Flying ones ignore the ground.
func spawn_point(angle: float, radius: float, roll: float, flies: bool) -> Vector2:
	if is_bridge and not flies:
		var side: float = 1.0 if cos(angle) >= 0.0 else -1.0
		return Vector2(side * radius, (roll * 2.0 - 1.0) * (Places.DECK_HALF - 16.0))
	return Vector2.RIGHT.rotated(angle) * radius


## Nearest and farthest distance from the lantern at which something may touch a stone. The
## ring is empty where no stone stands.
func stones_from() -> float:
	return _near


func stones_to() -> float:
	return _far


## Pushes a point out of the stones and lets it slip around them.
func around_stones(at: Vector2, body: float, advance: float) -> Vector2:
	for stone: Vector3 in stones:
		var off: Vector2 = at - Vector2(stone.x, stone.y)
		var room: float = stone.z + body * 0.6
		var gap: float = off.length()
		if gap >= room or gap < 0.001:
			continue
		var out: Vector2 = off / gap
		var turn: float = 1.0 if Vector2(stone.x, stone.y).cross(at) >= 0.0 else -1.0
		return at + out * (room - gap) - out.orthogonal() * turn * advance
	return at


func _over_planks(x: float, slack: float) -> bool:
	var east: bool = x > Places.PLANKS_EAST.x - slack and x < Places.PLANKS_EAST.y + slack
	return east or (x > Places.PLANKS_WEST.x - slack and x < Places.PLANKS_WEST.y + slack)


static func _off(angle: float, thing: Vector3) -> float:
	return angle_difference(atan2(thing.y, thing.x), angle)
