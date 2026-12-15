class_name Achievements
extends RefCounted
## The achievements of the game and when each is earned. Plain rules: most of them are read
## from the saved Progress, so an old save earns what it already did. Two need a count the
## save does not keep (nights won, twists won); AchievementBook keeps those on the device and
## hands them in as a Tally.

## Api names exactly as they must be created in Steamworks. The first two existed before.
const FIRST_NIGHT: String = "ACH_FIRST_NIGHT"
const FIRST_DAWN: String = "ACH_FIRST_DAWN"
const MOTH: String = "ACH_MOTH"
const BRIDGE: String = "ACH_BRIDGE"
const MILL: String = "ACH_MILL"
const STAG: String = "ACH_STAG"
const LIGHTHOUSE: String = "ACH_LIGHTHOUSE"
const WEAVER: String = "ACH_WEAVER"
const THE_NIGHT: String = "ACH_THE_NIGHT"
const FIRST_CANDLE: String = "ACH_FIRST_CANDLE"
const TWO_OATHS: String = "ACH_TWO_OATHS"
const ALL_CANDLES: String = "ACH_ALL_CANDLES"
const DEEP_NIGHT: String = "ACH_DEEP_NIGHT"
const DEEP_LAMP: String = "ACH_DEEP_LAMP"
const ALL_LAMPS: String = "ACH_ALL_LAMPS"
const LONG_DARK: String = "ACH_LONG_DARK"
const OATH_FLAME: String = "ACH_OATH_FLAME"
const OATH_MARCH: String = "ACH_OATH_MARCH"
const OATH_ASH: String = "ACH_OATH_ASH"
const HALF_TREE: String = "ACH_HALF_TREE"
const WHOLE_TREE: String = "ACH_WHOLE_TREE"
const FIRST_TWIST: String = "ACH_FIRST_TWIST"
const ALL_TWISTS: String = "ACH_ALL_TWISTS"
const KILLS_10K: String = "ACH_KILLS_10K"
const KILLS_100K: String = "ACH_KILLS_100K"
const GREAT_HORDE: String = "ACH_GREAT_HORDE"
const WHOLE_FLAME: String = "ACH_WHOLE_FLAME"
const ALL_KINDS: String = "ACH_ALL_KINDS"
const HUNDRED_NIGHTS: String = "ACH_HUNDRED_NIGHTS"
const NO_HELP: String = "ACH_NO_HELP"

## In the order the list shows them: the road, the way back, the deep nights, the tree, the
## twists, the horde.
const IDS: PackedStringArray = [
	FIRST_NIGHT,
	FIRST_DAWN,
	MOTH,
	BRIDGE,
	MILL,
	STAG,
	LIGHTHOUSE,
	WEAVER,
	THE_NIGHT,
	FIRST_CANDLE,
	TWO_OATHS,
	ALL_CANDLES,
	DEEP_NIGHT,
	DEEP_LAMP,
	ALL_LAMPS,
	LONG_DARK,
	OATH_FLAME,
	OATH_MARCH,
	OATH_ASH,
	HALF_TREE,
	WHOLE_TREE,
	FIRST_TWIST,
	ALL_TWISTS,
	KILLS_10K,
	KILLS_100K,
	GREAT_HORDE,
	WHOLE_FLAME,
	ALL_KINDS,
	HUNDRED_NIGHTS,
	NO_HELP,
]
## The dawn of each place, in the order of Places.
const DAWNS: PackedStringArray = [
	FIRST_DAWN, MOTH, BRIDGE, MILL, STAG, LIGHTHOUSE, WEAVER, THE_NIGHT
]
const OATH_IDS: Dictionary[String, String] = {
	"flame": OATH_FLAME,
	"march": OATH_MARCH,
	"ash": OATH_ASH,
}
const KILLS_SOME: int = 10000
const KILLS_MANY: int = 100000
## Nightmares on the field at once in a survived night.
const HORDE_AT_ONCE: int = 2000
## A deep night this long.
const LONG_DARK_SECONDS: float = 300.0
## The flame whole at the morning of a night at least this deep.
const WHOLE_FLAME_DEPTH: int = 5
const NIGHTS_WON: int = 100
## The last night of a place won on the first try, from this place on.
const NO_HELP_FROM: int = Places.MILL


