class_name HordeLayer
extends Node2D
## The nightmares of a night: one mesh, drawn in passes. The crowd lies at the bottom, the dangers
## over it (both enemies.gdshader, from the pictures of HordeSheet), the bosses on top
## (bosses.gdshader).

const SHADER: Shader = preload("res://src/game/shaders/enemies.gdshader")
const BOSS_SHADER: Shader = preload("res://src/game/shaders/bosses.gdshader")
const PASSES: int = 3
## From this many on the crowd is drawn calmer, and with this many as calm as it gets.
const CROWD_FROM: float = 150.0
const CROWD_FULL: float = 700.0
## So many of the great ones start to look like a wall, and with so many they are one.
const WALL_FROM: float = 16.0
const WALL_FULL: float = 70.0
## Rows a great one is sorted by, and the ids behind each of them in the key of the sort.
const ROW: float = 2.0
const ROWS_ABOVE: float = 1024.0
const KEY: int = 8192
## Seconds between two counts of them.
const COUNT_EVERY: float = 0.5
## Shares of the dawn in which its light runs out over the field, and how far it runs. The end of a
## common night stops at a half of a dawn: it has reached the edge of the picture by then.
const BURN_FROM: float = 0.03
const BURN_UNTIL: float = 0.54
const BURN_REACH: float = 1500.0

## How crowded the night is now, eased.
var crowd: float = 0.0
## How much the great ones stand like a wall, eased.
var wall: float = 0.0

var _mesh: MultiMesh
## One per pass. They share the mesh and the texture.
var _looks: Array[ShaderMaterial] = []
var _swarm: SwarmTexture = SwarmTexture.new()
var _sheet: HordeSheet = HordeSheet.new()
var _simple: bool = false
var _great: int = 0
## Which nightmare each quad draws: its own, only the great ones change places. See _sort_great.
var _order: PackedFloat32Array = PackedFloat32Array()
var _greats: PackedInt32Array = PackedInt32Array()
var _keys: PackedFloat32Array = PackedFloat32Array()
var _counted: float = 0.0


func _ready() -> void:
	_mesh = quads(NightSim.MAX_ENEMIES)
	add_child(_sheet)
	_sheet.paint(_simple)
	for layer: int in PASSES:
		var look: ShaderMaterial = ShaderMaterial.new()
		var boss: bool = layer == PASSES - 1
		look.shader = BOSS_SHADER if boss else SHADER
		if not boss:
			_sheet.dress(look)
		look.set_shader_parameter("swarm", _swarm.texture)
		look.set_shader_parameter("layer", layer)
		_looks.append(look)
		var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
		node.multimesh = _mesh
		node.material = look
		add_child(node)


## Puts something over the crowd and under the bosses.
func lay_under_bosses(node: Node2D) -> void:
	add_child(node)
	move_child(node, get_child_count() - 2)


## Fewer looks and smaller pictures for weak machines.
func set_simple(on: bool) -> void:
	_simple = on
	if is_node_ready():
		_sheet.paint(on)


## How far from the lantern the dawn has burnt the night, below zero before it starts.
static func burn_at(dawn: float) -> float:
	if dawn <= BURN_FROM:
		return -1.0
	var part: float = (dawn - BURN_FROM) / (BURN_UNTIL - BURN_FROM)
	return BURN_REACH * pow(part, 1.5)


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
	if not _swarm.is_sent(sim, sim.e_count):
		_sort_great(sim)
		var channels: Array[PackedFloat32Array] = [
			sim.e_x, sim.e_y, sim.e_look, sim.e_hit, sim.e_slow, sim.e_turn, _order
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
		top.set_shader_parameter("boss_form", boss.form())
		top.set_shader_parameter("boss_lean", boss.lean())
		top.set_shader_parameter("boss_way", boss.way())
		top.set_shader_parameter("boss_far", BossTraces.far_size(boss))
	_mesh.visible_instance_count = sim.e_count


## The great ones overlap, so among themselves they are drawn from the back of the picture to the
## front: whoever stands lower covers the legs of the one behind, never its head.
func _sort_great(sim: NightSim) -> void:
	for index: int in _greats:
		_order[index] = float(index)
	if _order.size() != sim.e_x.size():
		_order.resize(sim.e_x.size())
		for index: int in _order.size():
			_order[index] = float(index)
	_greats.clear()
	_keys.clear()
	var index: int = sim.e_type.find(EnemyTypes.HULK)
	while index >= 0 and index < sim.e_count:
		_greats.append(index)
		var row: float = roundf(clampf(sim.e_y[index] / ROW + ROWS_ABOVE, 0.0, ROWS_ABOVE * 2.0))
		_keys.append(row * float(KEY) + float(index))
		index = sim.e_type.find(EnemyTypes.HULK, index + 1)
	_keys.sort()
	# The first of the list is drawn last.
	var last: int = _keys.size() - 1
	for at: int in _greats.size():
		_order[_greats[at]] = float(int(_keys[last - at]) % KEY)


## What shines on them. The ground knows the shape of the light, the lamps and the posts.
func light_up(
	delta: float, sim: NightSim, light: float, ground: GroundLayer, dawn: float, wave: float
) -> void:
	var many: float = float(sim.e_count) if sim != null else 0.0
	var goal: float = clampf((many - CROWD_FROM) / (CROWD_FULL - CROWD_FROM), 0.0, 1.0)
	crowd = move_toward(crowd, goal, delta * 2.5)
	_count_great(delta, sim)
	var stand: float = clampf((float(_great) - WALL_FROM) / (WALL_FULL - WALL_FROM), 0.0, 1.0)
	wall = move_toward(wall, stand, delta * 1.5)
	var facts: Dictionary[StringName, Variant] = {
		&"light": light,
		&"shape": ground.shape(),
		&"lamps": ground.lamps(),
		&"lamp_count": ground.lamp_count(),
		&"posts": ground.posts(),
		&"post_count": ground.post_count(),
		&"far_fade": sim.spawn_radius if sim != null else 780.0,
		&"burn": burn_at(dawn),
		&"hit_light": _hit_light(sim),
		&"backdraft_at": wave,
		&"crowd": crowd,
		&"wall": wall,
		&"fine": 0.0 if ground.lite else 1.0,
	}
	for look: ShaderMaterial in _looks:
		for fact: StringName in facts:
			look.set_shader_parameter(fact, facts[fact])


func _count_great(delta: float, sim: NightSim) -> void:
	_counted -= delta
	if _counted > 0.0:
		return
	_counted = COUNT_EVERY
	_great = sim.alive[EnemyTypes.HULK] if sim != null else 0


## Pixels of the screen for one unit of the world, the edges are as sharp as that.
func set_pixels(pixels: float) -> void:
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("pixels", pixels)


func set_time(time: float) -> void:
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("time", time)


## How white a struck nightmare turns. After the last tick nothing is struck any more.
static func _hit_light(sim: NightSim) -> float:
	if sim == null or sim.over:
		return 0.0
	return 0.2 if Juice.no_flash else 0.85
