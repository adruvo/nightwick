class_name DawnBirds
extends Node2D
## Birds that cross the morning once the night is burnt away, with their shadows on the ground.
## Gulls over ice and sea, swallows over the land.

const FLOCK: int = 11
const FROM_DAWN: float = 0.42
const SPEED: float = 330.0
const LIGHT_BIRD: Color = Color("fdf6ea")
const DARK_BIRD: Color = Color("2b2136")
const SHADE: Color = Color(0.05, 0.03, 0.12, 0.3)

var _sun: Vector2 = Vector2.UP
var _pale: bool = false
var _gone: float = 0.0
var _dawn: float = 0.0
var _room: Vector2 = Vector2.ZERO
var _zoom: float = 1.0


func _ready() -> void:
	draw.connect(_paint)


func show_place(place: int) -> void:
	_sun = PlacePainter.sun_at(place)
	_pale = place in [Places.ICE, Places.LIGHTHOUSE, Places.FEN]


## room is the size of the picture. They come when dawn is far enough and fly on while it lasts.
func fly(delta: float, dawn: float, room: Vector2, zoom: float) -> void:
	visible = dawn > FROM_DAWN
	if not visible:
		_gone = 0.0
		return
	_dawn = dawn
	_room = room
	_zoom = zoom
	if not Juice.reduced_motion:
		_gone += delta
	queue_redraw()


func _paint() -> void:
	var pen: Pen = Pen.new(self)
	# They fly towards the sun and a little across.
	var way: Vector2 = Vector2(1.0 if _sun.x >= 0.0 else -1.0, -0.22).normalized()
	var length: float = _room.x + 620.0
	var seen: float = smoothstep(FROM_DAWN, FROM_DAWN + 0.15, _dawn)
	for index: int in FLOCK:
		var row: float = float(index)
		# Two arms of a loose wedge.
		var arm: float = -1.0 if index % 2 == 0 else 1.0
		var behind: float = 30.0 + 44.0 * ceilf(row * 0.5) + 13.0 * sin(row * 2.7)
		var along: float = fposmod(_gone * SPEED * (0.96 + 0.02 * (index % 3)) - behind, length)
		var from: Vector2 = Vector2(_room.x * 0.5 - way.x * length * 0.5, _room.y * 0.52)
		var at: Vector2 = from + way * along
		at += way.orthogonal() * arm * behind * 0.42 + Vector2(0.0, 9.0 * sin(_gone * 1.3 + row))
		var beat: float = sin(_gone * (7.0 + 0.4 * row) + row * 1.9)
		var size: float = (11.0 + 2.5 * sin(row * 5.1)) * _zoom
		_bird(pen, at - _sun * 95.0 * _zoom, way, beat, size, Color(SHADE, SHADE.a * seen))
		_bird(pen, at, way, beat, size, Color(LIGHT_BIRD if _pale else DARK_BIRD, seen))
	pen.flush()


## Two bent wings and a body. beat lifts the wings.
static func _bird(
	pen: Pen, at: Vector2, way: Vector2, beat: float, size: float, color: Color
) -> void:
	var side: Vector2 = way.orthogonal()
	pen.draw_line(at - way * size * 0.5, at + way * size * 0.5, color, size * 0.24, true)
	for turn: float in [-1.0, 1.0]:
		var joint: Vector2 = at + side * turn * size * (0.62 + 0.1 * beat) + way * size * 0.24
		var tip: Vector2 = at + side * turn * size * (1.35 - 0.25 * absf(beat)) - way * size * 0.3
		joint.y -= size * 0.3 * beat
		tip.y -= size * 0.55 * beat
		pen.draw_colored_polygon(
			PackedVector2Array(
				[
					at + way * size * 0.22,
					joint,
					tip,
					joint - way * size * 0.3,
					at - way * size * 0.2
				]
			),
			color
		)
