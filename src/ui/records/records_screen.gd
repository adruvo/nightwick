class_name RecordsScreen
extends Control
## Achievements and the boards of the deep nights, opened from the main menu. The achievements
## are kept on the device (Platform.achievements), the deep nights too (Platform.deep). The
## board of all players is asked only where the platform has one; until the Steam release the
## screen says so and shows the runs of this device. Built in code, works with keyboard,
## gamepad, mouse and touch.

signal closed

enum Tab { ACHIEVEMENTS, BOARDS }

## The picture of each achievement, drawn by NightPainter.icon.
const ICONS: Dictionary[String, String] = {
	Achievements.FIRST_NIGHT: "flame",
	Achievements.FIRST_DAWN: "flame",
	Achievements.MOTH: "eye",
	Achievements.BRIDGE: "fronts",
	Achievements.MILL: "wind",
	Achievements.STAG: "lens",
	Achievements.LIGHTHOUSE: "beam",
	Achievements.WEAVER: "wire",
	Achievements.THE_NIGHT: "eclipse",
	Achievements.FIRST_CANDLE: "candle",
	Achievements.TWO_OATHS: "candle",
	Achievements.ALL_CANDLES: "candle",
	Achievements.DEEP_NIGHT: "deep",
	Achievements.DEEP_LAMP: "deep",
	Achievements.ALL_LAMPS: "deep",
	Achievements.LONG_DARK: "deep",
	Achievements.OATH_FLAME: "flame",
	Achievements.OATH_MARCH: "march",
	Achievements.OATH_ASH: "ember",
	Achievements.HALF_TREE: "spark",
	Achievements.WHOLE_TREE: "spark",
	Achievements.FIRST_TWIST: "tides",
	Achievements.ALL_TWISTS: "restless",
	Achievements.KILLS_10K: "horde",
	Achievements.KILLS_100K: "horde",
	Achievements.GREAT_HORDE: "horde",
	Achievements.WHOLE_FLAME: "pulse",
	Achievements.ALL_KINDS: "eye",
	Achievements.HUNDRED_NIGHTS: "rate",
	Achievements.NO_HELP: "damage",
}
const ROW_HEIGHT: float = 112.0
## Text on a phone is this much larger: the screen is held far smaller than a monitor.
const PHONE_TEXT: float = 1.4
## Font sizes of the theme variations used here, see ThemeBuilder.
const SIZES: Dictionary[StringName, int] = {
	&"CoachLabel": 28,
	&"DimLabel": ThemeBuilder.FONT_SIZE_SMALL,
	&"SectionLabel": ThemeBuilder.FONT_SIZE_SMALL,
	&"AccentLabel": 34,
	&"": ThemeBuilder.FONT_SIZE,
}
## Runs of this device shown per place.
const LOCAL_SHOWN: int = 3

var tab: Tab = Tab.ACHIEVEMENTS

var _content: MarginContainer
var _count: Label
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _body: VBoxContainer
var _back: Button
var _hints: HintBar
var _rows: Array[Control] = []
## Labels that wait for the board of all players, per place.
var _global: Dictionary[int, Label] = {}
var _closing: bool = false
var _text_scale: float = 1.0


