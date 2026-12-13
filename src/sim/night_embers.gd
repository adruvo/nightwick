class_name NightEmbers
extends RefCounted
## Embers on the ground during a night. They drift to the lantern inside the light, fly to
## it when the pointer sweeps them (or always, with auto-collect) and fade if left alone.

const LIFETIME: float = 9.0
const FLY_SPEED: float = 520.0
const FLY_ACCEL: float = 900.0
const COLLECT_DISTANCE: float = 20.0
const AUTO_DELAY: float = 0.3
const MAX_EMBERS: int = 1200

var count: int = 0
var x: PackedFloat32Array = PackedFloat32Array()
var y: PackedFloat32Array = PackedFloat32Array()
var value: PackedFloat32Array = PackedFloat32Array()
var age: PackedFloat32Array = PackedFloat32Array()
## 0 on the ground, otherwise seconds spent flying.
var flight: PackedFloat32Array = PackedFloat32Array()
## Ember value banked this night.
var bank: float = 0.0
var dropped: float = 0.0
var expired: int = 0
## Value that reached the lantern in the last step.
var ev_collected: float = 0.0
## Embers that started flying in the last step.
var ev_lifted: int = 0

var _capacity: int = 0


func _init() -> void:
	_grow(128)


func drop(at_x: float, at_y: float, amount: float) -> void:
	dropped += amount
	if count >= MAX_EMBERS:
		# Too many on the ground: bank it directly instead of losing it.
		bank += amount
		return
	if count >= _capacity:
		_grow(_capacity * 2)
	x[count] = at_x
	y[count] = at_y
	value[count] = amount
	age[count] = 0.0
	flight[count] = 0.0
	count += 1


func step(sim: NightSim, input: NightInput) -> void:
	ev_collected = 0.0
	ev_lifted = 0
	var dt: float = sim.dt
	var reach: float = sim.params.collect_radius
	var reach_squared: float = reach * reach
	var auto: bool = sim.params.auto_collect
	var draft: float = sim.params.ember_draft * dt
	var index: int = count - 1
	while index >= 0:
		var ember_x: float = x[index]
		var ember_y: float = y[index]
		var distance: float = sqrt(ember_x * ember_x + ember_y * ember_y)
		var lived: float = age[index] + dt
		age[index] = lived
		var flying: float = flight[index]
		var gone: bool = false
		if flying > 0.0:
			flying += dt
			flight[index] = flying
			var advance: float = (FLY_SPEED + FLY_ACCEL * flying) * dt
			if distance <= advance + COLLECT_DISTANCE:
				gone = true
				_collect(index)
			else:
				x[index] = ember_x - ember_x / distance * advance
				y[index] = ember_y - ember_y / distance * advance
		elif distance <= NightSim.LANTERN_CORE:
			gone = true
			_collect(index)
		elif auto and lived >= AUTO_DELAY:
			_lift(index)
		elif input.cursor_active and _near(ember_x, ember_y, input.cursor, reach_squared):
			_lift(index)
		elif lived >= LIFETIME:
			gone = true
			expired += 1
		elif sim.is_point_lit(ember_x, ember_y):
			x[index] = ember_x - ember_x / distance * draft
			y[index] = ember_y - ember_y / distance * draft
		if gone:
			_remove(index)
		index -= 1


## Night over: everything still on the ground or in the air goes to the lantern.
func bank_all() -> void:
	for index: int in count:
		bank += value[index]
	count = 0


func _near(ember_x: float, ember_y: float, cursor: Vector2, reach_squared: float) -> bool:
	var dx: float = ember_x - cursor.x
	var dy: float = ember_y - cursor.y
	return dx * dx + dy * dy <= reach_squared


func _lift(index: int) -> void:
	flight[index] = 0.0001
	ev_lifted += 1


func _collect(index: int) -> void:
	bank += value[index]
	ev_collected += value[index]


func _remove(index: int) -> void:
	var last: int = count - 1
	if index != last:
		x[index] = x[last]
		y[index] = y[last]
		value[index] = value[last]
		age[index] = age[last]
		flight[index] = flight[last]
	count = last


func _grow(capacity: int) -> void:
	_capacity = mini(maxi(capacity, 16), MAX_EMBERS)
	x.resize(_capacity)
	y.resize(_capacity)
	value.resize(_capacity)
	age.resize(_capacity)
	flight.resize(_capacity)
