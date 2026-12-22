class_name JourneyMap
extends Control
## The land behind the places of the journey: painted once by journey_map.gdshader, with the
## weather of every place, the lamps along the road and the keeper who walks to the chosen place.

const SHADER: Shader = preload("res://src/game/shaders/journey_map.gdshader")
## Steps of the road, one less than the shader holds points.
const STEPS: int = 96
## The road runs in front of a landmark.
const FRONT: float = 88.0
## Only the bridge carries it on its back.
const ON_BRIDGE: float = -14.0
const WALK: float = 300.0
const KEEPER: float = 0.62

var progress: Progress
## Places behind the gate of the demo stay in the fog.
var open_places: PackedByteArray = PackedByteArray()

var _paper: SubViewport = SubViewport.new()
var _ink: ColorRect = ColorRect.new()
var _look: ShaderMaterial = ShaderMaterial.new()
var _picture: TextureRect = TextureRect.new()
var _above: Control = Control.new()
var _keeper: KeeperFigure = KeeperFigure.new()
var _points: PackedVector2Array = PackedVector2Array()
var _length: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _room: Vector2 = Vector2.ZERO
var _time: float = 0.0
## Where the keeper is and wants to be, as steps of the road. Below 0 it was not placed yet.
var _at: float = -1.0
var _wanted: float = 0.0
var _goal: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = SHADER
	_ink.material = _look
	_paper.disable_3d = true
	_paper.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_paper.add_child(_ink)
	add_child(_paper)
	_picture.texture = _paper.get_texture()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	_above.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_above.draw.connect(_draw_above)
	add_child(_above)
	_keeper.scale = Vector2(KEEPER, KEEPER)
	# In front of the landmarks, which are drawn by the buttons over this map.
	_keeper.z_index = 1
	_above.add_child(_keeper)


## origin and room are the part of this control where the places are.
func lay_out(origin: Vector2, room: Vector2) -> void:
	_origin = origin
	_room = room
	_above.position = origin
	_points = road_points(room)
	_length = 1.0
	for index: int in STEPS:
		_length += _points[index].distance_to(_points[index + 1])
	var stops: PackedVector2Array = PackedVector2Array()
	var states: PackedFloat32Array = PackedFloat32Array()
	var walked: float = 0.0
	for place: int in Places.COUNT:
		stops.append(Places.MAP_AT[place] * room)
		var state: float = 0.0
		if open_places[place] == 1:
			state = 2.0 if progress.place_dawn[place] == 1 else 1.0
			walked = step_of(place)
		states.append(state)
	var shown: Dictionary[String, Variant] = {
		"area": size,
		"origin": origin,
		"room": room,
		"stops": stops,
		"states": states,
		"road": _points,
		"walked": walked,
		"risen": float(progress.place_dawn.count(1)) / float(Places.COUNT),
		"soft": 0.7,
	}
	for key: String in shown:
		_look.set_shader_parameter(key, shown[key])
	# As fine as the window, but never more than a phone can hold with ease.
	var fine: float = clampf(get_viewport_transform().get_scale().x, 0.5, 1.5)
	_paper.size = Vector2i((size * fine).ceil())
	_ink.size = Vector2(_paper.size)
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	var walking: bool = is_walking()
	_wanted = step_of(_goal)
	if _at < 0.0:
		_at = step_of(progress.place)
	elif not walking:
		_at = _wanted
	_place_keeper(0.0)
	_above.queue_redraw()


## The keeper sets out for a place, from where the last night was.
func walk_to(place: int) -> void:
	_goal = place
	if _points.is_empty():
		return
	_wanted = step_of(place)
	if Juice.reduced_motion:
		_at = _wanted
	_place_keeper(0.0)


func keeper_at() -> Vector2:
	return _keeper.position


func is_walking() -> bool:
	return absf(_at - _wanted) > 0.01


func step(delta: float) -> void:
	var before: float = _at
	_at = move_toward(_at, _wanted, WALK * delta * float(STEPS) / _length)
	if not Juice.reduced_motion:
		_time += delta
		_above.queue_redraw()
	_keeper.walks = move_toward(_keeper.walks, 1.0 if before != _at else 0.0, delta * 5.0)
	if before != _at:
		_keeper.looks = _road_at(_at + signf(_wanted - _at)) - _road_at(_at)
	_place_keeper(delta)


