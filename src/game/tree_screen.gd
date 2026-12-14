class_name TreeScreen
extends Control
## The ember tree between nights: every node as a medallion around the lantern, a detail
## card for the chosen node, the purse and the button that starts the next night.
## Hover or focus chooses a node, pressing the chosen node lights it.

signal night_requested
signal map_requested
signal bought(id: String)

const UNIT: float = 118.0
const CARD_WIDTH: float = 520.0
const TAP_SHOW_MSEC: int = 600

var progress: Progress
var full_game: bool = true

var _graph: Control
var _buttons: Dictionary[String, TreeNodeButton] = {}
var _chosen: String = ""
var _chosen_msec: int = 0
## The last press came from a finger: the first tap only shows the node.
var _touch: bool = false
var _name: Label
var _description: Label
var _state: Label
var _purse: Label
var _begin: Button
var _map: Button
var _clear: Button
var _oath: Label
var _place: Label
var _unit: float = UNIT
var _icon: Control


func _ready() -> void:
	name = "TreeScreen"
	SafeArea.keep(self)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.62)
	# Wider than the screen, so it also covers the strip beside a notch.
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -400)
	add_child(dim)
	_graph = Control.new()
	_graph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_graph.offset_right = -CARD_WIDTH - 40.0
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.draw.connect(_draw_edges)
	_graph.resized.connect(_layout)
	add_child(_graph)
	for id: String in SkillTree.ids():
		var button: TreeNodeButton = TreeNodeButton.new()
		button.node_id = id
		button.name = "Node_" + id
		button.pressed.connect(_on_node_pressed.bind(id))
		button.focus_entered.connect(choose.bind(id))
		button.mouse_entered.connect(button.grab_focus)
		_graph.add_child(button)
		_buttons[id] = button
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "TREE_TITLE"
	title.position = Vector2(48.0, 28.0)
	add_child(title)
	_place = Label.new()
	_place.theme_type_variation = &"DimLabel"
	_place.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_place.position = Vector2(50.0, 106.0)
	_place.size = Vector2(430.0, 0.0)
	_place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_place)
	_build_card()
	_layout()
	refresh()
	_focus_first()
	Juice.fade_in(self, 0.25)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_touch = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"action_secondary"):
		get_viewport().set_input_as_handled()
		_begin.grab_focus()


## Shows a node in the detail card.
func choose(id: String) -> void:
	if not SkillTree.has(id):
		return
	if _buttons.has(_chosen):
		_buttons[_chosen].chosen = false
		_buttons[_chosen].queue_redraw()
	if id != _chosen:
		_chosen_msec = Time.get_ticks_msec()
	_chosen = id
	_buttons[id].chosen = true
	_buttons[id].queue_redraw()
	_refresh_card()


func chosen() -> String:
	return _chosen


## Lights the node if the player can pay. Returns true when it was bought.
func buy(id: String) -> bool:
	if not progress.buy(id, full_game):
		Audio.play_ui(&"ui_error")
		if _buttons.has(id) and not Juice.reduced_motion:
			var shake: Tween = _buttons[id].create_tween()
			var rest: Vector2 = _buttons[id].position
			shake.tween_property(_buttons[id], "position", rest + Vector2(8.0, 0.0), 0.04)
			shake.tween_property(_buttons[id], "position", rest - Vector2(8.0, 0.0), 0.06)
			shake.tween_property(_buttons[id], "position", rest, 0.04)
		return false
	Audio.play_sfx(&"buy", 0.04)
	refresh()
	Juice.pop(_buttons[id], 0.3, 0.6)
	_purse.pivot_offset = _purse.size * 0.5
	Juice.punch(_purse, 0.2)
	bought.emit(id)
	return true


func refresh() -> void:
	for id: String in _buttons:
		_buttons[id].look = _look(id)
		_buttons[id].queue_redraw()
	_purse.text = str(progress.embers)
	var direct_last: bool = progress.is_last_night() and not progress.needs_choice()
	var key: String = "TREE_BEGIN_LAST" if direct_last else "TREE_BEGIN"
	_begin.text = tr(key).format({"n": progress.night_number()})
	_place.text = _place_line()
	_clear.disabled = progress.owned_count() <= 1
	_graph.queue_redraw()
	_refresh_card()


## Where the player stands and how far the dawn is.
func _place_line() -> String:
	var where: String = tr(Places.NAME_KEYS[progress.place])
	if progress.dawn_reached:
		return "%s\n%s" % [where, tr("MAP_DAWN_SEEN")]
	if progress.is_last_night():
		return "%s\n%s" % [where, tr("MAP_LAST_OPEN")]
	return "%s\n%s" % [where, tr("MAP_NIGHTS_LEFT").format({"n": progress.nights_to_dawn()})]


func map_button() -> Button:
	return _map


func clear_button() -> Button:
	return _clear


func begin_button() -> Button:
	return _begin


func node_button(id: String) -> TreeNodeButton:
	return _buttons.get(id)


