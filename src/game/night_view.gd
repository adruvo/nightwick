class_name NightView
extends Control
## Draws a night: lit ground, nightmares and embers as MultiMeshes, towers, the lantern
## and short effects. It only reads the sim. Without a sim it shows a quiet lantern.

const ENEMY_SHADER: Shader = preload("res://src/game/shaders/enemies.gdshader")
const EMBER_SHADER: Shader = preload("res://src/game/shaders/embers.gdshader")
const SCENERY_SHADER: Shader = preload("res://src/game/shaders/scenery.gdshader")
const FX_SHADER: Shader = preload("res://src/game/shaders/fx.gdshader")
const FX_COUNT: int = 1024
const ZOOM_NEAR: float = 1.5
const ZOOM_FAR: float = 1.15
const ZOOM_BOSS: float = 1.2
const FX_PUFF: int = 0
const FX_SPARK: int = 1
const FX_BLAST: int = 2
const FX_BITE: int = 3
const FX_GLINT: int = 4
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
## Where the posts would march to while the player aims it, empty otherwise.
var march_spots: PackedVector2Array = PackedVector2Array()
var march_ok: bool = false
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
var _ground: GroundLayer
var _place: int = Places.NONE
var _place_set: bool = false
var _idle_terrain: Terrain
var _enemy_mesh: MultiMesh
var _enemy_material: ShaderMaterial
var _ember_mesh: MultiMesh
var _ember_material: ShaderMaterial
var _fx_mesh: MultiMesh
var _fx_material: ShaderMaterial
var _scenery: Node2D
var _sails: MillSails
var _actors: Node2D
var _glow: Node2D
var _ghost: Node2D
var _ghost_shown: bool = false
var _texts: Control
var _text_pool: ObjectPool
var _enemy_swarm: SwarmTexture = SwarmTexture.new()
var _ember_swarm: SwarmTexture = SwarmTexture.new()
var _scenery_material: ShaderMaterial
## What the scenery looked like when it was last drawn, see _scenery_changed.
var _scenery_look: Vector4i = Vector4i(-1, 0, 0, 0)
var _scenery_terrain: Terrain
var _fx_next: int = 0
var _bolts: NightBolts = NightBolts.new()
var _pulse_age: float = 2.0
var _pulse_reach: float = 200.0
var _surge_age: float = SURGE_SECONDS
var _surge_angle: float = 0.0
var _turn_age: float = NightSigns.SECONDS
var _turn_angle: float = 0.0
var _flare: float = 0.0
var _danger: float = 0.0
var _post_at: PackedVector2Array = PackedVector2Array()
var _posts_shown: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rng.seed = 7
	_post_at.resize(NightTowers.MAX_TOWERS)
	_ground = GroundLayer.new()
	_ground.lite = Settings.wants_cheap_light()
	add_child(_ground)
	Events.setting_changed.connect(_on_setting_changed)
	_world = Node2D.new()
	add_child(_world)
	_scenery = _add_layer(_draw_place, false)
	_scenery_material = _shader_material(SCENERY_SHADER)
	_scenery.material = _scenery_material
	_sails = MillSails.new()
	_world.add_child(_sails)
	_ember_material = _shader_material(EMBER_SHADER)
	_ember_material.set_shader_parameter("swarm", _ember_swarm.texture)
	_ember_mesh = _add_mesh(_ember_material, NightEmbers.MAX_EMBERS)
	_enemy_material = _shader_material(ENEMY_SHADER)
	_enemy_material.set_shader_parameter("swarm", _enemy_swarm.texture)
	_enemy_mesh = _add_mesh(_enemy_material, NightSim.MAX_ENEMIES)
	_actors = _add_layer(_draw_actors, false)
	_ghost = _add_layer(_draw_ghost, false)
	_ghost.modulate = Color(1.0, 1.0, 1.0, 0.7)
	_glow = _add_layer(_draw_glow, true)
	_fx_material = _shader_material(FX_SHADER)
	_fx_mesh = _add_mesh(_fx_material, FX_COUNT, true)
	_fx_mesh.visible_instance_count = FX_COUNT
	for index: int in FX_COUNT:
		_fx_mesh.set_instance_custom_data(index, Color(-1.0, 0.0, 0.0, 0.0))
	_texts = Control.new()
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	_text_pool = ObjectPool.new(_create_text, _reset_text, 48)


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
	_turn_sails(delta)
	_ground.bend(sim, idle_wind, _idle_terrain)
	_ground.light_posts(sim)
	_update_ground(lantern, light)
	_ground.turn_sides(delta, sim, idle_wind, glare, show_gauges)
	_ease_posts(delta)
	_enemy_material.set_shader_parameter("light", light * (1.0 - out_amount))
	_enemy_material.set_shader_parameter("shape", _ground.shape())
	_enemy_material.set_shader_parameter("lamps", _ground.lamps())
	_enemy_material.set_shader_parameter("lamp_count", _ground.lamp_count())
	_enemy_material.set_shader_parameter("far_fade", sim.spawn_radius if sim != null else 780.0)
	_enemy_material.set_shader_parameter("time", _time)
	_enemy_material.set_shader_parameter("dawn", dawn)
	_enemy_material.set_shader_parameter("hit_light", _hit_light())
	_ember_material.set_shader_parameter("time", _time)
	_fx_material.set_shader_parameter("time", _time)
	_scenery_material.set_shader_parameter("time", _time)
	if _scenery_changed(light):
		_scenery.queue_redraw()
	_actors.queue_redraw()
	_glow.queue_redraw()
	var ghostly: bool = ghost_type >= 0 or not march_spots.is_empty()
	if ghostly or _ghost_shown:
		_ghost.queue_redraw()
	_ghost_shown = ghostly


