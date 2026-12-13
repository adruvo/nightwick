class_name NightBoss
extends RefCounted
## The Shroudmoth, the last night of the fen. A shroud of dust hides it from every post: the
## aimed flare burns the shroud off, and only then it falls into the light and can be hit.
## It lives in the enemy arrays of NightSim, this class moves it and decides what it does.

enum Mood { ASLEEP, CIRCLE, DIVE, BARE, DEAD }

const WAKE_AT: float = 14.0
## Seconds of a full flare that burn the shroud off.
const SHROUD_SECONDS: float = 1.5
const BARE_SECONDS: float = 6.5
const DIVE_EVERY: float = 13.0
const DIVE_WARN: float = 2.2
const DIVE_SPEED: float = 78.0
const CIRCLE_SPEED: float = 0.34
## It circles this far out and falls this deep into the light when the shroud is gone.
const CIRCLE_AT: float = 1.12
const BARE_AT: float = 0.8
## Never further out, so on every screen it stays between the lanes of the HUD.
const FARTHEST: float = 330.0
## It may not lose more than this share of its health in one fall, so the fight has at
## least three rounds and every round asks for the flare again.
const ROUND_SHARE: float = 0.36
const CALL_EVERY: float = 8.0
const CALL_COUNT: int = 5

var mood: Mood = Mood.ASLEEP
var hp: float = 0.0
var hp_max: float = 1.0
## 1 is fully wrapped, 0 is bare.
var shroud: float = 1.0
var angle: float = 0.0
var rounds: int = 0
var bites: int = 0
## Events of the last step.
var ev_bare: bool = false
var ev_dive: bool = false
var ev_dead: bool = false

var _slot: int = -1
var _left: float = 0.0
var _dive_in: float = DIVE_EVERY
var _call_in: float = CALL_EVERY
var _turn: float = 1.0
var _distance: float = 0.0
var _floor: float = 0.0


func is_awake() -> bool:
	return mood != Mood.ASLEEP and mood != Mood.DEAD


## Seconds until the dive, below DIVE_WARN the moth shows it.
func dive_in() -> float:
	return _dive_in if mood == Mood.CIRCLE else INF


func is_diving_soon() -> bool:
	return mood == Mood.CIRCLE and _dive_in <= DIVE_WARN


func position() -> Vector2:
	return Vector2.RIGHT.rotated(angle) * _distance


## Takes a hit. Only a bare moth feels anything.
func hurt(amount: float) -> void:
	if mood == Mood.BARE:
		hp = maxf(hp - amount, _floor)


func step(sim: NightSim) -> void:
	ev_bare = false
	ev_dive = false
	ev_dead = false
	if mood == Mood.DEAD:
		return
	if mood == Mood.ASLEEP:
		if sim.time >= WAKE_AT:
			_wake(sim)
		return
	_slot = _find(sim)
	if _slot < 0:
		_wake(sim)
	_burn_shroud(sim)
	match mood:
		Mood.CIRCLE:
			_circle(sim)
		Mood.DIVE:
			_dive(sim)
		Mood.BARE:
			_lie_bare(sim)
	if mood != Mood.DEAD:
		_write(sim)


func _wake(sim: NightSim) -> void:
	if mood == Mood.ASLEEP:
		hp_max = EnemyTypes.HP[EnemyTypes.MOTH] * sim.params.hp_scale()
		hp = hp_max * (1.0 - sim.params.boss_wounds)
		# From above or from below, the sides of the screen belong to the HUD.
		angle = PI * 0.5 if sim.director.front_angle < PI else PI * 1.5
		_distance = sim.spawn_radius * 0.8
		mood = Mood.CIRCLE
	var at: Vector2 = position()
	_slot = sim.spawn_enemy(EnemyTypes.MOTH, at.x, at.y)


func _find(sim: NightSim) -> int:
	if _slot >= 0 and _slot < sim.e_count and sim.e_type[_slot] == EnemyTypes.MOTH:
		return _slot
	for index: int in sim.e_count:
		if sim.e_type[index] == EnemyTypes.MOTH:
			return index
	return -1


func _burn_shroud(sim: NightSim) -> void:
	if mood != Mood.CIRCLE and mood != Mood.DIVE:
		return
	var glow: float = sim.flare_at(angle)
	if glow > 0.3:
		shroud -= glow * sim.dt / SHROUD_SECONDS
	else:
		shroud = minf(shroud + sim.dt * 0.06, 1.0)
	if shroud > 0.0:
		return
	shroud = 0.0
	mood = Mood.BARE
	rounds += 1
	ev_bare = true
	_left = BARE_SECONDS
	_floor = maxf(hp - hp_max * ROUND_SHARE, 0.0)


func _circle(sim: NightSim) -> void:
	angle = fposmod(angle + CIRCLE_SPEED * _turn * sim.dt, TAU)
	var wanted: float = sim.light * CIRCLE_AT * maxf(sim.shape_at(angle), 0.75)
	if sim.flaring:
		# The cone must be able to reach it, so it does not flee from its own light.
		wanted = minf(wanted, sim.light * 1.4)
	_distance = move_toward(_distance, minf(wanted, FARTHEST), 120.0 * sim.dt)
	_call_in -= sim.dt
	if _call_in <= 0.0:
		_call_in = CALL_EVERY
		for mite: int in CALL_COUNT:
			var spread: Vector2 = Vector2.RIGHT.rotated(sim.rng.range_float(0.0, TAU)) * 30.0
			sim.spawn_enemy(EnemyTypes.MITE, position().x + spread.x, position().y + spread.y)
	_dive_in -= sim.dt
	if _dive_in <= 0.0:
		mood = Mood.DIVE
		ev_dive = true


func _dive(sim: NightSim) -> void:
	_distance -= DIVE_SPEED * sim.dt
	if _distance > NightSim.LANTERN_CORE + 14.0:
		return
	bites += 1
	sim.flame -= EnemyTypes.BITE[EnemyTypes.MOTH]
	sim.ev_bite += EnemyTypes.BITE[EnemyTypes.MOTH]
	_back_to_circle(sim)


func _lie_bare(sim: NightSim) -> void:
	_distance = move_toward(_distance, sim.light * sim.base_at(angle) * BARE_AT, 160.0 * sim.dt)
	_left -= sim.dt
	if hp <= 0.0:
		mood = Mood.DEAD
		ev_dead = true
		sim.e_hp[_slot] = 0.0
	elif _left <= 0.0 or hp <= _floor:
		_back_to_circle(sim)


func _back_to_circle(sim: NightSim) -> void:
	mood = Mood.CIRCLE
	shroud = 1.0
	_dive_in = DIVE_EVERY
	_turn = -_turn
	# It opens its wings on another side, never where the flare already points.
	angle = fposmod(angle + sim.rng.range_float(1.6, 3.2) * _turn, TAU)
	_distance = minf(sim.light * CIRCLE_AT + 160.0, FARTHEST)


func _write(sim: NightSim) -> void:
	var at: Vector2 = position()
	sim.e_x[_slot] = at.x
	sim.e_y[_slot] = at.y
	sim.e_dist[_slot] = _distance
	sim.e_lit[_slot] = 1 if mood == Mood.BARE else 0
	sim.e_slow[_slot] = 0.0
	sim.e_hp[_slot] = maxf(hp, 1.0)