func _look(id: String) -> TreeNodeButton.Look:
	match progress.check_buy(id, full_game):
		Progress.BuyCheck.OWNED:
			return TreeNodeButton.Look.LIT
		Progress.BuyCheck.OK:
			return TreeNodeButton.Look.OPEN
		Progress.BuyCheck.POOR:
			return TreeNodeButton.Look.POOR
		Progress.BuyCheck.FULL_GAME_ONLY:
			return TreeNodeButton.Look.FULL_GAME
	if SkillTree.full_only(id) and not full_game:
		return TreeNodeButton.Look.FULL_GAME
	return TreeNodeButton.Look.LOCKED


## Where the lantern of the world behind should stand so the root node sits on it,
## as a share of the view size.
static func lantern_anchor(view_size: Vector2) -> Vector2:
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return Vector2(0.33, 0.52)
	var area: Vector2 = Vector2(view_size.x - CARD_WIDTH - 40.0, view_size.y)
	var root: Vector2 = _origin_for(area) + SkillTree.position(SkillTree.ROOT) * _unit_for(area)
	return root / view_size


static func _unit_for(area: Vector2) -> float:
	return minf(UNIT, minf((area.x - 110.0) / 12.6, (area.y - 190.0) / 7.7))


static func _origin_for(area: Vector2) -> Vector2:
	return area * 0.5 + Vector2(-0.47, 0.0) * _unit_for(area) + Vector2(0.0, 16.0)


func _layout() -> void:
	var area: Vector2 = _graph.size
	if area.x <= 0.0:
		return
	_unit = _unit_for(area)
	var origin: Vector2 = _origin_for(area)
	for id: String in _buttons:
		var button: TreeNodeButton = _buttons[id]
		button.resize_to(clampf(_unit * 0.68, 40.0, TreeNodeButton.DIAMETER))
		button.position = origin + SkillTree.position(id) * _unit - button.size * 0.5
	_graph.queue_redraw()


func _draw_edges() -> void:
	for id: String in _buttons:
		var to: Vector2 = _buttons[id].position + _buttons[id].size * 0.5
		for needed: String in SkillTree.requires(id):
			var from: Vector2 = _buttons[needed].position + _buttons[needed].size * 0.5
			var color: Color = Color(Palette.OUTLINE, 0.55)
			var width: float = 3.0
			if progress.has_node(id):
				color = Palette.ACCENT
				width = 5.0
			elif progress.has_node(needed):
				color = Palette.OUTLINE_BRIGHT
				width = 4.0
			_graph.draw_line(from, to, color, width, true)


func _build_card() -> void:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -CARD_WIDTH - 40.0
	card.offset_right = -40.0
	card.offset_top = 40.0
	card.offset_bottom = -40.0
	add_child(card)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var purse_row: HBoxContainer = HBoxContainer.new()
	purse_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var purse_icon: Control = Control.new()
	purse_icon.custom_minimum_size = Vector2(56.0, 56.0)
	purse_icon.draw.connect(_draw_purse_icon.bind(purse_icon))
	purse_row.add_child(purse_icon)
	_purse = Label.new()
	_purse.name = "Purse"
	_purse.theme_type_variation = &"ScoreLabel"
	_purse.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	purse_row.add_child(_purse)
	column.add_child(purse_row)
	var purse_caption: Label = Label.new()
	purse_caption.theme_type_variation = &"DimLabel"
	purse_caption.text = "TREE_EMBERS"
	purse_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(purse_caption)
	column.add_child(HSeparator.new())
	_icon = Control.new()
	_icon.custom_minimum_size = Vector2(0.0, 96.0)
	_icon.draw.connect(_draw_card_icon)
	column.add_child(_icon)
	_name = Label.new()
	_name.theme_type_variation = &"SubHeaderLabel"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_name)
	_oath = Label.new()
	_oath.theme_type_variation = &"SectionLabel"
	_oath.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_oath.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_oath)
	_description = Label.new()
	_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(0.0, 110.0)
	column.add_child(_description)
	_state = Label.new()
	_state.theme_type_variation = &"AccentLabel"
	_state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_state)
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	var tools: HBoxContainer = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 12)
	column.add_child(tools)
	_map = _tool("Map", "TREE_MAP")
	_map.pressed.connect(map_requested.emit)
	tools.add_child(_map)
	_clear = _tool("ClearAll", "TREE_CLEAR")
	_clear.pressed.connect(_ask_clear)
	tools.add_child(_clear)
	_begin = Button.new()
	_begin.name = "Begin"
	_begin.theme_type_variation = &"PrimaryButton"
	_begin.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_begin.custom_minimum_size = Vector2(0.0, 92.0)
	_begin.pressed.connect(_on_begin)
	column.add_child(_begin)
	var hints: HintBar = HintBar.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.set_hints([&"ui_accept", &"action_secondary"], ["TREE_HINT_LIGHT", "TREE_HINT_BEGIN"])
	column.add_child(hints)


func _tool(button_name: String, key: String) -> Button:
	var button: Button = Button.new()
	button.name = button_name
	button.theme_type_variation = &"SmallButton"
	button.text = key
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0.0, 64.0)
	button.clip_text = true
	return button


