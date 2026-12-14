class_name TowerTypes
extends RefCounted
## Tower kinds as parallel tables indexed by type id. Plain data, no rules.

enum { SPARK, BELL, BEAM, MORTAR, LENS, HORN, TORCH, WIRE }

const COUNT: int = 8
## Damage per hit (per beam tick for the beam, per blast for the mortar).
const DAMAGE: PackedFloat32Array = [2.5, 0.0, 0.9, 10.0, 34.0, 3.0, 0.0, 4.5]
## Seconds between shots.
const INTERVAL: PackedFloat32Array = [0.42, 1.0, 0.12, 2.3, 3.6, 3.2, 0.5, 0.25]
## Reach in world units.
const RANGE: PackedFloat32Array = [90.0, 100.0, 135.0, 160.0, 190.0, 105.0, 105.0, 210.0]
const NAME_KEYS: PackedStringArray = [
	"TOWER_SPARK",
	"TOWER_BELL",
	"TOWER_BEAM",
	"TOWER_MORTAR",
	"TOWER_LENS",
	"TOWER_HORN",
	"TOWER_TORCH",
	"TOWER_WIRE",
]
const DESC_KEYS: PackedStringArray = [
	"TOWER_SPARK_DESC",
	"TOWER_BELL_DESC",
	"TOWER_BEAM_DESC",
	"TOWER_MORTAR_DESC",
	"TOWER_LENS_DESC",
	"TOWER_HORN_DESC",
	"TOWER_TORCH_DESC",
	"TOWER_WIRE_DESC",
]
## Half width of the beam.
const BEAM_WIDTH: float = 11.0
## Mortar shell flight time and blast radius.
const MORTAR_FLIGHT: float = 0.65
const MORTAR_BLAST: float = 62.0
## Bell slow: speed factor and how long one toll lasts.
const BELL_SLOW: float = 0.5
const BELL_SECONDS: float = 1.25
## The burning glass gathers light: inside the aimed flare it is so many times faster.
const LENS_HASTE: float = 3.0
## The storm horn throws everything in reach back for so many seconds (see PULSE_STUN).
const HORN_STUN: float = 0.42
## Half width of the glowing wire between a wire post and its closest neighbour.
const WIRE_WIDTH: float = 9.0
## Closest a tower may stand to the lantern, as a share of the plain light radius: the glare
## blinds it any closer. So no post can watch every side at once.
const GLARE: float = 0.6
## Closest a tower may stand to another tower.
const MIN_SPACING: float = 40.0
## Seconds a tower needs after it is placed or moved.
const SETUP_SECONDS: float = 0.5
