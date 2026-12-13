class_name FlashMeter
extends RefCounted
## Counts flashes in captured frames the way WCAG 2.3.1 does: a flash is a pair of opposing
## changes of relative luminance of at least 0.1 where the darker state is below 0.8. Fed
## with small grids of luminance, one per frame. Used by tests and the flash capture tool.

const SWING: float = 0.1
const DARK_BELOW: float = 0.8
## More than three flashes in a second, that is seven changes, is not allowed.
const CHANGES_ALLOWED: int = 6

var frames_per_second: int = 60
## Most cells, as a share of the picture, that flashed too often in the same second.
var worst_share: float = 0.0
## Fastest change of one cell and of the whole picture, luminance per second, measured
## over a tenth of a second.
var fastest_cell: float = 0.0
var fastest_picture: float = 0.0
## Frame and cell where the fastest change was seen.
var fastest_at: Vector2i = Vector2i.ZERO
var frames: int = 0

var _turn: PackedFloat32Array = PackedFloat32Array()
var _going: PackedInt32Array = PackedInt32Array()
var _changes: Array[PackedInt32Array] = []
var _history: Array[PackedFloat32Array] = []


func _init(fps: int = 60) -> void:
	frames_per_second = maxi(fps, 1)


func add(grid: PackedFloat32Array) -> void:
	if _turn.size() != grid.size():
		_turn = grid.duplicate()
		_going.resize(grid.size())
		_going.fill(0)
		_changes.clear()
		for cell: int in grid.size():
			_changes.append(PackedInt32Array())
	var flashing: int = 0
	for cell: int in grid.size():
		_watch(cell, grid[cell])
		var recent: PackedInt32Array = _changes[cell]
		while not recent.is_empty() and frames - recent[0] >= frames_per_second:
			recent.remove_at(0)
		_changes[cell] = recent
		flashing += 1 if recent.size() > CHANGES_ALLOWED else 0
	worst_share = maxf(worst_share, float(flashing) / float(maxi(grid.size(), 1)))
	_measure_speed(grid)
	frames += 1


func report() -> String:
	return (
		"%d frames, flashing area %.1f %%, fastest cell %.2f/s (frame %d, cell %d), all %.2f/s"
		% [frames, worst_share * 100.0, fastest_cell, fastest_at.x, fastest_at.y, fastest_picture]
	)


## Relative luminance of a picture as a small grid, each cell the mean of its pixels.
static func grid_of(picture: Image, columns: int, rows: int) -> PackedFloat32Array:
	var grid: PackedFloat32Array = PackedFloat32Array()
	grid.resize(columns * rows)
	var width: int = picture.get_width()
	var height: int = picture.get_height()
	for row: int in rows:
		for column: int in columns:
			var total: float = 0.0
			var count: int = 0
			for y: int in range(row * height / rows, (row + 1) * height / rows):
				for x: int in range(column * width / columns, (column + 1) * width / columns):
					total += picture.get_pixel(x, y).srgb_to_linear().get_luminance()
					count += 1
			grid[row * columns + column] = total / float(maxi(count, 1))
	return grid


## Follows the turning points of one cell. A change counts once it is big enough.
func _watch(cell: int, value: float) -> void:
	var last: float = _turn[cell]
	var going: int = _going[cell]
	if going >= 0 and value > last or going <= 0 and value < last:
		if absf(value - last) >= SWING and going == 0 and minf(value, last) < DARK_BELOW:
			_going[cell] = 1 if value > last else -1
			_changes[cell].append(frames)
			_turn[cell] = value
		elif going != 0:
			_turn[cell] = value
		return
	if absf(value - last) >= SWING and minf(value, last) < DARK_BELOW:
		_going[cell] = -going
		_changes[cell].append(frames)
		_turn[cell] = value


func _measure_speed(grid: PackedFloat32Array) -> void:
	var span: int = maxi(frames_per_second / 10, 1)
	if _history.size() >= span:
		var before: PackedFloat32Array = _history[0]
		var whole: float = 0.0
		var scale: float = float(frames_per_second) / float(span)
		for cell: int in grid.size():
			var change: float = grid[cell] - before[cell]
			whole += change
			if absf(change) * scale > fastest_cell:
				fastest_cell = absf(change) * scale
				fastest_at = Vector2i(frames, cell)
		fastest_picture = maxf(fastest_picture, absf(whole) / float(grid.size()) * scale)
		_history.remove_at(0)
	_history.append(grid)
