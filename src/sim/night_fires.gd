class_name NightFires
extends RefCounted
## Patches of burning ground: the tracks a post leaves when it walks, the cinders of a mortar.
## A few of them burn at a time and each one looks around only every TICKS ticks.

const MOST: int = 16
const TICKS: int = 12
const REACH: float = 44.0
const WAKE_SECONDS: float = 6.0
const CINDER_SECONDS: float = 3.0

var count: int = 0
var x: PackedFloat32Array = PackedFloat32Array()
var y: PackedFloat32Array = PackedFloat32Array()
## Seconds left and damage per second.
var left: PackedFloat32Array = PackedFloat32Array()
var power: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	x.resize(MOST)
	y.resize(MOST)
	left.resize(MOST)
	power.resize(MOST)


## Lights a patch. When all burn already, the one that is nearly out makes room.
func add(at_x: float, at_y: float, seconds: float, strength: float) -> void:
	var slot: int = count
	if count < MOST:
		count += 1
	else:
		slot = 0
		for index: int in count:
			if left[index] < left[slot]:
				slot = index
	x[slot] = at_x
	y[slot] = at_y
	left[slot] = seconds
	power[slot] = strength


func step(sim: NightSim) -> void:
	var index: int = count - 1
	while index >= 0:
		left[index] -= sim.dt
		if (index + sim.ticks) % TICKS == 0:
			_burn(sim, index)
		if left[index] <= 0.0:
			count -= 1
			x[index] = x[count]
			y[index] = y[count]
			left[index] = left[count]
			power[index] = power[count]
		index -= 1


func _burn(sim: NightSim, fire: int) -> void:
	var at_x: float = x[fire]
	var at_y: float = y[fire]
	var amount: float = power[fire] * sim.dt * float(TICKS)
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	for enemy: int in sim.e_count:
		var dx: float = xs[enemy] - at_x
		var dy: float = ys[enemy] - at_y
		if dx * dx + dy * dy <= REACH * REACH:
			sim.damage(enemy, amount)
