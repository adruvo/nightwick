class_name EnemyTypes
extends RefCounted
## Nightmare kinds as parallel tables indexed by type id. Plain data, no rules.

enum { MITE, SKITTER, BROOD, HULK, GLOOM, MOTH }

const COUNT: int = 6
## Kinds that come in the stream. The ones after them are bosses, see NightBoss.
const COMMON: int = 5
## Hit points at depth 0.
const HP: PackedFloat32Array = [3.0, 2.0, 9.0, 40.0, 20.0, 300.0]
## World units per second.
const SPEED: PackedFloat32Array = [50.0, 104.0, 40.0, 25.0, 36.0, 0.0]
## Flame damage when the nightmare reaches the lantern.
const BITE: PackedFloat32Array = [1.0, 1.0, 2.0, 5.0, 2.0, 4.0]
## Embers dropped on death, before multipliers.
const EMBERS: PackedFloat32Array = [1.0, 1.0, 3.0, 7.0, 4.0, 300.0]
## Body radius in world units, for hits and drawing.
const RADIUS: PackedFloat32Array = [10.0, 9.0, 15.0, 25.0, 17.0, 46.0]
## First night depth that can spawn the type.
const MIN_DEPTH: PackedInt32Array = [0, 0, 1, 3, 2, 9999]
## Seconds into the night before the type appears at its first depth.
const MIN_TIME: PackedFloat32Array = [0.0, 18.0, 16.0, 24.0, 20.0, 0.0]
## Relative spawn weight once available.
const WEIGHT: PackedFloat32Array = [1.0, 0.3, 0.14, 0.05, 0.035, 0.0]
const NAME_KEYS: PackedStringArray = [
	"ENEMY_MITE", "ENEMY_SKITTER", "ENEMY_BROOD", "ENEMY_HULK", "ENEMY_GLOOM", "ENEMY_MOTH"
]
## Mites released when a brood dies.
const BROOD_SPLIT: int = 3
## Share of the light a settled gloom eats in its own direction.
const GLOOM_WEDGE: float = 0.46
## The most all glooms in one direction can eat.
const GLOOM_WEDGE_MAX: float = 0.7
