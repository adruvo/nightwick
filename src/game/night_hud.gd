class_name NightHud
extends Control
## Everything on top of a night. It lives in two lanes at the sides, LANE wide, and nothing of
## it ever stands between them, so the light, the horde and a boss are never covered:
##   left   night, time, wind and twist at the top, the hint under them, the posts at the bottom
##   right  purse, speed and pause at the top, then the boss, then announcements, then powers
## Reads the sim, sends what the player pressed as signals.

signal tower_selected(type: int)
signal pulse_pressed
signal flare_changed(held: bool)
signal pause_pressed
signal march_pressed
signal speed_pressed

## Width of a lane and the border of the screen next to it.
const LANE: float = 372.0
const BORDER: float = 32.0
## Posts in one row of the tray.
const TRAY_COLUMNS: int = 3
## How far a corner fades while nightmares walk under it, and how often that is checked.
const FADED: float = 0.28
const LOOK_EVERY: float = 0.15

var _night_label: Label
var _kills_label: Label
var _clock: Control
var _wind: Control
var _wind_label: Label
var _wind_angle: float = 0.0
var _embers_label: Label
var _embers_icon: Control
var _tray: GridContainer
var _march: HudButton
var _speed: Button
var _twist: Label
var _boss: PanelContainer
var _boss_name: Label
var _boss_bar: Control
var _boss_share: float = 1.0
var _boss_bare: bool = false
## Corners that must not hide the horde, and how visible each should be.
var _corners: Array[Control] = []
var _corner_goal: PackedFloat32Array = PackedFloat32Array()
var _look_wait: float = 0.0
var _slots_label: Label
var _tower_buttons: Array[HudButton] = []
var _pulse: HudButton
var _flare: HudButton
var _hint: Label
var _hint_card: PanelContainer
var _hint_tween: Tween
var _notes: NightNotes
var _pause: Button
var _hint_key: String = ""
var _progress: float = 0.0
var _last_night: bool = false
var _shown_embers: int = -1
var _shown_progress: float = -1.0
var _shown_kills: int = -1
var _endless: bool = false
var _shown_second: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin: MarginContainer = MarginContainer.new()
	SafeArea.keep(margin)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(BORDER))
	add_child(margin)
	var lanes: HBoxContainer = HBoxContainer.new()
	lanes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(lanes)
	var left: VBoxContainer = _lane(lanes)
	var gap: Control = _space()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lanes.add_child(gap)
	var right: VBoxContainer = _lane(lanes)
	left.add_child(_build_night())
	left.add_child(_build_hint())
	left.add_child(_space())
	right.add_child(_build_purse())
	right.add_child(_build_boss())
	_notes = NightNotes.new()
	right.add_child(_notes)
	right.add_child(_space())
	left.add_child(_build_posts())
	right.add_child(_build_powers())
	Events.input_device_changed.connect(_on_device_changed)


## Rebuilds the tower tray for the night that starts.
func setup(params: NightParams, night_number: int) -> void:
	_last_night = params.final_night
	_endless = params.endless
	_shown_second = -1
	_clock.visible = not _endless
	_boss_name.text = EnemyTypes.NAME_KEYS[maxi(params.boss, 0)]
	_night_label.text = (
		tr("NIGHT_LAST") if params.final_night else tr("NIGHT_NUMBER").format({"n": night_number})
	)
	if _endless:
		_night_label.text = tr("NIGHT_DEEP")
	_twist.visible = not params.modifier.is_empty() or _endless
	if _twist.visible and not _endless:
		_twist.text = tr(NightModifiers.name_key(params.modifier))
	_boss.visible = false
	_notes.clear()
	for button: HudButton in _tower_buttons:
		button.queue_free()
	_tower_buttons.clear()
	var key: int = 1
	for type: int in TowerTypes.COUNT:
		if not params.tower_unlocked[type]:
			continue
		var button: HudButton = HudButton.new()
		button.icon_name = NightPainter.tower_icon(type)
		button.corner_text = str(key)
		button.tooltip_text = TowerTypes.NAME_KEYS[type]
		button.set_meta(&"tower_type", type)
		button.pressed.connect(_on_tower_pressed.bind(type))
		_tray.add_child(button)
		_tray.move_child(button, _tower_buttons.size())
		_tower_buttons.append(button)
		key += 1
	_pulse.visible = params.pulse_unlocked
	_march.visible = params.tower_slots >= 2 and not params.rooted
	_wind_angle = params.wind_angle
	var power: float = params.wind_power
	if params.place == Places.BRIDGE:
		power = maxf(power, Places.DRAUGHT)
	_wind.visible = power > 0.0
	_wind_label.visible = _wind.visible
	_wind_label.text = tr("NIGHT_WIND_STRONG" if power > 0.25 else "NIGHT_WIND")
	_wind.queue_redraw()
	_shown_embers = -1
	_shown_kills = -1
	set_hint("")


