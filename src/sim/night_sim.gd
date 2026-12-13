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
const SURVIVE_BONUS: float = 1.25
const BITTEN: float = -1000000.0

var params: NightParams
var rng: SimRng
var towers: NightTowers = NightTowers.new()
var embers: NightEmbers = NightEmbers.new()
var director: SpawnDirector = SpawnDirector.new()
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
var oil: float = 0.0
var flaring: bool = false
## Plain light radius, before the flare and the glooms bend it.
var light: float = 0.0
## Light reach per direction as a share of the plain radius: above 1 where the flare
## points, below 1 where a gloom eats a wedge.
var shape: PackedFloat32Array = PackedFloat32Array()
## Direction the flare points at, radians. Follows the pointer.
var aim_angle: float = -PI * 0.5
## Strength of the second cone that water throws back to the other side, 0 for none.
var mirror: float = 0.0
## Direction the wind blows now. A tempest turns it.
var wind_angle: float = 0.0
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
## 1 while the nightmare wades through water.
var e_wet: PackedByteArray = PackedByteArray()
## Fixed random number per nightmare, for animation phase.
var e_seed: PackedFloat32Array = PackedFloat32Array()

## Events of the last step. x, y, type per kill.
var ev_kills: PackedFloat32Array = PackedFloat32Array()
var ev_bite: float = 0.0
var ev_pulse: bool = false
## The flame burst out of the cone when the flare was let go.
var ev_flashover: bool = false
## Nightmares the backdraft threw off the bridge.
var ev_fallen: int = 0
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
## Share of the light per direction that wind and water leave, before flare and glooms.
var _base: PackedFloat32Array = PackedFloat32Array()
## What is left of the flare where it pointed, per direction.
var _after: PackedFloat32Array = PackedFloat32Array()
var _held_flare: float = 0.0
var _burst_angle: float = 0.0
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
	terrain = Terrain.new(params.place, SECTORS)
	wind_angle = params.wind_angle
	if params.boss:
		boss = NightBoss.new()
	shape.resize(SECTORS)
	_wedge.resize(SECTORS)
	_base.resize(SECTORS)
	_after.resize(SECTORS)
	_bend_light()
	for sector: int in SECTORS:
		shape[sector] = minf(_base[sector], terrain.block[sector] / light)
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
	ev_flashover = false
	ev_fallen = 0
	ev_surge = false
	ev_front = false
	ev_new_types = 0
	towers.ev_marched = false
	ticks += 1
	time += dt
	director.step(self)
	_update_lantern(input)
	terrain.step(self)
	_move_enemies()
	if boss != null:
		boss.step(self)
	if input.march:
		towers.march(self, aim_angle)
	towers.step(self)
	_reap()
	embers.step(self, input)
	peak_enemies = maxi(peak_enemies, e_count)
	if flame <= 0.0:
		flame = 0.0
		_finish(false)
	elif boss != null:
		# The dawn waits for the moth, however long that takes.
		if boss.mood == NightBoss.Mood.DEAD:
			_finish(true)
	elif time >= params.duration:
		_finish(true)


## Adds a nightmare. Returns its index, or -1 when the night is full.
func spawn_enemy(type: int, x: float, y: float) -> int:
	if e_count >= MAX_ENEMIES or type < 0 or type >= EnemyTypes.COUNT:
		return -1
	if type == EnemyTypes.MOTH and boss == null:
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
	e_wet[index] = 1 if terrain.is_water(x, y) else 0
	e_count += 1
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


func damage(index: int, amount: float) -> void:
	if e_hp[index] <= 0.0:
		return
	if e_type[index] == EnemyTypes.MOTH:
		boss.hurt(amount)
		e_hit[index] = maxf(e_hit[index], 0.6)
		return
	if params.brittle > 0.0 and e_slow[index] > 0.0:
		amount *= 1.0 + params.brittle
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
	return _cone(cos(angle - aim_angle))


## The cone by the cosine to the aim, with the cone that water throws back behind it.
func _cone(along: float) -> float:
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
	outcome.place = params.place
	outcome.modifier = params.modifier
	outcome.boss_rounds = boss.rounds if boss != null else 0
	outcome.kills_by_type = kills_by_type.duplicate()
	return outcome


func _finish(did_survive: bool) -> void:
	over = true
	survived = did_survive
	embers.bank_all()


func _update_lantern(input: NightInput) -> void:
	if input.cursor_active and input.cursor.length_squared() > 1.0:
		aim_angle = input.cursor.angle()
	_work_flare(input)
	if params.wind_turn != 0.0:
		wind_angle += params.wind_turn * dt
		_bend_light()
	var ease: float = minf(LIGHT_EASE * dt, 1.0)
	light += (params.light_radius - light) * ease
	var throw: float = params.flare_power * FLARE_REACH
	var fade: float = dt / params.afterglow if params.afterglow > 0.0 else 1.0
	for sector: int in SECTORS:
		var wanted: float = _base[sector]
		wanted *= 1.0 - minf(_wedge[sector], EnemyTypes.GLOOM_WEDGE_MAX)
		var glow: float = maxf(_after[sector] - fade, 0.0)
		if flaring:
			glow = maxf(glow, _cone(cos(float(sector) * SECTOR - aim_angle)))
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
		_flashover()
	_held_flare = 0.0


