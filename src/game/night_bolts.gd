class_name NightBolts
extends RefCounted
## Short lines and rings of a night: sparks that leap, the toll of a bell, kindled stones.
## Filled by NightView from sim events, drawn on its additive layer.

const ZAP_SECONDS: float = 0.1
const RING_SECONDS: float = 0.5
const MAX_ZAPS: int = 60

var _from: PackedVector2Array = PackedVector2Array()
var _to: PackedVector2Array = PackedVector2Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _rings: Array[Vector3] = []
var _reach: PackedFloat32Array = PackedFloat32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func zap(from: Vector2, to: Vector2) -> void:
	if _age.size() >= MAX_ZAPS:
		return
	_from.append(from)
	_to.append(to)
	_age.append(0.0)


func ring(at: Vector2, reach: float) -> void:
	_rings.append(Vector3(at.x, at.y, 0.0))
	_reach.append(reach)


func clear() -> void:
	_from.clear()
	_to.clear()
	_age.clear()
	_rings.clear()
	_reach.clear()


func step(delta: float) -> void:
	var index: int = _age.size() - 1
	while index >= 0:
		_age[index] += delta
		if _age[index] >= ZAP_SECONDS:
			_age.remove_at(index)
			_from.remove_at(index)
			_to.remove_at(index)
		index -= 1
	index = _rings.size() - 1
	while index >= 0:
		_rings[index].z += delta / RING_SECONDS
		if _rings[index].z >= 1.0:
			_rings.remove_at(index)
			_reach.remove_at(index)
		index -= 1


func draw(ci: CanvasItem) -> void:
	for index: int in _age.size():
		_draw_zap(ci, _from[index], _to[index], 1.0 - _age[index] / ZAP_SECONDS)
	for index: int in _rings.size():
		var toll: Vector3 = _rings[index]
		var faded: Color = Color(1.0, 0.85, 0.55, (1.0 - toll.z) * 0.5)
		var radius: float = _reach[index] * (0.2 + 0.8 * sqrt(toll.z))
		ci.draw_arc(Vector2(toll.x, toll.y), radius, 0.0, TAU, 48, faded, 3.0, true)


func _draw_zap(ci: CanvasItem, from: Vector2, to: Vector2, strength: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([from])
	var side: Vector2 = (to - from).orthogonal().normalized()
	for step_at: int in [1, 2, 3]:
		var jitter: float = _rng.randf_range(-7.0, 7.0)
		points.append(from.lerp(to, float(step_at) / 4.0) + side * jitter)
	points.append(to)
	ci.draw_polyline(points, Color(1.0, 0.6, 0.25, 0.5 * strength), 5.0)
	ci.draw_polyline(points, Color(1.0, 0.95, 0.8, strength), 1.8)
	NightPainter.glow(ci, to, 12.0, Color(1.0, 0.85, 0.6, strength))
