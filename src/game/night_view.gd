class_name NightView
extends Control
## Draws a night: lit ground, nightmares and embers as MultiMeshes, towers, the lantern
## and short effects. It only reads the sim. Without a sim it shows a quiet lantern.

const GROUND_SHADER: Shader = preload("res://src/game/shaders/ground.gdshader")
const ENEMY_SHADER: Shader = preload("res://src/game/shaders/enemies.gdshader")
const EMBER_SHADER: Shader = preload("res://src/game/shaders/embers.gdshader")
const FX_SHADER: Shader = preload("res://src/game/shaders/fx.gdshader")
const FX_COUNT: int = 1024
const STRIDE: int = 12
const ZOOM_NEAR: float = 1.5
const ZOOM_FAR: float = 1.15
const FX_PUFF: int = 0
const FX_SPARK: int = 1
const FX_BLAST: int = 2
const FX_BITE: int = 3
const FX_GLINT: int = 4
const ZAP_SECONDS: float = 0.1
const RING_SECONDS: float = 0.5
const SURGE_SECONDS: float = 3.5

var sim: NightSim
var zoom: float = ZOOM_NEAR
var shake_offset: Vector2 = Vector2.ZERO
## 0 night, 1 full sunrise.
var dawn: float = 0.0
## 1 when the lantern is out.
var out_amount: float = 0.0
## Light radius shown when there is no sim.
var idle_light: float = NightParams.BASE_RADIUS
## Wind shown when there is no sim: the direction times the strength.
var idle_wind: Vector2 = Vector2.ZERO
## Where the lantern sits in the control, as a share of its size.
var anchor: Vector2 = Vector2(0.5, 0.5)
var ghost_type: int = -1
var ghost_at: Vector2 = Vector2.ZERO
var ghost_ok: bool = false
var ghost_range: float = 0.0
## Ring around the lantern where posts are blinded, 0 when nothing is carried.
var glare: float = 0.0
## Tower being carried: not drawn at its old place.
var held_tower: int = -1
var hover_tower: int = -1
var cursor_at: Vector2 = Vector2.ZERO
var cursor_visible: bool = false
var cursor_reach: float = 0.0
## Flame and oil arcs around the lantern.
var show_gauges: bool = true

var _time: float = 0.0
var _world: Node2D
var _ground: ColorRect
var _ground_material: ShaderMaterial
var _enemy_mesh: MultiMesh
var _enemy_material: ShaderMaterial
var _ember_mesh: MultiMesh
var _ember_material: ShaderMaterial
var _fx_mesh: MultiMesh
var _fx_material: ShaderMaterial
var _actors: Node2D
var _glow: Node2D
var _ghost: Node2D
var _texts: Control
var _text_pool: ObjectPool
var _enemy_buffer: PackedFloat32Array = PackedFloat32Array()
var _ember_buffer: PackedFloat32Array = PackedFloat32Array()
var _fx_next: int = 0
var _zap_from: PackedVector2Array = PackedVector2Array()
var _zap_to: PackedVector2Array = PackedVector2Array()
var _zap_age: PackedFloat32Array = PackedFloat32Array()
var _rings: Array[Vector3] = []
var _ring_reach: PackedFloat32Array = PackedFloat32Array()
var _pulse_age: float = 2.0
var _pulse_reach: float = 200.0
var _surge_age: float = SURGE_SECONDS
var _surge_angle: float = 0.0
var _turn_age: float = NightSigns.SECONDS
var _turn_angle: float = 0.0
var _flare: float = 0.0
var _danger: float = 0.0
var _tower_lights: PackedVector3Array = PackedVector3Array()
var _shape: PackedFloat32Array = PackedFloat32Array()
var _glare_amount: float = 0.0
var _glare_shown: float = 0.0
var _front_amount: float = 0.0
var _next_amount: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rng.seed = 7
	_tower_lights.resize(NightTowers.MAX_TOWERS)
	_shape.resize(NightSim.SECTORS)
	_shape.fill(1.0)
	_ground = ColorRect.new()
	_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = GROUND_SHADER
	_ground.material = _ground_material
	add_child(_ground)
	_world = Node2D.new()
	add_child(_world)
	_ember_material = _shader_material(EMBER_SHADER)
	_ember_mesh = _add_mesh(_ember_material, 64)
	_enemy_material = _shader_material(ENEMY_SHADER)
	_enemy_mesh = _add_mesh(_enemy_material, 64)
	_actors = _add_layer(_draw_actors, false)
	_ghost = _add_layer(_draw_ghost, false)
	_ghost.modulate = Color(1.0, 1.0, 1.0, 0.7)
	_glow = _add_layer(_draw_glow, true)
	_fx_material = _shader_material(FX_SHADER)
	_fx_mesh = _add_mesh(_fx_material, FX_COUNT)
	_fx_mesh.visible_instance_count = FX_COUNT
	for index: int in FX_COUNT:
		_fx_mesh.set_instance_transform_2d(index, Transform2D.IDENTITY)
		_fx_mesh.set_instance_custom_data(index, Color(-1.0, 0.0, 0.0, 0.0))
	_texts = Control.new()
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	_text_pool = ObjectPool.new(_create_text, _reset_text, 48)
	_enemy_buffer = _fresh_buffer(64)
	_ember_buffer = _fresh_buffer(64)


