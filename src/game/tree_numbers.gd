class_name TreeNumbers
extends VBoxContainer
## The main numbers of the whole lantern on the card of the tree, two in a row. What the chosen
## node changes is lit and shows the number it would have. Rows that do not fit are left out.

## With fewer rows than this the picture and the faces go before the numbers do: light, oil, flame
## and posts are always told.
const LEAST: int = 2

var _cells: Array[PanelContainer] = []
var _values: Array[Label] = []
var _touched: Array[bool] = []
var _calm_box: StyleBoxFlat = _box(false)
var _lit_box: StyleBoxFlat = _box(true)


func _init() -> void:
	name = "Numbers"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	UiText.key(self, &"SectionLabel", "TREE_NOW")
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for row: Array in NodeChange.OVERVIEW:
		var cell: PanelContainer = PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(cell)
		var line: HBoxContainer = HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(line)
		var caption_key: String = row[1]
		var caption: Label = UiText.key(line, &"DimLabel", caption_key)
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.clip_text = true
		var value: Label = UiText.plain(line, &"CoachLabel", "")
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		_cells.append(cell)
		_values.append(value)
		_touched.append(false)


func show_node(progress: Progress, id: String) -> void:
	var numbers: Array[NodeChange] = NodeChange.overview(progress, id)
	for index: int in numbers.size():
		var number: NodeChange = numbers[index]
		_touched[index] = number.touched
		_values[index].text = number.after
		_values[index].modulate = Palette.ACCENT_BRIGHT if number.touched else Palette.TEXT
		_cells[index].add_theme_stylebox_override(
			&"panel", _lit_box if number.touched else _calm_box
		)


## Shows as many rows as the card has room for, so the words of a long node and the buttons
## always fit. Rows with a number the node changes are kept first. `card` grows past `room` when
## its content is too tall. Returns how many rows are left.
func fit(card: Control, room: float) -> int:
	var rows: int = ceili(float(_cells.size()) / 2.0)
	var order: Array[int] = []
	for row: int in rows:
		if _touched[row * 2] or _touched[mini(row * 2 + 1, _cells.size() - 1)]:
			order.append(row)
	for row: int in rows:
		if not order.has(row):
			order.append(row)
	var kept: int = rows
	_keep(order, kept)
	while kept > 0 and card.get_combined_minimum_size().y > room:
		kept -= 1
		_keep(order, kept)
	return kept


func _keep(order: Array[int], kept: int) -> void:
	for index: int in _cells.size():
		_cells[index].visible = order.find(index / 2) < kept
	visible = kept > 0


## How many numbers are shown now.
func shown() -> int:
	if not visible:
		return 0
	var count: int = 0
	for cell: PanelContainer in _cells:
		count += 1 if cell.visible else 0
	return count


static func _box(touched: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(Palette.ACCENT, 0.14) if touched else Color(Palette.SURFACE_RAISED, 0.55)
	box.border_color = Palette.ACCENT if touched else Color.TRANSPARENT
	box.set_border_width_all(2 if touched else 0)
	box.set_corner_radius_all(10)
	box.content_margin_left = 16.0
	box.content_margin_right = 16.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box
