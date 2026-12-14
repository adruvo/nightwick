class_name GroundLayer
extends ColorRect
## The lit ground under a night. Desktop computes every stone in the shader; the cheap path
## for phones bakes the bare ground of a place into a texture once and only lights it.

const FULL_SHADER: Shader = preload("res://src/game/shaders/ground.gdshader")
const LITE_SHADER: Shader = preload("res://src/game/shaders/ground_lite.gdshader")
const BAKE_SHADER: Shader = preload("res://src/game/shaders/ground_bake.gdshader")
const NOISE_SHADER: Shader = preload("res://src/game/shaders/noise_bake.gdshader")
## World units the baked ground covers and its size in pixels.
const COVER: Vector2 = Vector2(2400.0, 1200.0)
const BAKE_SIZE: Vector2i = Vector2i(2048, 1024)
const NOISE_SIZE: Vector2i = Vector2i(512, 512)
## Room in the shaders for things that give light besides the lantern.
const MAX_LAMPS: int = 16

var place: int = Places.STONES
var lite: bool = false

var _look: ShaderMaterial = ShaderMaterial.new()
var _bake: SubViewport
var _bake_look: ShaderMaterial
var _noise: SubViewport
var _shape: PackedFloat32Array = PackedFloat32Array()
var _tower_lights: PackedVector3Array = PackedVector3Array()
var _lamps: PackedVector4Array = PackedVector4Array()
var _lamp_count: int = 0
var _smoke: PackedFloat32Array = PackedFloat32Array()
var _walked: float = 0.01
var _walk_from: float = 0.0
var _road: Terrain
var _front_amount: float = 0.0
var _next_amount: float = 0.0
var _glare_amount: float = 0.0
var _glare_shown: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shape.resize(NightSim.SECTORS)
	_shape.fill(1.0)
	_tower_lights.resize(NightTowers.MAX_TOWERS)
	_lamps.resize(MAX_LAMPS)
	_smoke.resize(NightSim.SECTORS)
	material = _look


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_lite(lite)


## Switches between the full shader and the one for phones.
func set_lite(on: bool) -> void:
	lite = on
	_look.shader = LITE_SHADER if on else FULL_SHADER
	if on and _bake == null:
		_bake_look = ShaderMaterial.new()
		_bake_look.shader = BAKE_SHADER
		_bake_look.set_shader_parameter("cover", COVER)
		_bake = _add_bake(BAKE_SIZE, _bake_look)
		var grain: ShaderMaterial = ShaderMaterial.new()
		grain.shader = NOISE_SHADER
		_noise = _add_bake(NOISE_SIZE, grain)
	show_place(place)


## Dresses the ground as one of the places. NONE looks like the ring of stones.
func show_place(index: int) -> void:
	place = PlacePainter.look(index)
	PlacePainter.dress(_look, place)
	if not lite:
		return
	PlacePainter.dress(_bake_look, place)
	_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	_look.set_shader_parameter("baked", _bake.get_texture())
	_look.set_shader_parameter("noise_map", _noise.get_texture())
	_look.set_shader_parameter("cover", COVER)


func set_look(key: StringName, value: Variant) -> void:
	_look.set_shader_parameter(key, value)


func shape() -> PackedFloat32Array:
	return _shape


func lamps() -> PackedVector4Array:
	return _lamps


func lamp_count() -> int:
	return _lamp_count


## How the light is bent: by the sim, or by the wind of the next night when there is none.
func bend(sim: NightSim, idle_wind: Vector2, idle_terrain: Terrain) -> void:
	_lamp_count = 0
	if sim != null:
		_shape = sim.shape
		_light_lamps(sim.terrain)
	else:
		for sector: int in NightSim.SECTORS:
			var way: Vector2 = Vector2.RIGHT.rotated(float(sector) * NightSim.SECTOR)
			var wanted: float = 1.0 + way.dot(idle_wind)
			if idle_terrain != null:
				wanted *= 1.0 + idle_terrain.stretch[sector]
				wanted *= idle_terrain.shade[sector]
			_shape[sector] = lerpf(_shape[sector], wanted, 0.12)
	_look.set_shader_parameter("shape", _shape)
	_look.set_shader_parameter("lamps", _lamps)
	_look.set_shader_parameter("lamp_count", _lamp_count)
	_look.set_shader_parameter("smoky", 1.0 if place == Places.WOOD else 0.0)
	if place == Places.WOOD:
		_look.set_shader_parameter("smoke", _smoke)
	_look.set_shader_parameter("walked", _walked if place == Places.HILL else 0.0)


