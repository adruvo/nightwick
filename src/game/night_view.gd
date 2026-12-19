class_name NightView
extends Control
## Draws a night: lit ground, nightmares and embers as MultiMeshes, towers, the lantern
## and short effects. It only reads the sim. Without a sim it shows a quiet lantern.

## The Night Itself broke apart at this place of the world, see NightFall.
signal night_broke(at: Vector2)

const ENEMY_SHADER: Shader = preload("res://src/game/shaders/enemies.gdshader")
const EMBER_SHADER: Shader = preload("res://src/game/shaders/embers.gdshader")
const SCENERY_SHADER: Shader = preload("res://src/game/shaders/scenery.gdshader")
const FX_SHADER: Shader = preload("res://src/game/shaders/fx.gdshader")
## Posts are drawn larger than their rules: they are the pieces of the player.
const POST_SCALE: float = 1.3
## The keeper stands inside the ring of the gauges.
const KEEPER_SCALE: float = 0.85
const ZOOM_NEAR: float = 1.5
const ZOOM_FAR: float = 1.15
const ZOOM_BOSS: float = 1.2
## Height of the window the zooms are made for, a lower one shows everything smaller.
const FULL_HEIGHT: float = 1080.0
## Passes of the enemy shader: the crowd, the dangers over it, the bosses on top.
const ENEMY_LAYERS: int = 3
## Nightmares at which the horde starts to count as a crowd, and at which it is a great one.
const CROWD_FROM: float = 150.0
const CROWD_FULL: float = 700.0

## Share of the dawn from which on nothing burns on the field any more.
const BURNS_UNTIL: float = 0.6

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
## The part of the control the night is seen in: the window in the frame of the HUD.
var field: Rect2 = Rect2()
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
## The posts fade away in the morning at the end of the road: 0 stands, 1 is gone.
var posts_rest: float = 0.0

var _time: float = 0.0
var _world: Node2D
var _ground: GroundLayer
var _place: int = Places.NONE
var _place_set: bool = false
var _idle_terrain: Terrain
var _enemy_mesh: MultiMesh
## One per layer. They share the mesh and the texture.
var _enemy_looks: Array[ShaderMaterial] = []
var _crowd: float = 0.0
var _ember_mesh: MultiMesh
var _ember_material: ShaderMaterial
var _fx_material: ShaderMaterial
var _scenery: Node2D
var _sails: MillSails
var _actors: Node2D
var _glow: Node2D
## Light behind the bosses, drawn under the nightmares so a boss stands dark against it.
var _aura: Node2D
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
var _effects: NightEffects
var _flare: float = 0.0
var _danger: float = 0.0
var _post_at: PackedVector2Array = PackedVector2Array()
var _posts_shown: int = 0
var _fall: NightFall


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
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
	_aura = _add_layer(_draw_aura, true)
	for layer: int in ENEMY_LAYERS:
		var look: ShaderMaterial = _shader_material(ENEMY_SHADER)
		look.set_shader_parameter("swarm", _enemy_swarm.texture)
		look.set_shader_parameter("layer", layer)
		_enemy_looks.append(look)
		if layer == 0:
			_enemy_mesh = _add_mesh(look, NightSim.MAX_ENEMIES)
		else:
			_show_mesh(_enemy_mesh, look)
	_fall = NightFall.new()
	_fall.burst.connect(_on_night_burst)
	_world.add_child(_fall)
	_actors = _add_layer(_draw_actors, false)
	_ghost = _add_layer(_draw_ghost, false)
	_ghost.modulate = Color(1.0, 1.0, 1.0, 0.7)
	_glow = _add_layer(_draw_glow, true)
	_fx_material = _shader_material(FX_SHADER)
	_effects = NightEffects.new(_add_mesh(_fx_material, NightEffects.COUNT, true))
	_texts = Control.new()
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	_text_pool = ObjectPool.new(_create_text, _reset_text, 48)


