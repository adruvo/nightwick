extends RefCounted
## The picture on the app icon: a candle flame among eyes in the dark.
## tools/build_icon.gd turns it into files. Keep the subject inside the middle 60 percent
## of the layer: launchers cut the rest away.


func background(size: int) -> Node:
	var rect: TextureRect = TextureRect.new()
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color("4a2f6b"))
	gradient.set_color(1, Color("08060f"))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 512
	texture.height = 512
	rect.texture = texture
	rect.size = Vector2(size, size)
	return rect


func foreground(size: int) -> Node:
	var art: Control = Control.new()
	art.size = Vector2(size, size)
	art.draw.connect(_draw_art.bind(art, float(size)))
	return art


static func _draw_art(art: Control, size: float) -> void:
	art.draw_set_transform(Vector2(size, size) * 0.5, 0.0, Vector2(size, size))
	for ring: int in 6:
		var glow: Color = Color(Palette.ACCENT, 0.05)
		art.draw_circle(Vector2(0.0, -0.07), 0.3 - 0.035 * ring, glow)
	for eyes: Vector2 in [Vector2(-0.21, -0.05), Vector2(0.21, 0.02), Vector2(-0.2, 0.15)]:
		for side: float in [-1.0, 1.0]:
			art.draw_circle(eyes + Vector2(side * 0.021, 0.0), 0.013, Palette.NIGHT)
	art.draw_rect(Rect2(-0.072, 0.06, 0.144, 0.19), Palette.TEXT)
	art.draw_rect(Rect2(0.03, 0.06, 0.042, 0.19), Palette.TEXT.darkened(0.18))
	art.draw_line(Vector2(0.0, 0.0), Vector2(0.0, 0.05), Palette.IRON, 0.014)
	_flame(art, Vector2(0.0, 0.02), 1.0, Palette.EMBER)
	_flame(art, Vector2(0.0, 0.012), 0.72, Palette.ACCENT)
	_flame(art, Vector2(0.0, 0.004), 0.42, Palette.TEXT)


## A drop standing on its round end.
static func _flame(art: Control, foot: Vector2, scale: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 64:
		var turn: float = TAU * step / 64.0
		var wide: float = sin(turn) * pow(sin(turn * 0.5), 1.4) * 0.105
		points.append(foot + Vector2(wide, -0.14 - cos(turn) * 0.14) * scale)
	art.draw_colored_polygon(points, color)
