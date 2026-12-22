extends RefCounted
## The picture on the app icon: the keeper with the lantern, see icon_art.gdshader.
## tools/build_icon.gd turns it into files. Keep the subject inside the middle 60 percent
## of the layer: launchers cut the rest away.

const ART: Shader = preload("res://tools/icon_art.gdshader")


func background(size: int) -> Node:
	var rect: TextureRect = TextureRect.new()
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color("8a4a3a"))
	gradient.add_point(0.35, Color("5a2f5e"))
	gradient.set_color(2, Color("150d2a"))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.34, 0.56)
	texture.fill_to = Vector2(0.34, 1.05)
	texture.width = 512
	texture.height = 512
	rect.texture = texture
	rect.size = Vector2(size, size)
	return rect


func foreground(size: int) -> Node:
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = ART
	look.set_shader_parameter("soft", 0.7 * 100.0 / float(size))
	var art: ColorRect = ColorRect.new()
	art.size = Vector2(size, size)
	art.material = look
	return art
