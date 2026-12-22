class_name NightSim
extends RefCounted
## One night: a lantern at 0,0, nightmares walking in from the dark, towers that only work
## inside the light, embers that fall where nightmares die. Deterministic for a seed and a
## tick length. The view reads the public arrays and the ev_* fields after every step.

## Nightmares closer than this bite the flame.
const LANTERN_CORE: float = 26.0
## Nightmares step out of the dark this far away. Grows with the light so a wide flame
## still sees them coming.
const SPAWN_RADIUS: float = 610.0
const SPAWN_PER_LIGHT: float = 1.4
## A multiple of SwarmTexture.WIDTH, like every capacity of these arrays.
const MAX_ENEMIES: int = 6144
## Oil needed to start a flare (stops flicker at empty).
const FLARE_MIN_OIL: float = 8.0
const PULSE_STUN: float = 0.6
const LIGHT_EASE: float = 5.0
## How far inside the plain light edge a gloom settles.
const GLOOM_EDGE: float = 0.9
## The edge of the light is kept as this many directions around the lantern.
const SECTORS: int = 64
const SECTOR: float = TAU / float(SECTORS)
## How much further than its power the aimed flare throws the light.
const FLARE_REACH: float = 2.2
## How much faster than its power posts inside the cone work.
const FLARE_HASTE: float = 3.0
## Damage per second a full flare does to a gloom in its cone, per point of flare power.
const FLARE_BURN: float = 55.0
## A burst of the flame: seconds the flare was held before, how it throws and hits.
const FLASHOVER_HOLD: float = 0.8
const FLASHOVER_CONE: float = 0.6
## Radians per second the draught on a bridge turns.
const DRAUGHT_TURN: float = 1.1
## Light after a backdraft with the node Afterlight, against the plain light.
const PULSE_LIGHT: float = 1.28
const DEEPER_SECONDS: float = 22.0
const SURVIVE_BONUS: float = 1.25
const BITTEN: float = -1000000.0
## Health of every further member of a pack. Less than one: a blast hits a pack only once.
const PACK_HP: float = 0.7
## Fraction of e_look of a pack, above the ones that single nightmares get.
const PACK_LOOK: float = 0.95
const LONE_LOOK: float = 0.89

var params: NightParams
var rng: SimRng
var towers: NightTowers = NightTowers.new()
var embers: NightEmbers = NightEmbers.new()
var director: SpawnDirector = SpawnDirector.new()
var horde: NightHorde = NightHorde.new()
var fires: NightFires = NightFires.new()
## The moon and the hunger of the late twists, and the deep night that gets deeper.
var twists: NightTwists = NightTwists.new()
var terrain: Terrain
var grid: EnemyGrid = EnemyGrid.new()
## Only on the last night of the fen, null otherwise.
var boss: NightBoss
var dt: float = 1.0 / 60.0
var time: float = 0.0
var ticks: int = 0
var over: bool = false
var survived: bool = false
var flame: float = 0.0
## How often the dead flame can still come back tonight.
var relights: int = 0
var oil: float = 0.0
var flaring: bool = false
## Plain light radius, before the flare and the glooms bend it.
var light: float = 0.0
## Light reach per direction as a share of the plain radius: above 1 where the flare
## points, below 1 where a gloom eats a wedge.
var shape: PackedFloat32Array = PackedFloat32Array()
var shape_max: float = 1.0
var shape_min: float = 1.0
## Darkness that settled glooms add per direction, see NightHorde.
var wedge: PackedFloat32Array = PackedFloat32Array()
## Direction the flare points at, radians. Follows the pointer.
var aim_angle: float = -PI * 0.5
## Strength of the second cone that water throws back to the other side, 0 for none.
var mirror: float = 0.0
## Direction the wind blows now. A tempest turns it.
var wind_angle: float = 0.0
## How far it blows the light off centre, a share of the radius.
var wind_power: float = 0.0
## How much the posts inside the cone feed it, see NightHorde.
var beam_feed: float = 0.0
## How far out nightmares appear tonight.
var spawn_radius: float = SPAWN_RADIUS
## Seconds until the pulse is ready again.
var pulse_wait: float = 0.0
var kills: int = 0
var peak_enemies: int = 0
var kills_by_type: PackedInt32Array = PackedInt32Array()
## Nightmares of each kind that walk now.
var alive: PackedInt32Array = PackedInt32Array()
var glooms_at_edge: int = 0

