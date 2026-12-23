class_name PostFigures
extends Node2D
## The posts of a night as figures from posts.gdshader: one mesh for all of them, the lower ones
## in front, and a second one with their shadows. Fill it every frame: begin, add, finish.

const SHADER: Shader = preload("res://src/game/shaders/posts.gdshader")
## Units of the quad around a figure, and where in it the post stands.
const SPAN: float = 92.0
const STANDS_AT: float = 0.24
const FOOT_AT: float = 0.305
const FOOT: Vector2 = Vector2(0.0, 6.0)
const STRIDE: int = 16
## The line around a figure is so wide, in units.
const LINE: float = 2.0
const MOST: int = 24
## Where each type burns, seen from its foot, and the colour of its light.
const HEADS: Array[Vector2] = [
	Vector2(0.0, -36.0),
	Vector2(0.0, -24.0),
	Vector2(0.0, -28.0),
	Vector2(0.0, -38.0),
	Vector2(0.0, -35.0),
	Vector2(0.0, -40.0),
	Vector2(0.0, -42.0),
	Vector2(0.0, -20.0),
]
const LIGHTS: Array[Color] = [
	Color(1.0, 0.8, 0.36),
	Color(0.72, 0.86, 0.5),
	Color(1.0, 0.4, 0.12),
	Color(1.0, 0.34, 0.1),
	Color(0.55, 0.95, 0.88),
	Color(1.0, 0.82, 0.58),
	Color(1.0, 0.52, 0.16),
	Color(1.0, 0.26, 0.1),
]

## Size of a figure, 1 is about 58 units high.
var figure: float = 1.0
## Where the light of the night comes from in the morning, and how far the morning is.
var sun: Vector2 = Vector2.UP
var dawn: float = 0.0

## How clearly the line around every figure is drawn, 0 without one.
var outline: float = 0.0

var _look: ShaderMaterial = ShaderMaterial.new()
var _line: ShaderMaterial = ShaderMaterial.new()
var _line_node: MultiMeshInstance2D
var _dark: ShaderMaterial = ShaderMaterial.new()
var _mesh: MultiMesh = MultiMesh.new()
var _shadows: MultiMesh = MultiMesh.new()
var _rows: Array[PackedFloat32Array] = []
var _count: int = 0
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _shade_buffer: PackedFloat32Array = PackedFloat32Array()


## Without shadows for the ghosts of posts that are only being placed.
func _init(with_shadows: bool = true) -> void:
	_buffer.resize(MOST * STRIDE)
	_shade_buffer.resize(MOST * STRIDE)
	for index: int in MOST:
		var row: PackedFloat32Array = PackedFloat32Array()
		row.resize(STRIDE)
		_rows.append(row)
	if with_shadows:
		_dark.set_shader_parameter("shade", 1.0)
		_show(_shadows, _dark)
	_line.set_shader_parameter("line", 1.0)
	_line.set_shader_parameter("grow", LINE)
	_mesh_of(_mesh)
	_line_node = _add_node(_mesh, _line)
	_add_node(_mesh, _look)


static func head(type: int) -> Vector2:
	return HEADS[clampi(type, 0, HEADS.size() - 1)]


func begin() -> void:
	_count = 0


## kick is 1 right after a shot and fades, solid 0 is gone.
func add(type: int, at: Vector2, lit: bool, aim: Vector2, kick: float, solid: float = 1.0) -> void:
	if _count >= MOST:
		return
	var row: PackedFloat32Array = _rows[_count]
	var way: Vector2 = aim.normalized() if aim.length_squared() > 0.001 else Vector2.UP
	var lamp: Vector2 = -at.normalized()
	if dawn > 0.0:
		lamp = lamp.lerp(sun, smoothstep(0.1, 0.5, dawn)).normalized()
	_place(row, Vector2(figure * SPAN, 0.0), Vector2(0.0, -figure * SPAN), at, STANDS_AT)
	row[8] = float(type)
	row[9] = 1.0 if lit else 0.0
	row[10] = kick
	row[11] = solid
	row[12] = way.x
	row[13] = way.y
	row[14] = lamp.x
	row[15] = lamp.y
	_count += 1


func finish(time: float, pixels: float) -> void:
	_sort()
	for index: int in _count:
		var row: PackedFloat32Array = _rows[index]
		for at: int in STRIDE:
			_buffer[index * STRIDE + at] = row[at]
		if _shadows.instance_count > 0:
			_cast(index, row)
	var soft: float = 0.7 / maxf(pixels * figure, 0.1)
	_send(_mesh, _look, _buffer, time, soft)
	_line_node.visible = outline > 0.01
	_line_node.modulate.a = outline
	_line.set_shader_parameter("time", time)
	_line.set_shader_parameter("soft", soft)
	if _shadows.instance_count > 0:
		_send(_shadows, _dark, _shade_buffer, time, 2.4)


## The shadow of a post is its own shape, laid down on the ground away from the light.
func _cast(index: int, row: PackedFloat32Array) -> void:
	var foot: Vector2 = Vector2(row[3], row[7]) + Vector2(0.0, figure * SPAN * STANDS_AT) + FOOT
	var away: Vector2 = -Vector2(row[14], row[15])
	var long: float = lerpf(1.15, 2.3, smoothstep(0.1, 0.6, dawn))
	var up: Vector2 = Vector2(away.x, away.y * 0.72) * SPAN * figure * long
	var side: Vector2 = Vector2(-away.y, away.x * 0.72) * SPAN * figure
	var shade: PackedFloat32Array = row.duplicate()
	_place(shade, side, up, foot, FOOT_AT)
	shade[11] = row[11] * maxf(row[9] * 0.62 * (1.0 - dawn), minf(dawn * 1.1, 0.5))
	for at: int in STRIDE:
		_shade_buffer[index * STRIDE + at] = shade[at]


## Writes a transform: the axes of the quad and the point its place at share stands on.
func _place(row: PackedFloat32Array, side: Vector2, up: Vector2, at: Vector2, share: float) -> void:
	var origin: Vector2 = at + up * share
	row[0] = side.x
	row[1] = up.x
	row[3] = origin.x
	row[4] = side.y
	row[5] = up.y
	row[7] = origin.y


func _sort() -> void:
	for index: int in range(1, _count):
		var row: PackedFloat32Array = _rows[index]
		var to: int = index
		while to > 0 and _rows[to - 1][7] > row[7]:
			_rows[to] = _rows[to - 1]
			to -= 1
		_rows[to] = row


func _send(
	mesh: MultiMesh, look: ShaderMaterial, rows: PackedFloat32Array, time: float, soft: float
) -> void:
	if _count > 0 and mesh.instance_count > 0:
		mesh.buffer = rows
	mesh.visible_instance_count = _count
	look.set_shader_parameter("time", time)
	look.set_shader_parameter("soft", soft)


func _show(mesh: MultiMesh, look: ShaderMaterial) -> void:
	_mesh_of(mesh)
	_add_node(mesh, look)


func _mesh_of(mesh: MultiMesh) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = MOST
	mesh.visible_instance_count = 0
	mesh.custom_aabb = AABB(Vector3(-4000.0, -4000.0, -1.0), Vector3(8000.0, 8000.0, 2.0))


func _add_node(mesh: MultiMesh, look: ShaderMaterial) -> MultiMeshInstance2D:
	look.shader = SHADER
	var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
	node.multimesh = mesh
	node.material = look
	add_child(node)
	return node
