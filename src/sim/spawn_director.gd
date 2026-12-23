class_name SpawnDirector
extends RefCounted
## Decides when and where nightmares appear: a stream that thickens through the night,
## surges from one side, and a last wave on the final night.

## Enemies per second at depth 0 before the ramp.
const BASE_RATE: float = 2.0
## A night begins in the middle of things: what would have come in so many seconds before it is
## already on its way, the first of it a step outside the light.
const AHEAD_SECONDS: float = 9.0
const AHEAD_GAP: float = 14.0
## The first depth is where people learn to set a post: half as many, and a few steps further.
const FIRST_GAP: float = 88.0
const FIRST_SHARE: float = 0.5
const RAMP_START: float = 0.5
const RAMP_GAIN: float = 0.85
const RAMP_GAIN_STEP: float = 0.25
const RAMP_GAIN_MAX: float = 2.4
const RAMP_POWER: float = 1.3
const FIRST_SURGE: float = 12.0
const SURGE_EVERY: float = 17.0
const SURGE_SECONDS: float = 1.4
const SURGE_ARC: float = 0.4
const LAST_WAVE_AT: float = 0.8
const LAST_WAVE_ARC: float = 0.7

## The horde masses on one side. The side changes every FRONT_SECONDS and the next one
## is announced FRONT_WARN seconds ahead.
const FRONT_SECONDS: float = 22.0
const FRONT_WARN: float = 4.0
## On a bridge the horde does not always change the end it comes from.
const BRIDGE_TURNS: float = 0.7
## At the mill it walks in the shadow of one arm and often changes to the other one.
const MILL_TURNS: float = 0.6
## A night of tides: the stream swells for TIDE_HIGH seconds of every TIDE_EVERY and ebbs
## between, so strong and so weak.
const TIDE_EVERY: float = 14.0
const TIDE_HIGH: float = 8.0
const TIDE_STRONG: float = 1.9
const TIDE_WEAK: float = 0.25
## A fight that outlasts the night gets thicker by this share every second.
const OVERTIME_GAIN: float = 0.02
const FRONT_ARC: float = 0.42
## Share of the stream that comes from the front, and from the flank on deep nights.
const FRONT_SHARE: float = 0.97
const FLANK_SHARE: float = 0.12
const FLANK_DEPTH: int = 5
const FLANK_TURN: float = 2.2
## Whisperers come from behind: this far to each side of the way opposite to the front.
const BEHIND_ARC: float = 0.8
## Kinds that come in packs on devices that cannot draw and move a horde of thousands, see
## NightParams.pack_from: one nightmare for two or three of them.
const PACKS: PackedInt32Array = [
	EnemyTypes.MITE, EnemyTypes.SKITTER, EnemyTypes.BROOD, EnemyTypes.HULK
]

var surges: int = 0
## Side the horde comes from now, radians.
var front_angle: float = 0.0
## Side it comes from next. Only means something while front_warning is true.
var next_front_angle: float = 0.0
var front_warning: bool = false
var fronts: int = 0
var last_wave_done: bool = false

var _stream: float = 0.0
var _surge_in: float = FIRST_SURGE
var _surge_left: int = 0
var _surge_carry: float = 0.0
var _surge_rate: float = 0.0
var _surge_angle: float = 0.0
var _front_in: float = 0.0
var _front_set: bool = false
## The place has only two ways in, opposite to each other.
var _two_ends: bool = false
var _far_arm: bool = false
var _weights: PackedFloat32Array = PackedFloat32Array()
## Nightmares of each kind that wait for their pack to fill up.
var _waiting: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	_weights.resize(EnemyTypes.COUNT)
	_waiting.resize(EnemyTypes.COUNT)


## Stream rate in enemies per second at a moment of the night.
static func rate_at(params: NightParams, time: float) -> float:
	var part: float = clampf(time / params.duration, 0.0, 1.0)
	var overtime: float = 1.0 + maxf(time - params.duration, 0.0) * OVERTIME_GAIN
	var gain: float = minf(RAMP_GAIN + RAMP_GAIN_STEP * float(params.depth), RAMP_GAIN_MAX)
	var ramp: float = RAMP_START + gain * pow(part, RAMP_POWER)
	return BASE_RATE * params.density() * overtime * ramp * tide_at(params, time)


## Share of the plain stream that comes now: 1 on most nights, high or low on one of tides.
static func tide_at(params: NightParams, time: float) -> float:
	if not params.tides:
		return 1.0
	return TIDE_STRONG if is_high_tide(time) else TIDE_WEAK


static func is_high_tide(time: float) -> bool:
	return fposmod(time, TIDE_EVERY) < TIDE_HIGH


