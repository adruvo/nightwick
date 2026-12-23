class_name NightParams
extends RefCounted
## Everything that shapes one night: the lantern, the towers and the horde. Built by
## Progress from the lit tree nodes, read by NightSim.

const BASE_RADIUS: float = 165.0
## Nights start short and grow with the depth, so the first dawn is never far away.
const FIRST_NIGHT_SECONDS: float = 37.0
const NIGHT_SECONDS_STEP: float = 9.0
const NIGHT_SECONDS: float = 80.0
## Wind bends the light from the second depth on and grows to its full strength.
const WIND_DEPTH: int = 1
const WIND_FIRST: float = 0.16
const WIND_STEP: float = 0.04
const WIND_MAX: float = 0.32
const PHONE_PACK_FROM: int = 700
## Embers for holding on: what a lost night pays when it was held to the very end.
const HOLD_EMBERS: float = 22.0

var seed_value: int = 1
## What holding on to the very end of a lost night pays at least, see Progress.
var hold_least: float = 0.0
## Difficulty level: grows by one for every night survived.
var depth: int = 0
var duration: float = NIGHT_SECONDS
## The last night before the dawn: longer and with a final wave.
var final_night: bool = false
var light_radius: float = BASE_RADIUS
## Direction the wind blows the light to, radians, and how far: 0.2 is a fifth of the radius.
var wind_angle: float = 0.0
var wind_power: float = 0.0
var flame_max: float = 10.0
var flame_regen: float = 0.0
var oil_max: float = 100.0
var oil_regen: float = 7.0
var flare_drain: float = 30.0
## Strength of the aimed flare: reach of the light cone, fire rate inside it, burn on glooms.
var flare_power: float = 0.3
var pulse_unlocked: bool = false
var pulse_cooldown: float = 11.0
var pulse_damage: float = 2.0
var pulse_push: float = 130.0
var tower_slots: int = 1
## Nightmares on the field from which the stream comes in packs, 0 for never. Phones use
## PHONE_PACK_FROM: fewer bodies, the same horde.
var pack_from: int = 0
var tower_unlocked: Array[bool] = [true, false, false, false, false, false, false, false]
var damage_mult: float = 1.0
var rate_mult: float = 1.0
var range_mult: float = 1.0
var collect_radius: float = 55.0
var ember_draft: float = 22.0
var auto_collect: bool = false
var ember_mult: float = 1.0
var horde_mult: float = 1.0
## Place of the journey, see Places. NONE is flat open ground.
var place: int = Places.NONE
## The boss of this last night, EnemyTypes.NONE for most nights.
var boss: int = EnemyTypes.NONE
## Share of its health the moth has already lost on earlier nights.
var boss_wounds: float = 0.0

## Seconds the eyes are open before the horde turns.
var front_warn: float = 4.0
## A march moves every post at once: oil it costs and seconds the posts need to set up.
var march_oil: float = 10.0
var march_setup: float = 0.8

## Oath of the flame: the aimed cone itself burns, kills in it give oil back, the light
## stays for a while where it pointed, and letting go throws a burst.
var cone_burn: float = 0.0
var cone_oil: float = 0.0
var afterglow: float = 0.0
var flashover: float = 0.0
## Oath of the march: posts that just moved fire faster, sparks jump on, slowed nightmares
## break easier, posts carry a light of their own (share of their reach).
var march_haste: float = 0.0
var spark_jumps: int = 0
var brittle: float = 0.0
var own_light: float = 0.0
## Oath of ash: flying embers burn what they pass, lying embers burn what steps on them,
## embers feed the flame, and every so many embers throw a small backdraft.
var ember_burn: float = 0.0
var ember_trap: float = 0.0
var ember_heal: float = 0.0
var ember_burst: int = 0

## Deep nodes for every build. Shots of the burning glass go through everything in line, the
## horn slows what it throws back, walking posts leave fire in their tracks and strike harder
## for a moment, the backdraft leaves light behind, the dead flame comes back, embers
## bring oil, mortar shells leave cinders, the flare holds nightmares back.
var lens_line: bool = false
var horn_slow: float = 0.0
var wake: float = 0.0
var strike: float = 0.0
var pulse_glow: float = 0.0
## How often the dead flame comes back tonight, and with which share of its strength.
var relights: int = 0
var second_wind: float = 0.0
var ember_oil: float = 0.0
var cinder: float = 0.0
var flare_hold: bool = false
## The torch: how much wider its light is and the damage per second in it. The wire: to how many
## neighbours it runs and whether it holds what crosses it. A second shell of the mortar, the
## width of the prism. Backdrafts give bites back and sweep the embers up, posts that land
## after a march throw back what is near, a low flame makes the posts faster.
var torch_wide: float = 1.0
var torch_burn: float = 0.0
var wire_ends: int = 1
var wire_hold: bool = false
var mortar_twin: bool = false
var beam_wide: float = 1.0
var pulse_heal: float = 0.0
var pulse_sweep: bool = false
var stomp: bool = false
var last_stand: float = 0.0
var warm_wide: float = 1.0

## A night of the way back: the oath whose candle is at stake, see WayBack.
var candle: String = ""
## The night has no morning: it gets deeper until the flame dies.
var endless: bool = false