## The sails of the mill stand where the rules say, and turn on slowly without a night.
func _turn_sails(delta: float) -> void:
	var terrain: Terrain = sim.terrain if sim != null else _idle_terrain
	_sails.visible = terrain != null and terrain.has_sails
	if not _sails.visible:
		return
	if sim == null:
		terrain.turn_sails(delta)
	_sails.rotation = terrain.sail_angle
	_sails.modulate.a = 1.0 - 0.45 * dawn


## How white a struck nightmare turns. After the last tick nothing is struck any more.
func _hit_light() -> float:
	if sim == null or sim.over:
		return 0.0
	return 0.2 if Juice.no_flash else 0.85


## Lantern position inside this control.
func center() -> Vector2:
	return size * anchor + shake_offset


func to_world(point: Vector2) -> Vector2:
	return (point - size * anchor) / zoom


func to_screen(world: Vector2) -> Vector2:
	return size * anchor + world * zoom


## Zoom that keeps a light of this radius well framed, and the whole way of a boss on screen.
func frame_light(radius: float, with_boss: bool = false) -> void:
	var grown: float = clampf((radius - NightParams.BASE_RADIUS) / 160.0, 0.0, 1.0)
	zoom = lerpf(ZOOM_NEAR, ZOOM_FAR, grown)
	if with_boss:
		zoom = minf(zoom, ZOOM_BOSS)


func clear_effects() -> void:
	_bolts.clear()
	march_spots.clear()
	_posts_shown = 0
	_pulse_age = 2.0
	_surge_age = SURGE_SECONDS
	_turn_age = NightSigns.SECONDS
	for index: int in FX_COUNT:
		_fx_mesh.set_instance_custom_data(index, Color(-1.0, 0.0, 0.0, 0.0))


## Turns the events of the last sim step into effects. Call after every step.
func consume_events(night: NightSim) -> void:
	var kills: PackedFloat32Array = night.ev_kills
	var heavy: bool = kills.size() > 24
	for index: int in range(0, kills.size(), 3):
		var at: Vector2 = Vector2(kills[index], kills[index + 1])
		var type: int = int(kills[index + 2])
		var body: float = EnemyTypes.RADIUS[type]
		# Many at once would add up to one white blot: then only every third one puffs.
		if not heavy or index % 9 == 0:
			spawn_fx(FX_PUFF, at, body * 4.5)
		if not heavy or type >= EnemyTypes.HULK:
			for spark: int in 2 + type:
				spawn_fx(FX_SPARK, at, 9.0 + body * 0.3)
	var towers: NightTowers = night.towers
	for tower: int in towers.ev_shots:
		var from: Vector2 = towers.position(tower)
		match towers.type[tower]:
			TowerTypes.SPARK:
				_bolts.zap(
					from + Vector2(0.0, -14.0), Vector2(towers.aim_x[tower], towers.aim_y[tower])
				)
			TowerTypes.BELL, TowerTypes.HORN:
				_bolts.ring(from, towers.reach(night, tower))
			TowerTypes.LENS:
				spawn_fx(FX_BLAST, Vector2(towers.aim_x[tower], towers.aim_y[tower]), 54.0)
	var jumps: PackedFloat32Array = towers.ev_jumps
	for index: int in range(0, jumps.size(), 4):
		_bolts.zap(
			Vector2(jumps[index], jumps[index + 1]), Vector2(jumps[index + 2], jumps[index + 3])
		)
	_show_tricks(night)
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
	if night.ev_pulse or night.ev_rekindled:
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


