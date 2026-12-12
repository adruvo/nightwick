class_name TowerTypes
extends RefCounted
## Tower kinds as parallel tables indexed by type id. Plain data, no rules.

enum { SPARK, BELL, BEAM, MORTAR }

const COUNT: int = 4
## Damage per hit (per beam tick for the beam, per blast for the mortar).
const DAMAGE: PackedFloat32Array = [2.0, 0.0, 0.8, 8.0]
## Seconds between shots.
const INTERVAL: PackedFloat32Array = [0.42, 1.0, 0.12, 2.3]
## Reach in world units.
const RANGE: PackedFloat32Array = [150.0, 115.0, 230.0, 270.0]
const NAME_KEYS: PackedStringArray = ["TOWER_SPARK", "TOWER_BELL", "TOWER_BEAM", "TOWER_MORTAR"]
const DESC_KEYS: PackedStringArray = [
	"TOWER_SPARK_DESC", "TOWER_BELL_DESC", "TOWER_BEAM_DESC", "TOWER_MORTAR_DESC"
]
## Half width of the beam.
const BEAM_WIDTH: float = 11.0
## Mortar shell flight time and blast radius.
const MORTAR_FLIGHT: float = 0.65
const MORTAR_BLAST: float = 62.0
## Bell slow: speed factor and how long one toll lasts.
const BELL_SLOW: float = 0.5
const BELL_SECONDS: float = 1.25
## Closest a tower may stand to the lantern and to another tower.
const MIN_LANTERN_DISTANCE: float = 46.0
const MIN_SPACING: float = 40.0
## Seconds a tower needs after it is placed or moved.
const SETUP_SECONDS: float = 0.5