func refresh(sim: NightSim, selected_type: int) -> void:
	_progress = sim.progress()
	if absf(_progress - _shown_progress) > 0.002:
		_shown_progress = _progress
		_clock.queue_redraw()
	var embers: int = floori(sim.embers.bank + 0.5)
	if embers != _shown_embers:
		var grew: bool = embers > _shown_embers and _shown_embers >= 0
		_shown_embers = embers
		_embers_label.text = str(embers)
		if grew:
			_embers_label.pivot_offset = _embers_label.size * 0.5
			Juice.punch(_embers_label, 0.16, 0.14)
	if _endless and int(sim.time) != _shown_second:
		_shown_second = int(sim.time)
		var held: String = "%d:%02d" % [_shown_second / 60, _shown_second % 60]
		_twist.text = tr("NIGHT_DEEP_TIME").format({"time": held, "n": sim.params.depth})
	if sim.kills != _shown_kills:
		_shown_kills = sim.kills
		_kills_label.text = tr("NIGHT_KILLS").format({"n": sim.kills})
	for button: HudButton in _tower_buttons:
		var type: int = button.get_meta(&"tower_type")
		button.selected = type == selected_type
		button.icon_color = Palette.ACCENT_BRIGHT if button.selected else Palette.TEXT
	var used: int = sim.towers.count
	_slots_label.text = tr("NIGHT_POSTS").format({"used": used, "all": sim.params.tower_slots})
	_slots_label.modulate = Palette.ACCENT if used < sim.params.tower_slots else Palette.TEXT_DIM
	_flare.fill = sim.oil / maxf(sim.params.oil_max, 1.0)
	_flare.fill_color = Palette.EMBER if sim.flaring else Palette.ACCENT
	_flare.selected = sim.flaring
	if _pulse.visible:
		var charged: bool = sim.pulse_ready()
		_pulse.fill = 1.0 - sim.pulse_wait / maxf(sim.params.pulse_cooldown, 0.01)
		_pulse.icon_color = Palette.ACCENT_BRIGHT if charged else Palette.TEXT_DIM
		_pulse.fill_color = Palette.ACCENT if charged else Palette.NIGHT
	if _march.visible:
		var ready: bool = sim.towers.can_march(sim)
		_march.fill = 1.0 - sim.towers.march_wait / NightTowers.MARCH_WAIT
		_march.icon_color = Palette.ACCENT_BRIGHT if ready else Palette.TEXT_DIM
	if absf(angle_difference(_wind_angle, sim.wind_angle)) > 0.02:
		_wind_angle = sim.wind_angle
		_wind.queue_redraw()
	if sim.boss != null:
		_boss.visible = sim.boss.is_awake()
		var share: float = snappedf(sim.boss.hp / sim.boss.hp_max, 0.004)
		var bare: bool = sim.boss.mood == NightBoss.Mood.BARE
		if share != _boss_share or bare != _boss_bare:
			_boss_share = share
			_boss_bare = bare
			_boss_bar.queue_redraw()


## The player aims a march: its button stays lit until the order is given.
func show_marching(on: bool) -> void:
	_march.selected = on


func show_speed(double: bool) -> void:
	_speed.text = "2x" if double else "1x"
	_speed.modulate = Palette.ACCENT_BRIGHT if double else Color.WHITE


## Fades every corner that has nightmares under it, so the HUD never hides the horde. A corner
## under the pointer stays.
func clear_view(delta: float, sim: NightSim, view: NightView) -> void:
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = LOOK_EVERY
		for index: int in _corners.size():
			var corner: Control = _corners[index]
			var used: bool = corner.get_global_rect().has_point(corner.get_global_mouse_position())
			_corner_goal[index] = FADED if not used and _is_over_horde(corner, sim, view) else 1.0
	for index: int in _corners.size():
		var now: float = _corners[index].modulate.a
		_corners[index].modulate.a = move_toward(now, _corner_goal[index], delta * 4.0)


func corner_goals() -> PackedFloat32Array:
	return _corner_goal


## The post buttons, the column that used to hide the horde at the bottom.
func tray() -> Control:
	return _tray


static func _is_over_horde(corner: Control, sim: NightSim, view: NightView) -> bool:
	var area: Rect2 = corner.get_global_rect()
	var from: Vector2 = view.to_world(area.position)
	var to: Vector2 = view.to_world(area.end)
	for index: int in sim.e_count:
		var x: float = sim.e_x[index]
		var y: float = sim.e_y[index]
		if x > from.x and x < to.x and y > from.y and y < to.y:
			return true
	return false


