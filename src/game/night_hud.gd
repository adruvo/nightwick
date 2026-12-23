class_name NightHud
extends Control
## Everything around a night. It is a solid frame and the night is the window in it, see field():
## no nightmare ever walks under a panel, and no panel ever hides one. Only the hint stands in
## the window, see HintCard.
##   top    night, time, banished, wind and twist, then the boss, then the horizon of the place,
##          where the night turns to morning and announcements stand
##   left   the posts
##   right  purse, speed and pause at the top, the powers at the bottom
## Reads the sim, sends what the player pressed as signals.

signal tower_selected(type: int)
signal pulse_pressed
signal flare_changed(held: bool)
signal pause_pressed
signal march_pressed
signal speed_pressed

## Height of the bar along the top, width of the columns at the sides and the room inside.
const BAR: float = 96.0
const DOCK: float = 132.0
const PADDING: float = 14.0
const POST_BUTTON: float = 100.0
## Letters of the number of the night while a twist or a deep night stands under it.
const NIGHT_SMALL: int = 32
const POWER_BUTTON: float = 104.0
const BOSS_WIDTH: float = 400.0
## The columns reach under the notch of a phone.
const BLEED: float = 400.0

## No advice and no news, see hush.
var hushed: bool = false

var _night_label: Label
var _kills_label: Label
var _clock: Control
var _wind: Control
var _wind_label: Label
var _wind_angle: float = 0.0
var _embers_label: Label
var _embers_icon: Control
var _tray: VBoxContainer
var _march: HudButton
var _speed: Button
var _twist: Label
var _boss: Control
var _boss_name: Label
var _boss_bar: Control
var _boss_share: float = 1.0
var _boss_bare: bool = false
## Share of its health the boss can lose in one fall.
var _boss_fall: float = 1.0
var _bar: Control
var _docks: Array[Control] = []
var _slots_label: Label
var _tower_buttons: Array[HudButton] = []
var _pulse: HudButton
var _flare: HudButton
var _hint_card: HintCard
var _notes: NightNotes
var _pause: Button
var _progress: float = 0.0
var _place: int = 0
var _last_night: bool = false
var _shown_embers: int = -1
var _shown_progress: float = -1.0
var _shown_kills: int = -1
var _endless: bool = false
var _shown_second: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_draw_frame)
	resized.connect(queue_redraw)
	_bar = MarginContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override("margin_left", 28)
	_bar.add_theme_constant_override("margin_right", 28)
	add_child(_bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 30)
	_bar.add_child(row)
	_build_night(row)
	row.add_child(_build_boss())
	_notes = NightNotes.new()
	_notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes.draw.connect(_draw_horizon)
	_notes.child_order_changed.connect(_notes.queue_redraw)
	row.add_child(_notes)
	var left: VBoxContainer = _dock()
	_build_posts(left)
	var right: VBoxContainer = _dock()
	_build_purse(right)
	right.add_child(_space())
	_build_powers(right)
	_hint_card = HintCard.new()
	add_child(_hint_card)
	Events.input_device_changed.connect(_on_device_changed)
	SafeArea.keep(self)
	resized.connect(_arrange)
	_arrange()


## Rebuilds the tower tray for the night that starts.
func setup(params: NightParams, night_number: int) -> void:
	_last_night = params.final_night
	_place = params.place
	_shown_progress = -1.0
	_endless = params.endless
	_shown_second = -1
	_clock.visible = not _endless
	_boss_name.text = EnemyTypes.NAME_KEYS[maxi(params.boss, 0)]
	_night_label.text = (
		tr("NIGHT_LAST") if params.final_night else tr("NIGHT_NUMBER").format({"n": night_number})
	)
	if _endless:
		_night_label.text = tr("NIGHT_DEEP")
	if not params.candle.is_empty():
		_night_label.text = tr("NIGHT_CANDLE")
	_twist.visible = not params.modifier.is_empty() or _endless
	# With a second line the first is smaller, so both stay clear of the brass corner below.
	if _twist.visible:
		_night_label.add_theme_font_size_override("font_size", NIGHT_SMALL)
	else:
		_night_label.remove_theme_font_size_override("font_size")
	if _twist.visible and not _endless:
		_twist.text = tr(NightModifiers.name_key(params.modifier))
	_boss.visible = false
	hushed = false
	_notes.clear()
	for button: HudButton in _tower_buttons:
		button.queue_free()
	_tower_buttons.clear()
	var key: int = 1
	for type: int in TowerTypes.COUNT:
		if not params.tower_unlocked[type]:
			continue
		var button: HudButton = HudButton.new()
		button.custom_minimum_size = Vector2(POST_BUTTON, POST_BUTTON)
		button.icon_name = NightPainter.tower_icon(type)
		button.post = type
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
	var strong: bool = power > 0.25 or params.wind_turn != 0.0
	_wind_label.text = tr("NIGHT_WIND_STRONG" if strong else "NIGHT_WIND")
	_wind.queue_redraw()
	_shown_embers = -1
	_shown_kills = -1
	set_hint("")