func _ready() -> void:
	name = "RecordsScreen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.9)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_content = MarginContainer.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var phone: bool = Mobile.is_phone()
	_text_scale = PHONE_TEXT if phone else 1.0
	var sides: Dictionary[String, int] = {
		"left": 40 if phone else 80,
		"right": 40 if phone else 80,
		"top": 28 if phone else 56,
		"bottom": 24 if phone else 48,
	}
	for side: String in sides:
		_content.add_theme_constant_override("margin_" + side, sides[side])
	add_child(_content)
	SafeArea.keep(_content)
	var panel: PanelContainer = PanelContainer.new()
	var room: Vector2 = get_viewport_rect().size
	panel.custom_minimum_size = Vector2(minf(1500.0, room.x - 2.0 * float(sides["left"])), 0.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	_build_header(column)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_scroll.add_child(_body)
	var footer: HBoxContainer = HBoxContainer.new()
	column.add_child(footer)
	_hints = HintBar.new()
	_hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_hints)
	_hints.set_hints(
		[&"ui_left", &"ui_down", &"ui_cancel"], ["HINT_CHANGE", "HINT_SELECT", "HINT_BACK"]
	)
	_back = Button.new()
	_back.text = "RECORDS_CLOSE"
	_back.custom_minimum_size = Vector2(240.0, 72.0)
	_back.pressed.connect(close)
	footer.add_child(_back)
	Platform.deep.global_received.connect(_on_global)
	show_tab(Tab.ACHIEVEMENTS)
	UiOverlay.focus(_tabs[0])
	Juice.fade_in(self, 0.16)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	if Platform.deep.global_received.is_connected(_on_global):
		Platform.deep.global_received.disconnect(_on_global)
	UiOverlay.close(self)
	closed.emit()


func tab_buttons() -> Array[Button]:
	return _tabs


## The rows of the shown tab: one per achievement or one per place.
func rows() -> Array[Control]:
	return _rows


func show_tab(which: Tab) -> void:
	tab = which
	for index: int in _tabs.size():
		_tabs[index].button_pressed = index == int(which)
	for child: Node in _body.get_children():
		child.queue_free()
	_rows.clear()
	_global.clear()
	if which == Tab.ACHIEVEMENTS:
		_fill_achievements()
	else:
		_fill_boards()
	_link_focus()
	_scroll.scroll_vertical = 0


func _build_header(column: VBoxContainer) -> void:
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	column.add_child(top)
	var title: Label = UiText.key(top, &"HeaderLabel", "RECORDS_TITLE")
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count = UiText.plain(top, &"AccentLabel", "")
	_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 16)
	column.add_child(tabs)
	for key: String in ["RECORDS_ACHIEVEMENTS", "RECORDS_BOARDS"]:
		var button: Button = Button.new()
		button.text = key
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(320.0, 68.0) * _text_scale
		button.theme_type_variation = &"SmallButton"
		if _text_scale > 1.0:
			var tab_size: float = float(ThemeBuilder.FONT_SIZE_SMALL) * _text_scale
			button.add_theme_font_size_override("font_size", roundi(tab_size))
		var which: Tab = Tab.ACHIEVEMENTS if _tabs.is_empty() else Tab.BOARDS
		button.pressed.connect(_on_tab.bind(which))
		tabs.add_child(button)
		_tabs.append(button)


func _on_tab(which: Tab) -> void:
	Audio.play_ui(&"ui_confirm")
	show_tab(which)
	UiOverlay.focus(_tabs[int(which)])


func _fill_achievements() -> void:
	var book: AchievementBook = Platform.achievements
	_count.text = (tr("RECORDS_COUNT").format(
		{"n": book.unlocked_count(), "all": Achievements.IDS.size()}
	))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 1 if Mobile.is_phone() or get_viewport_rect().size.x < 1500.0 else 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	# What is unlocked comes first, then the rest in the order of the list.
	var order: PackedStringArray = PackedStringArray()
	for pass_unlocked: bool in [true, false]:
		for id: String in Achievements.IDS:
			if book.is_unlocked(id) == pass_unlocked:
				order.append(id)
	for id: String in order:
		var row: PanelContainer = _row(grid)
		var unlocked: bool = book.is_unlocked(id)
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 20)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		var picture: Control = Control.new()
		picture.custom_minimum_size = Vector2(84.0, 84.0) * _text_scale
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		picture.draw.connect(_draw_seal.bind(picture, ICONS.get(id, "flame"), unlocked))
		line.add_child(picture)
		var words: VBoxContainer = VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(words)
		var title: Label = _grow(UiText.key(words, &"CoachLabel", Achievements.name_key(id)))
		var about: Label = _grow(UiText.key(words, &"DimLabel", Achievements.desc_key(id)))
		if not unlocked:
			title.modulate = Color(1.0, 1.0, 1.0, 0.62)
			about.modulate = Color(1.0, 1.0, 1.0, 0.7)