var e_count: int = 0
var e_type: PackedInt32Array = PackedInt32Array()
var e_x: PackedFloat32Array = PackedFloat32Array()
var e_y: PackedFloat32Array = PackedFloat32Array()
var e_hp: PackedFloat32Array = PackedFloat32Array()
var e_speed: PackedFloat32Array = PackedFloat32Array()
## Distance to the lantern, refreshed every tick.
var e_dist: PackedFloat32Array = PackedFloat32Array()
var e_slow: PackedFloat32Array = PackedFloat32Array()
var e_stun: PackedFloat32Array = PackedFloat32Array()
## 1 while the nightmare stands in the light, so posts can see it.
var e_lit: PackedByteArray = PackedByteArray()
## 1 right after a hit, fades to 0. For the hit flash.
var e_hit: PackedFloat32Array = PackedFloat32Array()
## 1 while the nightmare wades through water. For a gloom: 1 while it sits at the edge.
var e_wet: PackedByteArray = PackedByteArray()
## How many of its kind a nightmare stands for, see pack().
var e_pack: PackedByteArray = PackedByteArray()
## The kind plus a fixed random share below one, for the shader: type and animation phase.
var e_look: PackedFloat32Array = PackedFloat32Array()
## Angle between where the nightmare faces and the way to the lantern.
var e_turn: PackedFloat32Array = PackedFloat32Array()
## Embers a gleaner carries.
var e_bag: PackedFloat32Array = PackedFloat32Array()

## Events of the last step. x, y, type per kill.
var ev_kills: PackedFloat32Array = PackedFloat32Array()
var ev_bite: float = 0.0
var ev_pulse: bool = false
## The flame burst out of the cone when the flare was let go.
var ev_flashover: bool = false
## The whisperers that gathered in the dark run in now.
var ev_rush: bool = false
## Nightmares the backdraft threw off the bridge.
var ev_fallen: int = 0
## The flame died and came back, see NightParams.relights.
var ev_rekindled: bool = false
var ev_surge: bool = false
var ev_surge_angle: float = 0.0
## The horde announced the side it will mass on next.
var ev_front: bool = false
var ev_front_angle: float = 0.0
## Howlers that fell in this tick and drove the others mad.
var ev_howls: int = 0
## Bit per enemy type that spawned for the first time this night.
var ev_new_types: int = 0

var _seen_types: int = 0
var _capacity: int = 0
## Share of the light per direction that wind and water leave, before flare and glooms.
var _base: PackedFloat32Array = PackedFloat32Array()
## What is left of the flare where it pointed, per direction.
var _after: PackedFloat32Array = PackedFloat32Array()
var _glow_left: float = 0.0
var _held_flare: float = 0.0
var _burst_angle: float = 0.0


func _init(night_params: NightParams, tick_seconds: float = 1.0 / 60.0) -> void:
	params = night_params
	rng = SimRng.new(night_params.seed_value)
	dt = tick_seconds
	flame = params.flame_max
	relights = params.relights
	oil = params.oil_max
	light = params.light_radius
	spawn_radius = (
		SPAWN_RADIUS + (params.light_radius - NightParams.BASE_RADIUS) * SPAWN_PER_LIGHT
	)
	terrain = Terrain.new(params.place, SECTORS)
	wind_angle = params.wind_angle
	if terrain.has_sails:
		terrain.set_sails(params.wind_angle)
	elif terrain.has_beam:
		terrain.beam_angle = aim_angle
		terrain.turn_beam(aim_angle, 0.0)
	wind_power = maxf(params.wind_power, terrain.draught)
	if params.boss != EnemyTypes.NONE:
		boss = NightBoss.make(params.boss)
	shape.resize(SECTORS)
	wedge.resize(SECTORS)
	_base.resize(SECTORS)
	_after.resize(SECTORS)
	_bend_light()
	for sector: int in SECTORS:
		shape[sector] = minf(_base[sector], terrain.block[sector] / light)
	_measure_shape()
	kills_by_type.resize(EnemyTypes.COUNT)
	alive.resize(EnemyTypes.COUNT)
	_grow(256)


