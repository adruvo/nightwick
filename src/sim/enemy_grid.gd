class_name EnemyGrid
extends RefCounted
## Finds nightmares near a point without walking the whole list: a linked list per cell, built
## once per tick when something first asks for it and kept true while nightmares fall and split
## in that tick. The list of a cell always runs from the highest index down. No allocation after
## the first build.

const CELL: float = 48.0
const SIDE: int = 48
const HALF: float = CELL * float(SIDE) * 0.5
## A little more than a circle needs, so rounding never leaves a cell out.
const SLACK: float = 0.01

## So many may fall in one tick before the lists are built anew instead of mended for each.
const MENDED: int = 24

## What the last gather or gather_line found, as many as it returned.
var found: PackedInt32Array = PackedInt32Array()

var _head: PackedInt32Array = PackedInt32Array()
var _next: PackedInt32Array = PackedInt32Array()
var _ticks: int = -1
var _gone: int = 0


func _init() -> void:
	_head.resize(SIDE * SIDE)
	_head.fill(-1)


func build(sim: NightSim) -> void:
	if _ticks == sim.ticks:
		return
	_ticks = sim.ticks
	_gone = 0
	_head.fill(-1)
	if _next.size() < sim.e_x.size():
		_next.resize(sim.e_x.size())
		found.resize(sim.e_x.size())
	var heads: PackedInt32Array = _head
	var nexts: PackedInt32Array = _next
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var dists: PackedFloat32Array = sim.e_dist
	for index: int in sim.e_count:
		var cell: int = 0
		if dists[index] < HALF - CELL:
			cell = int((ys[index] + HALF) / CELL) * SIDE + int((xs[index] + HALF) / CELL)
		else:
			cell = cell_of(xs[index], ys[index])
		nexts[index] = heads[cell]
		heads[cell] = index


## Cell id for a point. What is outside of the grid belongs to the cell at its border.
func cell_of(x: float, y: float) -> int:
	var row: int = clampi(int((y + HALF) / CELL), 0, SIDE - 1)
	return row * SIDE + clampi(int((x + HALF) / CELL), 0, SIDE - 1)


## First nightmare in a cell, -1 for none. Walk on with next().
func first(cell: int) -> int:
	return _head[cell] if cell >= 0 else -1


func next(index: int) -> int:
	return _next[index]


## A nightmare was added at the end of the list of the sim.
func add(sim: NightSim, index: int) -> void:
	if _ticks != sim.ticks:
		return
	if _next.size() < sim.e_x.size():
		_next.resize(sim.e_x.size())
		found.resize(sim.e_x.size())
	var cell: int = cell_of(sim.e_x[index], sim.e_y[index])
	_next[index] = _head[cell]
	_head[cell] = index


## A nightmare is about to be removed: the last one of the sim takes its index. Taking one out of
## a crowded cell walks its whole list, so when many fall at once the lists are dropped and built
## again by whoever asks next, in the same order.
func remove(sim: NightSim, index: int, last: int) -> void:
	if _ticks != sim.ticks:
		return
	_gone += 1
	if _gone > MENDED:
		_ticks = -1
		return
	var cell: int = cell_of(sim.e_x[index], sim.e_y[index])
	var before: int = _before(cell, index)
	_link(cell, before, _next[index])
	if index == last:
		return
	# The last one is the highest index, so it leads its cell.
	cell = cell_of(sim.e_x[last], sim.e_y[last])
	_head[cell] = _next[last]
	before = _before(cell, index)
	_next[index] = _head[cell] if before < 0 else _next[before]
	_link(cell, before, index)


## Collects the nightmares within reach of a point into found, whatever state they are in. squared
## is the reach times itself, as the caller rounds it. Returns how many.
func gather(sim: NightSim, x: float, y: float, reach: float, squared: float) -> int:
	build(sim)
	var count: int = 0
	var heads: PackedInt32Array = _head
	var nexts: PackedInt32Array = _next
	var into: PackedInt32Array = found
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var wide: float = reach + SLACK
	var row: int = clampi(int((y - wide + HALF) / CELL), 0, SIDE - 1) * SIDE
	var last_row: int = clampi(int((y + wide + HALF) / CELL), 0, SIDE - 1) * SIDE
	var from: int = clampi(int((x - wide + HALF) / CELL), 0, SIDE - 1)
	var to: int = clampi(int((x + wide + HALF) / CELL), 0, SIDE - 1)
	while row <= last_row:
		for cell: int in range(row + from, row + to + 1):
			var index: int = heads[cell]
			while index >= 0:
				var dx: float = xs[index] - x
				var dy: float = ys[index] - y
				if dx * dx + dy * dy <= squared:
					into[count] = index
					count += 1
				index = nexts[index]
		row += SIDE
	return count