## A quad for each of count things. They all lie at zero: the shader moves them.
func _add_mesh(mesh_material: ShaderMaterial, count: int, custom: bool = false) -> MultiMesh:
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


func _update_enemies() -> void:
	var channels: Array[PackedFloat32Array] = [
		sim.e_x, sim.e_y, sim.e_look, sim.e_hit, sim.e_slow, sim.e_turn
	]
	_enemy_material.set_shader_parameter("rows", _enemy_swarm.send(channels))
	_enemy_mesh.visible_instance_count = sim.e_count
	if sim.boss != null:
		_enemy_material.set_shader_parameter("shroud", sim.boss.shroud)


func _update_embers() -> void:
	var embers: NightEmbers = sim.embers
	_ember_mesh.visible_instance_count = embers.count
	if embers.count == 0:
		return
	var channels: Array[PackedFloat32Array] = [
		embers.x, embers.y, embers.age, embers.flight, embers.value
	]
	_ember_material.set_shader_parameter("rows", _ember_swarm.send(channels))


## Stones and reeds are drawn again only when the light on them has changed.
func _scenery_changed(light: float) -> bool:
	var terrain: Terrain = sim.terrain if sim != null else _idle_terrain
	var warmth: float = 0.0
	if terrain != null:
		for index: int in terrain.stones.size():
			warmth += terrain.heat[index] + minf(terrain.shine[index], 2.0) * 10.0
	var now: Vector4i = Vector4i(
		int(light * 0.2), int(dawn * 50.0), int(out_amount * 20.0), int(warmth * 16.0)
	)
	if now == _scenery_look and terrain == _scenery_terrain:
		return false
	_scenery_look = now
	_scenery_terrain = terrain
	return true


func _update_ground(lantern: Vector2, light: float) -> void:
	_ground.set_look(&"rect_size", size)
	_ground.set_look(&"center", lantern)
	_ground.set_look(&"zoom", zoom)
	_ground.set_look(&"light", light)
	_ground.set_look(&"flare", _flare)
	_ground.set_look(&"danger", _danger)
	_ground.set_look(&"dawn", dawn)
	_ground.set_look(&"out_amount", out_amount)
	_ground.set_look(&"pulse_age", _pulse_age)
	_ground.set_look(&"pulse_reach", _pulse_reach)
	_ground.set_look(&"time", _time)


## Dresses the view as a place of the journey.
func show_place(place: int) -> void:
	if _place_set and place == _place:
		return
	_place_set = true
	_place = place
	_idle_terrain = Terrain.new(place, NightSim.SECTORS)
	_ground.show_place(place)


## Posts glide to where they were sent, the rules move them at once.
func _ease_posts(delta: float) -> void:
	if sim == null:
		_posts_shown = 0
		return
	var towers: NightTowers = sim.towers
	for index: int in towers.count:
		var to: Vector2 = towers.position(index)
		if index >= _posts_shown:
			_post_at[index] = to
		else:
			_post_at[index] = _post_at[index].lerp(to, 1.0 - exp(-delta * 13.0))
	_posts_shown = towers.count


func _on_setting_changed(key: StringName) -> void:
	if key == &"light_quality" or key == &"":
		var cheap: bool = Settings.wants_cheap_light()
		if cheap != _ground.lite:
			_ground.set_lite(cheap)


## Distance from the lantern to the edge of the light in a direction.
func edge_at(angle: float) -> float:
	if sim != null:
		return sim.light * sim.shape_at(angle)
	return idle_light


func _age_effects(delta: float) -> void:
	_pulse_age += delta / 0.55
	_surge_age += delta
	_turn_age += delta
	_bolts.step(delta)


func _draw_actors() -> void:
	var pen: Pen = Pen.new(_actors)
	var heat: float = 0.75
	if sim != null:
		heat = 0.35 + 0.65 * sim.flame / maxf(sim.params.flame_max, 1.0)
		var towers: NightTowers = sim.towers
		NightTraces.ice(pen, sim, _post_at)
		for index: int in towers.count:
			if index == held_tower:
				continue
			var at: Vector2 = _post_at[index]
			var aim: Vector2 = Vector2(towers.aim_x[index], towers.aim_y[index]) - at
			var kick: float = clampf(1.0 - towers.since_shot[index] / 0.25, 0.0, 1.0)
			var lit: bool = towers.active[index] == 1
			NightPainter.tower(pen, towers.type[index], at, 1.0, lit, aim, kick)
			if index == hover_tower:
				pen.draw_arc(at, 22.0, 0.0, TAU, 32, Palette.ACCENT_BRIGHT, 2.0, true)
		NightTraces.smoke(pen, sim, _post_at, _time)
		if show_gauges:
			NightPosts.gauges(pen, sim)
	heat *= 1.0 - out_amount
	NightPainter.lantern(pen, Vector2.ZERO, 1.0, _time, heat + _flare * 0.3)
	pen.flush()