## Advances one tick. Does nothing once the night is over.
func step(input: NightInput) -> void:
	if over:
		return
	ev_kills.clear()
	ev_bite = 0.0
	ev_pulse = false
	ev_flashover = false
	ev_fallen = 0
	ev_rekindled = false
	ev_rush = false
	ev_howls = 0
	ev_surge = false
	ev_front = false
	ev_new_types = 0
	towers.ev_marched = false
	ticks += 1
	time += dt
	director.step(self)
	_update_lantern(input)
	terrain.step(self)
	horde.walk(self)
	if boss != null:
		boss.step(self)
	if input.march:
		towers.march(self, aim_angle)
	towers.step(self)
	fires.step(self)
	_reap()
	embers.step(self, input)
	peak_enemies = maxi(peak_enemies, e_count)
	if flame <= 0.0 and relights > 0:
		_come_back()
	if flame <= 0.0:
		flame = 0.0
		_finish(false)
	elif boss != null:
		# The dawn waits for the boss, however long that takes. On the way back the night goes
		# on to its morning even when the boss fell early.
		var morning: bool = params.candle.is_empty() or time >= params.duration
		if boss.mood == NightBoss.Mood.DEAD and morning:
			_finish(true)
	elif time >= params.duration and not params.endless:
		_finish(true)


## Adds a nightmare. Returns its index, or -1 when the night is full.
func spawn_enemy(type: int, x: float, y: float) -> int:
	if e_count >= MAX_ENEMIES or type < 0 or type >= EnemyTypes.COUNT:
		return -1
	if EnemyTypes.IS_BOSS[type] == 1 and (boss == null or boss.kind() != type):
		return -1
	if e_count >= _capacity:
		_grow(_capacity * 2)
	var index: int = e_count
	e_type[index] = type
	e_x[index] = x
	e_y[index] = y
	e_hp[index] = EnemyTypes.HP[type] * params.hp_scale()
	e_speed[index] = EnemyTypes.SPEED[type] * rng.range_float(0.88, 1.12)
	e_dist[index] = sqrt(x * x + y * y)
	e_slow[index] = 0.0
	e_stun[index] = 0.0
	e_hit[index] = 0.0
	e_bag[index] = 0.0
	e_lit[index] = 1 if is_point_lit(x, y, EnemyTypes.RADIUS[type] * 0.5) else 0
	e_look[index] = float(type) + rng.next_float() * LONE_LOOK
	e_pack[index] = 1
	e_turn[index] = 0.0
	e_wet[index] = 1 if type != EnemyTypes.GLOOM and terrain.is_water(x, y) else 0
	if type == EnemyTypes.SHADE:
		e_lit[index] = 0
		e_hit[index] = NightHorde.UNSEEN
	grid.add(self, index)
	e_count += 1
	alive[type] += 1
	var bit: int = 1 << type
	if _seen_types & bit == 0:
		_seen_types |= bit
		ev_new_types |= bit
	return index


## Spawns on the ring around the screen at the given angle.
func spawn_at_angle(type: int, angle: float) -> int:
	var radius: float = spawn_radius + rng.range_float(0.0, 70.0)
	var flies: bool = type == EnemyTypes.GLOOM
	var roll: float = rng.next_float() if terrain.is_bridge else 0.0
	var at: Vector2 = terrain.spawn_point(angle, radius, roll, flies)
	return spawn_enemy(type, at.x, at.y)


