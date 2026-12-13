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
const MAX_ENEMIES: int = 6000
## Oil needed to start a flare (stops flicker at empty).
const FLARE_MIN_OIL: float = 8.0
const PULSE_STUN: float = 0.6
const LIGHT_EASE: float = 5.0
## How far inside the plain light edge a gloom settles.
const GLOOM_EDGE: float = 0.9
## The edge of the light is kept as this many directions around the lantern.
const SECTORS: int = 32
## How much further than its power the aimed flare throws the light.
const FLARE_REACH: float = 2.2
## How much faster than its power posts inside the cone work.
const FLARE_HASTE: float = 3.0
## Damage per second a full flare does to a gloom in its cone, per point of flare power.
const FLARE_BURN: float = 55.0
## The flare cone: reach falls with cos(angle off the aim) to this power.
const FLARE_FOCUS: float = 3.0
const SURVIVE_BONUS: float = 1.25
const BITTEN: float = -1000000.0

var params: NightParams
var rng: SimRng
var towers: NightTowers = NightTowers.new()
var embers: NightEmbers = NightEmbers.new()
var director: SpawnDirector = SpawnDirector.new()
var dt: float = 1.0 / 60.0
var time: float = 0.0
var ticks: int = 0
var over: bool = false
var survived: bool = false
var flame: float = 0.0
var oil: float = 0.0
var flaring: bool = false
## Plain light radius, before the flare and the glooms bend it.
var light: float = 0.0
## Light reach per direction as a share of the plain radius: above 1 where the flare
## points, below 1 where a gloom eats a wedge.
var shape: PackedFloat32Array = PackedFloat32Array()
## Direction the flare points at, radians. Follows the pointer.
var aim_angle: float = -PI * 0.5
## How far out nightmares appear tonight.
var spawn_radius: float = SPAWN_RADIUS
## Seconds until the pulse is ready again.
var pulse_wait: float = 0.0
var kills: int = 0
var peak_enemies: int = 0
var kills_by_type: PackedInt32Array = PackedInt32Array()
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
## Fixed random number per nightmare, for animation phase.
var e_seed: PackedFloat32Array = PackedFloat32Array()

## Events of the last step. x, y, type per kill.
var ev_kills: PackedFloat32Array = PackedFloat32Array()
var ev_bite: float = 0.0
var ev_pulse: bool = false
var ev_surge: bool = false
var ev_surge_angle: float = 0.0
## The horde announced the side it will mass on next.
var ev_front: bool = false
var ev_front_angle: float = 0.0
## Bit per enemy type that spawned for the first time this night.
var ev_new_types: int = 0

var _seen_types: int = 0
var _capacity: int = 0
## Darkness each settled gloom adds per direction, rebuilt every tick.
var _wedge: PackedFloat32Array = PackedFloat32Array()
var _shape_max: float = 1.0
var _shape_min: float = 1.0


func _init(night_params: NightParams, tick_seconds: float = 1.0 / 60.0) -> void:
	params = night_params
	rng = SimRng.new(night_params.seed_value)
	dt = tick_seconds
	flame = params.flame_max
	oil = params.oil_max
	light = params.light_radius
	spawn_radius = (
		SPAWN_RADIUS + (params.light_radius - NightParams.BASE_RADIUS) * SPAWN_PER_LIGHT
	)
	shape.resize(SECTORS)
	_wedge.resize(SECTORS)
	for sector: int in SECTORS:
		shape[sector] = _wind_shape(sector)
	_measure_shape()
	kills_by_type.resize(EnemyTypes.COUNT)
	_grow(256)


## Advances one tick. Does nothing once the night is over.
func step(input: NightInput) -> void:
	if over:
		return
	ev_kills.clear()
	ev_bite = 0.0
	ev_pulse = false
	ev_surge = false
	ev_front = false
	ev_new_types = 0
	ticks += 1
	time += dt
	director.step(self)
	_update_lantern(input)
	_move_enemies()
	towers.step(self)
	_reap()
	embers.step(self, input)
	peak_enemies = maxi(peak_enemies, e_count)
	if flame <= 0.0:
		flame = 0.0
		_finish(false)
	elif time >= params.duration:
		_finish(true)


## Adds a nightmare. Returns its index, or -1 when the night is full.
func spawn_enemy(type: int, x: float, y: float) -> int:
	if e_count >= MAX_ENEMIES or type < 0 or type >= EnemyTypes.COUNT:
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
	e_lit[index] = 1 if is_point_lit(x, y, EnemyTypes.RADIUS[type] * 0.5) else 0
	e_seed[index] = rng.next_float()
	e_count += 1
	var bit: int = 1 << type
	if _seen_types & bit == 0:
		_seen_types |= bit
		ev_new_types |= bit
	return index


