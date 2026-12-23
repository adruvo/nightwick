class_name NightBoss
extends RefCounted
## A boss, and as it stands here the Shroudmoth, the last night of the fen. Others extend it:
## StagBoss, WeaverBoss, VastBoss, StoneBoss and ShipBoss. The moth: a shroud of dust hides it from
## every post: the aimed flare burns the shroud off, and only then it falls into the light and can
## be hit.
## It lives in the enemy arrays of NightSim, this class moves it and decides what it does.

enum Mood { ASLEEP, CIRCLE, DIVE, BARE, DEAD }

const WAKE_AT: float = 8.0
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
## The share of its health it can lose in one fall, see round_share: the fight has at
## least three rounds and every round asks for the flare again.
const ROUND_SHARE: float = 0.36
const CALL_EVERY: float = 8.0
const CALL_COUNT: int = 5
## A wounded boss bleeds the light it swallowed: one ember for this share of its health, worth
## this share of what it pays at the end. The horde is thin on its night, so with the oath
## of ash this light burns the boss as well: this much more of every wound.
const BLEED: float = 0.01
const ASH_BURNS: float = 0.3
const BLEED_PAYS: float = 0.005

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

## Share of the light radius the boss carries around with it.
var stolen: float = 0.0

var _slot: int = -1
var _left: float = 0.0
var _dive_in: float = DIVE_EVERY
var _call_in: float = CALL_EVERY
var _turn: float = 1.0
var _distance: float = 0.0
var _floor: float = 0.0
var _bled_at: float = 0.0


static func make(of_kind: int) -> NightBoss:
	match of_kind:
		EnemyTypes.STAG:
			return StagBoss.new()
		EnemyTypes.WEAVER:
			return WeaverBoss.new()
		EnemyTypes.NIGHT:
			return VastBoss.new()
		EnemyTypes.STONE:
			return StoneBoss.new()
		EnemyTypes.SHIP:
			return ShipBoss.new()
	return NightBoss.new()


func kind() -> int:
	return EnemyTypes.MOTH


## True while the flare should point at it.
func wants_flare() -> bool:
	return mood != Mood.BARE


## The oil is better kept for the boss than spent on the horde.
func saves_flare() -> bool:
	return true


## True while a backdraft now is the answer to what it does.
func wants_pulse() -> bool:
	return false


## True when the hands should keep the backdraft for it.
func saves_pulse() -> bool:
	return false


## The player let a backdraft go.
func feel_pulse() -> void:
	pass


## True while the turning beam of the drowned light should rest on it.
func wants_beam() -> bool:
	return false


## For the picture: how much of its body is there, how far it leans over the flame, and which way it
## looks on the screen.
func form() -> float:
	return 1.0


func lean() -> float:
	return 0.0


func way() -> float:
	return 1.0


## Reach of the light it gives itself, 0 for none.
func lamp() -> float:
	return 0.0


## It may not lose more than this share of its health in one fall.
func round_share() -> float:
	return ROUND_SHARE


func is_awake() -> bool:
	return mood != Mood.ASLEEP and mood != Mood.DEAD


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
		if sim.time >= wakes_at():
			_wake(sim)
		return
	_slot = _find(sim)
	if _slot < 0:
		_wake(sim)
	_feel_flare(sim)
	match mood:
		Mood.CIRCLE:
			_circle(sim)
		Mood.DIVE:
			_dive(sim)
		Mood.BARE:
			_bleed(sim)
			_lie_bare(sim)
	if mood != Mood.DEAD:
		_write(sim)


## Seconds into the night at which it comes.
func wakes_at() -> float:
	return WAKE_AT


func _wake(sim: NightSim) -> void:
	if mood == Mood.ASLEEP:
		hp_max = EnemyTypes.HP[kind()] * sim.params.hp_scale()
		hp = hp_max * (1.0 - sim.params.boss_wounds)
		_bled_at = hp
		# From above or from below, the sides of the screen belong to the HUD.
		angle = PI * 0.5 if sim.director.front_angle < PI else PI * 1.5
		_distance = sim.spawn_radius * 0.8
		mood = Mood.CIRCLE
	var at: Vector2 = position()
	_slot = sim.spawn_enemy(kind(), at.x, at.y)


func _find(sim: NightSim) -> int:
	if _slot >= 0 and _slot < sim.e_count and sim.e_type[_slot] == kind():
		return _slot
	for index: int in sim.e_count:
		if sim.e_type[index] == kind():
			return index
	return -1