func _fill_boards() -> void:
	var progress: Progress = Progress.from_save(Save.data)
	_count.text = tr("RECORDS_LAMPS").format({"n": progress.deep_lamps(), "all": Places.COUNT})
	var everyone: bool = Platform.deep.has_global()
	if not everyone:
		var note: Label = _grow(UiText.key(_body, &"DimLabel", "RECORDS_GLOBAL_WAITS"))
		note.custom_minimum_size = Vector2(0.0, 40.0)
	var unrun: bool = false
	for place: int in Places.COUNT:
		unrun = unrun or Platform.deep.top(place, 1).is_empty()
	if unrun:
		_grow(UiText.key(_body, &"DimLabel", "RECORDS_NO_RUNS"))
	_board_heads(everyone)
	for place: int in Places.COUNT:
		var row: PanelContainer = _row(_body)
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 28)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		var picture: Control = Control.new()
		picture.custom_minimum_size = Vector2(84.0, 84.0) * _text_scale
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(picture)
		var name_box: VBoxContainer = VBoxContainer.new()
		name_box.custom_minimum_size = Vector2(380.0, 0.0)
		name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(name_box)
		_grow(UiText.key(name_box, &"CoachLabel", Places.NAME_KEYS[place]))
		var best: float = progress.place_deep[place]
		for entry: LeaderboardEntry in Platform.deep.top(place, 1):
			best = maxf(best, float(entry.score))
		if best > 0.0:
			_grow(UiText.plain(name_box, &"AccentLabel", Progress.clock(best)))
		var lit: bool = progress.has_deep_lamp(place)
		picture.draw.connect(_draw_seal.bind(picture, "deep", lit))
		line.add_child(_runs_column(_local_lines(place), true))
		if everyone:
			var column: VBoxContainer = _runs_column([], false)
			line.add_child(column)
			var waiting: Label = _grow(UiText.key(column, &"DimLabel", "RECORDS_GLOBAL_LOADING"))
			_global[place] = waiting
	if everyone:
		for place: int in Places.COUNT:
			Platform.deep.fetch_global(place, LOCAL_SHOWN)


