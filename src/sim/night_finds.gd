class_name NightFinds
extends RefCounted
## What the keepsakes change in a night, see Keepsakes. Each asks the hands for something: where a
## post stands, which one is touched, when the flare begins and how close they are let in.

## A post stands at the rim from this share of the way to the edge of its light on, and at the feet
## of the keeper up to this share of the plain light.
const RIM_FROM: float = 0.76
const FEET_TO: float = 0.5
## Where the posts of a march go with one of them, as a share of the way to the edge.
const RIM_STAND: float = 0.87
## Without the glare a post stands this close to the flame.
const FEET_FROM: float = 58.0
## The whistle: how far a post that is set down throws them back, and how long it needs to breathe.
const LAND_REACH: float = 105.0
const LAND_STUN: float = 0.9
const LAND_WAIT: float = 3.0
## Seconds without a flare after which the next one begins with a burst.
const REST: float = 5.0
const REST_STUN: float = 1.4
## Seconds the posts keep the breath of a backdraft.
const BREATH: float = 6.0
## The ember eye sees them this close to the flame.
const CLOSE: float = 105.0

## The post that was set down by hand last, -1 for none.
var hand: int = -1
## Seconds since the flare went out.
var rested: float = REST
var land_wait: float = 0.0
## Seconds left of the breath.
var breath: float = 0.0
## Where a post threw them back in this step: x, y, reach.
var ev_landed: PackedVector3Array = PackedVector3Array()
## A rested flare burst out in this step.
var ev_burst: bool = false


## Before the flare of the step is worked.
func step(sim: NightSim) -> void:
	ev_landed.clear()
	ev_burst = false
	land_wait = maxf(land_wait - sim.dt, 0.0)
	breath = maxf(breath - sim.dt, 0.0)


## The flare burns or not. After a rest its first light throws back what stands in it.
func feel_flare(sim: NightSim) -> void:
	if not sim.flaring:
		rested += sim.dt
		return
	if sim.params.rested_flare > 0.0 and rested >= REST:
		ev_burst = true
		var hit: float = sim.params.pulse_damage * sim.params.rested_flare
		sim.horde.burst(sim, sim.aim_angle, hit, REST_STUN)
	rested = 0.0


func feel_pulse(sim: NightSim) -> void:
	if sim.params.pulse_haste > 0.0:
		breath = BREATH


## A post was set down by hand.
func set_down(sim: NightSim, index: int) -> void:
	hand = index
	if sim.params.land_stomp <= 0.0 or land_wait > 0.0:
		return
	land_wait = LAND_WAIT
	var at: Vector2 = sim.towers.position(index)
	ev_landed.append(Vector3(at.x, at.y, LAND_REACH))
	var hit: float = sim.params.pulse_damage * sim.params.land_stomp
	for enemy: int in sim.e_count:
		if EnemyTypes.IS_BOSS[sim.e_type[enemy]] == 1:
			continue
		var dx: float = sim.e_x[enemy] - at.x
		var dy: float = sim.e_y[enemy] - at.y
		if dx * dx + dy * dy <= LAND_REACH * LAND_REACH:
			sim.throw_one(enemy, LAND_STUN, hit)


## How much faster a post works for what is kept.
func haste(sim: NightSim, index: int) -> float:
	var more: float = 0.0
	if breath > 0.0:
		more += sim.params.pulse_haste
	if index == hand:
		more += sim.params.hand_haste
	if sim.params.rim_haste > 0.0 and is_at_rim(sim, index):
		more += sim.params.rim_haste
	if sim.params.feet_haste > 0.0 and is_at_feet(sim, index):
		more += sim.params.feet_haste
	return more


func is_at_rim(sim: NightSim, index: int) -> bool:
	var at: Vector2 = sim.towers.position(index)
	return at.length() >= sim.light * sim.base_at(at.angle()) * RIM_FROM


func is_at_feet(sim: NightSim, index: int) -> bool:
	return sim.towers.position(index).length() <= sim.params.light_radius * FEET_TO


## Where posts are worth most with what is kept, as a share of the way to the edge. usual is where
## they stand without any of it. A boss that attacks or lies bare is out of reach from the feet of
## the keeper, so then they go out to it.
static func stand(sim: NightSim, usual: float) -> float:
	var params: NightParams = sim.params
	if params.rim_haste > 0.0 and params.rim_haste >= params.feet_haste:
		return RIM_STAND
	if params.feet_haste > 0.0 and not _boss_is_out(sim):
		return FEET_FROM / params.light_radius + 0.04
	return usual


static func _boss_is_out(sim: NightSim) -> bool:
	if sim.boss == null or not sim.boss.is_awake():
		return false
	return sim.boss.mood == NightBoss.Mood.DIVE or sim.boss.mood == NightBoss.Mood.BARE
