class_name NightMix
extends RefCounted
## How the night sounds right now, as plain numbers: levels of the three loops and the pitch
## of an ember chain. No audio nodes here, so it can be tested without ears.

enum Layer { FIRE, DRONE, HORDE }

const LAYERS: int = 3
## Embers that arrive within this many seconds of each other climb the scale.
const CHAIN_GAP: float = 0.55
## Minor pentatonic over two octaves, in semitones.
const SCALE: PackedInt32Array = [0, 3, 5, 7, 10, 12, 15, 17, 19, 22, 24]
## A horde of this size is as loud as it gets.
const FULL_HORDE: float = 260.0
const SILENT: float = -60.0

## Ember chain length, 0 when the last chain has ended.
var chain: int = 0
## 0..1 per layer, eased towards the targets.
var levels: PackedFloat32Array = PackedFloat32Array([0.6, 0.7, 0.0])

var _since_ember: float = 10.0


func step(delta: float) -> void:
	_since_ember += delta
	if _since_ember > CHAIN_GAP:
		chain = 0


## Call when embers reach the lantern. Returns the pitch for the ember sound.
func ember_pitch() -> float:
	chain = chain + 1 if _since_ember <= CHAIN_GAP else 1
	_since_ember = 0.0
	var tone: int = SCALE[mini(chain - 1, SCALE.size() - 1)]
	return pow(2.0, float(tone) / 12.0)


## Moves the levels towards what the night needs. flame is the share of the flame left.
func follow(delta: float, horde: int, flame: float, flaring: bool) -> void:
	var ease: float = minf(delta * 2.5, 1.0)
	_ease_layer(Layer.FIRE, 1.0 if flaring else 0.35 + 0.3 * clampf(flame, 0.0, 1.0), ease * 2.0)
	_ease_layer(Layer.DRONE, 0.7, ease)
	_ease_layer(Layer.HORDE, horde_level(horde), ease * 0.5)


## Between nights: the fire burns on, the horde is gone.
func rest(delta: float) -> void:
	follow(delta, 0, 1.0, false)


func volume_db(layer: int) -> float:
	var level: float = clampf(levels[layer], 0.0, 1.0)
	return maxf(linear_to_db(level), SILENT) if level > 0.001 else SILENT


## The drone of the horde climbs a fourth while the horde grows.
func horde_pitch() -> float:
	return 1.0 + 0.335 * clampf(levels[Layer.HORDE], 0.0, 1.0)


static func horde_level(horde: int) -> float:
	return clampf(sqrt(float(maxi(horde, 0)) / FULL_HORDE), 0.0, 1.0)


func _ease_layer(layer: int, wanted: float, ease: float) -> void:
	levels[layer] += (wanted - levels[layer]) * clampf(ease, 0.0, 1.0)
