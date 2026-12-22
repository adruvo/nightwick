class_name NodePicture
extends Control
## What the words of the tree card leave free: a large picture of the chosen node (a post as it
## stands in the night, else its painted sign) and under it who comes in the next night. Draws only
## what has room.

const LARGEST: float = 210.0
const SMALLEST: float = 96.0
const FACE: float = 52.0
const GAP: float = 10.0
## Room of the row of faces with its caption.
const STRIP: float = 82.0

var _sign: String = ""
var _kinds: PackedInt32Array = PackedInt32Array()
var _met: int = 0
var _post: ColorRect = ColorRect.new()
var _look: ShaderMaterial = ShaderMaterial.new()
var _caption: Label


func _init() -> void:
	name = "Picture"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_look.shader = HudButton.POST_SHADER
	_look.set_shader_parameter("beat", 0.4)
	_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post.material = _look
	add_child(_post)
	_caption = UiText.key(self, &"SectionLabel", "TREE_TONIGHT")
	_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	resized.connect(_lay_out)


## The kinds of the next night: what the player has not met first, then what is rare.
static func tonight(progress: Progress) -> PackedInt32Array:
	var last: bool = progress.is_last_night()
	var depth: int = Places.BASE_DEPTH[progress.place] + progress.depth
	if last or progress.is_finished():
		depth = Places.LAST_DEPTH[progress.place]
	var kinds: PackedInt32Array = PackedInt32Array()
	var boss: int = NightGuests.boss_of(progress, progress.place)
	if boss != EnemyTypes.NONE and (last or progress.is_finished()):
		kinds.append(boss)
	var known: PackedInt32Array = PackedInt32Array()
	for at: int in range(depth, -1, -1):
		for kind: int in EnemyTypes.COMMON:
			if EnemyTypes.MIN_DEPTH[kind] != at:
				continue
			if NightGuests.is_met(progress, kind):
				known.append(kind)
			else:
				kinds.append(kind)
	kinds.append_array(known)
	return kinds


func show_node(progress: Progress, id: String) -> void:
	_sign = SkillTree.icon(id)
	_kinds = tonight(progress)
	_met = progress.seen_types
	_lay_out()


## Side of the picture of the node now, 0 when there is no room for it.
func picture_side() -> float:
	var room: float = minf(size.y - (STRIP if _has_strip() else 0.0) - GAP, size.x)
	return minf(room, LARGEST) if room >= SMALLEST else 0.0


## How many faces of the next night are shown now.
func faces() -> int:
	return mini(_kinds.size(), int((size.x + GAP) / (FACE + GAP))) if _has_strip() else 0


func _has_strip() -> bool:
	return size.y >= STRIP


func _lay_out() -> void:
	var side: float = picture_side()
	var post: int = _post_type()
	_post.visible = side > 0.0 and post >= 0
	if _post.visible:
		_look.set_shader_parameter("type", post)
		_look.set_shader_parameter("soft", 60.0 / side)
		_post.size = Vector2(side, side)
		_post.position = Vector2((size.x - side) * 0.5, _middle() - side * 0.5)
	_caption.visible = _has_strip()
	_caption.size = Vector2(size.x, 0.0)
	_caption.position = Vector2(0.0, size.y - STRIP)
	queue_redraw()


func _middle() -> float:
	return (size.y - (STRIP if _has_strip() else 0.0)) * 0.5


func _post_type() -> int:
	for type: int in TowerTypes.COUNT:
		if NightPainter.tower_icon(type) == _sign:
			return type
	return -1


func _draw() -> void:
	var pen: Pen = Pen.new(self)
	var side: float = picture_side()
	if side > 0.0:
		var middle: Vector2 = Vector2(size.x * 0.5, _middle())
		NightPainter.glow(pen, middle, side * 0.85, Color(Palette.EMBER, 0.3))
		if not _post.visible and not _sign.is_empty():
			PictureSheet.draw(pen, _sign, middle, side * 0.9, Color.WHITE)
	for index: int in faces():
		var at: Vector2 = Vector2(
			FACE * 0.5 + (FACE + GAP) * float(index), size.y - FACE * 0.5 - 1.0
		)
		var kind: int = _kinds[index]
		NightGuests.portrait(pen, at, FACE, kind, _met & (1 << kind) != 0)
	pen.flush()
