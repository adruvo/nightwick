class_name TreeScreen
extends Control
## The ember tree between nights: every node as a medallion around the lantern, a detail
## card for the chosen node, the purse and the button that starts the next night.
## Hover or focus chooses a node, pressing the chosen node lights it.

signal night_requested
signal map_requested
signal bought(id: String)

const UNIT: float = 118.0
## Middle of the whole tree in tree units, and the part of it that is always in the picture.
const MIDDLE: Vector2 = Vector2(0.45, -0.2)
const LEAST_SEEN: Vector2 = Vector2(5.8, 3.4)
const CARD_WIDTH: float = 520.0
## Lit nodes from which putting out all of them at once is offered.
const CLEAR_FROM: int = 6
const TAP_SHOW_MSEC: int = 600
## Lit nodes from which on what burns begins to step back, and how many more it takes.
const SETTLES_FROM: float = 12.0
const SETTLES_OVER: float = 24.0
## Where the things kept until the dawn stand: the corner no branch grows into.
const KEPT_UP: float = 92.0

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
var _changes: Label
var _ready_line: Label
var _goal_button: Button
var _goal_bar: Control
var _goal_name: Label
var _goal_left: Label
var _goal: String = ""
var _card: PanelContainer
## The main numbers of the lantern under the words of the node.
var _numbers: TreeNumbers
var _picture: NodePicture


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
	resized.connect(_fit_numbers)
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
	var title: Label = UiText.key(self, &"HeaderLabel", "TREE_TITLE")
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.position = Vector2(48.0, 28.0)
	_place = UiText.plain(self, &"DimLabel", "")
	_place.position = Vector2(50.0, 106.0)
	_place.size = Vector2(430.0, 0.0)
	var kept: KeepsakeRow = KeepsakeRow.new(progress)
	add_child(kept)
	kept.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	kept.position = Vector2(50.0, size.y - KEPT_UP)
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
	_goal = TreeGoal.next(progress, full_game)
	var settled: float = clampf(
		(float(progress.owned_count()) - SETTLES_FROM) / SETTLES_OVER, 0.0, 1.0
	)
	for id: String in _buttons:
		_buttons[id].look = _look(id)
		_buttons[id].goal = id == _goal and settled > 0.0
		_buttons[id].settled = settled
		_buttons[id].saved = minf(
			float(progress.embers) / maxf(float(SkillTree.cost(id)), 1.0), 1.0
		)
		_buttons[id].visible = progress.is_in_sight(id)
		_buttons[id].queue_redraw()
	_layout()
	_purse.text = str(progress.embers)
	var now: int = TreeGoal.within_reach(progress, full_game).size()
	_ready_line.text = tr("TREE_READY").format({"n": now}) if now > 0 else tr("TREE_READY_NONE")
	_ready_line.modulate = Palette.ACCENT if now > 0 else Palette.TEXT_DIM
	_refresh_goal()
	_begin.text = begin_words(progress)
	_place.text = _place_line()
	# Both appear when there is something to do with them.
	_map.visible = progress.dawn_count() > 0
	_clear.visible = progress.owned_count() >= CLEAR_FROM
	_graph.queue_redraw()
	_refresh_card()


## The strip under the purse: what to save for, or what is left when the tree has all of it.
func _refresh_goal() -> void:
	if not _goal.is_empty():
		var left: int = TreeGoal.way_cost(progress, _goal) - progress.embers
		_goal_name.text = tr(SkillTree.name_key(_goal))
		_goal_left.text = tr("TREE_GOAL_LEFT").format({"n": left})
	else:
		_goal_name.text = tr("CANDLE_ROAD")
		_goal_left.text = "%d / %d" % [WayBack.candles(progress), WayBack.ALL]
	_goal_bar.queue_redraw()


func _draw_goal_bar() -> void:
	var share: float = float(WayBack.candles(progress)) / float(WayBack.ALL)
	if not _goal.is_empty():
		share = float(progress.embers) / float(maxi(TreeGoal.way_cost(progress, _goal), 1))
	var area: Rect2 = Rect2(Vector2.ZERO, _goal_bar.size)
	_goal_bar.draw_rect(area, Palette.BACKGROUND_DEEP)
	area.size.x *= clampf(share, 0.0, 1.0)
	_goal_bar.draw_rect(area, Palette.EMBER)


func goal() -> String:
	return _goal


func _on_goal() -> void:
	if not _goal.is_empty():
		_buttons[_goal].grab_focus()