## The step of the road in front of a place.
func step_of(place: int) -> float:
	var stop: Vector2 = Places.MAP_AT[place] * _room + _front(place)
	var best: int = 0
	for index: int in _points.size():
		if _points[index].distance_squared_to(stop) < _points[best].distance_squared_to(stop):
			best = index
	return float(best)


## The road runs through all places and on towards the morning.
static func road_points(room: Vector2) -> PackedVector2Array:
	var curve: Curve2D = Curve2D.new()
	var bend: Vector2 = Vector2(room.x * 0.062, 0.0)
	curve.add_point(Vector2(-160.0, room.y * 0.95), Vector2.ZERO, bend)
	for place: int in Places.COUNT:
		curve.add_point(Places.MAP_AT[place] * room + _front(place), -bend, bend)
	var beyond: Vector2 = Vector2(room.x + 420.0, room.y * 0.17)
	curve.add_point(beyond, Vector2(-200.0, 160.0), Vector2.ZERO)
	var points: PackedVector2Array = PackedVector2Array()
	var length: float = curve.get_baked_length()
	for index: int in STEPS + 1:
		points.append(curve.sample_baked(length * float(index) / float(STEPS), true))
	return points


static func _front(place: int) -> Vector2:
	return Vector2(0.0, ON_BRIDGE if place == Places.BRIDGE else FRONT)


func _road_at(at: float) -> Vector2:
	var index: int = clampi(floori(at), 0, _points.size() - 2)
	return _points[index].lerp(_points[index + 1], clampf(at - float(index), 0.0, 1.0))


func _place_keeper(delta: float) -> void:
	if _points.is_empty():
		return
	_keeper.position = _road_at(_at) + Vector2(0.0, -12.0)
	_keeper.step(delta, _time, KEEPER * get_viewport_transform().get_scale().x)


func _draw_above() -> void:
	if _points.is_empty():
		return
	var pen: Pen = Pen.new(_above)
	_draw_lamps(pen)
	pen.draw_set_transform(_keeper.position + Vector2(0.0, 14.0), 0.0, Vector2(1.0, 0.45))
	pen.draw_circle(Vector2.ZERO, 26.0, Color(0.02, 0.01, 0.04, 0.5), true, -1.0, true)
	pen.draw_set_transform(Vector2.ZERO)
	NightPainter.glow(
		pen, _keeper.position + Vector2(8.0, -30.0), 150.0, Color(Palette.EMBER, 0.42)
	)
	pen.flush()


## Lamp posts along the road, burning as far as the player has come.
func _draw_lamps(pen: Pen) -> void:
	var reached: float = 0.0
	for place: int in Places.COUNT:
		if open_places[place] == 1:
			reached = step_of(place)
	for index: int in range(4, _points.size() - 8, 4):
		var way: Vector2 = (_points[index + 1] - _points[index - 1]).normalized()
		var side: float = 1.0 if index % 8 == 0 else -1.0
		var foot: Vector2 = _points[index] + way.orthogonal() * 31.0 * side
		if _is_taken(foot):
			continue
		var top: Vector2 = foot + Vector2(0.0, -34.0)
		pen.draw_line(foot, top, JourneyPainter.INK, 7.0, true)
		pen.draw_line(foot, top, Color("6b4a32"), 3.6, true)
		var lit: bool = float(index) <= reached
		if lit:
			var beat: float = 0.92 + 0.08 * sin(_time * 5.0 + float(index) * 1.7)
			NightPainter.glow(pen, top, 62.0 * beat, Color(Palette.EMBER, 0.6))
		pen.draw_circle(top, 7.5, JourneyPainter.INK, true, -1.0, true)
		pen.draw_circle(
			top, 5.2, Palette.ACCENT_BRIGHT if lit else Color("3b3550"), true, -1.0, true
		)


func _is_taken(at: Vector2) -> bool:
	for place: int in Places.COUNT:
		var off: Vector2 = at - Places.MAP_AT[place] * _room
		if absf(off.x) < 118.0 and off.y > -120.0 and off.y < 70.0:
			return true
	return false
