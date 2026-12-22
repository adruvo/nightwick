extends SceneTree
## Paints the signs of the ember tree, the powers and the twists (tools/pictures.gdshader), the
## landmarks of the road (tools/landmarks.gdshader) and the portraits of the nightmares
## (tools/nightmares.gdshader) into assets/pictures. Needs a real window
## (it renders): tools\build_pictures.cmd
## The output is a source file: change the shader, build again and commit both.

const SIGNS: Shader = preload("res://tools/pictures.gdshader")
const LANDS: Shader = preload("res://tools/landmarks.gdshader")
const NIGHTMARES: Shader = preload("res://tools/nightmares.gdshader")
const OUT: String = "res://assets/pictures/"
## Every cell is painted larger and made smaller, so its lines are smooth.
const FINER: int = 2

var _frame: int = 0
var _signs: SubViewport
var _lands: SubViewport
var _nightmares: SubViewport


func _init() -> void:
	_signs = _paper(SIGNS, Vector2i(8, 5), 192, 66.0)
	_lands = _paper(LANDS, Vector2i(4, 2), 384, 140.0)
	_nightmares = _paper(NIGHTMARES, Vector2i(4, 4), 192, 2.12)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 8:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_signs, "signs")
	_save(_lands, "landmarks")
	_save(_nightmares, "nightmares")
	return true


## units is how many units of the shader a cell is wide.
func _paper(art: Shader, cells: Vector2i, cell: int, units: float) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = cells * cell * FINER
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = art
	look.set_shader_parameter("cells", Vector2(cells))
	look.set_shader_parameter("soft", 0.7 * units / float(cell * FINER))
	var paper: ColorRect = ColorRect.new()
	paper.size = Vector2(viewport.size)
	paper.material = look
	viewport.add_child(paper)
	root.add_child(viewport)
	return viewport


func _save(viewport: SubViewport, file_name: String) -> void:
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	@warning_ignore("integer_division")
	image.resize(image.get_width() / FINER, image.get_height() / FINER, Image.INTERPOLATE_LANCZOS)
	var error: Error = image.save_png(OUT + file_name + ".png")
	print("%s.png: %s" % [file_name, error_string(error)])