## Lets a nightmare stand for size of its kind: it is as tough, bites as hard and pays as much
## as all of them, see SpawnDirector.PACKS.
func pack(index: int, size: int) -> void:
	e_pack[index] = size
	e_hp[index] *= 1.0 + float(size - 1) * PACK_HP
	e_look[index] = float(e_type[index]) + PACK_LOOK


func damage(index: int, amount: float, brittle_most: float = INF) -> void:
	if e_hp[index] <= 0.0:
		return
	if EnemyTypes.IS_BOSS[e_type[index]] == 1:
		boss.hurt(amount)
		e_hit[index] = maxf(e_hit[index], 0.6)
		return
	if params.brittle > 0.0 and e_slow[index] > 0.0:
		amount *= 1.0 + minf(params.brittle, brittle_most)
	e_hp[index] -= amount
	e_hit[index] = 1.0


## True when the nightmare stands in the light, so towers can see it.
func is_lit(index: int) -> bool:
	return e_lit[index] == 1


func lit_count() -> int:
	return e_lit.slice(0, e_count).count(1)


## Share of the plain radius the light reaches in a direction.
func shape_at(angle: float) -> float:
	var at: float = fposmod(angle, TAU) / TAU * float(SECTORS)
	var first: int = int(at) % SECTORS
	var part: float = at - floorf(at)
	return shape[first] + (shape[(first + 1) % SECTORS] - shape[first]) * part


## How far the light reaches towards a point.
func light_towards(x: float, y: float) -> float:
	return light * shape_at(atan2(y, x))


## Share of the plain radius that wind and water alone leave in a direction.
func base_at(angle: float) -> float:
	return _base[int(fposmod(angle, TAU) / TAU * float(SECTORS)) % SECTORS]


## True when the point is inside the light of the lantern or of a kindled stone.
func is_point_lit(x: float, y: float, slack: float = 0.0) -> bool:
	if sqrt(x * x + y * y) <= light_towards(x, y) + slack:
		return true
	return terrain.lamps > 0 and terrain.lamp_lit(x, y, slack)


## 0..1 strength of the flare cone in a direction, 0 while the lantern does not flare.
func flare_at(angle: float) -> float:
	if not flaring:
		return 0.0
	return cone(cos(angle - aim_angle))


## The cone by the cosine to the aim, with the cone that water throws back behind it.
func cone(along: float) -> float:
	if along >= 0.0:
		return along * along * along
	return -along * along * along * mirror


## Nightmares closer to the lantern than the given distance.
func count_within(distance: float) -> int:
	var total: int = 0
	for index: int in e_count:
		if e_dist[index] <= distance:
			total += 1
	return total


func pulse_ready() -> bool:
	return params.pulse_unlocked and pulse_wait <= 0.0


## 0..1 progress of the night towards its end.
func progress() -> float:
	return clampf(time / params.duration, 0.0, 1.0)


func result() -> NightResult:
	return NightResult.of(self)


func _finish(did_survive: bool) -> void:
	over = true
	survived = did_survive
	embers.bank_all()


func _update_lantern(input: NightInput) -> void:
	if input.cursor_active and input.cursor.length_squared() > 1.0:
		aim_angle = input.cursor.angle()
	twists.step(self)
	_work_flare(input)
	_turn_wind()
	var ease: float = minf(LIGHT_EASE * dt, 1.0)
	light += (_wanted_light() - light) * ease
	_glow_left = maxf(_glow_left - dt, 0.0)
	var throw: float = params.flare_power * FLARE_REACH
	var fade: float = dt / params.afterglow if params.afterglow > 0.0 else 1.0
	for sector: int in SECTORS:
		var wanted: float = _base[sector]
		wanted *= 1.0 - minf(wedge[sector], EnemyTypes.GLOOM_WEDGE_MAX)
		var glow: float = maxf(_after[sector] - fade, 0.0)
		if flaring:
			glow = maxf(glow, cone(cos(float(sector) * SECTOR - aim_angle)))
		_after[sector] = glow
		wanted *= 1.0 + throw * glow
		wanted = shape[sector] + (wanted - shape[sector]) * ease
		# Stone stops the light at once, whatever the flare does.
		shape[sector] = minf(wanted, terrain.block[sector] / light)
	_measure_shape()
	flame = minf(flame + params.flame_regen * dt, params.flame_max)
	pulse_wait = maxf(pulse_wait - dt, 0.0)
	if input.pulse and pulse_ready():
		_pulse()


