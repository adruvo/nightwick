class_name PictureSheet
extends RefCounted
## The painted signs of the interface: what a node of the ember tree does, the powers, the twists.
## tools\build_pictures.cmd paints them from tools/pictures.gdshader in this order, and the
## landmarks of the places from tools/landmarks.gdshader in the order of Places, and a portrait of
## every nightmare from tools/nightmares.gdshader in the order of EnemyTypes.

const SHEET: Texture2D = preload("res://assets/pictures/signs.png")
const CELLS: Vector2i = Vector2i(8, 5)
const LANDS: Texture2D = preload("res://assets/pictures/landmarks.png")
const LAND_CELLS: Vector2i = Vector2i(4, 2)
const NIGHTMARES: Texture2D = preload("res://assets/pictures/nightmares.png")
const NIGHTMARE_CELLS: Vector2i = Vector2i(4, 5)
## Where the ground of a landmark is, as a share of its height from the middle.
const LAND_FOOT: float = 0.32
const NAMES: PackedStringArray = [
	"flame",
	"dawn",
	"glass",
	"pulse",
	"oil",
	"ember",
	"horde",
	"slot",
	"damage",
	"rate",
	"range",
	"march",
	"eye",
	"wind",
	"gloom",
	"fronts",
	"candle",
	"rooted",
	"wake",
	"deep",
	"still",
	"well",
	"restless",
	"eclipse",
	"hungry",
	"tides",
	"spark",
	"bell",
	"beam",
	"mortar",
	"lens",
	"horn",
	"torch",
	"wire",
	"mirror",
	"rim",
	"soot",
	"glove",
	"whistle",
	"fuse"
]


static func has(sign_name: String) -> bool:
	return NAMES.has(sign_name)


## Draws a sign centred on at, side long. tint darkens it, white leaves it as it was painted.
static func draw(pen: Pen, sign_name: String, at: Vector2, side: float, tint: Color) -> void:
	var index: int = NAMES.find(sign_name)
	if index < 0:
		NightPainter.icon(pen, sign_name, at, side, tint)
		return
	_cell(
		pen, SHEET, CELLS, index, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), tint
	)


## Draws the landmark of a place, side long, its ground at foot.
static func draw_land(pen: Pen, place: int, foot: Vector2, side: float, tint: Color) -> void:
	var corner: Vector2 = foot - Vector2(side * 0.5, side * (0.5 + LAND_FOOT))
	_cell(pen, LANDS, LAND_CELLS, place, Rect2(corner, Vector2(side, side)), tint)


## Draws the portrait of a nightmare centred on at, side long.
static func draw_nightmare(pen: Pen, kind: int, at: Vector2, side: float, tint: Color) -> void:
	var to: Rect2 = Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side))
	_cell(pen, NIGHTMARES, NIGHTMARE_CELLS, kind, to, tint)


static func _cell(
	pen: Pen, sheet: Texture2D, cells: Vector2i, index: int, to: Rect2, tint: Color
) -> void:
	var cell: Vector2 = sheet.get_size() / Vector2(cells)
	@warning_ignore("integer_division")
	var from: Vector2 = Vector2(index % cells.x, index / cells.x) * cell
	pen.draw_texture_part(sheet, to, Rect2(from, cell), tint)