func _process(delta: float) -> void:
	_time += delta
	_age_effects(delta)
	var lantern: Vector2 = center()
	_world.position = lantern
	_world.scale = Vector2(zoom, zoom)
	var light: float = idle_light
	var flare_target: float = 0.0
	var danger_target: float = 0.0
	if sim != null:
		light = sim.light
		flare_target = 1.0 if sim.flaring else 0.0
		var flame_share: float = sim.flame / maxf(sim.params.flame_max, 1.0)
		danger_target = clampf(1.0 - flame_share * 2.5, 0.0, 1.0) * (1.0 - out_amount)
		_update_enemies()
		_update_embers()
	else:
		_enemy_mesh.visible_instance_count = 0
		_ember_mesh.visible_instance_count = 0
	_flare = move_toward(_flare, flare_target, delta * 6.0)
	_danger = move_toward(_danger, danger_target, delta * 2.0)
	_update_shape()
	_update_ground(lantern, light)
	_update_sides(delta)
	_enemy_material.set_shader_parameter("origin", _world.global_position)
	_enemy_material.set_shader_parameter("zoom", zoom)
	_enemy_material.set_shader_parameter("light", light * (1.0 - out_amount))
	_enemy_material.set_shader_parameter("shape", _shape)
	_enemy_material.set_shader_parameter("far_fade", sim.spawn_radius if sim != null else 780.0)
	_enemy_material.set_shader_parameter("time", _time)
	_enemy_material.set_shader_parameter("dawn", dawn)
	_ember_material.set_shader_parameter("time", _time)
	_fx_material.set_shader_parameter("time", _time)
	_actors.queue_redraw()
	_glow.queue_redraw()
	_ghost.queue_redraw()


## Lantern position inside this control.
func center() -> Vector2:
	return size * anchor + shake_offset


func to_world(point: Vector2) -> Vector2:
	return (point - size * anchor) / zoom


func to_screen(world: Vector2) -> Vector2:
	return size * anchor + world * zoom


## Zoom that keeps a light of this radius well framed.
func frame_light(radius: float) -> void:
	var grown: float = clampf((radius - NightParams.BASE_RADIUS) / 160.0, 0.0, 1.0)
	zoom = lerpf(ZOOM_NEAR, ZOOM_FAR, grown)


