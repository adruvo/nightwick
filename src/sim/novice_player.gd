class_name NovicePlayer
extends BotPlayer
## A clumsy newcomer. Looks around a few times a second, does one thing at a time, spreads the
## posts, walks one over only once nothing stands on the side of the horde, finds the march on
## the third night, and lets the flare point at whatever ember the hand is chasing. Only a boss
## gets the light the bar asks for. The balance test asks that this player sees the first dawn in
## a bearable number of nights.

const GLANCE: float = 0.25
## Seconds a click on a post and one on the ground take.
const CLICK: float = 0.7
const CHANGE_EVERY: float = 5.0
const SPREAD: PackedFloat32Array = [0.0, 0.9, -0.9, 1.8, -1.8, 2.7]
const PLACE_AT: float = 0.75
const MARCH_FROM: int = 2
const CROWD: int = 5

var _nights: int = 0
var _busy: float = 0.0
var _change_wait: float = 0.0
var _turn: int = 0


func play_night(
	progress: Progress, tick_seconds: float = 1.0 / 30.0, choice: String = ""
) -> NightResult:
	_nights = progress.nights
	_busy = 2.5
	_change_wait = CHANGE_EVERY * 2.0
	return super(progress, tick_seconds, choice)


## The posts of the night before stand where they were left, whatever the wind does now.
func place_towers(sim: NightSim) -> int:
	for saved: Vector3 in _layout:
		sim.towers.restore(sim, int(saved.z), Vector2(saved.x, saved.y))
	return sim.towers.count


func decide(sim: NightSim) -> NightInput:
	input.pulse = false
	input.march = false
	_busy -= sim.dt
	_change_wait -= sim.dt
	if _busy > 0.0:
		return input
	_busy = GLANCE
	if _move_a_post(sim):
		return input
	var oil: float = sim.oil / maxf(sim.params.oil_max, 1.0)
	var lit: int = sim.lit_count()
	if lit >= CROWD and oil > 0.3:
		input.flare = true
	elif lit < 2 or oil < 0.05:
		input.flare = false
	input.pulse = sim.pulse_ready() and sim.count_within(sim.light * 0.45) >= PULSE_CROWD
	input.cursor_active = true
	if sim.embers.count > 0:
		input.cursor = Vector2(sim.embers.x[0], sim.embers.y[0])
	_follow_hint(sim, oil)
	return input


## A boss is told about in the bar: point at it and hold. Even this player reads that.
func _follow_hint(sim: NightSim, oil: float) -> void:
	if sim.boss == null or not sim.boss.is_awake() or not sim.boss.wants_flare():
		return
	input.cursor = sim.boss.position()
	input.flare = oil > (0.0 if input.flare else 0.4)


## True when the hands were busy with the posts.
func _move_a_post(sim: NightSim) -> bool:
	var towers: NightTowers = sim.towers
	var front: float = sim.director.front_angle
	if towers.slots_free(sim) > 0:
		var type: int = pick_type(sim.params, towers.count)
		towers.place(sim, type, _free(sim, front + SPREAD[towers.count % SPREAD.size()]))
		_busy = CLICK * 0.5
		return true
	if _change_wait > 0.0 or sim.params.rooted or not towers.side_is_empty(sim):
		return false
	_change_wait = CHANGE_EVERY
	_busy = CLICK
	if _nights >= MARCH_FROM and towers.count >= 2 and towers.can_march(sim):
		input.march = true
		input.cursor_active = true
		input.cursor = Vector2.RIGHT.rotated(front) * sim.light
		marches += 1
		return true
	if towers.move(sim, _turn % towers.count, _free(sim, front)):
		moves += 1
	_turn += 1
	return true


func _free(sim: NightSim, turn: float) -> Vector2:
	var way: Vector2 = Vector2.RIGHT.rotated(turn)
	var wish: Vector2 = way * sim.light_towards(way.x, way.y) * PLACE_AT
	return sim.towers.free_spot(sim, wish, _standing(sim))


## Takes the last night at once, the plain one whenever it is offered, else the first card.
func choose_night(progress: Progress) -> String:
	var offered: PackedStringArray = progress.choices()
	if offered.is_empty():
		return ""
	if progress.is_last_night():
		return Progress.LAST_NIGHT
	if progress.may_rest():
		return Progress.PLAIN_NIGHT
	return offered[0]
