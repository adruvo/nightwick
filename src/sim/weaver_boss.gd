class_name WeaverBoss
extends NightBoss
## The Weaver, the last night of the charcoal wood. It never comes down by itself: it throws
## threads of dark around the posts, and a post that is tied is silent. Along the threads it
## climbs towards the flame. A post that walks tears its thread. When the last one is torn the
## weaver falls out of the trees and lies there. Nothing else brings it down.

const SPIN_EVERY: float = 9.0
const SPIN_WARN: float = 2.0
## So many posts are tied at most, the ones closest to it.
const THREADS: int = 4
const CLIMB_SPEED: float = 30.0
const PROWL_SPEED: float = 0.42
const FALLS_AT: float = 0.72

## Threads of this climb, and how many of them still hold.
var spun: int = 0
var holding: int = 0


func kind() -> int:
	return EnemyTypes.WEAVER


func is_diving_soon() -> bool:
	return mood == Mood.CIRCLE and _dive_in <= SPIN_WARN


## The flare does nothing to it.
func wants_flare() -> bool:
	return false


func saves_flare() -> bool:
	return false


func _feel_flare(_sim: NightSim) -> void:
	pass


func _circle(sim: NightSim) -> void:
	shroud = 1.0
	if not is_diving_soon():
		angle = fposmod(angle + PROWL_SPEED * _turn * sim.dt, TAU)
	var wanted: float = minf(sim.light * CIRCLE_AT * maxf(sim.shape_at(angle), 0.75), FARTHEST)
	_distance = move_toward(_distance, wanted, 140.0 * sim.dt)
	_call(sim, EnemyTypes.BROOD if sim.rng.chance(0.4) else EnemyTypes.MITE)
	_dive_in -= sim.dt
	if _dive_in <= 0.0:
		_spin(sim)


## Ties the closest posts and starts to climb.
func _spin(sim: NightSim) -> void:
	mood = Mood.DIVE
	ev_dive = true
	spun = 0
	var towers: NightTowers = sim.towers
	for thread: int in mini(THREADS, towers.count):
		var best: int = -1
		for index: int in towers.count:
			if towers.tied[index] == 1:
				continue
			if best < 0 or _away(towers, index) < _away(towers, best):
				best = index
		if best < 0:
			break
		towers.tied[best] = 1
		spun += 1
	holding = spun


func _away(towers: NightTowers, index: int) -> float:
	return position().distance_squared_to(towers.position(index))


func _dive(sim: NightSim) -> void:
	holding = 0
	for index: int in sim.towers.count:
		holding += sim.towers.tied[index]
	shroud = float(holding) / float(maxi(spun, 1))
	if holding == 0 and spun > 0:
		_lay_bare(BARE_SECONDS)
		return
	_distance -= CLIMB_SPEED * sim.dt
	if _distance > NightSim.LANTERN_CORE + 16.0:
		return
	_bite(sim)
	_let_go(sim)
	_back_to_circle(sim)


func _lie_bare(sim: NightSim) -> void:
	_distance = move_toward(_distance, sim.light * sim.base_at(angle) * FALLS_AT, 200.0 * sim.dt)
	_count_down(sim)


func _let_go(sim: NightSim) -> void:
	for index: int in sim.towers.count:
		sim.towers.tied[index] = 0
	holding = 0


func _rest() -> float:
	return SPIN_EVERY