func _feel_flare(sim: NightSim) -> void:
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
	_lay_bare(BARE_SECONDS)


## From now on it can be hurt, for so many seconds and so much of its health.
func _lay_bare(seconds: float) -> void:
	mood = Mood.BARE
	rounds += 1
	ev_bare = true
	_left = seconds
	_floor = maxf(hp - hp_max * round_share(), 0.0)


func _circle(sim: NightSim) -> void:
	angle = fposmod(angle + CIRCLE_SPEED * _turn * sim.dt, TAU)
	var wanted: float = sim.light * CIRCLE_AT * maxf(sim.shape_at(angle), 0.75)
	if sim.flaring:
		# The cone must be able to reach it, so it does not flee from its own light.
		wanted = minf(wanted, sim.light * 1.4)
	_distance = move_toward(_distance, minf(wanted, FARTHEST), 120.0 * sim.dt)
	_call(sim, EnemyTypes.MITE)
	_dive_in -= sim.dt
	if _dive_in <= 0.0:
		mood = Mood.DIVE
		ev_dive = true


## A few small ones come out of the dark with it now and then.
func _call(sim: NightSim, small: int) -> void:
	_call_in -= sim.dt
	if _call_in > 0.0:
		return
	_call_in = CALL_EVERY
	for index: int in CALL_COUNT:
		var spread: Vector2 = Vector2.RIGHT.rotated(sim.rng.range_float(0.0, TAU)) * 30.0
		sim.spawn_enemy(small, position().x + spread.x, position().y + spread.y)


func _dive(sim: NightSim) -> void:
	_distance -= DIVE_SPEED * sim.dt
	if _distance > NightSim.LANTERN_CORE + 14.0:
		return
	_bite(sim)
	_back_to_circle(sim)


func _bite(sim: NightSim) -> void:
	bites += 1
	sim.flame -= EnemyTypes.BITE[kind()]
	sim.ev_bite += EnemyTypes.BITE[kind()]
	sim.horde.bitten[kind()] += EnemyTypes.BITE[kind()]


func _bleed(sim: NightSim) -> void:
	var drop: float = hp_max * BLEED
	while _bled_at - hp >= drop:
		_bled_at -= drop
		if sim.params.ember_burn > 0.0:
			hurt(drop * ASH_BURNS)
		var spot: Vector2 = Vector2.RIGHT.rotated(sim.rng.range_float(0.0, TAU))
		spot = position() + spot * EnemyTypes.RADIUS[kind()] * sim.rng.range_float(0.1, 0.5)
		var worth: float = EnemyTypes.EMBERS[kind()] * BLEED_PAYS * sim.params.ember_scale()
		sim.embers.drop(spot.x, spot.y, worth)


func _lie_bare(sim: NightSim) -> void:
	_distance = move_toward(_distance, sim.light * sim.base_at(angle) * BARE_AT, 160.0 * sim.dt)
	_count_down(sim)


## Ends the time it can be hurt: dead, hurt enough for one round, or wrapped up again.
func _count_down(sim: NightSim) -> void:
	_left -= sim.dt
	if hp <= 0.0:
		mood = Mood.DEAD
		ev_dead = true
		sim.e_hp[_slot] = 0.0
		sim.any_fell = true
	elif _left <= 0.0 or hp <= _floor:
		_back_to_circle(sim)


func _back_to_circle(sim: NightSim) -> void:
	mood = Mood.CIRCLE
	shroud = 1.0
	_dive_in = _rest()
	_turn = -_turn
	# It opens its wings on another side, never where the flare already points.
	angle = fposmod(angle + sim.rng.range_float(1.6, 3.2) * _turn, TAU)
	_distance = minf(sim.light * CIRCLE_AT + 160.0, FARTHEST)


## Seconds between two attacks.
func _rest() -> float:
	return DIVE_EVERY


func _write(sim: NightSim) -> void:
	var at: Vector2 = position()
	sim.e_x[_slot] = at.x
	sim.e_y[_slot] = at.y
	sim.e_dist[_slot] = absf(_distance)
	sim.e_lit[_slot] = 1 if mood == Mood.BARE else 0
	sim.e_slow[_slot] = 0.0
	sim.e_hp[_slot] = maxf(hp, 1.0)
