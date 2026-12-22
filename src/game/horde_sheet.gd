class_name HordeSheet
extends Node
## The sheet with every nightmare in every step of its gait, painted once by horde_bake.gdshader
## when a view opens. Two pages: the hide with the distance to its edge, and which way it bends with
## what glows. Where a kind lies on it says horde_sheet.gdshaderinc.

const SHADER: Shader = preload("res://src/game/shaders/horde_bake.gdshader")
const SIZE: Vector2 = Vector2(3072.0, 2112.0)
## Share of SIZE on a small or simple screen: half the memory and a third of the time.
const SMALL: float = 0.625
## Pixels of the screen for a unit of the layout from which on the full sheet pays off.
const FINE_FROM: float = 0.8

var _pages: Array[SubViewport] = []


## Paints the sheet, coarser for the simple look, and hands it to a look of the horde.
func paint(simple: bool) -> void:
	var pixels: float = get_viewport().get_final_transform().get_scale().x
	var density: float = SMALL if simple or pixels < FINE_FROM else 1.0
	if _pages.is_empty():
		for page: int in 2:
			_pages.append(_page(page))
	for page: SubViewport in _pages:
		var wanted: Vector2i = Vector2i(SIZE * density)
		if page.size == wanted:
			continue
		page.size = wanted
		var paper: ColorRect = page.get_child(0)
		paper.size = Vector2(wanted)
		var look: ShaderMaterial = paper.material
		look.set_shader_parameter("density", density)
		page.render_target_update_mode = SubViewport.UPDATE_ONCE


func dress(look: ShaderMaterial) -> void:
	look.set_shader_parameter("hides", _pages[0].get_texture())
	look.set_shader_parameter("bends", _pages[1].get_texture())


func _page(index: int) -> SubViewport:
	var page: SubViewport = SubViewport.new()
	page.disable_3d = true
	page.gui_disable_input = true
	page.transparent_bg = true
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("page", index)
	var paper: ColorRect = ColorRect.new()
	paper.material = look
	page.add_child(paper)
	add_child(page)
	return page
