class_name Pen
extends RefCounted
## Draws like a CanvasItem but collects everything into one triangle list, so a whole layer of
## posts, rings and lines costs one draw call instead of one per shape. Edges fade over a
## thin border, which replaces the antialiasing of the engine. Make one in a draw callback,
## draw, then call flush().

## Half width of the soft border, in units of the item.
const SOFT: float = 0.6
const RINGS: PackedInt32Array = [12, 18, 28, 44]

static var _circles: Dictionary[int, PackedVector2Array] = {}

## Pictures may be drawn before shapes that came first. Right for additive layers.
var unordered: bool = false

var _item: CanvasItem
var _points: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()
## How far and when a point sways, only filled once something does. See scenery.gdshader.
var _sways: PackedVector2Array = PackedVector2Array()
var _move: Transform2D = Transform2D.IDENTITY
var _moved: bool = false


func _init(item: CanvasItem) -> void:
	_item = item


## Hands the collected triangles to the canvas item.
func flush() -> void:
	if _indices.is_empty():
		return
	if not _sways.is_empty():
		_sways.resize(_points.size())
	RenderingServer.canvas_item_add_triangle_array(
		_item.get_canvas_item(), _indices, _points, _colors, _sways
	)
	_sways = PackedVector2Array()
	_points = PackedVector2Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()


## Shapes that never change, painted once into a mesh. Drawing it again with draw_stamp costs next
## to nothing, the same shapes through the pen cost their triangles every frame.
static func stamp(paint: Callable) -> ArrayMesh:
	var pen: Pen = Pen.new(null)
	paint.call(pen)
	var parts: Array = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = pen._points
	parts[Mesh.ARRAY_COLOR] = pen._colors
	parts[Mesh.ARRAY_INDEX] = pen._indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES
	)
	return mesh


## Draws a stamp over everything drawn so far.
func draw_stamp(
	mesh: ArrayMesh, at: Vector2, size: float = 1.0, tint: Color = Color.WHITE, turn: float = 0.0
) -> void:
	if not unordered:
		flush()
	_item.draw_mesh(mesh, null, Transform2D(turn, Vector2(size, size), 0.0, at), tint)


func draw_set_transform(at: Vector2, turn: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	_move = Transform2D(turn, scale, 0.0, at)
	_moved = _move != Transform2D.IDENTITY


func draw_texture_rect(texture: Texture2D, rect: Rect2, _tile: bool, color: Color) -> void:
	if not unordered:
		flush()
	_item.draw_texture_rect(texture, rect, false, color)


## A piece of a sheet of pictures. It follows draw_set_transform.
func draw_texture_part(texture: Texture2D, rect: Rect2, part: Rect2, color: Color) -> void:
	flush()
	# Small signs come from large cells.
	_item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _moved:
		_item.draw_set_transform_matrix(_move)
	_item.draw_texture_rect_region(texture, rect, part, color)
	if _moved:
		_item.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw_line(
	from: Vector2, to: Vector2, color: Color, width: float = 1.0, _smooth: bool = false
) -> void:
	var side: Vector2 = (to - from).orthogonal().normalized()
	if side == Vector2.ZERO:
		return
	var wide: Vector2 = side * (width * 0.5 + SOFT)
	var firm: Vector2 = side * maxf(width * 0.5 - SOFT, 0.0)
	var start: int = _points.size()
	var clear: Color = Color(color, 0.0)
	_add(
		PackedVector2Array(
			[from + wide, from + firm, from - firm, from - wide, to + wide, to + firm, to - firm]
		)
	)
	_add(PackedVector2Array([to - wide]))
	for end: int in 2:
		_colors.append(clear)
		_colors.append(color)
		_colors.append(color)
		_colors.append(clear)
	_bands(start, 2)


## A line whose end moves with the air, by how much at its foot and at its tip.
func draw_reed(
	from: Vector2, to: Vector2, color: Color, width: float, foot: float, tip: float, phase: float
) -> void:
	_sways.resize(_points.size())
	draw_line(from, to, color, width)
	for row: int in 4:
		_sways.append(Vector2(foot, phase))
	for row: int in 4:
		_sways.append(Vector2(tip, phase))


func draw_polyline(
	points: PackedVector2Array, color: Color, width: float = 1.0, _smooth: bool = false
) -> void:
	var count: int = points.size()
	if count < 2:
		return
	var sides: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		var way: Vector2 = points[mini(index + 1, count - 1)] - points[maxi(index - 1, 0)]
		sides.append(way.orthogonal().normalized())
	_strip(points, sides, color, width)


func draw_arc(
	middle: Vector2,
	radius: float,
	from: float,
	to: float,
	count: int,
	color: Color,
	width: float = 1.0,
	_smooth: bool = false
) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var sides: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		var angle: float = lerpf(from, to, float(index) / float(count - 1))
		var way: Vector2 = Vector2(cos(angle), sin(angle))
		points.append(middle + way * radius)
		sides.append(way)
	_strip(points, sides, color, width)


func draw_circle(
	middle: Vector2,
	radius: float,
	color: Color,
	_filled: bool = true,
	_width: float = -1.0,
	_smooth: bool = false
) -> void:
	var ring: PackedVector2Array = _circle(radius)
	var count: int = ring.size()
	var start: int = _points.size()
	var firm: float = maxf(radius - SOFT, 0.0)
	var wide: float = radius + SOFT
	var points: PackedVector2Array = PackedVector2Array([middle])
	var clear: Color = Color(color, 0.0)
	_colors.append(color)
	for index: int in count:
		points.append(middle + ring[index] * firm)
		points.append(middle + ring[index] * wide)
		_colors.append(color)
		_colors.append(clear)
		var here: int = start + 1 + index * 2
		var next: int = start + 1 + (index + 1) % count * 2
		_indices.append_array([start, here, next, here, here + 1, next, next, here + 1, next + 1])
	_add(points)


func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	draw_polygon(points, colors)


## A shape that its first point sees all of. Three times as fast as draw_colored_polygon, which has
## to find the triangles first.
func draw_fan(points: PackedVector2Array, color: Color) -> void:
	var start: int = _points.size()
	_colors.append(color)
	_colors.append(color)
	for index: int in range(2, points.size()):
		_colors.append(color)
		_indices.append(start)
		_indices.append(start + index - 1)
		_indices.append(start + index)
	_add(points)


func draw_polygon(points: PackedVector2Array, colors: PackedColorArray) -> void:
	var start: int = _points.size()
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	if triangles.is_empty():
		return
	for index: int in triangles:
		_indices.append(start + index)
	_add(points)
	_colors.append_array(colors)


func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = 1.0) -> void:
	var a: Vector2 = rect.position
	var c: Vector2 = rect.end
	var b: Vector2 = Vector2(c.x, a.y)
	var d: Vector2 = Vector2(a.x, c.y)
	if filled:
		var start: int = _points.size()
		_add(PackedVector2Array([a, b, c, d]))
		_colors.append_array([color, color, color, color])
		_indices.append_array([start, start + 1, start + 2, start, start + 2, start + 3])
		return
	draw_line(a, b, color, width)
	draw_line(b, c, color, width)
	draw_line(c, d, color, width)
	draw_line(d, a, color, width)


