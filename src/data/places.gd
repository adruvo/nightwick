class_name Places
extends RefCounted
## The places of the journey as parallel tables indexed by place id. Plain data, no rules:
## Terrain turns a place into light, water, stone and the sides the horde comes from.

enum { NONE = -1, STONES, FEN, BRIDGE }

const COUNT: int = 3
## Places a demo player can walk to.
const DEMO_COUNT: int = 2
const IDS: PackedStringArray = ["stones", "fen", "bridge"]
const NAME_KEYS: PackedStringArray = ["PLACE_STONES", "PLACE_FEN", "PLACE_BRIDGE"]
const RULE_KEYS: PackedStringArray = ["PLACE_STONES_RULE", "PLACE_FEN_RULE", "PLACE_BRIDGE_RULE"]
const DAWN_KEYS: PackedStringArray = ["PLACE_STONES_DAWN", "PLACE_FEN_DAWN", "PLACE_BRIDGE_DAWN"]
## Added to the nights survived in a place, so a later place starts harder.
const BASE_DEPTH: PackedInt32Array = [0, 5, 9]
## Nights to survive in a place before its last night opens.
const NIGHTS_TO_DAWN: PackedInt32Array = [6, 5, 5]
## Difficulty of the last night of a place.
const LAST_DEPTH: PackedInt32Array = [5, 9, 12]
## Size of the horde and share of it from a second side, against the open ground.
const HORDE: PackedFloat32Array = [1.0, 1.0, 0.95]
const FLANK: PackedFloat32Array = [-1.0, -1.0, 0.05]
## How far posts see, against the open ground. The mist of the fen hides what is not close.
const SIGHT: PackedFloat32Array = [1.0, 0.77, 1.0]
## The moth comes with a thinner horde, so there is light left for it.
const BOSS_HORDE: float = 0.6
## Place whose last night is a fight with the Shroudmoth.
const BOSS_PLACE: int = FEN
## Where the place stands on the journey map, as a share of the map.
const MAP_AT: PackedVector2Array = [Vector2(0.17, 0.66), Vector2(0.48, 0.42), Vector2(0.8, 0.6)]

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


static func is_valid(place: int) -> bool:
	return place >= 0 and place < COUNT


## The demo ends at the gate of the last place.
static func in_demo(place: int) -> bool:
	return place < DEMO_COUNT