## The plain light of now: wider after a backdraft, smaller while a boss carries a part away.
func _wanted_light() -> float:
	var wanted: float = params.light_radius
	if _glow_left > 0.0:
		wanted *= PULSE_LIGHT
	if boss != null:
		wanted *= 1.0 - boss.stolen
	if twists.eclipsed:
		wanted *= 1.0 - params.eclipse
	return wanted


## The flame died, but not for good: it flares up and throws everything back.
func _come_back() -> void:
	relights -= 1
	ev_rekindled = true
	flame = params.flame_max * params.second_wind
	throw_back(light * 1.3, params.pulse_damage)


## A tempest turns the wind. On a bridge the horde drags the air along: the light leans to the
## end that is pressed harder, and the other end falls dark.
func _turn_wind() -> void:
	if terrain.draught > 0.0:
		var pull: float = angle_difference(wind_angle, terrain.draught_side(self))
		if absf(pull) < 0.001:
			return
		wind_angle += clampf(pull, -DRAUGHT_TURN * dt, DRAUGHT_TURN * dt)
		_bend_light()
	elif params.wind_turn != 0.0 or terrain.turns_light():
		wind_angle += params.wind_turn * dt
		terrain.turn_light(self)
		_bend_light()


func _work_flare(input: NightInput) -> void:
	var was_flaring: bool = flaring
	var needed: float = 0.0 if flaring else FLARE_MIN_OIL
	flaring = input.flare and oil > needed
	mirror = terrain.mirror_for(aim_angle) if flaring else 0.0
	if flaring:
		oil = maxf(oil - params.flare_drain * dt, 0.0)
		_held_flare += dt
		_burst_angle = aim_angle
		return
	oil = minf(oil + params.oil_regen * dt, params.oil_max)
	if was_flaring and params.flashover > 0.0 and _held_flare >= FLASHOVER_HOLD:
		ev_flashover = true
		horde.burst(self, _burst_angle)
	_held_flare = 0.0


## The wind pushes the round light off centre: long downwind, short upwind. Water carries
## the light further.
func _bend_light() -> void:
	for sector: int in SECTORS:
		var bent: float = 1.0 + wind_power * cos(float(sector) * SECTOR - wind_angle)
		_base[sector] = bent * (1.0 + terrain.stretch[sector]) * terrain.shade[sector]


func _measure_shape() -> void:
	shape_max = 0.0
	shape_min = INF
	for sector: int in SECTORS:
		shape_max = maxf(shape_max, shape[sector])
		shape_min = minf(shape_min, shape[sector])


func _pulse() -> void:
	ev_pulse = true
	pulse_wait = params.pulse_cooldown
	throw_back(light * 1.15, params.pulse_damage)
	terrain.push_sails()
	terrain.blow_smoke()
	flame = minf(flame + params.pulse_heal, params.flame_max)
	if params.pulse_sweep:
		embers.lift_all()
	if boss != null:
		boss.feel_pulse()
	if params.pulse_glow > 0.0:
		_glow_left = params.pulse_glow


## Stuns and hits everything within reach. Nothing holds on to loose planks: whatever
## stands there falls into the gorge.
func throw_back(reach: float, amount: float) -> void:
	for index: int in e_count:
		if e_dist[index] <= reach and EnemyTypes.IS_BOSS[e_type[index]] == 0:
			throw_one(index, PULSE_STUN, amount)