## What the save does not keep. AchievementBook counts it on this device.
class Tally:
	extends RefCounted
	var nights_won: int = 0
	## A bit per twist of NightModifiers.IDS that was survived.
	var twists_won: int = 0


static func has(id: String) -> bool:
	return IDS.has(id)


static func name_key(id: String) -> String:
	return id


static func desc_key(id: String) -> String:
	return id + "_DESC"


## A bit for a twist in Tally.twists_won, 0 for none.
static func twist_bit(id: String) -> int:
	var index: int = NightModifiers.IDS.find(id)
	return 0 if index < 0 else 1 << index


static func all_twists() -> int:
	return (1 << NightModifiers.IDS.size()) - 1


## Counts a night into the tally, before earned() is asked.
static func count(tally: Tally, result: NightResult) -> void:
	if not result.survived:
		return
	tally.nights_won += 1
	tally.twists_won |= twist_bit(result.modifier)


## A last night from NO_HELP_FROM on was won without losing it once.
static func won_unhelped(progress: Progress) -> bool:
	for place: int in range(NO_HELP_FROM, Places.COUNT):
		if progress.place_dawn[place] == 1 and progress.place_lost[place] == 0:
			return true
	return false


## Every achievement that the progress and the tally have earned so far. result is the night
## that was just played, null when there is none.
static func earned(progress: Progress, tally: Tally, result: NightResult) -> PackedStringArray:
	var got: PackedStringArray = PackedStringArray()
	if tally.nights_won > 0 or progress.dawn_count() > 0:
		got.append(FIRST_NIGHT)
	for place: int in Places.COUNT:
		if progress.place_dawn[place] == 1:
			got.append(DAWNS[place])
	var candles: int = WayBack.candles(progress)
	_add_if(got, FIRST_CANDLE, candles >= 1)
	_add_if(got, TWO_OATHS, candles >= WayBack.SECOND_OATH)
	_add_if(got, ALL_CANDLES, candles >= WayBack.ALL)
	_add_if(got, DEEP_NIGHT, progress.deep_nights > 0)
	_add_if(got, DEEP_LAMP, progress.deep_lamps() > 0)
	_add_if(got, ALL_LAMPS, progress.deep_lamps() >= Places.COUNT)
	var deepest: float = 0.0
	for place: int in Places.COUNT:
		deepest = maxf(deepest, progress.place_deep[place])
	_add_if(got, LONG_DARK, deepest >= LONG_DARK_SECONDS)
	for oath: String in SkillTree.OATHS:
		_add_if(got, OATH_IDS[oath], oath_lit(progress, oath))
	var lit: int = progress.owned_count()
	_add_if(got, HALF_TREE, lit * 2 >= SkillTree.count())
	_add_if(got, WHOLE_TREE, lit >= SkillTree.count())
	_add_if(got, FIRST_TWIST, tally.twists_won != 0)
	_add_if(got, ALL_TWISTS, tally.twists_won & all_twists() == all_twists())
	_add_if(got, KILLS_10K, progress.total_kills >= KILLS_SOME)
	_add_if(got, KILLS_100K, progress.total_kills >= KILLS_MANY)
	var every_kind: int = 0
	for type: int in EnemyTypes.COMMON:
		every_kind |= 1 << type
	_add_if(got, ALL_KINDS, progress.seen_types & every_kind == every_kind)
	_add_if(got, HUNDRED_NIGHTS, tally.nights_won >= NIGHTS_WON)
	_add_if(got, NO_HELP, won_unhelped(progress))
	if result != null and result.survived:
		_add_if(got, GREAT_HORDE, result.peak_enemies >= HORDE_AT_ONCE)
		var deep_enough: bool = result.depth >= WHOLE_FLAME_DEPTH
		_add_if(got, WHOLE_FLAME, result.whole_flame and deep_enough)
	return got


## All four nodes of the oath burn.
static func oath_lit(progress: Progress, oath: String) -> bool:
	var nodes: int = 0
	var lit: int = 0
	for id: String in SkillTree.ids():
		if SkillTree.oath(id) == oath:
			nodes += 1
			lit += 1 if progress.has_node(id) else 0
	return nodes > 0 and lit == nodes


static func _add_if(list: PackedStringArray, id: String, condition: bool) -> void:
	if condition:
		list.append(id)
