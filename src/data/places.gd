class_name Places
extends RefCounted
## The places of the journey as parallel tables indexed by place id. Plain data, no rules:
## Terrain turns a place into light, water, stone and the sides the horde comes from.

enum { NONE = -1, STONES, FEN, BRIDGE, MILL, ICE, LIGHTHOUSE, WOOD, HILL }

const COUNT: int = 8
## Places a demo player can walk to.
const DEMO_COUNT: int = 2
const IDS: PackedStringArray = [
	"stones", "fen", "bridge", "mill", "ice", "lighthouse", "wood", "hill"
]
const NAME_KEYS: PackedStringArray = [
	"PLACE_STONES",
	"PLACE_FEN",
	"PLACE_BRIDGE",
	"PLACE_MILL",
	"PLACE_ICE",
	"PLACE_LIGHTHOUSE",
	"PLACE_WOOD",
	"PLACE_HILL",
]
const RULE_KEYS: PackedStringArray = [
	"PLACE_STONES_RULE",
	"PLACE_FEN_RULE",
	"PLACE_BRIDGE_RULE",
	"PLACE_MILL_RULE",
	"PLACE_ICE_RULE",
	"PLACE_LIGHTHOUSE_RULE",
	"PLACE_WOOD_RULE",
	"PLACE_HILL_RULE",
]
const DAWN_KEYS: PackedStringArray = [
	"PLACE_STONES_DAWN",
	"PLACE_FEN_DAWN",
	"PLACE_BRIDGE_DAWN",
	"PLACE_MILL_DAWN",
	"PLACE_ICE_DAWN",
	"PLACE_LIGHTHOUSE_DAWN",
	"PLACE_WOOD_DAWN",
	"PLACE_HILL_DAWN",
]
## Added to the nights survived in a place, so a later place starts harder.
const BASE_DEPTH: PackedInt32Array = [0, 2, 9, 12, 15, 18, 20, 22]
## Nights to survive in a place before its last night opens.
const NIGHTS_TO_DAWN: PackedInt32Array = [3, 6, 5, 5, 5, 5, 5, 5]
## Difficulty of the last night of a place.
const LAST_DEPTH: PackedInt32Array = [3, 8, 12, 15, 18, 20, 22, 24]
## How long the last night is. The first one is short: the first dawn should come soon.
const LAST_SECONDS: PackedFloat32Array = [66.0, 107.0, 107.0, 107.0, 107.0, 107.0, 107.0, 107.0]
## Size of the horde and share of it from a second side, against the open ground.
const HORDE: PackedFloat32Array = [1.0, 0.66, 1.6, 0.86, 0.64, 0.82, 0.68, 0.55]
const FLANK: PackedFloat32Array = [-1.0, -1.0, 0.05, 0.05, -1.0, 0.08, -1.0, -1.0]
## Who is at home where: how many times more or less often a kind comes there than anywhere else, so
## every late place has a crowd of its own. Runners in the shadow of the mill, the heavy ones on
## the ice, what crawls out of the water at the lighthouse, those that live off fire in the
## charcoal wood, and shields before the morning.
const AT_HOME: Dictionary[int, Dictionary] = {
	MILL: {EnemyTypes.SKITTER: 1.8, EnemyTypes.SHADE: 1.6, EnemyTypes.HULK: 0.6},
	ICE: {EnemyTypes.HULK: 1.3, EnemyTypes.GLEANER: 2.0, EnemyTypes.SKITTER: 0.4},
	LIGHTHOUSE: {EnemyTypes.GLOOM: 1.6, EnemyTypes.SKITTER: 1.6, EnemyTypes.HULK: 0.5},
	WOOD: {EnemyTypes.SNUFFER: 1.7, EnemyTypes.BROOD: 1.5, EnemyTypes.SHADE: 0.6},
	HILL: {EnemyTypes.SHELL: 1.4, EnemyTypes.SHADE: 1.5, EnemyTypes.HULK: 0.8},
}
## How far posts see, against the open ground. The mist of the fen hides what is not close.
const SIGHT: PackedFloat32Array = [1.0, 0.77, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## Boss of the last night, and how thin the horde is that comes with it, so there is light
## left for the fight.
const BOSS: PackedInt32Array = [
	EnemyTypes.STONE,
	EnemyTypes.MOTH,
	EnemyTypes.NONE,
	EnemyTypes.NONE,
	EnemyTypes.STAG,
	EnemyTypes.SHIP,
	EnemyTypes.WEAVER,
	EnemyTypes.NIGHT,
]
const BOSS_HORDE: PackedFloat32Array = [0.76, 0.6, 1.0, 1.0, 0.6, 0.6, 0.6, 0.6]
## Where the place stands on the journey map, as a share of the map.
const MAP_AT: PackedVector2Array = [
	Vector2(0.112, 0.76),
	Vector2(0.215, 0.4),
	Vector2(0.325, 0.75),
	Vector2(0.435, 0.36),
	Vector2(0.55, 0.72),
	Vector2(0.665, 0.35),
	Vector2(0.775, 0.71),
	Vector2(0.885, 0.33),
]

## Standing stones: x, y, radius. They stand at the edge of the first light, so a growing
## flame throws longer shadows.
const STONES_AT: PackedVector3Array = [
	Vector3(133.0, 74.0, 23.0),
	Vector3(-112.0, 128.0, 25.0),
	Vector3(-118.0, -110.0, 23.0),
	Vector3(88.0, -164.0, 26.0),
]
## Pools of the fen: x, y, radius.
const POOLS_AT: PackedVector3Array = [
	Vector3(226.0, 54.0, 78.0),
	Vector3(-208.0, -120.0, 84.0),
	Vector3(-38.0, 248.0, 72.0),
]
## The horde drags the air of the gorge with it: the light leans this far towards the end it
## comes from, so posts at the other end stand in the dark.
const DRAUGHT: float = 0.46
## Half the width of the bridge deck, and the stretch of loose planks on each side as from
## and to along x.
const DECK_HALF: float = 92.0
const PLANKS_EAST: Vector2 = Vector2(238.0, 292.0)
const PLANKS_WEST: Vector2 = Vector2(-330.0, -268.0)

## The mill: how fast the sails turn, how wide the shadow of an arm is to each side and how
## much of the light it takes.
const SAIL_SPEED: float = 0.075
const SAIL_HALF: float = 0.45
const SAIL_SHADE: float = 0.48
## Seconds a post may stand on one spot of the ice before it cracks, and before it sinks.
const ICE_CRACKS: float = 16.0
const ICE_SINKS: float = 28.0

## The drowned light: its glass gathers the light into one beam that turns after the pointer.
## Radians per second, half the width of the beam, and what it leaves of the light beside it
## and makes of it inside.
const BEAM_TURN: float = 0.95
const BEAM_HALF: float = 1.0
const BEAM_BESIDE: float = 0.68
const BEAM_INSIDE: float = 1.3
## The charcoal wood: what dies leaves smoke that stays and takes up to this share of the
## light in its direction. How much one death adds in a horde of the plain size, how fast the
## air clears and what a backdraft leaves of it.
const SMOKE_SHADE: float = 0.46
const SMOKE_KILL: float = 0.021
const SMOKE_CLEARS: float = 0.05
const SMOKE_BLOWN: float = 0.55
## The last hill: the lantern walks towards the morning, so everything that stands on the
## ground falls behind, in units per second. Posts pass the lantern at this distance.
const WALK: float = 7.5
const WALK_ROOM: float = 54.0


static func at_home(place: int, type: int) -> float:
	var kinds: Dictionary = AT_HOME.get(place, {})
	var times: float = kinds.get(type, 1.0)
	return times


static func is_valid(place: int) -> bool:
	return place >= 0 and place < COUNT


## The demo ends at the gate of the last place.
static func in_demo(place: int) -> bool:
	return place < DEMO_COUNT