## Spawns on the ring around the screen at the given angle.
func spawn_at_angle(type: int, angle: float) -> int:
	var radius: float = spawn_radius + rng.range_float(0.0, 70.0)
	return spawn_enemy(type, cos(angle) * radius, sin(angle) * radius)


func damage(index: int, amount: float) -> void:
	if e_hp[index] <= 0.0:
		return
	e_hp[index] -= amount
	e_hit[index] = 1.0


## True when the nightmare stands in the light, so towers can see it.
func is_lit(index: int) -> bool:
	return e_lit[index] == 1


func lit_count() -> int:
	var total: int = 0
	for index: int in e_count:
		total += e_lit[index]
	return total


## Share of the plain radius the light reaches in a direction.
func shape_at(angle: float) -> float:
	var at: float = fposmod(angle, TAU) / TAU * float(SECTORS)
	var first: int = int(at) % SECTORS
	var part: float = at - floorf(at)
	return shape[first] + (shape[(first + 1) % SECTORS] - shape[first]) * part


## How far the light reaches towards a point.
func light_towards(x: float, y: float) -> float:
	return light * shape_at(atan2(y, x))


## True when the point is inside the light.
func is_point_lit(x: float, y: float, slack: float = 0.0) -> bool:
	return sqrt(x * x + y * y) <= light_towards(x, y) + slack


## 0..1 strength of the flare cone in a direction, 0 while the lantern does not flare.
func flare_at(angle: float) -> float:
	if not flaring:
		return 0.0
	return pow(maxf(cos(angle - aim_angle), 0.0), FLARE_FOCUS)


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
	var outcome: NightResult = NightResult.new()
	outcome.survived = survived
	outcome.final_night = params.final_night
	outcome.depth = params.depth
	outcome.seconds = minf(time, params.duration)
	outcome.kills = kills
	var bonus: float = SURVIVE_BONUS if survived else 1.0
	outcome.embers = floori(embers.bank * bonus + 0.5)
	if not survived:
		# A lost night still pays for every second the flame was held.
		outcome.hold_embers = floori(NightParams.HOLD_EMBERS * progress() * params.ember_scale())
		outcome.embers += outcome.hold_embers
	outcome.held = progress()
	outcome.peak_enemies = peak_enemies
	outcome.kills_by_type = kills_by_type.duplicate()
	return outcome


func _finish(did_survive: bool) -> void:
	over = true
	survived = did_survive
	embers.bank_all()


func _update_lantern(input: NightInput) -> void:
	var needed: float = 0.0 if flaring else FLARE_MIN_OIL
	flaring = input.flare and oil > needed
	if flaring:
		oil = maxf(oil - params.flare_drain * dt, 0.0)
	else:
		oil = minf(oil + params.oil_regen * dt, params.oil_max)
	if input.cursor_active and input.cursor.length_squared() > 1.0:
		aim_angle = input.cursor.angle()
	var ease: float = minf(LIGHT_EASE * dt, 1.0)
	light += (params.light_radius - light) * ease
	var throw: float = params.flare_power * FLARE_REACH if flaring else 0.0
	for sector: int in SECTORS:
		var wanted: float = _wind_shape(sector)
		wanted *= 1.0 - minf(_wedge[sector], EnemyTypes.GLOOM_WEDGE_MAX)
		if throw > 0.0:
			wanted *= 1.0 + throw * flare_at(float(sector) * TAU / float(SECTORS))
		shape[sector] += (wanted - shape[sector]) * ease
	_measure_shape()
	flame = minf(flame + params.flame_regen * dt, params.flame_max)
	pulse_wait = maxf(pulse_wait - dt, 0.0)
	if input.pulse and pulse_ready():
		_pulse()


## The wind pushes the round light off centre: long downwind, short upwind.
func _wind_shape(sector: int) -> float:
	return 1.0 + (params.wind_power * cos(float(sector) * TAU / float(SECTORS) - params.wind_angle))


func _measure_shape() -> void:
	_shape_max = 0.0
	_shape_min = INF
	for sector: int in SECTORS:
		_shape_max = maxf(_shape_max, shape[sector])
		_shape_min = minf(_shape_min, shape[sector])


func _pulse() -> void:
	ev_pulse = true
	pulse_wait = params.pulse_cooldown
	var reach: float = light * 1.15
	for index: int in e_count:
		if e_dist[index] <= reach:
			e_stun[index] = PULSE_STUN
			damage(index, params.pulse_damage)