## Kindled stones fade out at their end, torches burn until somebody puts them out.
func _light_lamps(terrain: Terrain) -> void:
	var left: PackedFloat32Array = PackedFloat32Array()
	for index: int in terrain.stones.size():
		if terrain.shine[index] > 0.0:
			left.append(minf(terrain.shine[index] / 1.5, 1.0))
	for index: int in mini(terrain.lamps, MAX_LAMPS):
		var lamp: Vector3 = terrain.lamp_at[index]
		var fade: float = left[index] if index < left.size() else 1.0
		_lamps[index] = Vector4(lamp.x, lamp.y, lamp.z, fade)
	_lamp_count = mini(terrain.lamps, MAX_LAMPS)
	_smoke = terrain.smoke
	# The road goes on where the last night has left it.
	if terrain != _road:
		_road = terrain
		_walk_from = _walked
	_walked = _walk_from + terrain.walked


func walked() -> float:
	return _walked


## Posts with their own little light, only in the full version.
func light_posts(sim: NightSim) -> void:
	var count: int = 0
	if sim != null and not lite:
		var towers: NightTowers = sim.towers
		count = towers.count
		for index: int in count:
			var lit: float = 1.0 if towers.active[index] == 1 else 0.0
			_tower_lights[index] = Vector3(towers.x[index], towers.y[index], lit)
	if not lite:
		_look.set_shader_parameter("tower_count", count)
		_look.set_shader_parameter("towers", _tower_lights)


## Wind, flare aim, the side of the horde and the ring where posts are blinded.
func turn_sides(delta: float, sim: NightSim, idle_wind: Vector2, glare: float, signs: bool) -> void:
	var wind: Vector2 = idle_wind
	var massing: float = 0.0
	var turning: float = 0.0
	if sim != null:
		wind = Vector2.RIGHT.rotated(sim.wind_angle) * sim.wind_power
		_look.set_shader_parameter("aim", Vector2.RIGHT.rotated(sim.aim_angle))
		_look.set_shader_parameter("mirror", sim.mirror)
		var director: SpawnDirector = sim.director
		if not sim.over and signs:
			massing = 1.0
			turning = 1.0 if director.front_warning else 0.0
		var front: Vector2 = Vector2.RIGHT.rotated(director.front_angle)
		var next: Vector2 = Vector2.RIGHT.rotated(director.next_front_angle)
		_look.set_shader_parameter("front", front)
		_look.set_shader_parameter("next_front", next)
	_front_amount = move_toward(_front_amount, massing, delta * 1.5)
	_next_amount = move_toward(_next_amount, turning, delta * 3.0)
	_look.set_shader_parameter("wind", wind)
	_look.set_shader_parameter("front_amount", _front_amount)
	_look.set_shader_parameter("next_amount", _next_amount)
	if glare > 0.0:
		_glare_shown = glare
	_glare_amount = move_toward(_glare_amount, 1.0 if glare > 0.0 else 0.0, delta * 6.0)
	_look.set_shader_parameter("glare", _glare_shown)
	_look.set_shader_parameter("glare_amount", _glare_amount)


## A small viewport that paints one shader once and keeps the picture.
func _add_bake(pixels: Vector2i, look: ShaderMaterial) -> SubViewport:
	var target: SubViewport = SubViewport.new()
	target.size = pixels
	target.disable_3d = true
	target.gui_disable_input = true
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet: ColorRect = ColorRect.new()
	sheet.size = Vector2(pixels)
	sheet.material = look
	target.add_child(sheet)
	add_child(target)
	return target