## True when the type can spawn at this depth and time.
static func is_available(type: int, depth: int, time: float) -> bool:
	var min_depth: int = EnemyTypes.MIN_DEPTH[type]
	if depth < min_depth:
		return false
	var wait: float = EnemyTypes.MIN_TIME[type]
	if depth > min_depth:
		wait *= 0.4
	return time >= wait


func step(sim: NightSim) -> void:
	var params: NightParams = sim.params
	var rate: float = rate_at(params, sim.time)
	var opens: bool = not _front_set
	_step_front(sim)
	if opens:
		_send_ahead(sim, rate)
	_stream += rate * sim.dt
	while _stream >= 1.0:
		_stream -= 1.0
		var type: int = pick_type(sim)
		# Light-eaters sneak in from any side: they go for the light, not for the flame.
		_send(sim, type, _angle_for(sim, type))
	_step_surge(sim, rate)
	if params.final_night and not last_wave_done and sim.progress() >= LAST_WAVE_AT:
		_last_wave(sim, rate)


## How far outside the light the first of them stands.
static func ahead_gap(depth: int) -> float:
	return FIRST_GAP if depth == 0 else AHEAD_GAP


## The stream of the seconds before the night, evenly along its way.
func _send_ahead(sim: NightSim, rate: float) -> void:
	var many: int = ceili(rate * AHEAD_SECONDS * (FIRST_SHARE if sim.params.depth == 0 else 1.0))
	for place: int in many:
		var walked: float = AHEAD_SECONDS * (1.0 - float(place) / float(many))
		var type: int = pick_type(sim)
		_walk_ahead(sim, sim.spawn_at_angle(type, _angle_for(sim, type)), walked)


## Puts a new one as far on its way to the light as it comes in some seconds.
func _walk_ahead(sim: NightSim, index: int, seconds: float) -> void:
	if index < 0:
		return
	var at: Vector2 = Vector2(sim.e_x[index], sim.e_y[index])
	var far: float = at.length()
	var edge: float = sim.light_towards(at.x, at.y) + ahead_gap(sim.params.depth)
	at *= maxf(far - EnemyTypes.SPEED[sim.e_type[index]] * seconds, minf(edge, far)) / far
	sim.e_x[index] = at.x
	sim.e_y[index] = at.y
	sim.e_dist[index] = sqrt(at.x * at.x + at.y * at.y)


## How many nightmares of a kind walk as one now.
static func pack_size(params: NightParams, type: int, alive: int) -> int:
	if params.pack_from <= 0 or alive < params.pack_from or not PACKS.has(type):
		return 1
	return 2 if alive < params.pack_from * 3 / 2 else 3


## Sends one nightmare from a side, or keeps it back until its pack is complete.
func _send(sim: NightSim, type: int, angle: float) -> void:
	var size: int = pack_size(sim.params, type, sim.e_count)
	_waiting[type] += 1
	if _waiting[type] < size:
		return
	var members: int = _waiting[type]
	_waiting[type] = 0
	var index: int = sim.spawn_at_angle(type, angle)
	if index >= 0 and members > 1:
		sim.pack(index, members)


func flank_share(sim: NightSim) -> float:
	if sim.params.flank_share >= 0.0:
		return sim.params.flank_share
	return FLANK_SHARE if sim.params.depth >= FLANK_DEPTH else 0.0


## Whisperers come from behind the posts.
func _angle_for(sim: NightSim, type: int) -> float:
	if type == EnemyTypes.GLOOM:
		return sim.rng.range_float(0.0, TAU)
	if type == EnemyTypes.WHISPER:
		return front_angle + PI + sim.rng.range_float(-BEHIND_ARC, BEHIND_ARC)
	return _stream_angle(sim)


func flank_angle() -> float:
	return front_angle + (PI if _two_ends else FLANK_TURN)


func _step_front(sim: NightSim) -> void:
	if not _front_set:
		_front_set = true
		_two_ends = sim.terrain.is_bridge or sim.terrain.has_sails
		front_angle = sim.terrain.snap(sim.rng.range_float(0.0, TAU))
		if sim.terrain.has_sails:
			front_angle = sim.terrain.sail_angle
		_front_in = sim.params.front_seconds
		fronts = 1
		sim.ev_front = true
		sim.ev_front_angle = front_angle
		return
	_front_in -= sim.dt
	if sim.terrain.has_sails:
		front_angle = fposmod(sim.terrain.sail_angle + (PI if _far_arm else 0.0), TAU)
	var warn: float = minf(sim.params.front_warn, sim.params.front_seconds * 0.45)
	if not front_warning and _front_in <= warn:
		front_warning = true
		next_front_angle = _next_side(sim)
		sim.ev_front = true
		sim.ev_front_angle = next_front_angle
	if _front_in <= 0.0:
		if sim.terrain.has_sails:
			var off: float = angle_difference(sim.terrain.sail_angle, next_front_angle)
			_far_arm = absf(off) > PI * 0.5
		front_angle = fposmod(next_front_angle, TAU)
		front_warning = false
		_front_in = sim.params.front_seconds
		fronts += 1