## The wind pushes the round light off centre: long downwind, short upwind. Water carries
## the light further.
func _bend_light() -> void:
	for sector: int in SECTORS:
		var bent: float = 1.0 + params.wind_power * cos(float(sector) * SECTOR - wind_angle)
		_base[sector] = bent * (1.0 + terrain.stretch[sector])


func _measure_shape() -> void:
	_shape_max = 0.0
	_shape_min = INF
	for sector: int in SECTORS:
		_shape_max = maxf(_shape_max, shape[sector])
		_shape_min = minf(_shape_min, shape[sector])


func _pulse() -> void:
	ev_pulse = true
	pulse_wait = params.pulse_cooldown
	throw_back(light * 1.15, params.pulse_damage)


## Stuns and hits everything within reach. Nothing holds on to loose planks: whatever
## stands there falls into the gorge.
func throw_back(reach: float, amount: float) -> void:
	for index: int in e_count:
		if e_dist[index] > reach or e_type[index] == EnemyTypes.MOTH:
			continue
		e_stun[index] = PULSE_STUN
		if terrain.is_bridge and e_type[index] != EnemyTypes.GLOOM:
			if terrain.on_planks(e_x[index], e_y[index]):
				ev_fallen += 1
				damage(index, e_hp[index] + 1.0)
				continue
		damage(index, amount)


## Letting go of a long flare throws a burst down the cone.
func _flashover() -> void:
	ev_flashover = true
	var way: Vector2 = Vector2.RIGHT.rotated(_burst_angle)
	var reach: float = light * (1.0 + params.flare_power * FLARE_REACH)
	for index: int in e_count:
		var distance: float = maxf(e_dist[index], 0.001)
		if distance > reach or e_type[index] == EnemyTypes.MOTH:
			continue
		if (e_x[index] * way.x + e_y[index] * way.y) / distance < FLASHOVER_CONE:
			continue
		e_stun[index] = PULSE_STUN
		damage(index, params.flashover * params.damage_mult)


func _move_enemies() -> void:
	var push: float = params.pulse_push * 2.0 / (PULSE_STUN * PULSE_STUN)
	var hit_fade: float = dt * 6.0
	var glooms: int = 0
	var lit_reach: float = light * _shape_max + 40.0
	var lit_always: float = light * _shape_min
	var burn: float = params.flare_power * FLARE_BURN * params.gloom_burn_mult * dt
	var scorch: float = params.cone_burn * params.damage_mult * dt if flaring else 0.0
	var aim_x: float = cos(aim_angle)
	var aim_y: float = sin(aim_angle)
	var has_water: bool = not terrain.pools.is_empty()
	var has_stones: bool = not terrain.stones.is_empty()
	_wedge.fill(0.0)
	for index: int in e_count:
		var x: float = e_x[index]
		var y: float = e_y[index]
		var distance: float = sqrt(x * x + y * y)
		var type: int = e_type[index]
		if e_hit[index] > 0.0:
			e_hit[index] -= hit_fade
		if type == EnemyTypes.MOTH:
			continue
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
			if has_water:
				# Every nightmare looks at its feet a few times a second, not every tick.
				if (index + ticks) & 7 == 0:
					e_wet[index] = 1 if terrain.is_water(x, y) else 0
				if e_wet[index] == 1 and type != EnemyTypes.SKITTER and type != EnemyTypes.GLOOM:
					speed *= Terrain.WATER_SLOW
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
				if has_stones and terrain.has_stone_at(distance) and type != EnemyTypes.GLOOM:
					var free: Vector2 = terrain.around_stones(
						Vector2(x, y), EnemyTypes.RADIUS[type], advance
					)
					x = free.x
					y = free.y
					distance = free.length()
		e_x[index] = x
		e_y[index] = y
		e_dist[index] = distance
		var lit: int = 0
		if distance <= lit_always:
			lit = 1
		elif distance <= lit_reach:
			if distance <= light_towards(x, y) + EnemyTypes.RADIUS[type] * 0.5:
				lit = 1
		if lit == 0 and terrain.lamps > 0 and terrain.lamp_lit(x, y):
			lit = 1
		e_lit[index] = lit
		if scorch > 0.0 and lit == 1 and distance > 0.001:
			var strength: float = _cone((x * aim_x + y * aim_y) / distance)
			if strength > 0.1:
				e_hp[index] -= scorch * strength
				e_hit[index] = maxf(e_hit[index], 0.3)
		if distance <= LANTERN_CORE and e_hp[index] > 0.0:
			var bite: float = EnemyTypes.BITE[type]
			flame -= bite
			ev_bite += bite
			e_hp[index] = BITTEN
	glooms_at_edge = glooms


## Where a gloom settles: just inside the edge the wind leaves on its side.
func gloom_stop(x: float, y: float) -> float:
	return light * base_at(atan2(y, x)) * GLOOM_EDGE


## A settled gloom darkens the wedge of light it sits in.
func _eat_light(x: float, y: float) -> void:
	var middle: int = int(fposmod(atan2(y, x), TAU) / TAU * float(SECTORS) + 0.5) % SECTORS
	for off: int in range(-5, 6):
		var share: float = 1.0 - absf(float(off)) / 6.0
		_wedge[posmod(middle + off, SECTORS)] += EnemyTypes.GLOOM_WEDGE * minf(share * 1.25, 1.0)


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
				if params.cone_oil > 0.0 and flaring and flare_at(atan2(y, x)) > 0.3:
					oil = minf(oil + params.cone_oil, params.oil_max)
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
		e_wet[index] = e_wet[last]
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
	e_wet.resize(_capacity)
