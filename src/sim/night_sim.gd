class_name NightSim
extends RefCounted
## One night: a lantern at 0,0, nightmares walking in from the dark, towers that only work
## inside the light, embers that fall where nightmares die. Deterministic for a seed and a
## tick length. The view reads the public arrays and the ev_* fields after every step.

## Nightmares closer than this bite the flame.
const LANTERN_CORE: float = 26.0
const SPAWN_RADIUS: float = 780.0
const MAX_ENEMIES: int = 6000
## Oil needed to start a flare (stops flicker at empty).
const FLARE_MIN_OIL: float = 8.0
const PULSE_STUN: float = 0.6
const LIGHT_EASE: float = 5.0
## How far inside the light edge a gloom settles.
const GLOOM_EDGE: float = 0.9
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
## Current light radius: base, flare and glooms eating it.
var light: float = 0.0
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
## Bit per enemy type that spawned for the first time this night.
var ev_new_types: int = 0

var _seen_types: int = 0
var _capacity: int = 0


func _init(night_params: NightParams, tick_seconds: float = 1.0 / 60.0) -> void:
	params = night_params
	rng = SimRng.new(night_params.seed_value)
	dt = tick_seconds
	flame = params.flame_max
	oil = params.oil_max
	light = params.light_radius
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
	e_seed[index] = rng.next_float()
	e_count += 1
	var bit: int = 1 << type
	if _seen_types & bit == 0:
		_seen_types |= bit
		ev_new_types |= bit
	return index


## Spawns on the ring around the screen at the given angle.
func spawn_at_angle(type: int, angle: float) -> int:
	var radius: float = SPAWN_RADIUS + rng.range_float(0.0, 70.0)
	return spawn_enemy(type, cos(angle) * radius, sin(angle) * radius)


func damage(index: int, amount: float) -> void:
	if e_hp[index] <= 0.0:
		return
	e_hp[index] -= amount
	e_hit[index] = 1.0


## True when the nightmare stands in the light, so towers can see it.
func is_lit(index: int) -> bool:
	return e_dist[index] <= light + EnemyTypes.RADIUS[e_type[index]] * 0.5


func lit_count() -> int:
	var total: int = 0
	for index: int in e_count:
		if e_dist[index] <= light:
			total += 1
	return total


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
	var eaten: float = minf(
		EnemyTypes.GLOOM_SHRINK * float(glooms_at_edge), EnemyTypes.GLOOM_SHRINK_MAX
	)
	var boost: float = 1.0 + (params.flare_power if flaring else 0.0)
	var target: float = params.light_radius * boost * (1.0 - eaten)
	light += (target - light) * minf(LIGHT_EASE * dt, 1.0)
	flame = minf(flame + params.flame_regen * dt, params.flame_max)
	pulse_wait = maxf(pulse_wait - dt, 0.0)
	if input.pulse and pulse_ready():
		_pulse()


func _pulse() -> void:
	ev_pulse = true
	pulse_wait = params.pulse_cooldown
	var reach: float = light * 1.15
	for index: int in e_count:
		if e_dist[index] <= reach:
			e_stun[index] = PULSE_STUN
			damage(index, params.pulse_damage)


func _move_enemies() -> void:
	var gloom_stop: float = light * GLOOM_EDGE
	var push: float = params.pulse_push * 2.0 / (PULSE_STUN * PULSE_STUN)
	var hit_fade: float = dt * 6.0
	var glooms: int = 0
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
			if type == EnemyTypes.GLOOM and distance <= gloom_stop:
				glooms += 1
				speed = 0.0
			var advance: float = speed * dt
			if distance > advance and advance > 0.0:
				var pull: float = advance / distance
				x -= x * pull
				y -= y * pull
				distance -= advance
		e_x[index] = x
		e_y[index] = y
		e_dist[index] = distance
		if distance <= LANTERN_CORE and e_hp[index] > 0.0:
			var bite: float = EnemyTypes.BITE[type]
			flame -= bite
			ev_bite += bite
			e_hp[index] = BITTEN
	glooms_at_edge = glooms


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
	e_seed.resize(_capacity)
