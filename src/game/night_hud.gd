class_name NightHud
extends Control
## Everything on top of a night: night number and time to dawn, embers, tower tray, flare
## and pulse buttons, the hint line. Reads the sim, sends what the player pressed as signals.

signal tower_selected(type: int)
signal pulse_pressed
signal flare_changed(held: bool)
signal pause_pressed

var _night_label: Label
var _kills_label: Label
var _clock: Control
var _wind: Control
var _wind_label: Label
var _wind_angle: float = 0.0
var _embers_label: Label
var _embers_icon: Control
var _tray: HBoxContainer
var _slots_label: Label
var _tower_buttons: Array[HudButton] = []
var _pulse: HudButton
var _flare: HudButton
var _hint: Label
var _pause: Button
var _hint_key: String = ""
var _progress: float = 0.0
var _last_night: bool = false
var _shown_embers: int = -1
var _shown_kills: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	column.add_child(_build_top())
	_hint = Label.new()
	_hint.theme_type_variation = &"HintLabel"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.modulate.a = 0.0
	column.add_child(_hint)
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(space)
	column.add_child(_build_bottom())
	Events.input_device_changed.connect(_on_device_changed)


## Rebuilds the tower tray for the night that starts.
func setup(params: NightParams, night_number: int) -> void:
	_last_night = params.final_night
	_night_label.text = (
		tr("NIGHT_LAST") if params.final_night else tr("NIGHT_NUMBER").format({"n": night_number})
	)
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
	_wind_angle = params.wind_angle
	_wind.visible = params.wind_power > 0.0
	_wind_label.visible = _wind.visible
	_wind_label.text = tr("NIGHT_WIND_STRONG" if params.wind_power > 0.25 else "NIGHT_WIND")
	_wind.queue_redraw()
	_shown_embers = -1
	_shown_kills = -1
	set_hint("")


func refresh(sim: NightSim, selected_type: int) -> void:
	_progress = sim.progress()
	_clock.queue_redraw()
	var embers: int = floori(sim.embers.bank + 0.5)
	if embers != _shown_embers:
		var grew: bool = embers > _shown_embers and _shown_embers >= 0
		_shown_embers = embers
		_embers_label.text = str(embers)
		if grew:
			_embers_label.pivot_offset = _embers_label.size * 0.5
			Juice.punch(_embers_label, 0.16, 0.14)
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


## Shows a hint line (already translated text), or hides it with "".
func set_hint(text: String) -> void:
	if text == _hint_key:
		return
	_hint_key = text
	var tween: Tween = _hint.create_tween()
	if text.is_empty():
		tween.tween_property(_hint, "modulate:a", 0.0, 0.25)
		return
	_hint.text = text
	tween.tween_property(_hint, "modulate:a", 1.0, 0.25)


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


func _build_top() -> Control:
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left: PanelContainer = _panel()
	var left_column: VBoxContainer = VBoxContainer.new()
	left_column.add_theme_constant_override("separation", 2)
	left.add_child(left_column)
	_night_label = _label(&"SubHeaderLabel")
	left_column.add_child(_night_label)
	_clock = Control.new()
	_clock.custom_minimum_size = Vector2(300.0, 30.0)
	_clock.draw.connect(_draw_clock)
	left_column.add_child(_clock)
	_kills_label = _label(&"DimLabel")
	left_column.add_child(_kills_label)
	var wind_row: HBoxContainer = HBoxContainer.new()
	wind_row.add_theme_constant_override("separation", 12)
	left_column.add_child(wind_row)
	_wind = Control.new()
	_wind.custom_minimum_size = Vector2(36.0, 34.0)
	_wind.draw.connect(_draw_wind)
	wind_row.add_child(_wind)
	_wind_label = _label(&"DimLabel")
	wind_row.add_child(_wind_label)
	top.add_child(_side(left, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN))
	var middle: PanelContainer = _panel()
	var middle_row: HBoxContainer = HBoxContainer.new()
	middle_row.add_theme_constant_override("separation", 10)
	middle.add_child(middle_row)
	_embers_icon = Control.new()
	_embers_icon.custom_minimum_size = Vector2(48.0, 48.0)
	_embers_icon.draw.connect(_draw_ember_icon)
	middle_row.add_child(_embers_icon)
	_embers_label = _label(&"ScoreLabel")
	_embers_label.text = "0"
	middle_row.add_child(_embers_label)
	top.add_child(_side(middle, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN))
	_pause = Button.new()
	_pause.name = "PauseButton"
	_pause.theme_type_variation = &"SmallButton"
	_pause.text = "GAME_PAUSE"
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.custom_minimum_size = Vector2(0.0, 64.0)
	_pause.pressed.connect(pause_pressed.emit)
	top.add_child(_side(_pause, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN))
	return top


