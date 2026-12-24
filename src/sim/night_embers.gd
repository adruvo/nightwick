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
## On the last hill the walking light leaves embers behind in the dark, so those that lie in it burn
## hotter still. Not in a deep night, for the same reason.
const HOT_LATE: int = 21
const HOT_LATE_STEP: float = 0.8
const HOT_LATE_MOST: int = 4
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
## An ember this young is still falling, a gleaner leaves it.
const GLEAN_AGE: float = 0.2
const GLEAN_SQUARED: float = EnemyTypes.GLEAN_REACH * EnemyTypes.GLEAN_REACH
const SPILL: int = 6
const MAX_EMBERS: int = 1280
## Within this of the edge of the light its shape is asked, for rounding.
const EDGE: float = 0.01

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
## The embers by the cells of EnemyGrid while gleaners look for them, see _sort.
var _head: PackedInt32Array = PackedInt32Array()
var _next: PackedInt32Array = PackedInt32Array()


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
	var heat: float = hot(sim.params.depth, sim.params.endless)
	burn *= heat
	var trap: float = sim.params.ember_trap * sim.params.damage_mult * heat
	var came: int = arrived
	if burn > 0.0 or trap > 0.0:
		sim.grid.build(sim)
	var reach: float = sim.params.collect_radius
	var reach_squared: float = reach * reach
	# Still air: nothing carries an ember to the lantern, only the pointer.
	var still: bool = sim.params.still_air
	var auto: bool = sim.params.auto_collect and not still
	var draft: float = 0.0 if still else sim.params.ember_draft * dt
	var active: bool = input.cursor_active
	var cursor: Vector2 = input.cursor
	# Closer than this it is light in every direction, further away in none.
	var lit_always: float = sim.light * sim.shape_min - EDGE
	var lit_never: float = sim.light * sim.shape_max + EDGE if sim.terrain.lamps == 0 else INF
	var xs: PackedFloat32Array = x
	var ys: PackedFloat32Array = y
	var ages: PackedFloat32Array = age
	var flights: PackedFloat32Array = flight
	var index: int = count - 1
	while index >= 0:
		var ember_x: float = xs[index]
		var ember_y: float = ys[index]
		var distance: float = sqrt(ember_x * ember_x + ember_y * ember_y)
		var lived: float = ages[index] + dt
		ages[index] = lived
		var flying: float = flights[index]
		var gone: bool = false
		if flying > 0.0:
			flying += dt
			flights[index] = flying
			if burn > 0.0:
				sim.grid.damage_near(
					sim, ember_x, ember_y, BURN_REACH, burn, BURN_LIMIT, BRITTLE_MOST
				)
			var advance: float = (FLY_SPEED + FLY_ACCEL * flying) * dt
			if distance <= advance + COLLECT_DISTANCE:
				gone = true
				_collect(index)
			else:
				xs[index] = ember_x - ember_x / distance * advance
				ys[index] = ember_y - ember_y / distance * advance
		elif distance <= NightSim.LANTERN_CORE:
			gone = true
			_collect(index)
		elif auto and lived >= AUTO_DELAY:
			_lift(index)
		elif active and _near(ember_x, ember_y, cursor, reach_squared):
			_lift(index)
		elif lived >= LIFETIME:
			gone = true
			expired += 1
		elif distance < lit_always or (distance < lit_never and sim.is_point_lit(ember_x, ember_y)):
			xs[index] = ember_x - ember_x / distance * draft
			ys[index] = ember_y - ember_y / distance * draft
		if trap > 0.0 and not gone and flying <= 0.0 and (index + sim.ticks) % TRAP_TICKS == 0:
			var trapped: int = sim.grid.damage_near(
				sim, ember_x, ember_y, TRAP_REACH, trap, 9999, BRITTLE_MOST
			)
			if trapped > 0:
				ages[index] += TRAP_WEAR
		if gone:
			_remove(index)
		index -= 1
	_feed(sim, arrived - came)
	if sim.alive[EnemyTypes.GLEANER] > 0 and sim.ticks % GLEAN_TICKS == 0:
		_glean(sim)


static func hot(depth: int, endless: bool = false) -> float:
	var heat: float = 1.0 + HOT_STEP * float(clampi(depth - HOT_DEPTH, 0, HOT_MOST))
	if endless:
		return heat
	return heat + HOT_LATE_STEP * float(clampi(depth - HOT_LATE, 0, HOT_LATE_MOST))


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


## Gleaners swallow what lies or flies near them, each of them from the last ember on the list down.
func _glean(sim: NightSim) -> void:
	if count == 0:
		return
	_sort(sim)
	var enemy: int = -1
	while true:
		enemy = sim.e_type.find(EnemyTypes.GLEANER, enemy + 1)
		if enemy < 0 or enemy >= sim.e_count:
			return
		if sim.e_stun[enemy] > 0.0:
			continue
		var near: PackedInt32Array = _smell(sim, sim.e_x[enemy], sim.e_y[enemy])
		for at: int in range(near.size() - 1, -1, -1):
			var index: int = near[at]
			sim.e_bag[enemy] += value[index]
			_unlist(sim, index)
			if index != count - 1:
				# The last ember takes the place of the one that is gone, see _remove.
				_unlist(sim, count - 1)
			_remove(index)
			if index != count:
				_list(sim, index)


## Puts every ember on the list of its cell. With a field full of embers asking each of them for
## each gleaner was the slowest thing of the night.
func _sort(sim: NightSim) -> void:
	if _next.size() < _capacity:
		_next.resize(_capacity)
		_head.resize(EnemyGrid.SIDE * EnemyGrid.SIDE)
	_head.fill(-1)
	for index: int in count:
		_list(sim, index)


func _list(sim: NightSim, index: int) -> void:
	var cell: int = sim.grid.cell_of(x[index], y[index])
	_next[index] = _head[cell]
	_head[cell] = index


func _unlist(sim: NightSim, index: int) -> void:
	var cell: int = sim.grid.cell_of(x[index], y[index])
	var here: int = _head[cell]
	if here == index:
		_head[cell] = _next[index]
		return
	while _next[here] != index:
		here = _next[here]
	_next[here] = _next[index]


## The embers within the reach of a gleaner at a point, in the order of the list of embers.
func _smell(sim: NightSim, at_x: float, at_y: float) -> PackedInt32Array:
	var near: PackedInt32Array = PackedInt32Array()
	var far: float = EnemyTypes.GLEAN_REACH + EnemyGrid.SLACK
	var row: int = sim.grid.cell_of(at_x - far, at_y - far)
	var last_row: int = sim.grid.cell_of(at_x - far, at_y + far)
	var wide: int = sim.grid.cell_of(at_x + far, at_y - far) - row
	while row <= last_row:
		for cell: int in range(row, row + wide + 1):
			var index: int = _head[cell]
			while index >= 0:
				var dx: float = x[index] - at_x
				var dy: float = y[index] - at_y
				if age[index] > GLEAN_AGE and dx * dx + dy * dy <= GLEAN_SQUARED:
					near.append(index)
				index = _next[index]
		row += EnemyGrid.SIDE
	near.sort()
	return near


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
