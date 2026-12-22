class_name HordeLayer
extends Node2D
## The nightmares of a night: one mesh, drawn in passes by enemies.gdshader. The crowd lies at
## the bottom, the dangers over it, the bosses on top.

const SHADER: Shader = preload("res://src/game/shaders/enemies.gdshader")
const PASSES: int = 3
## From this many on the crowd is drawn calmer, and with this many as calm as it gets.
const CROWD_FROM: float = 150.0
const CROWD_FULL: float = 700.0

## How crowded the night is now, eased.
var crowd: float = 0.0

var _mesh: MultiMesh
## One per pass. They share the mesh and the texture.
var _looks: Array[ShaderMaterial] = []
var _swarm: SwarmTexture = SwarmTexture.new()


func _ready() -> void:
	_mesh = quads(NightSim.MAX_ENEMIES)
	for layer: int in PASSES:
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = SHADER
		look.set_shader_parameter("swarm", _swarm.texture)
		look.set_shader_parameter("layer", layer)
		_looks.append(look)
		var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
		node.multimesh = _mesh
		node.material = look
		add_child(node)


## A quad for each of count things. They all lie at zero: the shader moves them.
static func quads(count: int, custom: bool = false) -> MultiMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh: MultiMesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_custom_data = custom
	mesh.mesh = quad
	mesh.instance_count = count
	var stride: int = 12 if custom else 8
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(count * stride)
	for index: int in count:
		buffer[index * stride] = 1.0
		buffer[index * stride + 5] = 1.0
	mesh.buffer = buffer
	mesh.visible_instance_count = 0
	mesh.custom_aabb = AABB(Vector3(-4000.0, -4000.0, -1.0), Vector3(8000.0, 8000.0, 2.0))
	return mesh


func shown() -> int:
	return _mesh.visible_instance_count


## Sends where they all are. Without a night there are none.
func show_night(sim: NightSim) -> void:
	if sim == null:
		_mesh.visible_instance_count = 0
		return
	var channels: Array[PackedFloat32Array] = [
		sim.e_x, sim.e_y, sim.e_look, sim.e_hit, sim.e_slow, sim.e_turn
	]
	var rows: int = _swarm.send(channels)
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("rows", rows)
		look.set_shader_parameter("count", sim.e_count)
	var boss: NightBoss = sim.boss
	if boss != null:
		# Only the boss pass draws it: the others never read these.
		var top: ShaderMaterial = _looks[_looks.size() - 1]
		top.set_shader_parameter("shroud", boss.shroud)
		top.set_shader_parameter("boss_mood", int(boss.mood))
		top.set_shader_parameter("boss_warn", 1.0 if boss.is_diving_soon() else 0.0)
		top.set_shader_parameter("boss_hp", boss.hp / maxf(boss.hp_max, 1.0))
		top.set_shader_parameter("boss_stolen", 1.0 if boss.stolen > 0.0 else 0.0)
	_mesh.visible_instance_count = sim.e_count


## What shines on them. The ground knows the shape of the light and the lamps.
func light_up(delta: float, sim: NightSim, light: float, ground: GroundLayer, dawn: float) -> void:
	var many: float = float(sim.e_count) if sim != null else 0.0
	var goal: float = clampf((many - CROWD_FROM) / (CROWD_FULL - CROWD_FROM), 0.0, 1.0)
	crowd = move_toward(crowd, goal, delta * 2.5)
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("light", light)
		look.set_shader_parameter("shape", ground.shape())
		look.set_shader_parameter("lamps", ground.lamps())
		look.set_shader_parameter("lamp_count", ground.lamp_count())
		look.set_shader_parameter("far_fade", sim.spawn_radius if sim != null else 780.0)
		look.set_shader_parameter("dawn", dawn)
		look.set_shader_parameter("hit_light", _hit_light(sim))
		look.set_shader_parameter("crowd", crowd)
		look.set_shader_parameter("fine", 0.0 if ground.lite else 1.0)


func set_time(time: float) -> void:
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("time", time)


## How white a struck nightmare turns. After the last tick nothing is struck any more.
static func _hit_light(sim: NightSim) -> float:
	if sim == null or sim.over:
		return 0.0
	return 0.2 if Juice.no_flash else 0.85
