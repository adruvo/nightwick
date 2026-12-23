class_name GroundLayer
extends ColorRect
## The lit ground under a night. The bare ground of a place is painted into a texture once, as fine
## as the window needs it, and every frame only lights it. The simple version paints it coarser and
## lights it with less.

## How fast the glow of the flare follows the aim, per second.
const AIM_EASE: float = 16.0
## How fast the light a pool throws back comes and goes, per second.
const MIRROR_SPEED: float = 2.5
const FULL_SHADER: Shader = preload("res://src/game/shaders/ground.gdshader")
const LITE_SHADER: Shader = preload("res://src/game/shaders/ground_lite.gdshader")
const BAKE_SHADER: Shader = preload("res://src/game/shaders/ground_bake.gdshader")
const NOISE_SHADER: Shader = preload("res://src/game/shaders/noise_bake.gdshader")
## World units the painted ground covers. The hill repeats every 1200 of them along the road.
const COVER: Vector2 = Vector2(3600.0, 1400.0)
## Pixels of the picture for one unit: the simple version, and the bounds of the full one.
const LITE_DENSITY: float = 0.8
const COARSEST: float = 1.0
const FINEST: float = 2.2
## The simple version lights only so many pixels per side of the screen. Its ground is painted
## coarser than the screen anyway, so little is lost and two thirds of the work is.
const LITE_SCALE: float = 0.6
const NOISE_SIZE: Vector2i = Vector2i(512, 512)
## Room in the shaders for things that give light besides the lantern.
const MAX_LAMPS: int = 16

var place: int = Places.STONES
var lite: bool = false

var _look: ShaderMaterial = ShaderMaterial.new()
## The small picture the simple version lights, and what shows it over the whole screen.
var _small: SubViewport
var _screen: TextureRect
var _bake: SubViewport
var _density: float = 0.0
var _bake_look: ShaderMaterial
var _noise: SubViewport
var _shape: PackedFloat32Array = PackedFloat32Array()
var _tower_lights: PackedVector3Array = PackedVector3Array()
var _post_count: int = 0
var _lamps: PackedVector4Array = PackedVector4Array()
var _lamp_count: int = 0
var _smoke: PackedFloat32Array = PackedFloat32Array()
var _walked: float = 0.01
var _walk_from: float = 0.0
var _road: Terrain
var _front_amount: float = 0.0
var _next_amount: float = 0.0
var _front_angle: float = 0.0
var _aim: float = 0.0
var _mirror: float = 0.0
var _next_angle: float = 0.0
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
	get_viewport().size_changed.connect(_fit_window)
	resized.connect(_fit_window)


## Switches between the full shader and the one for phones.
func set_lite(on: bool) -> void:
	lite = on
	_look.shader = LITE_SHADER if on else FULL_SHADER
	if _bake == null:
		_bake_look = ShaderMaterial.new()
		_bake_look.shader = BAKE_SHADER
		_bake_look.set_shader_parameter("cover", COVER)
		_bake = _add_bake(Vector2i.ONE, _bake_look)
		var grain: ShaderMaterial = ShaderMaterial.new()
		grain.shader = NOISE_SHADER
		_noise = _add_bake(NOISE_SIZE, grain)
	_light_small(on)
	_density = _wanted_density()
	_resize(_bake, Vector2i(COVER * _density))
	show_place(place)


## Dresses the ground as one of the places. NONE looks like the ring of stones.
func show_place(index: int) -> void:
	place = PlacePainter.look(index)
	PlacePainter.dress(_look, place)
	PlacePainter.dress(_bake_look, place)
	_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	_look.set_shader_parameter("baked", _bake.get_texture())
	_look.set_shader_parameter("noise_map", _noise.get_texture())
	_look.set_shader_parameter("cover", COVER)


func set_look(key: StringName, value: Variant) -> void:
	_look.set_shader_parameter(key, value)


func shape() -> PackedFloat32Array:
	return _shape


## The noise the edge of the light is torn with.
func noise() -> Texture2D:
	return _noise.get_texture()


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


## Where the posts stand: x, y, and 1 for one that is awake.
func posts() -> PackedVector3Array:
	return _tower_lights