## Where the player stands and how far the dawn is.
func _place_line() -> String:
	var where: String = tr(Places.NAME_KEYS[progress.place])
	if progress.is_finished():
		var told: Dictionary = {"n": WayBack.candles(progress), "all": WayBack.ALL}
		return "%s\n%s" % [where, tr("CANDLE_COUNT").format(told)]
	if progress.dawn_reached:
		return "%s\n%s" % [where, tr("MAP_DAWN_SEEN")]
	if progress.is_last_night():
		return "%s\n%s" % [where, tr("MAP_LAST_OPEN")]
	return "%s\n%s" % [where, tr("MAP_NIGHTS_LEFT").format({"n": progress.nights_to_dawn()})]


func map_button() -> Button:
	return _map


## What the button into the next night says.
static func begin_words(of: Progress) -> String:
	var last: bool = of.is_last_night() and not of.needs_choice()
	var words: String = TranslationServer.translate("TREE_BEGIN_LAST" if last else "TREE_BEGIN")
	return words.format({"n": of.night_number()})


func numbers() -> TreeNumbers:
	return _numbers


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
static func lantern_anchor(view_size: Vector2, of: Progress) -> Vector2:
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return Vector2(0.33, 0.52)
	var area: Vector2 = Vector2(view_size.x - CARD_WIDTH - 40.0, view_size.y)
	var root: Vector2 = _origin_for(area, of)
	return root / view_size


## As large as everything that can be seen allows, so the small tree of a new player has large
## nodes and the whole tree still fits.
static func _unit_for(area: Vector2, of: Progress) -> float:
	var far: Vector2 = LEAST_SEEN
	for id: String in SkillTree.ids():
		if of.is_in_sight(id):
			far = far.max((SkillTree.position(id) - MIDDLE).abs())
	return minf(UNIT, minf((area.x - 110.0) * 0.5 / far.x, (area.y - 190.0) * 0.5 / far.y))


static func _origin_for(area: Vector2, of: Progress) -> Vector2:
	return area * 0.5 - MIDDLE * _unit_for(area, of) + Vector2(0.0, 16.0)


func _layout() -> void:
	var area: Vector2 = _graph.size
	if area.x <= 0.0:
		return
	_unit = _unit_for(area, progress)
	var origin: Vector2 = _origin_for(area, progress)
	for id: String in _buttons:
		var button: TreeNodeButton = _buttons[id]
		button.resize_to(clampf(_unit * 0.68, 40.0, TreeNodeButton.DIAMETER))
		button.position = origin + SkillTree.position(id) * _unit - button.size * 0.5
	_graph.queue_redraw()


func _draw_edges() -> void:
	TreeBranches.draw(_graph, _buttons, progress)


func _build_card() -> void:
	var card: PanelContainer = PanelContainer.new()
	_card = card
	card.theme_type_variation = &"CardPanel"
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -CARD_WIDTH - 40.0
	card.offset_right = -40.0
	card.offset_top = 40.0
	card.offset_bottom = -40.0
	# When its content is wider than the card (larger letters on a phone), it grows into the
	# screen, never past its right edge.
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(card)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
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
	_ready_line = UiText.plain(column, &"SectionLabel", "", true)
	_build_goal(column)
	column.add_child(HSeparator.new())
	_name = UiText.key(column, &"SubHeaderLabel", "", true)
	_oath = UiText.key(column, &"SectionLabel", "", true)
	_description = UiText.key(column, &"", "", true)
	_changes = UiText.plain(column, &"CoachLabel", "", true)
	_changes.modulate = Palette.ACCENT_BRIGHT
	_state = UiText.plain(column, &"AccentLabel", "", true)
	_picture = NodePicture.new()
	column.add_child(_picture)
	_numbers = TreeNumbers.new()
	column.add_child(_numbers)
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


## Shows as many numbers as the card has room for.
func _fit_numbers() -> void:
	if _card != null and _numbers != null:
		var room: float = _card.get_parent_area_size().y - 80.0
		# Before two rows of numbers go, the faces of the next night go, then the next goal.
		_picture.custom_minimum_size.y = NodePicture.STRIP
		_goal_button.visible = not _goal.is_empty() or progress.is_finished()
		if _numbers.fit(_card, room) < TreeNumbers.LEAST:
			_picture.custom_minimum_size.y = 0.0
			if _numbers.fit(_card, room) < TreeNumbers.LEAST:
				_goal_button.visible = false
				_numbers.fit(_card, room)