func _process(delta: float) -> void:
	_time += delta
	_effects.step(delta)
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
	_light_enemies(delta, light * (1.0 - out_amount))
	_ember_material.set_shader_parameter("time", _time)
	_fx_material.set_shader_parameter("time", _time)
	_scenery_material.set_shader_parameter("time", _time)
	if _scenery_changed(light):
		_scenery.queue_redraw()
	_actors.queue_redraw()
	_glow.queue_redraw()
	_aura.queue_redraw()
	var ghostly: bool = ghost_type >= 0 or not march_spots.is_empty()
	if ghostly or _ghost_shown:
		_ghost.queue_redraw()
	_ghost_shown = ghostly


func _light_enemies(delta: float, light: float) -> void:
	var many: float = float(sim.e_count) if sim != null else 0.0
	var goal: float = clampf((many - CROWD_FROM) / (CROWD_FULL - CROWD_FROM), 0.0, 1.0)
	_crowd = move_toward(_crowd, goal, delta * 2.5)
	_fx_material.set_shader_parameter("crowd", _crowd)
	for look: ShaderMaterial in _enemy_looks:
		look.set_shader_parameter("light", light)
		look.set_shader_parameter("shape", _ground.shape())
		look.set_shader_parameter("lamps", _ground.lamps())
		look.set_shader_parameter("lamp_count", _ground.lamp_count())
		look.set_shader_parameter("far_fade", sim.spawn_radius if sim != null else 780.0)
		look.set_shader_parameter("time", _time)
		look.set_shader_parameter("dawn", dawn)
		look.set_shader_parameter("hit_light", _hit_light())
		look.set_shader_parameter("crowd", _crowd)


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


## Moves the whole picture. A bright ground that slides by flickers, so with the no flash
## setting it is simply there and FlashGuard blends it in.
func slide_to(place: Vector2, seconds: float) -> void:
	if Juice.no_flash or Juice.reduced_motion:
		anchor = place
		return
	create_tween().tween_property(self, "anchor", place, seconds).set_trans(Tween.TRANS_CUBIC)


## Puts the lantern into the middle of the window the night is played in.
func show_through(window: Rect2) -> void:
	field = window
	anchor = window.get_center() / size.max(Vector2.ONE)


## Zoom that keeps a light of this radius well framed, and the whole way of a boss on screen.
func frame_light(radius: float, with_boss: bool = false) -> void:
	var grown: float = clampf((radius - NightParams.BASE_RADIUS) / 160.0, 0.0, 1.0)
	zoom = lerpf(ZOOM_NEAR, ZOOM_FAR, grown)
	if with_boss:
		zoom = minf(zoom, ZOOM_BOSS)
	if field.has_area():
		zoom *= minf(field.size.y / FULL_HEIGHT, 1.0)


func clear_effects() -> void:
	_effects.clear()
	_fall.stop()
	march_spots.clear()
	_posts_shown = 0


## Turns the events of the last sim step into effects. Call after every step.
func consume_events(night: NightSim) -> void:
	_effects.consume(night, _post_at)
	if night.boss is VastBoss and night.boss.ev_dead:
		_fall.start(night.boss.position())


## True while the Night Itself is still breaking apart.
func night_falling() -> bool:
	return _fall.is_playing()


func _on_night_burst(at: Vector2) -> void:
	_effects.boss_burst(at, 1.6)
	night_broke.emit(at)


func spawn_fx(kind: int, at: Vector2, fx_size: float) -> void:
	_effects.spawn(kind, at, fx_size)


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
	_show_mesh(mesh, mesh_material)
	return mesh


func _show_mesh(mesh: MultiMesh, mesh_material: ShaderMaterial) -> void:
	var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
	node.multimesh = mesh
	node.material = mesh_material
	_world.add_child(node)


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
	var rows: int = _enemy_swarm.send(channels)
	for look: ShaderMaterial in _enemy_looks:
		look.set_shader_parameter("rows", rows)
		look.set_shader_parameter("count", sim.e_count)
	var boss: NightBoss = sim.boss
	if boss != null:
		# Only the boss layer draws it: the others never read these.
		var top: ShaderMaterial = _enemy_looks[_enemy_looks.size() - 1]
		top.set_shader_parameter("shroud", boss.shroud)
		top.set_shader_parameter("boss_mood", int(boss.mood))
		top.set_shader_parameter("boss_warn", 1.0 if boss.is_diving_soon() else 0.0)
		top.set_shader_parameter("boss_hp", boss.hp / maxf(boss.hp_max, 1.0))
		top.set_shader_parameter("boss_stolen", 1.0 if boss.stolen > 0.0 else 0.0)
	_enemy_mesh.visible_instance_count = sim.e_count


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
	_ground.set_look(&"pulse_age", _effects.pulse_age)
	_ground.set_look(&"pulse_reach", _effects.pulse_reach)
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