## Shows a hint line (already translated text), or hides it with "".
func set_hint(text: String) -> void:
	if text == _hint_key:
		return
	_hint_key = text
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint_tween = create_tween()
	if text.is_empty():
		_hint_tween.tween_property(_hint_card, "modulate:a", 0.0, 0.25)
		return
	_hint.text = text
	_hint_tween.tween_property(_hint_card, "modulate:a", 1.0, 0.25)


## An announcement in its own lane on the right. text is already translated.
func note(text: String, strong: bool = false) -> void:
	_notes.say(text, strong)


func notes() -> NightNotes:
	return _notes


## Everything of the HUD that can be read, for the test that nothing overlaps.
func areas() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for part: Control in [_corners[0], _hint_card, _corners[2], _corners[1], _boss, _notes]:
		if part.is_visible_in_tree():
			found.append(part.get_global_rect())
	found.append(_corners[3].get_global_rect())
	return found


func hint_text() -> String:
	return _hint_key


func tower_button_count() -> int:
	return _tower_buttons.size()


## Tower type of the tray button at a position in the tray, -1 when out of range.
func tray_type(index: int) -> int:
	if index < 0 or index >= _tower_buttons.size():
		return -1
	var type: int = _tower_buttons[index].get_meta(&"tower_type")
	return type


func _lane(parent: Control) -> VBoxContainer:
	var lane: VBoxContainer = VBoxContainer.new()
	lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.custom_minimum_size.x = LANE
	lane.add_theme_constant_override("separation", 16)
	parent.add_child(lane)
	return lane


func _space() -> Control:
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space


func _build_night() -> Control:
	var panel: PanelContainer = _panel()
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	_night_label = _label(&"SubHeaderLabel")
	column.add_child(_night_label)
	_clock = Control.new()
	_clock.custom_minimum_size = Vector2(300.0, 30.0)
	_clock.draw.connect(_draw_clock)
	column.add_child(_clock)
	_kills_label = _label(&"DimLabel")
	column.add_child(_kills_label)
	_twist = _label(&"SectionLabel")
	column.add_child(_twist)
	var wind_row: HBoxContainer = HBoxContainer.new()
	wind_row.add_theme_constant_override("separation", 12)
	column.add_child(wind_row)
	_wind = Control.new()
	_wind.custom_minimum_size = Vector2(36.0, 34.0)
	_wind.draw.connect(_draw_wind)
	wind_row.add_child(_wind)
	_wind_label = _label(&"DimLabel")
	wind_row.add_child(_wind_label)
	_add_corner(panel)
	return panel


## One line of advice at a time, on a card under the night.
func _build_hint() -> Control:
	_hint_card = PanelContainer.new()
	_hint_card.theme_type_variation = &"CoachPanel"
	_hint_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_card.modulate.a = 0.0
	_hint = _label(&"CoachLabel")
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_card.add_child(_hint)
	return _hint_card


func _build_purse() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var purse: PanelContainer = _panel()
	purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content: HBoxContainer = HBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	purse.add_child(content)
	_embers_icon = Control.new()
	_embers_icon.custom_minimum_size = Vector2(36.0, 44.0)
	_embers_icon.draw.connect(_draw_ember_icon)
	content.add_child(_embers_icon)
	_embers_label = _label(&"PurseLabel")
	_embers_label.text = "0"
	content.add_child(_embers_label)
	row.add_child(purse)
	_speed = _small_button("SpeedButton", "1x")
	_speed.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_speed.tooltip_text = "ACTION_SPEED"
	_speed.pressed.connect(speed_pressed.emit)
	row.add_child(_speed)
	_pause = _small_button("PauseButton", "GAME_PAUSE")
	_pause.pressed.connect(pause_pressed.emit)
	row.add_child(_pause)
	_add_corner(row)
	return row


func _small_button(button_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = button_name
	button.theme_type_variation = &"SmallButton"
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72.0, 64.0)
	return button


## Name and health of the boss.
func _build_boss() -> Control:
	_boss = _panel()
	_boss.visible = false
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	_boss.add_child(column)
	_boss_name = _label(&"SectionLabel")
	_boss_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	_boss_name.text = EnemyTypes.NAME_KEYS[EnemyTypes.MOTH]
	column.add_child(_boss_name)
	_boss_bar = Control.new()
	_boss_bar.custom_minimum_size = Vector2(0.0, 26.0)
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.draw.connect(_draw_boss_bar)
	column.add_child(_boss_bar)
	return _boss


func _add_corner(control: Control) -> void:
	_corners.append(control)
	_corner_goal.append(1.0)


func _build_posts() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_slots_label = _label(&"AccentLabel")
	column.add_child(_slots_label)
	_tray = GridContainer.new()
	_tray.columns = TRAY_COLUMNS
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.add_theme_constant_override("h_separation", 10)
	_tray.add_theme_constant_override("v_separation", 10)
	column.add_child(_tray)
	_add_corner(column)
	return column