## Asks before a node and everything on it goes out. Every ember comes back.
func ask_unlight(id: String) -> void:
	var branch: PackedStringArray = progress.lit_above(id)
	if branch.is_empty():
		return
	var back: int = 0
	for other: String in branch:
		back += SkillTree.cost(other)
	var text: String = tr("TREE_UNLIGHT_TEXT").format({"n": branch.size(), "cost": back})
	_ask(tr("TREE_UNLIGHT_TITLE"), text, _on_unlight.bind(id))


func _ask_clear() -> void:
	var back: int = 0
	for id: String in progress.owned:
		back += SkillTree.cost(id)
	_ask(tr("TREE_CLEAR_TITLE"), tr("TREE_CLEAR_TEXT").format({"cost": back}), _on_clear)


func _ask(title: String, text: String, answer: Callable) -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(title, text, "TREE_UNLIGHT_CONFIRM")
	dialog.finished.connect(answer)
	UiOverlay.open(self, dialog, get_parent())


func _on_unlight(confirmed: bool, id: String) -> void:
	if confirmed:
		progress.unlight(id)
		_after_unlight(id)


func _on_clear(confirmed: bool) -> void:
	if confirmed:
		progress.unlight_all()
		_after_unlight(SkillTree.ROOT)


func _after_unlight(id: String) -> void:
	Audio.play_sfx(&"dark")
	refresh()
	bought.emit(id)


func _refresh_card() -> void:
	if _chosen.is_empty():
		return
	_name.text = SkillTree.name_key(_chosen)
	_description.text = SkillTree.desc_key(_chosen)
	var oath: String = SkillTree.oath(_chosen)
	_oath.visible = not oath.is_empty()
	if _oath.visible:
		_oath.text = "OATH_" + oath.to_upper()
		_oath.modulate = TreeNodeButton.OATH_COLORS[oath]
	var cost: Dictionary = {"cost": SkillTree.cost(_chosen)}
	var color: Color = Palette.ACCENT
	match progress.check_buy(_chosen, full_game):
		Progress.BuyCheck.OWNED:
			var root: bool = _chosen == SkillTree.ROOT
			_state.text = tr("TREE_STATE_LIT" if root else "TREE_STATE_LIT_BACK").format(cost)
		Progress.BuyCheck.OK:
			_state.text = tr("TREE_STATE_OPEN").format(cost)
			color = Palette.ACCENT_BRIGHT
		Progress.BuyCheck.POOR:
			_state.text = tr("TREE_STATE_POOR").format(cost)
			color = Palette.TEXT_DIM
		Progress.BuyCheck.FULL_GAME_ONLY:
			_state.text = tr("TREE_STATE_FULL")
			color = Palette.NIGHT
		Progress.BuyCheck.OTHER_OATH:
			var sworn: String = tr("OATH_" + progress.oath().to_upper())
			_state.text = tr("TREE_STATE_OATH").format({"name": sworn})
			color = Palette.TEXT_DIM
		Progress.BuyCheck.NEEDS_DAWN:
			var dawns: int = SkillTree.dawns(_chosen)
			_state.text = tr("TREE_STATE_DAWN")
			if dawns > 1:
				_state.text = tr("TREE_STATE_DAWNS").format({"n": dawns})
			color = Palette.TEXT_DIM
		_:
			_state.text = tr("TREE_STATE_LOCKED").format(cost)
			color = Palette.TEXT_DIM
	_state.modulate = color
	_icon.queue_redraw()


func _draw_card_icon() -> void:
	if _chosen.is_empty():
		return
	var middle: Vector2 = _icon.size * 0.5
	var pen: Pen = Pen.new(_icon)
	NightPainter.glow(pen, middle, 80.0, Color(Palette.EMBER, 0.3))
	NightPainter.icon(pen, SkillTree.icon(_chosen), middle, 84.0, Palette.ACCENT_BRIGHT)
	pen.flush()


func _draw_purse_icon(target: Control) -> void:
	var middle: Vector2 = target.size * 0.5
	var pen: Pen = Pen.new(target)
	NightPainter.icon(pen, "ember", middle, 52.0, Palette.EMBER)
	NightPainter.icon(pen, "ember", middle + Vector2(0.0, -1.0), 36.0, Palette.ACCENT_BRIGHT)
	pen.flush()


func _focus_first() -> void:
	var best: String = ""
	for id: String in SkillTree.ids():
		if progress.check_buy(id, full_game) != Progress.BuyCheck.OK:
			continue
		if best.is_empty() or SkillTree.cost(id) < SkillTree.cost(best):
			best = id
	if best.is_empty():
		choose(SkillTree.ROOT)
		UiOverlay.focus(_begin)
	else:
		UiOverlay.focus(_buttons[best])
		choose(best)


func _on_node_pressed(id: String) -> void:
	if id != _chosen:
		choose(id)
		return
	if _touch and Time.get_ticks_msec() - _chosen_msec < TAP_SHOW_MSEC:
		return
	if progress.has_node(id):
		ask_unlight(id)
		return
	buy(id)


func _on_begin() -> void:
	Audio.play_ui(&"ui_confirm")
	night_requested.emit()