func clear_effects() -> void:
	_zap_age.clear()
	_zap_from.clear()
	_zap_to.clear()
	_rings.clear()
	_ring_reach.clear()
	_pulse_age = 2.0
	_surge_age = SURGE_SECONDS
	_turn_age = NightSigns.SECONDS
	for index: int in FX_COUNT:
		_fx_mesh.set_instance_custom_data(index, Color(-1.0, 0.0, 0.0, 0.0))


## Turns the events of the last sim step into effects. Call after every step.
func consume_events(night: NightSim) -> void:
	var kills: PackedFloat32Array = night.ev_kills
	var heavy: bool = kills.size() > 36
	for index: int in range(0, kills.size(), 3):
		var at: Vector2 = Vector2(kills[index], kills[index + 1])
		var type: int = int(kills[index + 2])
		var body: float = EnemyTypes.RADIUS[type]
		spawn_fx(FX_PUFF, at, body * 4.5)
		if not heavy or type >= EnemyTypes.BROOD:
			for spark: int in 2 + type:
				spawn_fx(FX_SPARK, at, 9.0 + body * 0.3)
	var towers: NightTowers = night.towers
	for tower: int in towers.ev_shots:
		var from: Vector2 = towers.position(tower)
		match towers.type[tower]:
			TowerTypes.SPARK:
				_zap_from.append(from + Vector2(0.0, -14.0))
				_zap_to.append(Vector2(towers.aim_x[tower], towers.aim_y[tower]))
				_zap_age.append(0.0)
			TowerTypes.BELL:
				_rings.append(Vector3(from.x, from.y, 0.0))
				_ring_reach.append(towers.reach(night, tower))
	var blasts: PackedFloat32Array = towers.ev_blasts
	for index: int in range(0, blasts.size(), 2):
		var at: Vector2 = Vector2(blasts[index], blasts[index + 1])
		spawn_fx(FX_BLAST, at, TowerTypes.MORTAR_BLAST * 2.3)
		for spark: int in 5:
			spawn_fx(FX_SPARK, at, 14.0)
	if night.ev_bite > 0.0:
		spawn_fx(FX_BITE, Vector2.ZERO, 120.0 + night.ev_bite * 14.0)
	if night.embers.ev_collected > 0.0:
		spawn_fx(FX_GLINT, Vector2(0.0, -12.0), 44.0)
	if night.ev_pulse:
		_pulse_age = 0.0
		_pulse_reach = night.light * 1.15
	if night.ev_front and night.time > 1.0:
		_turn_age = 0.0
		_turn_angle = night.ev_front_angle
	if night.ev_surge:
		_surge_age = 0.0
		_surge_angle = night.ev_surge_angle


func spawn_fx(kind: int, at: Vector2, fx_size: float) -> void:
	_fx_mesh.set_instance_transform_2d(_fx_next, Transform2D(0.0, at))
	_fx_mesh.set_instance_custom_data(_fx_next, Color(_time, float(kind), _rng.randf(), fx_size))
	_fx_next = (_fx_next + 1) % FX_COUNT


