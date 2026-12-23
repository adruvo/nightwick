class_name StoneBoss
extends NightBoss
## The Fifth Stone, the last night of the ring. There were four stones yesterday. It comes for the
## flame in heavy steps, throws a shadow like the others and puts the posts behind it to sleep, but
## it only moves while no flare lies on it. A flare that holds it warms it like any stone: hot, it
## splits open and burns, a lamp for the posts and the only time it can be hurt. Then the earth
## takes it and gives it back on another side. When it breaks the four old stones take fire one
## after the other, the ring closes, and nothing that stands inside is left.

enum Gait { RISE, WALK, SINK }

## The night goes on with four stones for a while, so that the fifth is noticed.
const COMES_AT: float = 30.0
const RISE_SECONDS: float = 1.8
const SINK_SECONDS: float = 1.2
## Where it comes out of the earth, and the gaps between the four stones it takes, in radians.
const FROM: float = 285.0
const GAPS: PackedFloat32Array = [1.40, 3.09, 4.55, 5.99]
## One step: how often, how much of that time it moves, and how fast it is on the whole.
const HEAVE_EVERY: float = 1.5
const HEAVE_SHARE: float = 0.45
const PACE: float = 17.0
## A flare this strong holds it. Seconds of a full one that open it, and how fast it cools.
const HELD_BY: float = 0.3
const HEAT_SECONDS: float = 1.2
const COOLS: float = 0.05
## It stops this close, leans over the flame for so long and lets itself fall.
const LEANS_AT: float = 78.0
const LEAN_SECONDS: float = 2.8
const WARNS_AT: float = 60.0
const BURNS_AT: float = 0.86
const THICK: float = 27.0
## Seconds between two stones that answer, how far their fire reaches then, and what it does.
const ANSWER: float = 0.6
const ANSWER_REACH: float = 150.0
const ANSWER_BURNS: float = 1000.0

var gait: Gait = Gait.RISE
## Where its furrow starts.
var from: float = FROM
## It let itself fall on the flame in the last step, and it set its foot down.
var ev_slam: bool = false
var ev_heave: bool = false

var _gait_left: float = RISE_SECONDS
var _heave: float = 0.0
var _leaning: float = 0.0
var _held: bool = false
var _reachable: bool = false
## Seconds since it broke, below zero while it lives.
var _broken: float = -1.0
var _answered: int = 0


func kind() -> int:
	return EnemyTypes.STONE


func wakes_at() -> float:
	return COMES_AT


func wants_flare() -> bool:
	return mood != Mood.BARE and _reachable


func is_diving_soon() -> bool:
	return mood == Mood.CIRCLE and gait == Gait.WALK and _distance < LEANS_AT + WARNS_AT


## True while the flare holds it where it stands.
func is_held() -> bool:
	return _held


## True once it is broken and the ring closes.
func is_closing() -> bool:
	return _broken >= 0.0


## How many stones have answered, and how far the fire of the last one is on its way to the next.
func closed() -> float:
	return clampf(_broken / ANSWER, 0.0, float(GAPS.size() + 1))


## How far it stands out of the earth.
func form() -> float:
	if is_closing():
		return 1.0 - 0.42 * smoothstep(0.3, 1.0, closed() / float(GAPS.size() + 1))
	match gait:
		Gait.RISE:
			return 1.0 - _gait_left / RISE_SECONDS
		Gait.SINK:
			return _gait_left / SINK_SECONDS
	return 1.0


## How far it leans over the flame, a little with every step.
func lean() -> float:
	if mood == Mood.DIVE:
		return smoothstep(0.0, 1.0, _leaning / LEAN_SECONDS)
	if mood == Mood.CIRCLE and gait == Gait.WALK and not _held:
		return 0.12 * sin(PI * clampf(_heave / (HEAVE_EVERY * HEAVE_SHARE), 0.0, 1.0))
	return 0.0


func lamp() -> float:
	return Terrain.KINDLED_RADIUS if mood == Mood.BARE else 0.0


func hurt(amount: float) -> void:
	if not is_closing():
		super(amount)


func step(sim: NightSim) -> void:
	ev_slam = false
	ev_heave = false
	super(sim)
	var stands: bool = is_awake() and mood != Mood.BARE and gait == Gait.WALK
	sim.terrain.cast_shadow(position() if stands else Vector2.ZERO, THICK)