## What the player saves for. Pressing it shows the node.
func _build_goal(column: Control) -> void:
	_goal_button = Button.new()
	_goal_button.name = "Goal"
	_goal_button.theme_type_variation = &"SmallButton"
	_goal_button.custom_minimum_size = Vector2(0.0, 106.0)
	_goal_button.pressed.connect(_on_goal)
	column.add_child(_goal_button)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8 if side in ["top", "bottom"] else 12)
	_goal_button.add_child(margin)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 2)
	margin.add_child(lines)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(row)
	var caption: Label = UiText.key(row, &"DimLabel", "TREE_GOAL")
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_left = UiText.plain(row, &"DimLabel", "")
	_goal_left.autowrap_mode = TextServer.AUTOWRAP_OFF
	_goal_name = UiText.plain(lines, &"CoachLabel", "")
	_goal_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_goal_name.clip_text = true
	_goal_bar = Control.new()
	_goal_bar.custom_minimum_size = Vector2(0.0, 10.0)
	_goal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_bar.draw.connect(_draw_goal_bar)
	lines.add_child(_goal_bar)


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


## Asks before one oath gives way to another. Both ways are free.
func ask_swear(oath: String) -> void:
	var names: Dictionary = {
		"old": tr("OATH_" + OathBook.gives_way(progress).to_upper()),
		"new": tr("OATH_" + oath.to_upper()),
	}
	var text: String = tr("TREE_SWEAR_TEXT").format(names)
	_ask(tr("TREE_SWEAR_TITLE"), text, _on_swear.bind(oath), "TREE_SWEAR_CONFIRM")


func _on_swear(confirmed: bool, oath: String) -> void:
	if not confirmed:
		return
	OathBook.swear(progress, oath, full_game)
	Audio.play_sfx(&"buy", 0.04)
	refresh()
	choose("oath_" + oath)
	Juice.pop(_buttons["oath_" + oath], 0.3, 0.6)
	bought.emit("oath_" + oath)


func _ask_clear() -> void:
	var back: int = 0
	for id: String in progress.owned:
		back += SkillTree.cost(id)
	_ask(tr("TREE_CLEAR_TITLE"), tr("TREE_CLEAR_TEXT").format({"cost": back}), _on_clear)


func _ask(
	title: String, text: String, answer: Callable, yes: String = "TREE_UNLIGHT_CONFIRM"
) -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(title, text, yes)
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
	_changes.text = _change_lines(_chosen)
	_changes.visible = not _changes.text.is_empty()
	_numbers.show_node(progress, _chosen)
	_picture.show_node(progress, _chosen)
	_fit_numbers.call_deferred()
	# Once more when the words have found their lines.
	get_tree().create_timer(0.0).timeout.connect(_fit_numbers)
	var cost: Dictionary = {"cost": SkillTree.cost(_chosen)}
	var color: Color = Palette.ACCENT
	var words: StringName = &"AccentLabel"
	match progress.check_buy(_chosen, full_game):
		Progress.BuyCheck.OWNED:
			var root: bool = _chosen == SkillTree.ROOT
			_state.text = tr("TREE_STATE_LIT" if root else "TREE_STATE_LIT_BACK").format(cost)
			color = Palette.TEXT_DIM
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
			var leaving: String = tr("OATH_" + OathBook.gives_way(progress).to_upper())
			_state.text = tr("TREE_STATE_OATH").format({"name": leaving})
			words = &"CoachLabel"
			color = Palette.ACCENT_BRIGHT
		Progress.BuyCheck.NEEDS_DAWN:
			var dawns: int = SkillTree.dawns(_chosen)
			var key: String = "TREE_STATE_DAWNS" if dawns > 1 else "TREE_STATE_DAWN"
			_state.text = tr(key).format({"n": dawns})
			color = Palette.TEXT_DIM
		_:
			_state.text = tr("TREE_STATE_LOCKED").format(cost)
			color = Palette.TEXT_DIM
	_state.modulate = color
	_state.theme_type_variation = &"DimLabel" if progress.has_node(_chosen) else words


## The numbers of a node before and after it.
func _change_lines(id: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for change: NodeChange in NodeChange.of(progress, id):
		lines.append(
			"%s  %s\u00a0\u2192\u00a0%s" % [tr(change.name_key), change.before, change.after]
		)
	return "\n".join(lines)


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
	if progress.check_buy(id, full_game) == Progress.BuyCheck.OTHER_OATH:
		ask_swear(SkillTree.oath(id))
		return
	buy(id)


func _on_begin() -> void:
	Audio.play_ui(&"ui_confirm")
	night_requested.emit()