## A number or word that floats up from a world position and fades.
func pop_text(text: String, world: Vector2, color: Color, big: bool = false) -> void:
	var label: Label = _text_pool.acquire()
	label.text = text
	label.visible = true
	label.modulate = color
	label.theme_type_variation = &"ScoreLabel" if big else &"HintLabel"
	label.reset_size()
	var at: Vector2 = to_screen(world) - label.get_minimum_size() * 0.5
	label.position = at
	var tween: Tween = label.create_tween()
	if not Juice.reduced_motion:
		tween.tween_property(label, "position", at + Vector2(0.0, -70.0), 0.9).set_ease(
			Tween.EASE_OUT
		)
		tween.parallel()
	tween.tween_property(label, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.tween_callback(_text_pool.release.bind(label))


func enemy_instances() -> int:
	return _enemy_mesh.visible_instance_count


func _create_text() -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	_texts.add_child(label)
	return label


func _reset_text(label: Label) -> void:
	label.visible = false


func _shader_material(shader: Shader) -> ShaderMaterial:
	var material_new: ShaderMaterial = ShaderMaterial.new()
	material_new.shader = shader
	return material_new


func _add_mesh(mesh_material: ShaderMaterial, count: int) -> MultiMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh: MultiMesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = count
	mesh.visible_instance_count = 0
	mesh.custom_aabb = AABB(Vector3(-4000.0, -4000.0, -1.0), Vector3(8000.0, 8000.0, 2.0))
	var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
	node.multimesh = mesh
	node.material = mesh_material
	_world.add_child(node)
	return mesh


func _add_layer(painter: Callable, additive: bool) -> Node2D:
	var layer: Node2D = Node2D.new()
	if additive:
		var blend: CanvasItemMaterial = CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = blend
	layer.draw.connect(painter)
	_world.add_child(layer)
	return layer


## Buffer for count instances with identity transforms.
func _fresh_buffer(count: int) -> PackedFloat32Array:
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(count * STRIDE)
	for index: int in count:
		buffer[index * STRIDE] = 1.0
		buffer[index * STRIDE + 5] = 1.0
	return buffer


func _update_enemies() -> void:
	var count: int = sim.e_count
	var capacity: int = _enemy_mesh.instance_count
	if count > capacity:
		while capacity < count:
			capacity *= 2
		_enemy_mesh.instance_count = capacity
		_enemy_buffer = _fresh_buffer(capacity)
	var buffer: PackedFloat32Array = _enemy_buffer
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	var seeds: PackedFloat32Array = sim.e_seed
	var hits: PackedFloat32Array = sim.e_hit
	var slows: PackedFloat32Array = sim.e_slow
	var at: int = 0
	for index: int in count:
		buffer[at + 3] = xs[index]
		buffer[at + 7] = ys[index]
		buffer[at + 8] = float(types[index])
		buffer[at + 9] = seeds[index]
		buffer[at + 10] = hits[index]
		buffer[at + 11] = 1.0 if slows[index] > 0.0 else 0.0
		at += STRIDE
	_enemy_buffer = buffer
	_enemy_mesh.buffer = buffer
	_enemy_mesh.visible_instance_count = count


func _update_embers() -> void:
	var embers: NightEmbers = sim.embers
	var count: int = embers.count
	var capacity: int = _ember_mesh.instance_count
	if count > capacity:
		while capacity < count:
			capacity *= 2
		_ember_mesh.instance_count = capacity
		_ember_buffer = _fresh_buffer(capacity)
	var buffer: PackedFloat32Array = _ember_buffer
	var fade_from: float = NightEmbers.LIFETIME - 2.0
	var at: int = 0
	for index: int in count:
		var age: float = embers.age[index]
		var flying: bool = embers.flight[index] > 0.0
		var fade: float = 1.0
		if not flying and age > fade_from:
			fade = 0.35 + 0.65 * absf(sin(age * 9.0)) * (1.0 - (age - fade_from) * 0.4)
		buffer[at + 3] = embers.x[index]
		buffer[at + 7] = embers.y[index]
		buffer[at + 8] = fmod(embers.x[index] * 0.37 + embers.y[index] * 0.11, 1.0)
		buffer[at + 9] = 1.0 if flying else 0.0
		buffer[at + 10] = fade * minf(age * 8.0 + 0.2, 1.0)
		buffer[at + 11] = 0.8 + minf(embers.value[index], 12.0) * 0.07
		at += STRIDE
	_ember_buffer = buffer
	_ember_mesh.buffer = buffer
	_ember_mesh.visible_instance_count = count


func _update_ground(lantern: Vector2, light: float) -> void:
	var count: int = 0
	if sim != null:
		var towers: NightTowers = sim.towers
		count = towers.count
		for index: int in count:
			var lit: float = 1.0 if towers.active[index] == 1 else 0.0
			_tower_lights[index] = Vector3(towers.x[index], towers.y[index], lit)
	_ground_material.set_shader_parameter("rect_size", size)
	_ground_material.set_shader_parameter("center", lantern)
	_ground_material.set_shader_parameter("zoom", zoom)
	_ground_material.set_shader_parameter("light", light)
	_ground_material.set_shader_parameter("shape", _shape)
	_ground_material.set_shader_parameter("flare", _flare)
	_ground_material.set_shader_parameter("danger", _danger)
	_ground_material.set_shader_parameter("dawn", dawn)
	_ground_material.set_shader_parameter("out_amount", out_amount)
	_ground_material.set_shader_parameter("pulse_age", _pulse_age)
	_ground_material.set_shader_parameter("pulse_reach", _pulse_reach)
	_ground_material.set_shader_parameter("time", _time)
	_ground_material.set_shader_parameter("tower_count", count)
	_ground_material.set_shader_parameter("towers", _tower_lights)


## How the light is bent: by the sim, or by the wind of the next night when there is none.
func _update_shape() -> void:
	if sim != null:
		_shape = sim.shape
		return
	for sector: int in NightSim.SECTORS:
		var way: Vector2 = Vector2.RIGHT.rotated(float(sector) * TAU / float(NightSim.SECTORS))
		_shape[sector] = lerpf(_shape[sector], 1.0 + way.dot(idle_wind), 0.12)


## Wind, flare aim, the side of the horde and the ring where posts are blinded.
func _update_sides(delta: float) -> void:
	var wind: Vector2 = idle_wind
	var massing: float = 0.0
	var turning: float = 0.0
	if sim != null:
		wind = Vector2.RIGHT.rotated(sim.params.wind_angle) * sim.params.wind_power
		_ground_material.set_shader_parameter("aim", Vector2.RIGHT.rotated(sim.aim_angle))
		var director: SpawnDirector = sim.director
		if not sim.over and show_gauges:
			massing = 1.0
			turning = 1.0 if director.front_warning else 0.0
		var front: Vector2 = Vector2.RIGHT.rotated(director.front_angle)
		var next: Vector2 = Vector2.RIGHT.rotated(director.next_front_angle)
		_ground_material.set_shader_parameter("front", front)
		_ground_material.set_shader_parameter("next_front", next)
	_front_amount = move_toward(_front_amount, massing, delta * 1.5)
	_next_amount = move_toward(_next_amount, turning, delta * 3.0)
	_ground_material.set_shader_parameter("wind", wind)
	_ground_material.set_shader_parameter("front_amount", _front_amount)
	_ground_material.set_shader_parameter("next_amount", _next_amount)
	if glare > 0.0:
		_glare_shown = glare
	_glare_amount = move_toward(_glare_amount, 1.0 if glare > 0.0 else 0.0, delta * 6.0)
	_ground_material.set_shader_parameter("glare", _glare_shown)
	_ground_material.set_shader_parameter("glare_amount", _glare_amount)


## Distance from the lantern to the edge of the light in a direction.
func edge_at(angle: float) -> float:
	if sim != null:
		return sim.light * sim.shape_at(angle)
	return idle_light


func _age_effects(delta: float) -> void:
	_pulse_age += delta / 0.55
	_surge_age += delta
	_turn_age += delta
	var index: int = _zap_age.size() - 1
	while index >= 0:
		_zap_age[index] += delta
		if _zap_age[index] >= ZAP_SECONDS:
			_zap_age.remove_at(index)
			_zap_from.remove_at(index)
			_zap_to.remove_at(index)
		index -= 1
	index = _rings.size() - 1
	while index >= 0:
		_rings[index].z += delta / RING_SECONDS
		if _rings[index].z >= 1.0:
			_rings.remove_at(index)
			_ring_reach.remove_at(index)
		index -= 1


func _draw_actors() -> void:
	var heat: float = 0.75
	if sim != null:
		heat = 0.35 + 0.65 * sim.flame / maxf(sim.params.flame_max, 1.0)
		var towers: NightTowers = sim.towers
		for index: int in towers.count:
			if index == held_tower:
				continue
			var at: Vector2 = towers.position(index)
			var aim: Vector2 = Vector2(towers.aim_x[index], towers.aim_y[index]) - at
			var kick: float = clampf(1.0 - towers.since_shot[index] / 0.25, 0.0, 1.0)
			var lit: bool = towers.active[index] == 1
			NightPainter.tower(_actors, towers.type[index], at, 1.0, lit, aim, kick)
			if index == hover_tower:
				_actors.draw_arc(at, 22.0, 0.0, TAU, 32, Palette.ACCENT_BRIGHT, 2.0, true)
		if show_gauges:
			_draw_gauges()
	heat *= 1.0 - out_amount
	NightPainter.lantern(_actors, Vector2.ZERO, 1.0, _time, heat + _flare * 0.3)


## Flame on the left of the lantern, oil on the right.
func _draw_gauges() -> void:
	var flame_share: float = clampf(sim.flame / maxf(sim.params.flame_max, 1.0), 0.0, 1.0)
	var oil_share: float = clampf(sim.oil / maxf(sim.params.oil_max, 1.0), 0.0, 1.0)
	var back: Color = Color(0.0, 0.0, 0.0, 0.55)
	var gap: float = 0.35
	var span: float = PI - gap * 2.0
	_actors.draw_arc(Vector2.ZERO, 43.0, PI * 0.5 + gap, PI * 1.5 - gap, 24, back, 7.0, true)
	_actors.draw_arc(Vector2.ZERO, 43.0, -PI * 0.5 + gap, PI * 0.5 - gap, 24, back, 7.0, true)
	var flame_color: Color = Palette.negative().lerp(Color("fff3c4"), flame_share)
	if flame_share > 0.0:
		var from: float = PI * 0.5 + gap
		_actors.draw_arc(
			Vector2.ZERO, 43.0, from, from + span * flame_share, 24, flame_color, 4.5, true
		)
	if oil_share > 0.0:
		var from: float = PI * 0.5 - gap
		var oil_color: Color = Palette.EMBER if sim.flaring else Palette.ACCENT
		_actors.draw_arc(
			Vector2.ZERO, 43.0, from, from - span * oil_share, 24, oil_color, 4.5, true
		)


func _draw_glow() -> void:
	var heat: float = 1.0 - out_amount
	var flick: float = 1.0 + 0.05 * sin(_time * 12.0) + 0.04 * sin(_time * 7.1)
	var warm: Color = Color(1.0, 0.62, 0.28, 0.85 * heat)
	NightPainter.glow(_glow, Vector2(0.0, -6.0), (64.0 + 34.0 * _flare) * flick, warm)
	NightPainter.glow(_glow, Vector2(0.0, -6.0), 26.0 * flick, Color(1.0, 0.9, 0.7, 0.8 * heat))
	if _surge_age < SURGE_SECONDS:
		NightSigns.surge(
			_glow, edge_at(_surge_angle) + 22.0, _surge_angle, _surge_age, SURGE_SECONDS
		)
	if _turn_age < NightSigns.SECONDS and show_gauges:
		var room: Vector2 = (size * 0.5 - NightSigns.MARGIN) / zoom
		NightSigns.turn(_glow, edge_at(_turn_angle) + 62.0, _turn_angle, _turn_age, room)
	if sim == null:
		return
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		if index == held_tower or towers.active[index] == 0:
			continue
		var at: Vector2 = towers.position(index)
		var kick: float = clampf(1.0 - towers.since_shot[index] / 0.2, 0.0, 1.0)
		var top: Vector2 = (
			at + Vector2(0.0, -14.0 if towers.type[index] == TowerTypes.SPARK else -5.0)
		)
		NightPainter.glow(_glow, top, 15.0 + 12.0 * kick, Color(1.0, 0.7, 0.35, 0.55 + 0.4 * kick))
		if towers.type[index] == TowerTypes.BEAM and towers.since_shot[index] < 0.16:
			var aim: Vector2 = Vector2(towers.aim_x[index], towers.aim_y[index])
			_glow.draw_line(top, aim, Color(1.0, 0.5, 0.2, 0.4), 9.0)
			_glow.draw_line(top, aim, Color(1.0, 0.92, 0.75, 0.9), 2.6)
	for index: int in _zap_age.size():
		_zap(_zap_from[index], _zap_to[index], 1.0 - _zap_age[index] / ZAP_SECONDS)
	for index: int in _rings.size():
		var ring: Vector3 = _rings[index]
		var faded: Color = Color(1.0, 0.85, 0.55, (1.0 - ring.z) * 0.5)
		var radius: float = _ring_reach[index] * (0.2 + 0.8 * sqrt(ring.z))
		_glow.draw_arc(Vector2(ring.x, ring.y), radius, 0.0, TAU, 48, faded, 3.0, true)
	for index: int in towers.shell_count:
		var turn: float = 1.0 - towers.shell_time[index] / TowerTypes.MORTAR_FLIGHT
		var from: Vector2 = Vector2(towers.shell_from_x[index], towers.shell_from_y[index])
		var to: Vector2 = Vector2(towers.shell_x[index], towers.shell_y[index])
		var at: Vector2 = from.lerp(to, turn) + Vector2(0.0, -sin(turn * PI) * 60.0)
		NightPainter.glow(_glow, at, 13.0 + 8.0 * sin(turn * PI), Color(1.0, 0.75, 0.4, 1.0))
		_glow.draw_arc(
			to, TowerTypes.MORTAR_BLAST * 0.5, 0.0, TAU, 24, Color(1.0, 0.5, 0.2, 0.25), 1.5
		)
	if cursor_visible:
		_glow.draw_arc(cursor_at, 9.0, 0.0, TAU, 20, Color(1.0, 0.9, 0.7, 0.8), 2.0, true)
		if cursor_reach > 0.0:
			_glow.draw_arc(cursor_at, cursor_reach, 0.0, TAU, 40, Color(1.0, 0.7, 0.3, 0.16), 1.5)


func _zap(from: Vector2, to: Vector2, strength: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([from])
	var side: Vector2 = (to - from).orthogonal().normalized()
	for step: int in [1, 2, 3]:
		var jitter: float = _rng.randf_range(-7.0, 7.0)
		points.append(from.lerp(to, float(step) / 4.0) + side * jitter)
	points.append(to)
	_glow.draw_polyline(points, Color(1.0, 0.6, 0.25, 0.5 * strength), 5.0)
	_glow.draw_polyline(points, Color(1.0, 0.95, 0.8, strength), 1.8)
	NightPainter.glow(_glow, to, 12.0, Color(1.0, 0.85, 0.6, strength))


func _draw_ghost() -> void:
	if ghost_type < 0:
		return
	var good: Color = Palette.ACCENT_BRIGHT if ghost_ok else Palette.negative()
	NightPainter.tower(_ghost, ghost_type, ghost_at, 1.0, ghost_ok, -ghost_at, 0.0)
	if ghost_range > 0.0:
		var segments: int = 28
		for index: int in segments:
			var from: float = TAU * float(index) / float(segments)
			var to: float = from + TAU / float(segments) * 0.6
			_ghost.draw_arc(ghost_at, ghost_range, from, to, 4, Color(good, 0.75), 2.0, true)
	if not ghost_ok:
		_ghost.draw_line(ghost_at + Vector2(-9.0, -9.0), ghost_at + Vector2(9.0, 9.0), good, 3.0)
		_ghost.draw_line(ghost_at + Vector2(9.0, -9.0), ghost_at + Vector2(-9.0, 9.0), good, 3.0)