func refresh(sim: NightSim, selected_type: int) -> void:
	_progress = sim.progress()
	if absf(_progress - _shown_progress) > 0.002:
		_shown_progress = _progress
		_clock.queue_redraw()
		_notes.queue_redraw()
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
		var held: String = Progress.clock(_shown_second)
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
			_boss_fall = sim.boss.round_share()
			_boss_bar.queue_redraw()


## The player aims a march: its button stays lit until the order is given.
func show_marching(on: bool) -> void:
	_march.selected = on


func show_speed(double: bool) -> void:
	_speed.text = "2x" if double else "1x"
	_speed.modulate = Palette.ACCENT_BRIGHT if double else Color.WHITE


## The window of the frame where the night is played, in the space of this control.
func field() -> Rect2:
	return Rect2(DOCK, BAR, maxf(size.x - DOCK * 2.0, 1.0), maxf(size.y - BAR, 1.0))


## The post buttons.
func tray() -> Control:
	return _tray


## Shows a hint (already translated text), or hides it with "".
func set_hint(text: String) -> void:
	_hint_card.say(text)


func hint_card() -> HintCard:
	return _hint_card


## An announcement in its own lane on the right. text is already translated. Dropped while
## the HUD is hushed.
func note(text: String, strong: bool = false, tag: String = "") -> void:
	if not hushed:
		_notes.say(text, strong, tag)


## While a boss falls or the night ends in its climax, no advice and no news: the old ones go
## at once, new ones are dropped.
func hush(on: bool) -> void:
	if on and not hushed:
		_notes.clear()
		set_hint("")
	hushed = on


func notes() -> NightNotes:
	return _notes


## The three sides of the frame, for the hint that must not stand on them.
func areas() -> Array[Rect2]:
	var found: Array[Rect2] = [_bar.get_global_rect()]
	for dock: Control in _docks:
		found.append(dock.get_global_rect())
	return found


## Everything in the frame that can be read, for the test that it all fits.
func parts() -> Array[Control]:
	var found: Array[Control] = [
		_night_label, _clock, _kills_label, _twist, _wind_label, _boss, _notes, _embers_label
	]
	found.append_array([_speed, _pause, _slots_label, _tray, _march, _pulse, _flare])
	return found


func hint_text() -> String:
	return _hint_card.text()


func tower_button_count() -> int:
	return _tower_buttons.size()


## Tower type of the tray button at a position in the tray, -1 when out of range.
func tray_type(index: int) -> int:
	if index < 0 or index >= _tower_buttons.size():
		return -1
	var type: int = _tower_buttons[index].get_meta(&"tower_type")
	return type


func _dock() -> VBoxContainer:
	var dock: VBoxContainer = VBoxContainer.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_theme_constant_override("separation", 8)
	add_child(dock)
	_docks.append(dock)
	return dock


func _arrange() -> void:
	_bar.position = Vector2.ZERO
	_bar.size = Vector2(size.x, BAR)
	for index: int in _docks.size():
		var dock: Control = _docks[index]
		var from: float = size.x - DOCK if index == 1 else 0.0
		dock.position = Vector2(from + PADDING, BAR + PADDING)
		dock.size = Vector2(DOCK - PADDING * 2.0, size.y - BAR - PADDING * 2.0)
	# The hint speaks the coordinates of the whole screen, like the view.
	_hint_card.position = -position
	_hint_card.size = size + position
	_hint_card.field = Rect2(position + field().position, field().size)


## The frame itself. It is drawn past the safe area, so a notch is a part of it.
func _draw_frame() -> void:
	HudPainter.frame(self, field(), BLEED)


func _space() -> Control:
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space


func _pair(parent: Control) -> VBoxContainer:
	var pair: VBoxContainer = VBoxContainer.new()
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override("separation", 0)
	parent.add_child(pair)
	return pair


func _build_night(row: Control) -> void:
	var name_pair: VBoxContainer = _pair(row)
	_night_label = _label(&"SubHeaderLabel")
	name_pair.add_child(_night_label)
	_twist = _label(&"SectionLabel")
	name_pair.add_child(_twist)
	var time_pair: VBoxContainer = _pair(row)
	_clock = Control.new()
	_clock.custom_minimum_size = Vector2(300.0, 34.0)
	_clock.draw.connect(_draw_clock)
	time_pair.add_child(_clock)
	var told: HBoxContainer = HBoxContainer.new()
	told.mouse_filter = Control.MOUSE_FILTER_IGNORE
	told.add_theme_constant_override("separation", 10)
	time_pair.add_child(told)
	_kills_label = _label(&"DimLabel")
	_kills_label.custom_minimum_size.x = 190.0
	told.add_child(_kills_label)
	_wind = Control.new()
	_wind.custom_minimum_size = Vector2(36.0, 34.0)
	_wind.draw.connect(_draw_wind)
	told.add_child(_wind)
	_wind_label = _label(&"DimLabel")
	told.add_child(_wind_label)


