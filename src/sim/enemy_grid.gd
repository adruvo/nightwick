class_name EnemyGrid
extends RefCounted
## Finds nightmares near a point without walking the whole list: a linked list per cell,
## rebuilt once per tick when something needs it. No allocation after the first build.

const CELL: float = 48.0
const SIDE: int = 48
const HALF: float = CELL * float(SIDE) * 0.5

var _head: PackedInt32Array = PackedInt32Array()
var _next: PackedInt32Array = PackedInt32Array()
var _ticks: int = -1


func _init() -> void:
	_head.resize(SIDE * SIDE)
	_head.fill(-1)


func build(sim: NightSim) -> void:
	if _ticks == sim.ticks:
		return
	_ticks = sim.ticks
	_head.fill(-1)
	if _next.size() < sim.e_x.size():
		_next.resize(sim.e_x.size())
	for index: int in sim.e_count:
		var cell: int = cell_of(sim.e_x[index], sim.e_y[index])
		if cell >= 0:
			_next[index] = _head[cell]
			_head[cell] = index


## Cell id for a point, -1 outside of the grid.
func cell_of(x: float, y: float) -> int:
	if absf(x) >= HALF or absf(y) >= HALF:
		return -1
	return int((y + HALF) / CELL) * SIDE + int((x + HALF) / CELL)


## First nightmare in a cell, -1 for none. Walk on with next().
func first(cell: int) -> int:
	return _head[cell] if cell >= 0 else -1


func next(index: int) -> int:
	return _next[index]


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
	var row: int = clampi(int((y - reach + HALF) / CELL), 0, SIDE - 1)
	var last_row: int = clampi(int((y + reach + HALF) / CELL), 0, SIDE - 1)
	var from: int = clampi(int((x - reach + HALF) / CELL), 0, SIDE - 1)
	var to: int = clampi(int((x + reach + HALF) / CELL), 0, SIDE - 1)
	while row <= last_row:
		for column: int in range(from, to + 1):
			var index: int = _head[row * SIDE + column]
			while index >= 0:
				var dx: float = sim.e_x[index] - x
				var dy: float = sim.e_y[index] - y
				if dx * dx + dy * dy <= squared:
					sim.damage(index, amount, brittle_most)
					hits += 1
					if hits >= limit:
						return hits
				index = _next[index]
		row += 1
	return hits
