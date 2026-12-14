class_name StagBoss
extends NightBoss
## The Hollow Stag, the last night of the ice. It is empty, and what is empty cannot be hurt.
## It wants to fill itself with the light of the lantern. Either the player fills it with the
## flare while it charges, and it stands there dazzled, or it reaches the flame, steals a part
## of the light and runs around with it. Only as long as there is light inside it can be hit.

const CHARGE_EVERY: float = 9.5
const CHARGE_WARN: float = 2.6
const CHARGE_SPEED: float = 215.0
const PROWL_SPEED: float = 0.5
## Seconds of a full flare that fill it. Only a charging stag looks into the light.
const FILL_SECONDS: float = 0.9
## Share of the light radius it carries away, and how it runs with it.
const STOLEN: float = 0.24
const CARRY_SECONDS: float = 7.5
const CARRY_SPEED: float = 0.62
const CARRY_AT: float = 0.8
const PINNED_AT: float = 0.74

## True while it stands dazzled, false while it runs with stolen light.
var pinned: bool = false


func kind() -> int:
	return EnemyTypes.STAG


## 1 while it runs clockwise around the lantern, -1 the other way.
func heading() -> float:
	return _turn


func is_diving_soon() -> bool:
	return mood == Mood.CIRCLE and _dive_in <= CHARGE_WARN


## The flare does nothing to it while it prowls.
func wants_flare() -> bool:
	return mood == Mood.DIVE or is_diving_soon()


func saves_flare() -> bool:
	return mood != Mood.BARE


func _feel_flare(sim: NightSim) -> void:
	if not wants_flare():
		shroud = minf(shroud + sim.dt * 0.5, 1.0)
		return
	var glow: float = sim.flare_at(angle)
	if glow > 0.3:
		shroud -= glow * sim.dt / FILL_SECONDS
	if shroud <= 0.0:
		pinned = true
		_lay_bare(BARE_SECONDS)


func _circle(sim: NightSim) -> void:
	var wanted: float = minf(sim.light * CIRCLE_AT * maxf(sim.shape_at(angle), 0.75), FARTHEST)
	if is_diving_soon():
		# It lowers its head and stands still: the line on the ground shows where it will run.
		wanted = FARTHEST
	else:
		angle = fposmod(angle + PROWL_SPEED * _turn * sim.dt, TAU)
	_distance = move_toward(_distance, wanted, 140.0 * sim.dt)
	_call(sim, EnemyTypes.SKITTER)
	_dive_in -= sim.dt
	if _dive_in <= 0.0:
		mood = Mood.DIVE
		ev_dive = true


func _dive(sim: NightSim) -> void:
	_distance -= CHARGE_SPEED * sim.dt
	if _distance > NightSim.LANTERN_CORE + 20.0:
		return
	_bite(sim)
	stolen = STOLEN
	shroud = 0.0
	pinned = false
	_lay_bare(CARRY_SECONDS)


func _lie_bare(sim: NightSim) -> void:
	var edge: float = sim.light * sim.base_at(angle)
	if pinned:
		_distance = move_toward(_distance, edge * PINNED_AT, 220.0 * sim.dt)
	else:
		angle = fposmod(angle + CARRY_SPEED * _turn * sim.dt, TAU)
		_distance = move_toward(_distance, edge * CARRY_AT, 260.0 * sim.dt)
	_count_down(sim)
	if mood != Mood.BARE:
		stolen = 0.0


func _rest() -> float:
	return CHARGE_EVERY
