class_name ShipBoss
extends NightBoss
## The Last Ship, the last night of the drowned light. It never came home, because nobody held the
## light for it. It circles far out with dead lanterns and calls its drowned. The beam lights them
## one by one, but the beam is the light of the posts too: while it rests on the ship the shore is
## dim. With all of them burning it steers for the light at last and runs aground, and only there
## the posts can break it. Left alone it takes a run at the flame.

const LANTERNS: int = 5
## Seconds the beam has to rest on it, how close to its middle, in radians, and how fast the
## lanterns go out again. A flare down the beam lights them faster, a ship on its run as well.
const LIGHT_SECONDS: float = 5.5
const BEAM_ON: float = 0.42
const GOES_OUT: float = 0.035
const FLARE_HELPS: float = 0.8
const RUN_LIGHTS: float = 2.4
const SAILS: float = 0.17
const NEAR: float = 265.0
## The course is flatter than a circle: above and below there is less sea in the picture.
## Above it is flatter still: the masts have to fit in.
const FLAT: float = 0.7
const FLAT_ABOVE: float = 0.54
const RAM_EVERY: float = 17.0
const RAM_WARN: float = 3.0
const RAM_SPEED: float = 120.0
## Its bow reaches this far ahead of its middle.
const BOW: float = 60.0
const AGROUND_AT: float = 0.8
const AGROUND_SECONDS: float = 7.5
## How fast it comes about, for the picture.
const TURNS: float = 1.8

## True while the beam rests on it.
var in_beam: bool = false
var ev_lantern: bool = false

var _bitten: bool = false
var _way: float = 1.0


func kind() -> int:
	return EnemyTypes.SHIP


## The flare is not needed, it only helps. But there is nothing better to do with it.
func wants_flare() -> bool:
	return mood == Mood.CIRCLE or mood == Mood.DIVE


func wants_beam() -> bool:
	return wants_flare()


func is_diving_soon() -> bool:
	return mood == Mood.CIRCLE and _dive_in <= RAM_WARN


## How many of its lanterns burn.
func burning() -> int:
	return int((1.0 - shroud) * float(LANTERNS) + 0.001)


## Which way its bow points on the screen, from -1 to 1.
func way() -> float:
	return _way


func step(sim: NightSim) -> void:
	ev_lantern = false
	var before: int = burning()
	super(sim)
	ev_lantern = burning() > before and is_awake()
	_way = move_toward(_way, _heading(), TURNS * sim.dt)


func _heading() -> float:
	if mood == Mood.CIRCLE and not is_diving_soon():
		return clampf(-sin(angle) * _turn * 1.6, -1.0, 1.0)
	return -1.0 if cos(angle) > 0.0 else 1.0


func _wake(sim: NightSim) -> void:
	super(sim)
	_dive_in = minf(_dive_in, RAM_EVERY)


func _feel_flare(sim: NightSim) -> void:
	in_beam = false
	if not wants_beam():
		return
	var beam: float = sim.terrain.beam_angle if sim.terrain.has_beam else sim.aim_angle
	# On its run it passes the lantern: then it lies on the other side.
	var side: float = angle if _distance >= 0.0 else angle + PI
	if absf(angle_difference(beam, side)) > BEAM_ON:
		shroud = minf(shroud + GOES_OUT * sim.dt, 1.0)
		return
	in_beam = true
	var strength: float = 1.0 + FLARE_HELPS * sim.flare_at(side)
	if mood == Mood.DIVE:
		strength *= RUN_LIGHTS
	shroud -= strength * sim.dt / LIGHT_SECONDS
	if shroud <= 0.0:
		shroud = 0.0
		_lay_bare(AGROUND_SECONDS)


func _circle(sim: NightSim) -> void:
	if not is_diving_soon():
		angle = fposmod(angle + SAILS * _turn * sim.dt, TAU)
	# With every lantern it comes a little closer.
	var out: float = lerpf(NEAR, FARTHEST, shroud) * _room()
	_distance = move_toward(_distance, out, 60.0 * sim.dt)
	_call(sim, EnemyTypes.SKITTER)
	_dive_in -= sim.dt
	if _dive_in <= 0.0:
		mood = Mood.DIVE
		ev_dive = true
		_bitten = false


## The run goes right through the light and out into the dark on the other side.
func _dive(sim: NightSim) -> void:
	_distance -= RAM_SPEED * sim.dt
	if not _bitten and _distance <= NightSim.LANTERN_CORE + BOW:
		_bitten = true
		_bite(sim)
	if _distance > -BOW:
		return
	angle = fposmod(angle + PI, TAU)
	_distance = -_distance
	mood = Mood.CIRCLE
	_dive_in = _rest()


func _lie_bare(sim: NightSim) -> void:
	if _distance < 0.0:
		angle = fposmod(angle + PI, TAU)
		_distance = -_distance
	_distance = move_toward(
		_distance, minf(sim.light * AGROUND_AT, FARTHEST * _room()), 110.0 * sim.dt
	)
	_count_down(sim)


## How much of the way out the picture has room for in its direction.
func _room() -> float:
	return lerpf(1.0, FLAT_ABOVE if sin(angle) < 0.0 else FLAT, absf(sin(angle)))


## The tide lifts it off and it drifts back into the dark, all lanterns out.
func _back_to_circle(_sim: NightSim) -> void:
	mood = Mood.CIRCLE
	shroud = 1.0
	_turn = -_turn
	_dive_in = _rest()


func _rest() -> float:
	return RAM_EVERY