func _build_purse(dock: Control) -> void:
	_embers_icon = Control.new()
	_embers_icon.custom_minimum_size = Vector2(0.0, 56.0)
	_embers_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_embers_icon.draw.connect(HudPainter.embers.bind(_embers_icon))
	dock.add_child(_embers_icon)
	_embers_label = _label(&"StatLabel")
	_embers_label.add_theme_color_override("font_color", Palette.ACCENT_BRIGHT)
	_embers_label.add_theme_font_size_override("font_size", 38)
	_embers_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_embers_label.text = "0"
	dock.add_child(_embers_label)
	# A bare number in a corner says nothing to a new player: it is named.
	var embers_name: Label = _label(&"DimLabel")
	embers_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	embers_name.text = "HUD_EMBERS"
	embers_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dock.add_child(embers_name)
	_fit_into_dock(embers_name)
	_speed = _small_button("SpeedButton", "1x")
	_speed.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_speed.tooltip_text = "ACTION_SPEED"
	_speed.pressed.connect(speed_pressed.emit)
	dock.add_child(_speed)
	_pause = _small_button("PauseButton", "GAME_PAUSE")
	_pause.pressed.connect(pause_pressed.emit)
	dock.add_child(_pause)


func _small_button(button_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = button_name
	button.theme_type_variation = &"SmallButton"
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(DOCK - PADDING * 2.0, 64.0)
	return button


## Name and health of the boss.
func _build_boss() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.visible = false
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.custom_minimum_size.x = BOSS_WIDTH
	column.add_theme_constant_override("separation", 2)
	_boss = column
	_boss_name = _label(&"SectionLabel")
	_boss_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	_boss_name.text = EnemyTypes.NAME_KEYS[EnemyTypes.MOTH]
	column.add_child(_boss_name)
	_boss_bar = Control.new()
	_boss_bar.custom_minimum_size = Vector2(0.0, 30.0)
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.draw.connect(_draw_boss_bar)
	column.add_child(_boss_bar)
	return _boss


func _build_posts(dock: Control) -> void:
	_slots_label = _label(&"KeycapLabel")
	_slots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# With the larger letters of a phone "Posts 1/1" is wider than the dock: it breaks instead.
	_slots_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slots_label.custom_minimum_size.x = DOCK - PADDING * 2.0
	dock.add_child(_slots_label)
	_tray = VBoxContainer.new()
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.add_theme_constant_override("separation", 6)
	dock.add_child(_tray)


func _build_powers(dock: Control) -> void:
	_march = _power("MarchButton", "march", &"march")
	_march.tooltip_text = "ACTION_MARCH"
	_march.pressed.connect(march_pressed.emit)
	dock.add_child(_march)
	_pulse = _power("PulseButton", "pulse", &"action_secondary")
	_pulse.tooltip_text = "ACTION_ACTION_SECONDARY"
	_pulse.pressed.connect(pulse_pressed.emit)
	dock.add_child(_pulse)
	_flare = _power("FlareButton", "flame", &"flare")
	_flare.fill = 1.0
	_flare.button_down.connect(flare_changed.emit.bind(true))
	_flare.button_up.connect(flare_changed.emit.bind(false))
	dock.add_child(_flare)


func _power(button_name: String, icon: String, action: StringName) -> HudButton:
	var button: HudButton = HudButton.new()
	button.name = button_name
	button.icon_name = icon
	button.action = action
	button.custom_minimum_size = Vector2(POWER_BUTTON, POWER_BUTTON)
	return button


func _label(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if variation == &"DimLabel" or variation == &"KeycapLabel":
		UiText.grow_on_phone(label, variation)
	return label


## The larger words of a phone still leave a gap to the frame and to the edge of the glass.
func _fit_into_dock(label: Label) -> void:
	var font: Font = label.get_theme_font(&"font")
	var letters: int = label.get_theme_font_size(&"font_size")
	var wide: float = font.get_string_size(tr(label.text), 0, -1, letters).x
	var fits: float = (DOCK - 24.0) / maxf(wide, 1.0)
	if fits < 1.0:
		label.add_theme_font_size_override(&"font_size", floori(float(letters) * fits))


func _draw_clock() -> void:
	var sun: Color = Palette.EMBER if _last_night else Palette.ACCENT
	HudPainter.wick(_clock, _progress, sun, Palette.BACKGROUND, 0.8)


func _draw_horizon() -> void:
	var told: bool = _notes.get_child_count() > 0
	HudPainter.horizon(_notes, _place, 0.0 if _endless else _progress, told)


func _draw_wind() -> void:
	HudPainter.wind(_wind, _wind_angle)


func _draw_boss_bar() -> void:
	HudPainter.boss_bar(_boss_bar, _boss_share, _boss_bare, _boss_fall)


func _on_tower_pressed(type: int) -> void:
	tower_selected.emit(type)


func _on_device_changed(_device: int) -> void:
	_pause.queue_redraw()
