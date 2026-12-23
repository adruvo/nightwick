class_name EnemyTypes
extends RefCounted
## Nightmare kinds as parallel tables indexed by type id. Plain data, no rules.

enum {
	MITE,
	SKITTER,
	BROOD,
	HULK,
	GLOOM,
	MOTH,
	SHADE,
	SNUFFER,
	GLEANER,
	STAG,
	SHELL,
	WHISPER,
	WEAVER,
	NIGHT,
	WISP,
	HOWLER,
	STONE,
	SHIP
}

const NONE: int = -1

const COUNT: int = 18
## Kinds that come in the stream. The others are bosses, see NightBoss. New kinds go to the end
## of the tables: the save keeps a bit per kind.
const COMMON: PackedInt32Array = [
	MITE, SKITTER, BROOD, HULK, GLOOM, SHADE, SNUFFER, GLEANER, SHELL, WHISPER, WISP, HOWLER
]
const IS_BOSS: PackedByteArray = [0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 1]
## Hit points at depth 0.
const HP: PackedFloat32Array = [
	3.0,
	2.0,
	9.0,
	40.0,
	20.0,
	300.0,
	8.0,
	14.0,
	34.0,
	380.0,
	30.0,
	9.0,
	420.0,
	520.0,
	6.0,
	26.0,
	66.0,
	400.0
]
## World units per second.
const SPEED: PackedFloat32Array = [
	50.0,
	104.0,
	40.0,
	25.0,
	36.0,
	0.0,
	58.0,
	62.0,
	30.0,
	0.0,
	34.0,
	52.0,
	0.0,
	0.0,
	32.0,
	44.0,
	0.0,
	0.0
]
## Flame damage when the nightmare reaches the lantern.
const BITE: PackedFloat32Array = [
	1.0, 1.0, 2.0, 5.0, 2.0, 4.0, 2.0, 1.0, 3.0, 3.0, 3.0, 2.0, 4.0, 4.0, 2.0, 3.0, 3.0, 4.0
]
## Embers dropped on death, before multipliers.
const EMBERS: PackedFloat32Array = [
	1.0,
	1.0,
	3.0,
	7.0,
	4.0,
	300.0,
	3.0,
	4.0,
	5.0,
	500.0,
	7.0,
	4.0,
	700.0,
	1200.0,
	3.0,
	6.0,
	300.0,
	600.0
]
## Body radius in world units, for hits and drawing.
const RADIUS: PackedFloat32Array = [
	10.0,
	9.0,
	15.0,
	25.0,
	17.0,
	46.0,
	12.0,
	11.0,
	19.0,
	44.0,
	18.0,
	11.0,
	42.0,
	60.0,
	11.0,
	19.0,
	40.0,
	60.0
]
## First night depth that can spawn the type.
const MIN_DEPTH: PackedInt32Array = [
	0, 0, 1, 3, 2, 9999, 6, 12, 15, 9999, 19, 21, 9999, 9999, 9, 17, 9999, 9999
]
## Seconds into the night before the type appears at its first depth.
const MIN_TIME: PackedFloat32Array = [
	0.0, 10.0, 8.0, 14.0, 12.0, 0.0, 6.0, 6.0, 8.0, 0.0, 6.0, 6.0, 0.0, 0.0, 6.0, 8.0, 0.0, 0.0
]
## Relative spawn weight once available.
const WEIGHT: PackedFloat32Array = [
	1.0,
	0.3,
	0.14,
	0.05,
	0.035,
	0.0,
	0.1,
	0.035,
	0.03,
	0.0,
	0.05,
	0.05,
	0.0,
	0.0,
	0.02,
	0.028,
	0.0,
	0.0
]
const NAME_KEYS: PackedStringArray = [
	"ENEMY_MITE",
	"ENEMY_SKITTER",
	"ENEMY_BROOD",
	"ENEMY_HULK",
	"ENEMY_GLOOM",
	"ENEMY_MOTH",
	"ENEMY_SHADE",
	"ENEMY_SNUFFER",
	"ENEMY_GLEANER",
	"ENEMY_STAG",
	"ENEMY_SHELL",
	"ENEMY_WHISPER",
	"ENEMY_WEAVER",
	"ENEMY_NIGHT",
	"ENEMY_WISP",
	"ENEMY_HOWLER",
	"ENEMY_STONE",
	"ENEMY_SHIP",
]
## Mites released when a brood dies.
const BROOD_SPLIT: int = 3
## Share of the light a settled gloom eats in its own direction.
const GLOOM_WEDGE: float = 0.46
## The most all glooms in one direction can eat.
const GLOOM_WEDGE_MAX: float = 0.7
## Posts see a shade only in the flare or this close to the flame, a share of the light.
const SHADE_SEEN: float = 0.42
## A snuffer puts out the post it touches for so many seconds, unless the post walks away.
const SNUFF_REACH: float = 17.0
const SNUFF_SECONDS: float = 8.0
## A gleaner swallows embers within reach and gives back more than it took when it dies.
const GLEAN_REACH: float = 52.0
const GLEAN_PAYS: float = 1.5
## The shield of a shieldback: what it lets through of a shot that comes from ahead, and how
## far off its path (the cosine) a post must stand to hit the soft back.
const SHELL_LEAK: float = 0.12
const SHELL_AHEAD: float = 0.72
## Whisperers gather in the dark behind the posts, just outside of the light. When so many wait
## they all run in at once, so many times faster.
const WHISPER_GROUP: int = 6
const WHISPER_AT: float = 1.1
const WHISPER_RUSH: float = 2.6
## A wisp is drawn by the flare: inside the cone it rushes so many times faster and drinks
## oil from the lantern, so much a second.
## Kinds that do not grow more common in deeper places.
const STAY_RARE: PackedInt32Array = [WISP, HOWLER]
const WISP_RUSH: float = 1.9
const WISP_CONE: float = 0.25
const WISP_DRINK: float = 0.35
## A howler that falls drives every nightmare within reach mad: it shakes off a stun and walks
## so much faster for so many seconds. It must fall far from the flame.
const HOWL_REACH: float = 95.0
const HOWL_SECONDS: float = 2.5
const HOWL_HASTE: float = 1.45
