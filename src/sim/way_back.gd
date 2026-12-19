class_name WayBack
extends RefCounted
## The second road. After the last dawn the player walks back along the places, and what was
## beaten has moved: in every place waits a boss that never stood there, late nightmares the
## first road showed only at its end, and a twist that argues with the oath of the player. A
## night that is survived lights the candle of that oath in that place: three oaths, eight
## places, 24 candles. The first eight let a second oath burn beside the first one, so the
## rest of the way is walked with builds that were not possible before.

## Choice for Progress.build_params: this and the oath whose candle is at stake.
const CHOICE: String = "candle:"
const ALL: int = 24
## Candles from which on a second and a third oath may be sworn at the same time.
const SECOND_OATH: int = 8
const THIRD_OATH: int = ALL
const SECONDS: float = 120.0
## It starts as hard as the last hill ends, and every few candles the dark gets one deeper.
const FIRST_DEPTH: int = 23
const DEEPER_EVERY: int = 4
## Two oaths at once are much stronger than one: so much deeper it gets with them.
const DEEPER_WITH_TWO: int = 4
## The ash lit nearly every candle at the first try, alone and beside another oath: while it
## burns the dark of this road is this much deeper.
const DEEPER_WITH_ASH: int = 4
## The march beside the ash still lit nearly every candle at the first try (1.00 to 1.25 tries
## a candle, the flame beside the ash 1.1 to 2.4): while the two burn together the dark is this
## much deeper again.
const DEEPER_MARCH_AND_ASH: int = 6
## Who waits where. Never the boss of the first road.
const BOSS: PackedInt32Array = [
	EnemyTypes.WEAVER,
	EnemyTypes.STAG,
	EnemyTypes.MOTH,
	EnemyTypes.NIGHT,
	EnemyTypes.NIGHT,
	EnemyTypes.STAG,
	EnemyTypes.MOTH,
	EnemyTypes.WEAVER,
]
## Size of the horde in each place on top of Places.HORDE.
const HORDE: PackedFloat32Array = [1.1, 0.67, 0.8, 1.05, 1.05, 0.8, 1.1, 1.1]
## The twist per place, for the oaths in the order of SkillTree.OATHS: flame, march, ash.
## Never ROOTED: this road is about posts that walk.
const TWISTS: Array[Array] = [
	[NightModifiers.TEMPEST, NightModifiers.TWO_FRONTS, NightModifiers.TIDES],
	[NightModifiers.LOW_WICK, NightModifiers.ECLIPSE, NightModifiers.SKITTERS],
	[NightModifiers.GLOOM_TIDE, NightModifiers.SKITTERS, NightModifiers.RESTLESS],
	[NightModifiers.DRY_WELL, NightModifiers.HUNGRY, NightModifiers.STILL_AIR],
	[NightModifiers.LOW_WICK, NightModifiers.GLOOM_TIDE, NightModifiers.TIDES],
	[NightModifiers.GLOOM_TIDE, NightModifiers.TWO_FRONTS, NightModifiers.RESTLESS],
	[NightModifiers.TEMPEST, NightModifiers.GLOOM_TIDE, NightModifiers.SKITTERS],
	[NightModifiers.TWO_FRONTS, NightModifiers.SKITTERS, NightModifiers.TIDES],
]


static func twist(place: int, oath: String) -> String:
	var row: int = SkillTree.OATHS.find(oath)
	if row < 0 or not Places.is_valid(place):
		return ""
	var id: String = TWISTS[place][row]
	return id


static func has_candle(progress: Progress, place: int, oath: String) -> bool:
	var row: int = SkillTree.OATHS.find(oath)
	return row >= 0 and progress.place_candles[place] & (1 << row) != 0


static func candles_at(progress: Progress, place: int) -> int:
	var burning: int = 0
	for oath: String in SkillTree.OATHS:
		burning += 1 if has_candle(progress, place, oath) else 0
	return burning


static func candles(progress: Progress) -> int:
	var burning: int = 0
	for place: int in Places.COUNT:
		burning += candles_at(progress, place)
	return burning


## How many oaths may burn in the tree at the same time.
static func oaths_allowed(progress: Progress) -> int:
	var burning: int = candles(progress)
	if burning >= THIRD_OATH:
		return 3
	return 2 if burning >= SECOND_OATH else 1


## Sworn oaths whose candle does not burn in the place the player stands in.
static func offers(progress: Progress) -> PackedStringArray:
	var open: PackedStringArray = PackedStringArray()
	if not progress.is_finished():
		return open
	for oath: String in progress.oaths():
		if not has_candle(progress, progress.place, oath):
			open.append(oath)
	return open


static func depth(progress: Progress) -> int:
	var burning: int = candles(progress)
	var more: int = DEEPER_WITH_TWO if burning >= SECOND_OATH else 0
	var sworn: PackedStringArray = progress.oaths()
	if sworn.has("ash"):
		more += DEEPER_WITH_ASH + (DEEPER_MARCH_AND_ASH if sworn.has("march") else 0)
	return FIRST_DEPTH + burning / DEEPER_EVERY + more


## Puts the night of a candle into the rules. False when the choice is none, or not open.
static func prepare(params: NightParams, progress: Progress, choice: String) -> bool:
	if not choice.begins_with(CHOICE):
		return false
	var oath: String = choice.trim_prefix(CHOICE)
	if not offers(progress).has(oath):
		return false
	var place: int = progress.place
	var lost: int = progress.place_dusk[place]
	params.candle = oath
	params.depth = depth(progress)
	params.duration = SECONDS
	params.boss = BOSS[place]
	params.boss_wounds = minf(float(lost) * Progress.WOUNDS, Progress.WOUNDS_MAX)
	params.horde_mult *= HORDE[place]
	params.horde_mult *= pow(Progress.THINNED, float(mini(lost, Progress.THINNED_MAX)))
	return true


## Takes in the night of a candle.
static func settle(progress: Progress, result: NightResult) -> void:
	if not result.survived:
		progress.place_dusk[result.place] += 1
		return
	progress.place_dusk[result.place] = 0
	progress.place_candles[result.place] |= 1 << SkillTree.OATHS.find(result.candle)