func _draw_actors() -> void:
	var pen: Pen = Pen.new(_actors)
	var heat: float = 0.75
	var ground: Terrain = sim.terrain if sim != null else _idle_terrain
	if ground != null:
		var light: float = sim.light if sim != null else idle_light
		NightTraces.waymarks(pen, ground, _ground.walked(), light, dawn)
		NightTraces.lens(pen, ground, dawn)
	if sim != null:
		heat = 0.35 + 0.65 * sim.flame / maxf(sim.params.flame_max, 1.0)
	if sim != null and posts_rest < 1.0:
		var start: int = pen.mark()
		var towers: NightTowers = sim.towers
		NightTraces.ice(pen, sim, _post_at)
		for index: int in towers.count:
			if index == held_tower:
				continue
			var at: Vector2 = _post_at[index]
			var aim: Vector2 = Vector2(towers.aim_x[index], towers.aim_y[index]) - at
			var kick: float = clampf(1.0 - towers.since_shot[index] / 0.25, 0.0, 1.0)
			var lit: bool = towers.active[index] == 1
			NightPainter.tower(pen, towers.type[index], at, POST_SCALE, lit, aim, kick)
			if index == hover_tower:
				pen.draw_arc(at, 28.0, 0.0, TAU, 32, Palette.ACCENT_BRIGHT, 2.5, true)
		NightTraces.smoke(pen, sim, _post_at, _time)
		NightPosts.threads(pen, sim, _post_at, _time)
		if show_gauges:
			NightPosts.gauges(pen, sim)
		if posts_rest > 0.0:
			pen.fade_from(start, 1.0 - posts_rest)
	heat *= 1.0 - out_amount
	NightPainter.keeper(pen, Vector2.ZERO, KEEPER_SCALE, _time, heat)
	NightPainter.lantern(pen, Vector2.ZERO, 1.0, _time, heat + _flare * 0.3)
	NightPainter.keeper_hand(pen, Vector2.ZERO, 1.0, heat)
	pen.flush()


func _draw_aura() -> void:
	if sim == null or sim.boss == null or dawn > BURNS_UNTIL:
		return
	var pen: Pen = Pen.new(_aura)
	pen.unordered = true
	NightPosts.boss_aura(pen, sim.boss, _time)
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
	if _effects.surge_age < NightEffects.SURGE_SECONDS:
		NightSigns.surge(
			pen,
			edge_at(_effects.surge_angle) + 22.0,
			_effects.surge_angle,
			_effects.surge_age,
			NightEffects.SURGE_SECONDS
		)
	if _effects.turn_age < NightSigns.SECONDS and show_gauges:
		var room: Vector2 = (
			((field.size if field.has_area() else size) * 0.5 - NightSigns.MARGIN) / zoom
		)
		NightSigns.turn(
			pen, edge_at(_effects.turn_angle) + 62.0, _effects.turn_angle, _effects.turn_age, room
		)
	if sim == null or dawn > BURNS_UNTIL:
		# Daylight: the fires are out and the posts rest.
		return
	NightTraces.fires(pen, sim.fires, _time)
	NightPosts.glow(pen, sim, _post_at, held_tower)
	_effects.bolts.draw(pen)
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


func _draw_place() -> void:
	var terrain: Terrain = sim.terrain if sim != null else _idle_terrain
	if terrain == null:
		return
	var light: float = (sim.light if sim != null else idle_light) * (1.0 - out_amount)
	var pen: Pen = Pen.new(_scenery)
	PlacePainter.draw(pen, terrain, light, _time, dawn, Juice.reduced_motion)
	pen.flush()