func _build_bottom() -> Control:
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_pulse = HudButton.new()
	_pulse.name = "PulseButton"
	_pulse.icon_name = "pulse"
	_pulse.action = &"action_secondary"
	_pulse.custom_minimum_size = Vector2(128.0, 128.0)
	_pulse.pressed.connect(pulse_pressed.emit)
	bottom.add_child(_side(_pulse, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END))
	_tray = HBoxContainer.new()
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.add_theme_constant_override("separation", 12)
	_slots_label = _label(&"AccentLabel")
	_slots_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tray.add_child(_slots_label)
	bottom.add_child(_side(_tray, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END))
	_flare = HudButton.new()
	_flare.name = "FlareButton"
	_flare.icon_name = "flame"
	_flare.action = &"flare"
	_flare.fill = 1.0
	_flare.custom_minimum_size = Vector2(128.0, 128.0)
	_flare.button_down.connect(flare_changed.emit.bind(true))
	_flare.button_up.connect(flare_changed.emit.bind(false))
	bottom.add_child(_side(_flare, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END))
	return bottom


## Wraps a control so three of them share a row as left, centre and right.
func _side(control: Control, align: int, vertical: Control.SizeFlags) -> Control:
	var holder: HBoxContainer = HBoxContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = vertical
	match align:
		Control.SIZE_SHRINK_CENTER:
			holder.alignment = BoxContainer.ALIGNMENT_CENTER
		Control.SIZE_SHRINK_END:
			holder.alignment = BoxContainer.ALIGNMENT_END
	holder.add_child(control)
	return holder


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
	var area: Vector2 = _clock.size
	var from: Vector2 = Vector2(26.0, area.y * 0.5)
	var to: Vector2 = Vector2(area.x - 26.0, area.y * 0.5)
	_clock.draw_line(from, to, Palette.OUTLINE, 6.0, true)
	var now: Vector2 = from.lerp(to, _progress)
	var color: Color = Palette.NIGHT.lerp(Palette.ACCENT, _progress)
	_clock.draw_line(from, now, color, 6.0, true)
	_clock.draw_circle(now, 8.0, Palette.ACCENT_BRIGHT, true, -1.0, true)
	_clock.draw_circle(Vector2(10.0, area.y * 0.5), 9.0, Palette.NIGHT, true, -1.0, true)
	_clock.draw_circle(
		Vector2(14.0, area.y * 0.5 - 3.0), 7.5, Palette.BACKGROUND_DEEP, true, -1.0, true
	)
	var sun: Color = Palette.EMBER if _last_night else Palette.ACCENT
	NightPainter.icon(_clock, "dawn", Vector2(area.x - 10.0, area.y * 0.5 - 2.0), 24.0, sun)


## Arrow that points where the wind pushes the light.
func _draw_wind() -> void:
	var middle: Vector2 = _wind.size * 0.5
	var way: Vector2 = Vector2.RIGHT.rotated(_wind_angle)
	var side: Vector2 = way.orthogonal()
	_wind.draw_line(middle - way * 15.0, middle + way * 12.0, Palette.ACCENT, 4.0, true)
	for turn: float in [-1.0, 1.0]:
		var wing: Vector2 = middle + way * 4.0 + side * 9.0 * turn
		_wind.draw_line(middle + way * 15.0, wing, Palette.ACCENT, 4.0, true)


func _draw_ember_icon() -> void:
	var middle: Vector2 = _embers_icon.size * 0.5
	NightPainter.icon(_embers_icon, "ember", middle, 44.0, Palette.EMBER)
	NightPainter.icon(
		_embers_icon, "ember", middle + Vector2(0.0, -1.0), 30.0, Palette.ACCENT_BRIGHT
	)


func _on_tower_pressed(type: int) -> void:
	tower_selected.emit(type)


func _on_device_changed(_device: int) -> void:
	_pause.queue_redraw()