func _build_powers() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	_march = _power("MarchButton", "march", &"march")
	_march.tooltip_text = "ACTION_MARCH"
	_march.pressed.connect(march_pressed.emit)
	row.add_child(_march)
	_pulse = _power("PulseButton", "pulse", &"action_secondary")
	_pulse.tooltip_text = "ACTION_ACTION_SECONDARY"
	_pulse.pressed.connect(pulse_pressed.emit)
	row.add_child(_pulse)
	_flare = _power("FlareButton", "flame", &"flare")
	_flare.fill = 1.0
	_flare.button_down.connect(flare_changed.emit.bind(true))
	_flare.button_up.connect(flare_changed.emit.bind(false))
	row.add_child(_flare)
	_add_corner(row)
	return row


func _power(button_name: String, icon: String, action: StringName) -> HudButton:
	var button: HudButton = HudButton.new()
	button.name = button_name
	button.icon_name = icon
	button.action = action
	button.custom_minimum_size = Vector2(120.0, 120.0)
	return button


func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"HudPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _label(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Moon on the left, sun on the right, a wick burning down between them.
func _draw_clock() -> void:
	var pen: Pen = Pen.new(_clock)
	var area: Vector2 = _clock.size
	var from: Vector2 = Vector2(26.0, area.y * 0.5)
	var to: Vector2 = Vector2(area.x - 26.0, area.y * 0.5)
	pen.draw_line(from, to, Palette.OUTLINE, 6.0, true)
	var now: Vector2 = from.lerp(to, _progress)
	var color: Color = Palette.NIGHT.lerp(Palette.ACCENT, _progress)
	pen.draw_line(from, now, color, 6.0, true)
	pen.draw_circle(now, 8.0, Palette.ACCENT_BRIGHT, true, -1.0, true)
	pen.draw_circle(Vector2(10.0, area.y * 0.5), 9.0, Palette.NIGHT, true, -1.0, true)
	pen.draw_circle(
		Vector2(14.0, area.y * 0.5 - 3.0), 7.5, Palette.BACKGROUND_DEEP, true, -1.0, true
	)
	var sun: Color = Palette.EMBER if _last_night else Palette.ACCENT
	NightPainter.icon(pen, "dawn", Vector2(area.x - 10.0, area.y * 0.5 - 2.0), 24.0, sun)
	pen.flush()


## Arrow that points where the wind pushes the light.
func _draw_wind() -> void:
	var pen: Pen = Pen.new(_wind)
	var middle: Vector2 = _wind.size * 0.5
	var way: Vector2 = Vector2.RIGHT.rotated(_wind_angle)
	var side: Vector2 = way.orthogonal()
	pen.draw_line(middle - way * 15.0, middle + way * 12.0, Palette.ACCENT, 4.0, true)
	for turn: float in [-1.0, 1.0]:
		var wing: Vector2 = middle + way * 4.0 + side * 9.0 * turn
		pen.draw_line(middle + way * 15.0, wing, Palette.ACCENT, 4.0, true)
	pen.flush()


func _draw_boss_bar() -> void:
	var pen: Pen = Pen.new(_boss_bar)
	var area: Rect2 = Rect2(Vector2(0.0, 4.0), _boss_bar.size - Vector2(0.0, 8.0))
	pen.draw_rect(area, Color(Palette.BACKGROUND_DEEP, 0.8))
	var left: Rect2 = Rect2(area.position, Vector2(area.size.x * _boss_share, area.size.y))
	pen.draw_rect(left, Palette.EMBER if _boss_bare else Palette.NIGHT)
	# Each fall can only take so much: the marks show the rounds that are left.
	var mark: float = 1.0 - NightBoss.ROUND_SHARE
	while mark > 0.0:
		var x: float = area.size.x * mark
		pen.draw_line(Vector2(x, 4.0), Vector2(x, area.end.y), Palette.BACKGROUND_DEEP, 3.0)
		mark -= NightBoss.ROUND_SHARE
	pen.draw_rect(area, Palette.OUTLINE_BRIGHT, false, 2.0)
	pen.flush()


func _draw_ember_icon() -> void:
	var pen: Pen = Pen.new(_embers_icon)
	var middle: Vector2 = _embers_icon.size * 0.5
	NightPainter.icon(pen, "ember", middle, 40.0, Palette.EMBER)
	NightPainter.icon(pen, "ember", middle + Vector2(0.0, -1.0), 27.0, Palette.ACCENT_BRIGHT)
	pen.flush()


func _on_tower_pressed(type: int) -> void:
	tower_selected.emit(type)


func _on_device_changed(_device: int) -> void:
	_pause.queue_redraw()