func _local_lines(place: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for entry: LeaderboardEntry in Platform.deep.top(place, LOCAL_SHOWN):
		var night: String = tr("RECORDS_RUN").format({"night": entry.player_name})
		lines.append("%d.  %s   %s" % [entry.rank, Progress.clock(float(entry.score)), night])
	return lines


## The headings of the columns, once over all places, in line with the columns of the rows.
func _board_heads(everyone: bool) -> void:
	var heads: HBoxContainer = HBoxContainer.new()
	heads.name = "BoardHeads"
	heads.add_theme_constant_override("separation", 28)
	heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inset: MarginContainer = MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The same insets as a row, see the RowPanel style in ThemeBuilder.
	inset.add_theme_constant_override("margin_left", 28)
	inset.add_theme_constant_override("margin_right", 20)
	inset.add_child(heads)
	_body.add_child(inset)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(84.0 * _text_scale + 28.0 + 380.0, 0.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heads.add_child(gap)
	for key: String in ["RECORDS_LOCAL", "RECORDS_GLOBAL"] if everyone else ["RECORDS_LOCAL"]:
		var head: Label = _grow(UiText.key(heads, &"SectionLabel", key))
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _runs_column(lines: PackedStringArray, local: bool) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if local and lines.is_empty():
		_grow(UiText.key(column, &"DimLabel", "RECORDS_LOCKED"))
	for text: String in lines:
		_grow(UiText.plain(column, &"", text))
	return column


func _on_global(place: int, entries: Array[LeaderboardEntry], available: bool) -> void:
	if not _global.has(place) or not is_instance_valid(_global[place]):
		return
	var label: Label = _global[place]
	if not available or entries.is_empty():
		label.text = "RECORDS_GLOBAL_EMPTY"
		return
	var lines: PackedStringArray = PackedStringArray()
	for entry: LeaderboardEntry in entries:
		var clock: String = Progress.clock(float(entry.score))
		lines.append("%d.  %s   %s" % [entry.rank, clock, entry.player_name])
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = &""
	label.text = "\n".join(lines)


## On a phone a label gets a larger font than its theme variation gives it.
func _grow(label: Label) -> Label:
	if _text_scale > 1.0:
		var base: int = SIZES.get(label.theme_type_variation, ThemeBuilder.FONT_SIZE)
		label.add_theme_font_size_override("font_size", roundi(float(base) * _text_scale))
	return label


## A row that takes the focus, so a gamepad can scroll through the list, and shows it.
func _row(parent: Control) -> PanelContainer:
	var row: PanelContainer = PanelContainer.new()
	row.theme_type_variation = &"RowPanel"
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT * _text_scale)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.focus_mode = Control.FOCUS_ALL
	row.focus_entered.connect(_light_row.bind(row, true))
	row.focus_exited.connect(_light_row.bind(row, false))
	row.mouse_entered.connect(func() -> void: row.grab_focus(true))
	parent.add_child(row)
	_rows.append(row)
	return row


func _light_row(row: PanelContainer, on: bool) -> void:
	if not on:
		row.remove_theme_stylebox_override("panel")
		return
	var lit: StyleBoxFlat = StyleBoxFlat.new()
	lit.bg_color = Color(Palette.SURFACE_HOVER, 0.8)
	lit.border_color = Palette.ACCENT
	lit.set_border_width_all(3)
	lit.set_corner_radius_all(14)
	lit.content_margin_left = 28.0
	lit.content_margin_right = 20.0
	lit.content_margin_top = 10.0
	lit.content_margin_bottom = 10.0
	row.add_theme_stylebox_override("panel", lit)


## Up from the first row goes to the tabs, down from the last one to the back button.
func _link_focus() -> void:
	if _rows.is_empty():
		return
	for button: Button in _tabs:
		button.focus_neighbor_bottom = button.get_path_to(_rows[0])
	_rows[0].focus_neighbor_top = _rows[0].get_path_to(_tabs[int(tab)])
	_rows[-1].focus_neighbor_bottom = _rows[-1].get_path_to(_back)
	_back.focus_neighbor_top = _back.get_path_to(_rows[-1])


## A round seal: the icon burns amber when it is earned and is a cold outline when it is not.
func _draw_seal(picture: Control, icon: String, lit: bool) -> void:
	var middle: Vector2 = picture.size * 0.5
	var pen: Pen = Pen.new(picture)
	var radius: float = minf(picture.size.x, picture.size.y) * 0.46
	if lit:
		NightPainter.glow(pen, middle, radius * 2.2, Color(Palette.EMBER, 0.35))
		pen.draw_circle(middle, radius, Palette.SURFACE_RAISED)
		pen.draw_arc(middle, radius, 0.0, TAU, 40, Palette.ACCENT, 3.0, true)
		NightPainter.icon(pen, icon, middle, radius * 1.15, Palette.ACCENT_BRIGHT)
	else:
		pen.draw_circle(middle, radius, Color(Palette.BACKGROUND_DEEP, 0.8))
		pen.draw_arc(middle, radius, 0.0, TAU, 40, Color(Palette.OUTLINE, 0.9), 2.0, true)
		NightPainter.icon(pen, icon, middle, radius * 1.0, Color(Palette.TEXT_DIM, 0.35))
	pen.flush()