func draw_dashed_line(
	from: Vector2, to: Vector2, color: Color, width: float, dash: float = 2.0
) -> void:
	var length: float = from.distance_to(to)
	var way: Vector2 = (to - from) / maxf(length, 0.001)
	var at: float = 0.0
	while at < length:
		draw_line(from + way * at, from + way * minf(at + dash, length), color, width)
		at += dash * 2.0


func _add(points: PackedVector2Array) -> void:
	_points.append_array(_move * points if _moved else points)


## A band along points with a side vector for each.
func _strip(
	points: PackedVector2Array, sides: PackedVector2Array, color: Color, width: float
) -> void:
	var start: int = _points.size()
	var wide: float = width * 0.5 + SOFT
	var firm: float = maxf(width * 0.5 - SOFT, 0.0)
	var clear: Color = Color(color, 0.0)
	var band: PackedVector2Array = PackedVector2Array()
	for index: int in points.size():
		var at: Vector2 = points[index]
		var side: Vector2 = sides[index]
		band.append(at + side * wide)
		band.append(at + side * firm)
		band.append(at - side * firm)
		band.append(at - side * wide)
		_colors.append(clear)
		_colors.append(color)
		_colors.append(color)
		_colors.append(clear)
	_add(band)
	_bands(start, points.size())


## Joins rows of four points into three bands of triangles.
func _bands(start: int, rows: int) -> void:
	for row: int in rows - 1:
		var a: int = start + row * 4
		for lane: int in 3:
			var at: int = a + lane
			_indices.append_array([at, at + 1, at + 4, at + 4, at + 1, at + 5])


## Points of a unit circle, finer for bigger ones. Made once.
static func _circle(radius: float) -> PackedVector2Array:
	var count: int = RINGS[0]
	if radius > 60.0:
		count = RINGS[3]
	elif radius > 18.0:
		count = RINGS[2]
	elif radius > 6.0:
		count = RINGS[1]
	if not _circles.has(count):
		var ring: PackedVector2Array = PackedVector2Array()
		for index: int in count:
			ring.append(Vector2.RIGHT.rotated(TAU * float(index) / float(count)))
		_circles[count] = ring
	return _circles[count]
