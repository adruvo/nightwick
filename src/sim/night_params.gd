class_name NightParams
extends RefCounted
## Everything that shapes one night: the lantern, the towers and the horde. Built by
## Progress from the lit tree nodes, read by NightSim.

const BASE_RADIUS: float = 165.0
const NIGHT_SECONDS: float = 90.0
const LAST_NIGHT_SECONDS: float = 120.0

var seed_value: int = 1
## Difficulty level: grows by one for every night survived.
var depth: int = 0
var duration: float = NIGHT_SECONDS
## The last night before the dawn: longer and with a final wave.
var final_night: bool = false
var light_radius: float = BASE_RADIUS
var flame_max: float = 10.0
var flame_regen: float = 0.0
var oil_max: float = 100.0
var oil_regen: float = 7.0
var flare_drain: float = 30.0
## Added on top of 1.0 for both the light radius and the tower fire rate while flaring.
var flare_power: float = 0.3
var pulse_unlocked: bool = false
var pulse_cooldown: float = 11.0
var pulse_damage: float = 2.0
var pulse_push: float = 130.0
var tower_slots: int = 1
var tower_unlocked: Array[bool] = [true, false, false, false]
var damage_mult: float = 1.0
var rate_mult: float = 1.0
var range_mult: float = 1.0
var collect_radius: float = 55.0
var ember_draft: float = 22.0
var auto_collect: bool = false
var ember_mult: float = 1.0
var horde_mult: float = 1.0


## Applies one tree effect. Unknown keys are ignored and reported as false.
func apply(key: String, value: float) -> bool:
	match key:
		"radius_add":
			light_radius += value
		"flame_add":
			flame_max += value
		"flame_regen_add":
			flame_regen += value
		"oil_add":
			oil_max += value
		"flare_drain_mult":
			flare_drain *= value
		"flare_power_add":
			flare_power += value
		"pulse_unlock":
			pulse_unlocked = true
		"pulse_cooldown_mult":
			pulse_cooldown *= value
		"pulse_damage_add":
			pulse_damage += value
		"pulse_push_add":
			pulse_push += value
		"slots_add":
			tower_slots += int(value)
		"unlock_tower":
			var type: int = int(value)
			if type < 0 or type >= tower_unlocked.size():
				return false
			tower_unlocked[type] = true
		"damage_mult":
			damage_mult *= value
		"rate_mult":
			rate_mult *= value
		"range_mult":
			range_mult *= value
		"collect_mult":
			collect_radius *= value
		"draft_mult":
			ember_draft *= value
		"auto_collect":
			auto_collect = true
		"ember_mult":
			ember_mult *= value
		"horde_mult":
			horde_mult *= value
		"dawn":
			pass
		_:
			return false
	return true


## A bigger flame draws a bigger horde: density grows with the light radius.
func light_lure() -> float:
	return pow(light_radius / BASE_RADIUS, 0.7)


## Enemies per second multiplier from depth, tree and light.
func density() -> float:
	return (1.0 + 0.14 * float(depth)) * horde_mult * light_lure()


func hp_scale() -> float:
	return 1.0 + 0.16 * float(depth)


## Ember value multiplier: tree nodes and deeper nights pay more.
func ember_scale() -> float:
	return ember_mult * (1.0 + 0.1 * float(depth))