## Throws one nightmare back towards the dark, and off the planks of a bridge.
func throw_one(index: int, seconds: float, amount: float) -> void:
	e_stun[index] = maxf(e_stun[index], seconds)
	if terrain.is_bridge and e_type[index] != EnemyTypes.GLOOM:
		if terrain.on_planks(e_x[index], e_y[index]):
			ev_fallen += 1
			amount = e_hp[index] + 1.0
	damage(index, amount)


## Where a gloom settles: just inside the edge the wind leaves on its side.
func gloom_stop(x: float, y: float) -> float:
	return light * base_at(atan2(y, x)) * GLOOM_EDGE


## Removes the dead: counts kills, drops embers, splits broods.
func _reap() -> void:
	var index: int = e_count - 1
	var hps: PackedFloat32Array = e_hp
	while index >= 0:
		if hps[index] <= 0.0:
			var type: int = e_type[index]
			var x: float = e_x[index]
			var y: float = e_y[index]
			var bag: float = e_bag[index]
			var members: int = e_pack[index]
			var was_killed: bool = e_hp[index] > BITTEN * 0.5
			_remove(index)
			if was_killed:
				kills += members
				kills_by_type[type] += members
				terrain.add_smoke(x, y, float(members) / params.density())
				ev_kills.append(x)
				ev_kills.append(y)
				ev_kills.append(float(type))
				for member: int in members:
					embers.drop(x, y, EnemyTypes.EMBERS[type] * params.ember_scale())
				if params.cone_oil > 0.0 and flaring and flare_at(atan2(y, x)) > 0.3:
					oil = minf(oil + params.cone_oil * float(members), params.oil_max)
				if params.kill_oil > 0.0:
					oil = minf(oil + params.kill_oil * float(members), params.oil_max)
				if type == EnemyTypes.BROOD:
					_split(x, y, members)
				elif type == EnemyTypes.HOWLER:
					ev_howls += 1
					horde.howl(self, x, y)
				elif bag > 0.0:
					embers.spill(x, y, bag * EnemyTypes.GLEAN_PAYS)
		index -= 1


func _split(x: float, y: float, members: int) -> void:
	for piece: int in EnemyTypes.BROOD_SPLIT:
		var angle: float = rng.range_float(0.0, TAU)
		var child: int = spawn_enemy(EnemyTypes.MITE, x + cos(angle) * 14.0, y + sin(angle) * 14.0)
		if child >= 0:
			e_stun[child] = 0.12
			if members > 1:
				pack(child, members)


func _remove(index: int) -> void:
	alive[e_type[index]] -= 1
	var last: int = e_count - 1
	grid.remove(self, index, last)
	if index != last:
		e_type[index] = e_type[last]
		e_x[index] = e_x[last]
		e_y[index] = e_y[last]
		e_hp[index] = e_hp[last]
		e_speed[index] = e_speed[last]
		e_dist[index] = e_dist[last]
		e_slow[index] = e_slow[last]
		e_stun[index] = e_stun[last]
		e_hit[index] = e_hit[last]
		e_lit[index] = e_lit[last]
		e_look[index] = e_look[last]
		e_turn[index] = e_turn[last]
		e_bag[index] = e_bag[last]
		e_wet[index] = e_wet[last]
		e_pack[index] = e_pack[last]
	e_count = last


func _grow(capacity: int) -> void:
	_capacity = mini(maxi(capacity, 256), MAX_ENEMIES)
	e_type.resize(_capacity)
	e_x.resize(_capacity)
	e_y.resize(_capacity)
	e_hp.resize(_capacity)
	e_speed.resize(_capacity)
	e_dist.resize(_capacity)
	e_slow.resize(_capacity)
	e_stun.resize(_capacity)
	e_hit.resize(_capacity)
	e_lit.resize(_capacity)
	e_look.resize(_capacity)
	e_turn.resize(_capacity)
	e_bag.resize(_capacity)
	e_wet.resize(_capacity)
	e_pack.resize(_capacity)