func _wake(sim: NightSim) -> void:
	super(sim)
	if gait == Gait.RISE and _gait_left == RISE_SECONDS:
		_stand_in(sim, _gap_near(sim.director.front_angle))


func _feel_flare(sim: NightSim) -> void:
	_held = false
	_reachable = false
	if mood == Mood.BARE or gait != Gait.WALK:
		return
	var glow: float = sim.flare_at(angle)
	# The stone itself stops the light, so where it stands is as far as the light goes.
	var touched: bool = sim.light_towards(position().x, position().y) >= _distance - 14.0
	var throw: float = 1.0 + sim.params.flare_power * NightSim.FLARE_REACH
	_reachable = _distance < sim.light * throw * 0.94
	if glow > HELD_BY and touched:
		_held = true
		shroud -= glow * sim.dt / HEAT_SECONDS
	else:
		shroud = minf(shroud + COOLS * sim.dt, 1.0)
	if shroud <= 0.0:
		shroud = 0.0
		_leaning = 0.0
		_lay_bare(BARE_SECONDS)


func _circle(sim: NightSim) -> void:
	if gait != Gait.WALK:
		_gait_left -= sim.dt
		if _gait_left > 0.0:
			return
		if gait == Gait.SINK:
			_stand_in(sim, _other_gap(sim))
			return
		gait = Gait.WALK
		_heave = 0.0
	_call(sim, EnemyTypes.MITE)
	if _held:
		return
	var before: float = _heave
	_heave = fmod(_heave + sim.dt, HEAVE_EVERY)
	if _heave < before or before == 0.0:
		ev_heave = true
	if _heave < HEAVE_EVERY * HEAVE_SHARE:
		_distance -= PACE / HEAVE_SHARE * sim.dt
	if _distance <= LEANS_AT:
		_distance = LEANS_AT
		_leaning = 0.0
		mood = Mood.DIVE
		ev_dive = true


## It leans over the flame, slower than a hand finds the flare.
func _dive(sim: NightSim) -> void:
	if _held:
		return
	_leaning += sim.dt
	if _leaning < LEAN_SECONDS:
		return
	_leaning = 0.0
	ev_slam = true
	_bite(sim)
	_back_to_circle(sim)


func _lie_bare(sim: NightSim) -> void:
	if is_closing():
		_close_ring(sim)
		return
	var near: float = minf(_distance, sim.light * sim.base_at(angle) * BURNS_AT)
	_distance = move_toward(_distance, near, 70.0 * sim.dt)
	if hp <= 0.0:
		_broken = 0.0
		return
	_count_down(sim)


## The old stones answer, one after the other. Nothing puts the flame out any more.
func _close_ring(sim: NightSim) -> void:
	_broken += sim.dt
	sim.flame = maxf(sim.flame, 1.0)
	var stones: PackedVector3Array = sim.terrain.stones
	if _answered < stones.size():
		if _broken >= ANSWER * float(_answered + 1):
			var stone: Vector3 = stones[_answered]
			sim.terrain.kindle(_answered)
			sim.grid.damage_round(sim, stone.x, stone.y, ANSWER_REACH, ANSWER_BURNS)
			_answered += 1
		return
	if _broken < ANSWER * float(stones.size() + 2):
		return
	sim.grid.damage_round(sim, 0.0, 0.0, sim.light * 1.3, ANSWER_BURNS)
	mood = Mood.DEAD
	ev_dead = true
	sim.e_hp[_slot] = 0.0
	sim.any_fell = true


func _back_to_circle(_sim: NightSim) -> void:
	mood = Mood.CIRCLE
	gait = Gait.SINK
	_gait_left = SINK_SECONDS


func _stand_in(sim: NightSim, gap: float) -> void:
	angle = gap
	gait = Gait.RISE
	_gait_left = RISE_SECONDS - 0.001
	shroud = 1.0
	from = maxf(FROM, sim.light * 1.2)
	from = minf(from, FARTHEST)
	_distance = from


func _gap_near(side: float) -> float:
	var best: float = GAPS[0]
	for gap: float in GAPS:
		if absf(angle_difference(gap, side)) < absf(angle_difference(best, side)):
			best = gap
	return best


func _other_gap(sim: NightSim) -> float:
	var free: PackedFloat32Array = PackedFloat32Array()
	for gap: float in GAPS:
		if absf(angle_difference(gap, angle)) > 0.5:
			free.append(gap)
	return free[sim.rng.pick_index(free.size())]