## Set by NightModifiers.
var modifier: String = ""
var wind_turn: float = 0.0
var skitter_mult: float = 1.0
var gloom_mult: float = 1.0
var gloom_always: bool = false
var gloom_burn_mult: float = 1.0
## Share of the stream that comes from a second side, below 0 for the usual one.
var flank_share: float = -1.0
var enemy_hp_mult: float = 1.0
## Posts stay where they were raised.
var rooted: bool = false
## Embers neither drift to the lantern nor collect themselves: only the pointer lifts them.
var still_air: bool = false
## Oil every killed nightmare gives back.
var kill_oil: float = 0.0
## Seconds between two turns of the front.
var front_seconds: float = 22.0
## What the keepsakes change, see NightFinds: how strong the flare shines behind the keeper too, how
## much faster posts work at the rim of the light, at the feet of the keeper, when they were set
## down last and after a backdraft, how hard a post that is set down and a rested flare throw back,
## and how much more hurts what comes close to the flame.
var back_flare: float = 0.0
var rim_haste: float = 0.0
var feet_haste: float = 0.0
var hand_haste: float = 0.0
var pulse_haste: float = 0.0
var land_stomp: float = 0.0
var rested_flare: float = 0.0
var close_damage: float = 0.0
## Share of the light an eclipse takes while the moon covers the flame, 0 for none.
var eclipse: float = 0.0
## Bites a second the flame loses by itself, and what every arriving ember gives back.
var hunger: float = 0.0
var hunger_feed: float = 0.0
## The stream comes in tides instead of evenly, see SpawnDirector.tide_at.
var tides: bool = false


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
		_:
			return _apply_behaviour(key, value)
	return true


## Effects that change how something works instead of how much.
func _apply_behaviour(key: String, value: float) -> bool:
	match key:
		"front_warn_add":
			front_warn += value
		"march_free":
			march_oil = 0.0
			march_setup = value
		"cone_burn":
			cone_burn = value
		"cone_oil":
			cone_oil = value
		"afterglow":
			afterglow = value
		"flashover":
			flashover = value
		"march_haste":
			march_haste = value
		"spark_jumps":
			spark_jumps += int(value)
		"brittle":
			brittle += value
		"own_light":
			own_light = value
		"ember_burn":
			ember_burn = value
		"ember_trap":
			ember_trap = value
		"ember_heal":
			ember_heal = value
		"ember_burst":
			ember_burst = int(value)
		_:
			return _apply_deep(key, value)
	return true


func _apply_deep(key: String, value: float) -> bool:
	match key:
		"lens_line":
			lens_line = value > 0.0
		"horn_slow":
			horn_slow = value
		"wake":
			wake = value
		"strike":
			strike = value
		"pulse_glow":
			pulse_glow = value
		"second_wind":
			relights += 1
			second_wind = maxf(second_wind, value)
		"ember_oil":
			ember_oil = value
		"cinder":
			cinder = value
		"flare_hold":
			flare_hold = value > 0.0
		_:
			return _apply_late(key, value)
	return true


## Nodes of the last three places.
func _apply_late(key: String, value: float) -> bool:
	match key:
		"oil_regen_mult":
			oil_regen *= value
		"torch_wide":
			torch_wide *= value
		"torch_burn":
			torch_burn = value
		"wire_ends":
			wire_ends += int(value)
		"wire_hold":
			wire_hold = value > 0.0
		"mortar_twin":
			mortar_twin = value > 0.0
		"beam_wide":
			beam_wide *= value
		"pulse_heal":
			pulse_heal = value
		"pulse_sweep":
			pulse_sweep = value > 0.0
		"stomp":
			stomp = value > 0.0
		"last_stand":
			last_stand = value
		"warm_wide":
			warm_wide *= value
		_:
			return _apply_kept(key, value)
	return true


## Keepsakes. The second one adds to the first.
func _apply_kept(key: String, value: float) -> bool:
	match key:
		"back_flare":
			back_flare += value
		"rim_haste":
			rim_haste += value
		"feet_haste":
			feet_haste += value
		"hand_haste":
			hand_haste += value
		"pulse_haste":
			pulse_haste += value
		"land_stomp":
			land_stomp += value
		"rested_flare":
			rested_flare += value
		"close_damage":
			close_damage += value
		_:
			return false
	return true


## A bigger flame draws a bigger horde: density grows with the light radius.
func light_lure() -> float:
	return pow(light_radius / BASE_RADIUS, 0.7)


## Enemies per second multiplier from depth, tree and light.
func density() -> float:
	return (1.0 + 0.12 * float(depth)) * horde_mult * light_lure()


## Length of a plain night at a depth.
static func seconds_at(night_depth: int) -> float:
	return minf(FIRST_NIGHT_SECONDS + NIGHT_SECONDS_STEP * float(night_depth), NIGHT_SECONDS)


## Wind strength at a depth: none on the first nights.
static func wind_at(night_depth: int) -> float:
	if night_depth < WIND_DEPTH:
		return 0.0
	return minf(WIND_FIRST + WIND_STEP * float(night_depth - WIND_DEPTH), WIND_MAX)


func hp_scale() -> float:
	var deep: float = float(depth)
	return (1.0 + 0.12 * deep + 0.022 * deep * deep) * enemy_hp_mult


## Ember value multiplier: tree nodes and deeper nights pay more, and in a bigger horde
## each nightmare carries a little less.
func ember_scale() -> float:
	return (
		ember_mult * (1.0 + 0.06 * float(depth)) * pow(maxf(horde_mult * light_lure(), 1.0), -0.45)
	)