func _move_enemies() -> void:
	var push: float = params.pulse_push * 2.0 / (PULSE_STUN * PULSE_STUN)
	var hit_fade: float = dt * 6.0
	var glooms: int = 0
	var lit_reach: float = light * _shape_max + 40.0
	var lit_always: float = light * _shape_min
	var burn: float = params.flare_power * FLARE_BURN * dt
	_wedge.fill(0.0)
	for index: int in e_count:
		var x: float = e_x[index]
		var y: float = e_y[index]
		var distance: float = sqrt(x * x + y * y)
		var type: int = e_type[index]
		if e_hit[index] > 0.0:
			e_hit[index] -= hit_fade
		var stun: float = e_stun[index]
		if stun > 0.0:
			e_stun[index] = stun - dt
			if distance > 0.001:
				var shove: float = push * stun * dt / distance
				x += x * shove
				y += y * shove
				distance += push * stun * dt
		else:
			var speed: float = e_speed[index]
			if e_slow[index] > 0.0:
				e_slow[index] -= dt
				speed *= TowerTypes.BELL_SLOW
			if type == EnemyTypes.GLOOM and distance <= gloom_stop(x, y):
				glooms += 1
				speed = 0.0
				_eat_light(x, y)
				var heat: float = flare_at(atan2(y, x)) if flaring else 0.0
				if heat > 0.05:
					damage(index, burn * heat)
			var advance: float = speed * dt
			if distance > advance and advance > 0.0:
				var pull: float = advance / distance
				x -= x * pull
				y -= y * pull
				distance -= advance
		e_x[index] = x
		e_y[index] = y
		e_dist[index] = distance
		var lit: int = 0
		if distance <= lit_always:
			lit = 1
		elif distance <= lit_reach:
			if distance <= light_towards(x, y) + EnemyTypes.RADIUS[type] * 0.5:
				lit = 1
		e_lit[index] = lit
		if distance <= LANTERN_CORE and e_hp[index] > 0.0:
			var bite: float = EnemyTypes.BITE[type]
			flame -= bite
			ev_bite += bite
			e_hp[index] = BITTEN
	glooms_at_edge = glooms


## Where a gloom settles: just inside the edge the wind leaves on its side.
func gloom_stop(x: float, y: float) -> float:
	var bent: float = 1.0 + params.wind_power * cos(atan2(y, x) - params.wind_angle)
	return light * bent * GLOOM_EDGE


## A settled gloom darkens the wedge of light it sits in.
func _eat_light(x: float, y: float) -> void:
	var at: float = fposmod(atan2(y, x), TAU) / TAU * float(SECTORS)
	var middle: int = int(at + 0.5) % SECTORS
	_wedge[middle] += EnemyTypes.GLOOM_WEDGE
	_wedge[(middle + 1) % SECTORS] += EnemyTypes.GLOOM_WEDGE * 0.7
	_wedge[(middle + SECTORS - 1) % SECTORS] += EnemyTypes.GLOOM_WEDGE * 0.7
	_wedge[(middle + 2) % SECTORS] += EnemyTypes.GLOOM_WEDGE * 0.25
	_wedge[(middle + SECTORS - 2) % SECTORS] += EnemyTypes.GLOOM_WEDGE * 0.25


## Removes the dead: counts kills, drops embers, splits broods.
func _reap() -> void:
	var index: int = e_count - 1
	while index >= 0:
		if e_hp[index] <= 0.0:
			var type: int = e_type[index]
			var x: float = e_x[index]
			var y: float = e_y[index]
			var was_killed: bool = e_hp[index] > BITTEN * 0.5
			_remove(index)
			if was_killed:
				kills += 1
				kills_by_type[type] += 1
				ev_kills.append(x)
				ev_kills.append(y)
				ev_kills.append(float(type))
				embers.drop(x, y, EnemyTypes.EMBERS[type] * params.ember_scale())
				if type == EnemyTypes.BROOD:
					_split(x, y)
		index -= 1


func _split(x: float, y: float) -> void:
	for piece: int in EnemyTypes.BROOD_SPLIT:
		var angle: float = rng.range_float(0.0, TAU)
		var child: int = spawn_enemy(EnemyTypes.MITE, x + cos(angle) * 14.0, y + sin(angle) * 14.0)
		if child >= 0:
			e_stun[child] = 0.12


func _remove(index: int) -> void:
	var last: int = e_count - 1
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
		e_seed[index] = e_seed[last]
	e_count = last


func _grow(capacity: int) -> void:
	_capacity = mini(maxi(capacity, 16), MAX_ENEMIES)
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
	e_seed.resize(_capacity)
