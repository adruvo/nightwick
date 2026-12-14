class_name VastBoss
extends NightBoss
## The Night itself, what waits on the last hill. It has no body a post could hit. It breathes
## the light in, and while it does the lantern shrinks. When it has drawn its fullest breath a
## backdraft makes it choke: the light bursts out of it and it lies there with a body. Who
## comes too early wastes the backdraft, who comes too late loses bites and walks in a small
## light for a while.

const BREATH_EVERY: float = 8.5
const BREATH_WARN: float = 1.6
const BREATH_SECONDS: float = 4.6
## Share of the breath from which on it is full.
const FULL_AT: float = 0.55
## Share of the light radius the fullest breath takes, what it keeps and for how long.
const DRAWN: float = 0.42
const KEPT: float = 0.26
const KEPT_SECONDS: float = 5.0
const DRIFT_SPEED: float = 0.22
const FALLS_AT: float = 0.66

## 0 to 1 while it breathes in.
var breath: float = 0.0

var _choked: bool = false
var _kept_left: float = 0.0


func kind() -> int:
	return EnemyTypes.NIGHT


func is_diving_soon() -> bool:
	return mood == Mood.CIRCLE and _dive_in <= BREATH_WARN


func wants_flare() -> bool:
	return false


func saves_flare() -> bool:
	return false


func wants_pulse() -> bool:
	return mood == Mood.DIVE and breath >= FULL_AT


## A backdraft takes longer to come back than the next breath is away.
func saves_pulse() -> bool:
	return mood == Mood.DIVE or (mood == Mood.CIRCLE and _dive_in < BREATH_EVERY * 0.75)


func feel_pulse() -> void:
	_choked = wants_pulse()


func _feel_flare(_sim: NightSim) -> void:
	pass


func _circle(sim: NightSim) -> void:
	shroud = 1.0
	breath = 0.0
	_kept_left = maxf(_kept_left - sim.dt, 0.0)
	stolen = KEPT if _kept_left > 0.0 else 0.0
	angle = fposmod(angle + DRIFT_SPEED * _turn * sim.dt, TAU)
	var wanted: float = minf(
		sim.light * CIRCLE_AT * maxf(sim.shape_at(angle), 0.75) + 30.0, FARTHEST
	)
	_distance = move_toward(_distance, wanted, 130.0 * sim.dt)
	_call(sim, EnemyTypes.SHADE if sim.rng.chance(0.5) else EnemyTypes.MITE)
	_dive_in -= sim.dt
	if _dive_in <= 0.0:
		mood = Mood.DIVE
		ev_dive = true
		_choked = false


func _dive(sim: NightSim) -> void:
	breath = minf(breath + sim.dt / BREATH_SECONDS, 1.0)
	stolen = DRAWN * minf(breath / FULL_AT, 1.0)
	shroud = 1.0 - minf(breath / FULL_AT, 1.0)
	if _choked:
		_choked = false
		stolen = 0.0
		shroud = 0.0
		_lay_bare(BARE_SECONDS)
	elif breath >= 1.0:
		_bite(sim)
		_kept_left = KEPT_SECONDS
		_back_to_circle(sim)


func _lie_bare(sim: NightSim) -> void:
	_distance = move_toward(_distance, sim.light * sim.base_at(angle) * FALLS_AT, 220.0 * sim.dt)
	_count_down(sim)


func _rest() -> float:
	return BREATH_EVERY
