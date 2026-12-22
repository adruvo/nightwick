class_name ForgedBox
extends StyleBox
## A plate of hammered iron as a style box: cut corners, a lit upper edge, an optional frame with
## rivets and an optional heat that glows from below. Drawn in code, saved in the theme.

const GRAIN_SIZE: int = 128
const INK: Color = Color(0.02, 0.012, 0.03, 0.96)
const BRASS: Color = Color("b98645")

static var _grain: ImageTexture

@export var face: Color = Color("2a2029")
@export var rim: Color = Color("5d4b45")
## Colour of the fire under the plate, its alpha is how hot it is.
@export var heat: Color = Color(1.0, 0.5, 0.15, 0.0)
@export var cut: float = 9.0
## Width of a raised frame around the face, 0 for a plain plate.
@export var frame: float = 0.0
@export var rivets: bool = false
## A pressed plate is lit from below.
@export var sunken: bool = false
## Size of the soft shadow under it.
@export var drop: float = 0.0


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	for ring: int in 4 if drop > 0.0 else 0:
		var wide: float = drop * float(ring + 1) / 4.0
		var under: Rect2 = Rect2(rect.position + Vector2(0.0, drop * 0.3), rect.size).grow(wide)
		_fill(item, under, cut + wide, Color(0, 0, 0, 0.13), Color(0, 0, 0, 0.13))
	_fill(item, rect.grow(2.0), cut + 1.0, INK, INK)
	var top: Color = rim.lightened(0.16)
	var low: Color = rim.darkened(0.55)
	_fill(item, rect, cut, low if sunken else top, top if sunken else low)
	var plate: Rect2 = rect.grow(-2.0)
	if frame > 0.0:
		_fill(item, plate, cut - 1.0, rim.darkened(0.3), rim.darkened(0.62))
		_texture(item, plate.grow(-1.0), 0.8)
		plate = plate.grow(-frame)
		_fill(item, plate.grow(2.0), cut, INK, INK)
		_edge(item, plate.grow(2.0), cut, Color(rim.lightened(0.2), 0.5))
	var light: Color = face.darkened(0.22) if sunken else face.lightened(0.07)
	var dark: Color = face.lightened(0.03) if sunken else face.darkened(0.32)
	_fill(item, plate, cut - 1.0, light, dark)
	if heat.a > 0.0:
		var glow: Rect2 = plate
		glow.position.y += plate.size.y * 0.35
		glow.size.y *= 0.65
		_fill(item, glow, cut - 1.0, Color(heat, 0.0), heat)
	# Hot metal is smooth, only cold iron shows the hammer.
	_texture(item, plate.grow(-1.0), 0.35 if face.get_luminance() > 0.35 else 1.0)
	if rivets and frame > 0.0:
		var inset: float = frame * 0.5 + 2.0 + cut * 0.42
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at: Vector2 = rect.position + corner * rect.size
			_rivet(item, at + (Vector2(0.5, 0.5) - corner) * 2.0 * inset, frame * 0.42)


static func corners(rect: Rect2, by: float) -> PackedVector2Array:
	var c: float = clampf(by, 0.0, minf(rect.size.x, rect.size.y) * 0.45)
	var a: Vector2 = rect.position
	var b: Vector2 = rect.end
	return PackedVector2Array(
		[
			Vector2(a.x + c, a.y),
			Vector2(b.x - c, a.y),
			Vector2(b.x, a.y + c),
			Vector2(b.x, b.y - c),
			Vector2(b.x - c, b.y),
			Vector2(a.x + c, b.y),
			Vector2(a.x, b.y - c),
			Vector2(a.x, a.y + c),
		]
	)


static func _fill(item: RID, rect: Rect2, by: float, top: Color, low: Color) -> void:
	var points: PackedVector2Array = corners(rect, by)
	var colors: PackedColorArray = PackedColorArray()
	for point: Vector2 in points:
		colors.append(top.lerp(low, (point.y - rect.position.y) / maxf(rect.size.y, 1.0)))
	RenderingServer.canvas_item_add_polygon(item, points, colors)


static func _edge(item: RID, rect: Rect2, by: float, color: Color) -> void:
	var points: PackedVector2Array = corners(rect, by)
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([color]), 1.5, true)


static func _texture(item: RID, rect: Rect2, strength: float) -> void:
	if rect.has_area():
		RenderingServer.canvas_item_add_texture_rect(
			item, rect, grain().get_rid(), true, Color(1.0, 1.0, 1.0, strength)
		)


static func _rivet(item: RID, at: Vector2, size: float) -> void:
	RenderingServer.canvas_item_add_circle(item, at + Vector2(0.0, 1.5), size + 1.8, INK, true)
	RenderingServer.canvas_item_add_circle(item, at, size, BRASS.darkened(0.35), true)
	RenderingServer.canvas_item_add_circle(
		item, at - Vector2(size, size) * 0.22, size * 0.6, BRASS.lightened(0.2), true
	)


## Dents and scratches of the hammer: light and dark specks that repeat without a seam.
static func grain() -> ImageTexture:
	if _grain != null:
		return _grain
	var dents: FastNoiseLite = FastNoiseLite.new()
	dents.seed = 3
	dents.frequency = 0.06
	dents.noise_type = FastNoiseLite.TYPE_CELLULAR
	dents.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var dust: FastNoiseLite = FastNoiseLite.new()
	dust.seed = 8
	dust.frequency = 0.35
	var first: PackedByteArray = dents.get_seamless_image(GRAIN_SIZE, GRAIN_SIZE).get_data()
	var second: PackedByteArray = dust.get_seamless_image(GRAIN_SIZE, GRAIN_SIZE).get_data()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(GRAIN_SIZE * GRAIN_SIZE * 2)
	for index: int in GRAIN_SIZE * GRAIN_SIZE:
		var height: float = float(first[index]) / 255.0 - 0.42
		height = height * 0.75 + (float(second[index]) / 255.0 - 0.5) * 0.4
		bytes[index * 2] = 255 if height > 0.0 else 0
		bytes[index * 2 + 1] = int(
			clampf(absf(height) * (0.16 if height > 0.0 else 0.6), 0.0, 1.0) * 255.0
		)
	_grain = ImageTexture.create_from_image(
		Image.create_from_data(GRAIN_SIZE, GRAIN_SIZE, false, Image.FORMAT_LA8, bytes)
	)
	return _grain