func post_count() -> int:
	return _post_count


## Posts have their own little light on the ground, only in the full version.
func light_posts(sim: NightSim) -> void:
	_post_count = 0
	if sim != null:
		var towers: NightTowers = sim.towers
		_post_count = towers.count
		for index: int in _post_count:
			var lit: float = 1.0 if towers.active[index] == 1 else 0.0
			_tower_lights[index] = Vector3(towers.x[index], towers.y[index], lit)
	if not lite:
		_look.set_shader_parameter("tower_count", _post_count)
		_look.set_shader_parameter("towers", _tower_lights)


## Wind, flare aim, the side of the horde and the ring where posts are blinded.
func turn_sides(delta: float, sim: NightSim, idle_wind: Vector2, glare: float, signs: bool) -> void:
	var wind: Vector2 = idle_wind
	var massing: float = 0.0
	var turning: float = 0.0
	if sim != null:
		wind = Vector2.RIGHT.rotated(sim.wind_angle) * sim.wind_power
		# A flick of the pointer sweeps the glow over the ground, it does not cut to the other side.
		_aim = lerp_angle(_aim, sim.aim_angle, 1.0 - exp(-delta * AIM_EASE))
		_look.set_shader_parameter("aim", Vector2.RIGHT.rotated(_aim))
		_mirror = move_toward(_mirror, sim.mirror, delta * MIRROR_SPEED)
		_look.set_shader_parameter("mirror", _mirror)
		var director: SpawnDirector = sim.director
		if not sim.over and signs:
			massing = 1.0
			turning = 1.0 if director.front_warning else 0.0
		if director.front_angle != _front_angle:
			# The horde turns: the new side goes on from its warning and the old one fades, or
			# half of the picture would light up from one frame to the next.
			var fading: float = _front_amount
			_front_amount = _next_amount
			_next_amount = fading
			_next_angle = _front_angle
			_front_angle = director.front_angle
		elif director.front_warning:
			_next_angle = director.next_front_angle
		_look.set_shader_parameter("front", Vector2.RIGHT.rotated(_front_angle))
		_look.set_shader_parameter("next_front", Vector2.RIGHT.rotated(_next_angle))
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


## A larger window asks for a finer picture of the ground.
func _fit_window() -> void:
	if absf(_wanted_density() - _density) > 0.15:
		set_lite(lite)
	elif lite:
		_resize(_small, _small_size())


## Lights the ground in a small picture of its own, or right on the screen.
func _light_small(on: bool) -> void:
	material = null if on else _look
	color.a = 0.0 if on else 1.0
	if on and _small == null:
		_small = _add_bake(_small_size(), _look)
		_small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_screen = TextureRect.new()
		_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_screen.texture = _small.get_texture()
		_screen.show_behind_parent = true
		add_child(_screen)
	elif not on and _small != null:
		_small.queue_free()
		_screen.queue_free()
		_small = null


func _small_size() -> Vector2i:
	var pixels: float = get_viewport().get_final_transform().get_scale().x
	return Vector2i((size * pixels * LITE_SCALE).max(Vector2.ONE))


## As many pixels as the ground has on the screen when the view is close.
func _wanted_density() -> float:
	if lite:
		return LITE_DENSITY
	var pixels: float = get_viewport().get_final_transform().get_scale().x
	return clampf(NightView.ZOOM_NEAR * pixels, COARSEST, FINEST)


static func _resize(target: SubViewport, pixels: Vector2i) -> void:
	target.size = pixels
	var sheet: ColorRect = target.get_child(0)
	sheet.size = Vector2(pixels)


## A small viewport that paints one shader once and keeps the picture.
func _add_bake(pixels: Vector2i, look: ShaderMaterial) -> SubViewport:
	var target: SubViewport = SubViewport.new()
	target.size = pixels
	target.disable_3d = true
	# Without it the picture keeps only two bits of alpha, and that is where the water is.
	target.transparent_bg = true
	target.gui_disable_input = true
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet: ColorRect = ColorRect.new()
	sheet.size = Vector2(pixels)
	sheet.material = look
	target.add_child(sheet)
	add_child(target)
	return target