## The side the horde turns to. On a bridge it may stay where it is: the eyes tell.
func _next_side(sim: NightSim) -> float:
	if sim.terrain.has_sails:
		var arm: float = sim.terrain.sail_in(_front_in) + (PI if _far_arm else 0.0)
		return arm + (PI if sim.rng.chance(MILL_TURNS) else 0.0)
	if _two_ends:
		return front_angle + (PI if sim.rng.chance(BRIDGE_TURNS) else 0.0)
	return front_angle + sim.rng.range_float(1.3, TAU - 1.3)


func _stream_angle(sim: NightSim) -> float:
	var roll: float = sim.rng.next_float()
	var flank: float = flank_share(sim)
	if roll < flank:
		return flank_angle() + sim.rng.range_float(-FRONT_ARC, FRONT_ARC)
	if roll < FRONT_SHARE:
		return front_angle + sim.rng.range_float(-FRONT_ARC, FRONT_ARC)
	return sim.rng.range_float(0.0, TAU)


## How often a kind comes once it can: most grow more common the deeper the place, the
## late kinds (EnemyTypes.STAY_RARE) stay as rare as they start.
static func weight_of(type: int, params: NightParams) -> float:
	var weight: float = EnemyTypes.WEIGHT[type]
	if type != EnemyTypes.MITE and not EnemyTypes.STAY_RARE.has(type):
		var extra: int = maxi(params.depth - EnemyTypes.MIN_DEPTH[type], 0)
		weight *= 1.0 + 0.2 * float(mini(extra, 6))
	if params.candle.is_empty():
		# What is met on the way back comes from everywhere.
		weight *= Places.at_home(params.place, type)
	if type == EnemyTypes.SKITTER:
		weight *= params.skitter_mult
	elif type == EnemyTypes.GLOOM:
		weight *= params.gloom_mult
	return weight


## Weighted random type among those available now.
func pick_type(sim: NightSim) -> int:
	var depth: int = sim.params.depth
	for type: int in EnemyTypes.COMMON:
		var weight: float = 0.0
		var early: bool = type == EnemyTypes.GLOOM and sim.params.gloom_always
		if early or is_available(type, depth, sim.time):
			weight = weight_of(type, sim.params)
		_weights[type] = weight
	var picked: int = sim.rng.weighted_index(_weights)
	return maxi(picked, EnemyTypes.MITE)


func _step_surge(sim: NightSim, rate: float) -> void:
	_surge_in -= sim.dt
	if _surge_in <= 0.0 and rate > 0.0:
		_surge_in = SURGE_EVERY
		surges += 1
		_surge_left = 5 + int(rate * 2.2)
		_surge_rate = float(_surge_left) / SURGE_SECONDS
		_surge_angle = front_angle
		_surge_carry = 0.0
		sim.ev_surge = true
		sim.ev_surge_angle = _surge_angle
	if _surge_left <= 0:
		return
	_surge_carry += _surge_rate * sim.dt
	while _surge_carry >= 1.0 and _surge_left > 0:
		_surge_carry -= 1.0
		_surge_left -= 1
		var angle: float = _surge_angle + sim.rng.range_float(-SURGE_ARC, SURGE_ARC)
		_send(sim, pick_type(sim), angle)


## The last push before the dawn: something from every side, most of it and all the hulks
## from the front.
func _last_wave(sim: NightSim, rate: float) -> void:
	last_wave_done = true
	var ring: int = 24 + int(rate * 3.0)
	var offset: float = sim.rng.range_float(0.0, TAU)
	for index: int in ring:
		var angle: float = offset + TAU * float(index) / float(ring)
		if index % 3 != 0:
			angle = front_angle + sim.rng.range_float(-LAST_WAVE_ARC, LAST_WAVE_ARC)
		_send(sim, pick_type(sim), angle)
	var hulks: int = 2 + sim.params.depth / 3
	for index: int in hulks:
		var spread: float = (float(index) + 0.5) / float(hulks) * 2.0 - 1.0
		_send(sim, EnemyTypes.HULK, front_angle + spread * LAST_WAVE_ARC)
	sim.ev_surge = true
	sim.ev_surge_angle = front_angle
