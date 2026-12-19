class_name NightEmbers
extends RefCounted
## Embers on the ground during a night. They drift to the lantern inside the light, fly to
## it when the pointer sweeps them (or always, with auto-collect) and fade if left alone.

const LIFETIME: float = 9.0
const FLY_SPEED: float = 520.0
const FLY_ACCEL: float = 900.0
const COLLECT_DISTANCE: float = 20.0
## Reach of an ember that burns: in flight and lying on the ground.
const BURN_REACH: float = 22.0
## One flying ember burns so many nightmares at once, else a packed lane melts by itself.
const BURN_LIMIT: int = 1
## Past this depth nightmares get tough faster than embers do, so embers burn hotter there.
const HOT_DEPTH: int = 15
const HOT_STEP: float = 0.3
## It stops growing at the depth of the last night on the hill: a deep night must end.
const HOT_MOST: int = 9
const TRAP_REACH: float = 26.0
## A lying ember burns only every so many ticks and loses life by it.
const TRAP_TICKS: int = 10
const TRAP_WEAR: float = 0.6
const BURST_REACH: float = 0.75
## A slowed nightmare is brittle to embers only as much as a lone oath of ash can make it. The
## march made it three times as brittle, and beside the ash that lit every candle of the way
## back at the first try: the posts keep that, the embers do not.
const BRITTLE_MOST: float = 0.4
const AUTO_DELAY: float = 0.3
const GLEAN_TICKS: int = 4
const GLEAN_SQUARED: float = EnemyTypes.GLEAN_REACH * EnemyTypes.GLEAN_REACH
const SPILL: int = 6
const MAX_EMBERS: int = 1280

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
## The embers that arrived threw a small backdraft.
var ev_burst: bool = false
## Embers that reached the lantern since the last burst.
var arrived: int = 0

var _capacity: int = 0


func _init() -> void:
	_grow(256)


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
	ev_burst = false
	var dt: float = sim.dt
	# Grows slower than the posts, or the late ash build would not need any.
	var burn: float = sim.params.ember_burn * sqrt(sim.params.damage_mult) * dt * 60.0
	burn *= hot(sim.params.depth)
	var trap: float = sim.params.ember_trap * sim.params.damage_mult * hot(sim.params.depth)
	var came: int = arrived
	if burn > 0.0 or trap > 0.0:
		sim.grid.build(sim)
	var reach: float = sim.params.collect_radius
	var reach_squared: float = reach * reach
	# Still air: nothing carries an ember to the lantern, only the pointer.
	var still: bool = sim.params.still_air
	var auto: bool = sim.params.auto_collect and not still
	var draft: float = 0.0 if still else sim.params.ember_draft * dt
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
			if burn > 0.0:
				sim.grid.damage_near(
					sim, ember_x, ember_y, BURN_REACH, burn, BURN_LIMIT, BRITTLE_MOST
				)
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
		if trap > 0.0 and not gone and flying <= 0.0 and (index + sim.ticks) % TRAP_TICKS == 0:
			var trapped: int = sim.grid.damage_near(
				sim, ember_x, ember_y, TRAP_REACH, trap, 9999, BRITTLE_MOST
			)
			if trapped > 0:
				age[index] += TRAP_WEAR
		if gone:
			_remove(index)
		index -= 1
	_feed(sim, arrived - came)
	if sim.alive[EnemyTypes.GLEANER] > 0 and sim.ticks % GLEAN_TICKS == 0:
		_glean(sim)


static func hot(depth: int) -> float:
	return 1.0 + HOT_STEP * float(clampi(depth - HOT_DEPTH, 0, HOT_MOST))


## What embers do on arrival besides being counted.
func _feed(sim: NightSim, number: int) -> void:
	if number <= 0:
		return
	var heal: float = sim.params.ember_heal + sim.params.hunger_feed
	if heal > 0.0:
		sim.flame = minf(sim.flame + heal * float(number), sim.params.flame_max)
	if sim.params.ember_oil > 0.0:
		sim.oil = minf(sim.oil + sim.params.ember_oil * float(number), sim.params.oil_max)
	if sim.params.ember_burst > 0 and arrived >= sim.params.ember_burst:
		arrived = 0
		ev_burst = true
		sim.throw_back(sim.light * BURST_REACH, sim.params.pulse_damage)


## Gleaners swallow what lies or flies near them.
func _glean(sim: NightSim) -> void:
	for enemy: int in sim.e_count:
		if sim.e_type[enemy] != EnemyTypes.GLEANER or sim.e_stun[enemy] > 0.0:
			continue
		var at_x: float = sim.e_x[enemy]
		var at_y: float = sim.e_y[enemy]
		var index: int = count - 1
		while index >= 0:
			var dx: float = x[index] - at_x
			var dy: float = y[index] - at_y
			if age[index] > 0.2 and dx * dx + dy * dy <= GLEAN_SQUARED:
				sim.e_bag[enemy] += value[index]
				_remove(index)
			index -= 1


## What a dead gleaner had swallowed falls out in a few pieces.
func spill(at_x: float, at_y: float, amount: float) -> void:
	for piece: int in SPILL:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(piece) / float(SPILL)) * 18.0
		drop(at_x + way.x, at_y + way.y, amount / float(SPILL))


## Every ember on the ground flies to the lantern.
func lift_all() -> void:
	for index: int in count:
		if flight[index] <= 0.0:
			_lift(index)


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
	arrived += 1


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
	_capacity = mini(maxi(capacity, 256), MAX_EMBERS)
	x.resize(_capacity)
	y.resize(_capacity)
	value.resize(_capacity)
	age.resize(_capacity)
	flight.resize(_capacity)