## Collects everything in the cells a line touches into found, wide to each side of it. More than
## the line itself: the caller asks again. way has the length 1. Returns how many.
func gather_line(sim: NightSim, at: Vector2, way: Vector2, length: float, wide: float) -> int:
	build(sim)
	var count: int = 0
	var end: Vector2 = at + way * length
	wide += SLACK
	var row: int = clampi(int((minf(at.y, end.y) - wide + HALF) / CELL), 0, SIDE - 1)
	var last_row: int = clampi(int((maxf(at.y, end.y) + wide + HALF) / CELL), 0, SIDE - 1)
	while row <= last_row:
		# The part of the line that can touch this row.
		var part: float = 0.0
		var until: float = length
		if absf(way.y) > 0.001 and row > 0 and row < SIDE - 1:
			var top: float = (float(row) * CELL - HALF - wide - at.y) / way.y
			var bottom: float = (float(row + 1) * CELL - HALF + wide - at.y) / way.y
			part = clampf(minf(top, bottom), 0.0, length)
			until = clampf(maxf(top, bottom), 0.0, length)
		var left: float = at.x + minf(way.x * part, way.x * until) - wide
		var right: float = at.x + maxf(way.x * part, way.x * until) + wide
		var from: int = clampi(int((left + HALF) / CELL), 0, SIDE - 1)
		var to: int = clampi(int((right + HALF) / CELL), 0, SIDE - 1)
		for cell: int in range(row * SIDE + from, row * SIDE + to + 1):
			var index: int = _head[cell]
			while index >= 0:
				found[count] = index
				count += 1
				index = _next[index]
		row += 1
	return count


## Damages nightmares within reach, up to limit of them. reach must not exceed CELL.
## brittle_most caps what brittleness adds to this damage (see NightSim.damage). Returns how many.
func damage_near(
	sim: NightSim,
	x: float,
	y: float,
	reach: float,
	amount: float,
	limit: int = 9999,
	brittle_most: float = INF
) -> int:
	var hits: int = 0
	var squared: float = reach * reach
	var heads: PackedInt32Array = _head
	var nexts: PackedInt32Array = _next
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var row: int = clampi(int((y - reach + HALF) / CELL), 0, SIDE - 1) * SIDE
	var last_row: int = clampi(int((y + reach + HALF) / CELL), 0, SIDE - 1) * SIDE
	var from: int = clampi(int((x - reach + HALF) / CELL), 0, SIDE - 1)
	var to: int = clampi(int((x + reach + HALF) / CELL), 0, SIDE - 1)
	while row <= last_row:
		for cell: int in range(row + from, row + to + 1):
			var index: int = heads[cell]
			while index >= 0:
				var dx: float = xs[index] - x
				var dy: float = ys[index] - y
				if dx * dx + dy * dy <= squared:
					sim.damage(index, amount, brittle_most)
					hits += 1
					if hits >= limit:
						return hits
				index = nexts[index]
		row += SIDE
	return hits


## Damages everything within reach, however far that is. Returns how many.
func damage_round(sim: NightSim, x: float, y: float, reach: float, amount: float) -> int:
	var count: int = gather(sim, x, y, reach, reach * reach)
	for at: int in count:
		sim.damage(found[at], amount)
	return count


## The one that stands before index in the list of a cell, or would, -1 for none.
func _before(cell: int, index: int) -> int:
	var before: int = -1
	var here: int = _head[cell]
	while here > index:
		before = here
		here = _next[here]
	return before


func _link(cell: int, before: int, to: int) -> void:
	if before < 0:
		_head[cell] = to
	else:
		_next[before] = to