func _draw_glow() -> void:
	var pen: Pen = Pen.new(_glow)
	pen.unordered = true
	_paint_glow(pen)
	pen.flush()


func _paint_glow(pen: Pen) -> void:
	var heat: float = 1.0 - out_amount
	var flick: float = 1.0 + 0.05 * sin(_time * 12.0) + 0.04 * sin(_time * 7.1)
	var warm: Color = Color(1.0, 0.62, 0.28, 0.85 * heat)
	NightPainter.glow(pen, Vector2(0.0, -6.0), (64.0 + 34.0 * _flare) * flick, warm)
	NightPainter.glow(pen, Vector2(0.0, -6.0), 26.0 * flick, Color(1.0, 0.9, 0.7, 0.8 * heat))
	if _surge_age < SURGE_SECONDS:
		NightSigns.surge(pen, edge_at(_surge_angle) + 22.0, _surge_angle, _surge_age, SURGE_SECONDS)
	if _turn_age < NightSigns.SECONDS and show_gauges:
		var room: Vector2 = (size * 0.5 - NightSigns.MARGIN) / zoom
		NightSigns.turn(pen, edge_at(_turn_angle) + 62.0, _turn_angle, _turn_age, room)
	if sim == null:
		return
	NightTraces.fires(pen, sim.fires, _time)
	NightPosts.glow(pen, sim, _post_at, held_tower)
	_bolts.draw(pen)
	if sim.boss != null:
		NightPosts.boss(pen, sim.boss, _time)
	if cursor_visible:
		pen.draw_arc(cursor_at, 9.0, 0.0, TAU, 20, Color(1.0, 0.9, 0.7, 0.8), 2.0, true)
		if cursor_reach > 0.0:
			pen.draw_arc(cursor_at, cursor_reach, 0.0, TAU, 40, Color(1.0, 0.7, 0.3, 0.16), 1.5)


func _draw_ghost() -> void:
	var pen: Pen = Pen.new(_ghost)
	_paint_ghost(pen)
	pen.flush()


func _paint_ghost(pen: Pen) -> void:
	if sim != null and not march_spots.is_empty():
		NightPosts.march(pen, sim, march_spots, march_ok)
	elif ghost_type >= 0:
		NightPosts.ghost(pen, ghost_type, ghost_at, ghost_ok, ghost_range)
		if sim == null or not ghost_ok:
			return
		# The neighbours this post would warm.
		for index: int in sim.towers.count:
			var post: Vector2 = _post_at[index]
			if index != held_tower and post.distance_to(ghost_at) <= NightTowers.WARM_REACH:
				NightPosts.thread(pen, ghost_at, post)


## What the place, the oaths and the moth did in this step.
func _show_tricks(night: NightSim) -> void:
	for index: int in night.terrain.ev_kindled:
		var stone: Vector3 = night.terrain.stones[index]
		var at: Vector2 = Vector2(stone.x, stone.y)
		_bolts.ring(at, Terrain.KINDLED_RADIUS)
		for spark: int in 10:
			spawn_fx(FX_SPARK, at + Vector2(0.0, -20.0), 16.0)
	if night.towers.ev_marched:
		for index: int in night.towers.count:
			spawn_fx(FX_PUFF, _post_at[index], 46.0)
	if night.embers.ev_burst:
		_pulse_age = 0.0
		_pulse_reach = night.light * NightEmbers.BURST_REACH
	if night.ev_flashover:
		var way: Vector2 = Vector2.RIGHT.rotated(night.aim_angle)
		for step: int in range(1, 6):
			spawn_fx(FX_BLAST, way * night.light * 0.32 * float(step), 60.0 + 26.0 * float(step))
	if night.boss != null and (night.boss.ev_bare or night.boss.ev_dead):
		for spark: int in 24:
			spawn_fx(FX_SPARK, night.boss.position(), 26.0)
		spawn_fx(FX_PUFF, night.boss.position(), 300.0)


func _draw_place() -> void:
	var terrain: Terrain = sim.terrain if sim != null else _idle_terrain
	if terrain == null:
		return
	var light: float = (sim.light if sim != null else idle_light) * (1.0 - out_amount)
	var pen: Pen = Pen.new(_scenery)
	PlacePainter.draw(pen, terrain, light, _time, dawn, Juice.reduced_motion)
	pen.flush()
