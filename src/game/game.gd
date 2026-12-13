class_name Game
extends Control
## The game screen: runs nights, shows the summary and the ember tree between them, saves.
## It turns input into NightInput and tower orders, steps the sim at a fixed rate and adds
## juice. Every rule lives in src/sim.

enum State { NIGHT, ENDING, SUMMARY, TREE, END }

const TICKS_PER_SECOND: int = 60
const CURSOR_SPEED: float = 430.0
const ENDING_SECONDS: float = 1.7
const DRAG_DISTANCE: float = 26.0
const DAWN_SECONDS: float = 4.5

var progress: Progress
var sim: NightSim
var state: State = State.TREE
var selected_type: int = TowerTypes.SPARK
## When set, the bot plays the nights (autoplay tool, attract runs).
var bot: BotPlayer

var _view: NightView
var _hud: NightHud
var _content: Control
var _ticker: FixedTick = FixedTick.new(TICKS_PER_SECOND)
var _shake: ScreenShake = ScreenShake.new()
var _input: NightInput = NightInput.new()
var _pause_menu: PauseMenu
var _overlay: Control
var _leaving: bool = false
var _cursor: Vector2 = Vector2(0.0, -90.0)
var _pad_cursor: bool = false
var _held: int = -1
var _press_at: Vector2 = Vector2.ZERO
var _flare_key: bool = false
var _flare_button: bool = false
var _flare_mouse: bool = false
var _pulse_asked: bool = false
var _lit_posts: int = 0
var _ending: float = 0.0
var _has_flared: bool = false
var _has_pulsed: bool = false
var _collect_pop: float = 0.0
var _collect_timer: float = 0.0
var _last_result: NightResult
var _last_records: PackedStringArray = PackedStringArray()


func _ready() -> void:
	# Clicks on the field must reach _unhandled_input.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress = Progress.from_save(Save.data)
	if progress.is_fresh():
		progress.run_seed = randi() & 0x7fffffff
	_view = NightView.new()
	_view.name = "NightView"
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_content = Control.new()
	_content.name = "Content"
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_hud = NightHud.new()
	_hud.name = "Hud"
	_content.add_child(_hud)
	_hud.tower_selected.connect(select_tower)
	_hud.pulse_pressed.connect(ask_pulse)
	_hud.flare_changed.connect(_on_flare_button)
	_hud.pause_pressed.connect(open_pause)
	Audio.play_night_loops()
	if progress.nights == 0:
		start_night()
	else:
		open_tree()


func _process(delta: float) -> void:
	_shake.strength = Settings.data.screen_shake
	_view.shake_offset = _shake.update(delta)
	match state:
		State.NIGHT:
			_run_night(delta)
		State.ENDING:
			_ending += delta
			if _ending >= ENDING_SECONDS:
				_show_outcome()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _pause_menu == null:
		get_viewport().set_input_as_handled()
		open_pause()
		return
	if state != State.NIGHT:
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		_pad_cursor = false
		_cursor = _view.to_world(motion.position)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		_pad_cursor = false
		_cursor = _view.to_world(button.position)
		if button.button_index == MOUSE_BUTTON_LEFT:
			_press(button.pressed)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_flare_mouse = button.pressed
	elif event.is_action_pressed(&"action_primary"):
		click(_cursor)
	elif event.is_action_pressed(&"action_secondary"):
		ask_pulse()
	elif event.is_action_pressed(&"tower_next"):
		cycle_tower(1)
	elif event.is_action_pressed(&"tower_prev"):
		cycle_tower(-1)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and key.keycode >= KEY_1 and key.keycode <= KEY_4:
			var type: int = _hud.tray_type(key.keycode - KEY_1)
			if type >= 0:
				select_tower(type)


func _notification(what: int) -> void:
	# Pause when the window loses focus or the app goes to the background.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and state == State.NIGHT and not DevTools.is_automated():
			# Deferred: the tree cannot take the menu while it passes the notification on.
			open_pause.call_deferred()


func view() -> NightView:
	return _view


func hud() -> NightHud:
	return _hud


func overlay() -> Control:
	return _overlay


func is_pause_open() -> bool:
	return _pause_menu != null


## Starts the next night with the saved tower layout.
func start_night() -> void:
	_close_overlay()
	var params: NightParams = progress.build_params()
	sim = NightSim.new(params, 1.0 / float(TICKS_PER_SECOND))
	for saved: Vector3 in progress.towers:
		sim.towers.restore(sim, int(saved.z), Vector2(saved.x, saved.y))
	for index: int in sim.towers.count:
		sim.towers.cooldown[index] = 0.0
	if not params.tower_unlocked[selected_type]:
		selected_type = TowerTypes.SPARK
	_view.sim = sim
	_view.anchor = Vector2(0.5, 0.5)
	_view.dawn = 0.0
	_view.out_amount = 0.0
	_view.clear_effects()
	_view.frame_light(params.light_radius)
	_hud.setup(params, progress.night_number())
	_hud.visible = true
	_ticker.reset()
	_held = -1
	_lit_posts = 0
	_flare_key = false
	_flare_button = false
	_flare_mouse = false
	_pulse_asked = false
	_collect_pop = 0.0
	state = State.NIGHT
	if bot != null:
		bot.place_towers(sim)


## A post can be moved with two clicks or dragged in one go.
func _press(pressed: bool) -> void:
	if pressed:
		click(_cursor)
		_press_at = _cursor
		return
	if _held >= 0 and _cursor.distance_to(_press_at) > DRAG_DISTANCE:
		if not click(_cursor):
			_held = -1


## Places, picks up or drops a tower at a world position. Returns true when it did.
func click(at: Vector2) -> bool:
	if state != State.NIGHT:
		return false
	var towers: NightTowers = sim.towers
	if _held >= 0:
		if towers.move(sim, _held, at):
			_held = -1
			_placed(at)
			return true
		_denied()
		return false
	var under: int = towers.at(at)
	if under >= 0:
		_held = under
		Audio.play_ui(&"ui_click")
		return true
	if towers.place(sim, selected_type, at) >= 0:
		_placed(at)
		return true
	_denied()
	return false


func select_tower(type: int) -> void:
	if sim == null or type < 0 or type >= TowerTypes.COUNT or not sim.params.tower_unlocked[type]:
		return
	selected_type = type
	Audio.play_ui(&"ui_hover")


func cycle_tower(step: int) -> void:
	var type: int = selected_type
	for attempt: int in TowerTypes.COUNT:
		type = posmod(type + step, TowerTypes.COUNT)
		if sim.params.tower_unlocked[type]:
			select_tower(type)
			return


func ask_pulse() -> void:
	_pulse_asked = true


func open_tree() -> void:
	_close_overlay()
	state = State.TREE
	sim = null
	_view.sim = null
	_view.anchor = TreeScreen.lantern_anchor(_view.size)
	_view.dawn = 0.0
	_view.out_amount = 0.0
	_show_next_night()
	_view.ghost_type = -1
	_view.glare = 0.0
	_view.cursor_visible = false
	_hud.visible = false
	var tree: TreeScreen = TreeScreen.new()
	tree.progress = progress
	tree.full_game = Platform.entitlements.is_full_game()
	tree.night_requested.connect(start_night)
	tree.bought.connect(_on_bought)
	_set_overlay(tree)


func open_pause() -> void:
	if _pause_menu != null or _leaving or SceneRouter.is_transitioning:
		return
	get_tree().paused = true
	Events.pause_changed.emit(true)
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_on_menu_requested)
	UiOverlay.open(_content, _pause_menu, self)


## Writes the progress into the save file.
func save_progress() -> void:
	progress.write_save(Save.data)
	Save.save_game()


func _run_night(delta: float) -> void:
	_update_cursor(delta)
	var steps: int = _ticker.advance(delta)
	for tick: int in steps:
		if bot != null:
			var chosen: NightInput = bot.decide(sim)
			_input.cursor = chosen.cursor
			_input.cursor_active = chosen.cursor_active
			_input.flare = chosen.flare
			_input.pulse = chosen.pulse
		else:
			_input.cursor = _cursor
			_input.cursor_active = true
			_input.flare = _flare_key or _flare_button or _flare_mouse
			_input.pulse = _pulse_asked
		_pulse_asked = false
		var was_flaring: bool = sim.flaring
		sim.step(_input)
		_view.consume_events(sim)
		_react(was_flaring)
		if sim.over:
			_begin_ending()
			break
	_collect_timer += delta
	if _collect_timer >= 0.6 and _collect_pop >= 1.0:
		_view.pop_text("+%d" % int(_collect_pop), Vector2(0.0, -62.0), Palette.ACCENT_BRIGHT)
		_collect_pop = 0.0
		_collect_timer = 0.0
	Audio.follow_night(delta, sim.e_count, sim.flame / sim.params.flame_max, sim.flaring)
	_hud.refresh(sim, selected_type)
	_hud.set_hint(_hint())
	_update_ghost()


## Sounds, shake and toasts for what happened in the last sim step.
func _react(was_flaring: bool) -> void:
	var kills: int = sim.ev_kills.size() / 3
	if kills > 0:
		for index: int in range(2, sim.ev_kills.size(), 3):
			var type: int = int(sim.ev_kills[index])
			Audio.play_sfx_limited(NightSounds.KILLS[type], 0.05, 0.18)
			if type == EnemyTypes.HULK:
				var at: Vector2 = Vector2(sim.ev_kills[index - 2], sim.ev_kills[index - 1])
				_shake.add_trauma(0.3)
				HitStop.trigger(get_tree(), 0.04)
				_view.pop_text(tr(EnemyTypes.NAME_KEYS[type]), at, Palette.NIGHT)
	if not sim.towers.ev_shots.is_empty():
		var first: int = sim.towers.ev_shots[0]
		var sound: StringName = &"bell" if sim.towers.type[first] == TowerTypes.BELL else &"shot"
		Audio.play_sfx_limited(sound, 0.07 if sound == &"shot" else 0.5, 0.15)
	if not sim.towers.ev_blasts.is_empty():
		Audio.play_sfx_limited(&"blast", 0.08, 0.1)
		_shake.add_trauma(0.22)
	if sim.ev_bite > 0.0:
		Audio.play_sfx_limited(&"bite", 0.08, 0.1)
		_shake.add_trauma(0.25 + 0.06 * sim.ev_bite)
	if sim.embers.ev_collected > 0.0:
		_collect_pop += sim.embers.ev_collected
		Audio.play_ember()
	if sim.ev_pulse:
		_has_pulsed = true
		Audio.play_sfx(&"pulse")
		_shake.add_trauma(0.5)
		HitStop.trigger(get_tree(), 0.05)
	if sim.flaring and not was_flaring:
		_has_flared = true
		Audio.play_sfx_limited(&"flare", 0.3)
	if sim.ev_surge:
		Audio.play_sfx(&"surge")
	if sim.ev_front and sim.time > 1.0:
		Audio.play_sfx(&"turn")
	_watch_posts()
	var fresh: int = progress.meet_types(sim.ev_new_types)
	for type: int in range(1, EnemyTypes.COUNT):
		if fresh & (1 << type) != 0:
			var who: String = tr(EnemyTypes.NAME_KEYS[type])
			Events.toast_requested.emit(tr("TOAST_NEW_ENEMY").format({"name": who}))


## A post that loses the light says so once.
func _watch_posts() -> void:
	var towers: NightTowers = sim.towers
	var lit: int = 0
	for index: int in towers.count:
		lit += towers.active[index]
	if lit < _lit_posts:
		Audio.play_sfx_limited(&"dark", 0.6)
		for index: int in towers.count:
			if towers.active[index] == 0:
				_view.spawn_fx(NightView.FX_PUFF, towers.position(index), 70.0)
	_lit_posts = lit


func _update_cursor(delta: float) -> void:
	var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if move != Vector2.ZERO:
		_pad_cursor = true
		var reach: float = sim.light * 1.6
		_cursor = (_cursor + move * CURSOR_SPEED * delta).limit_length(reach)
	_flare_key = Input.is_action_pressed(&"flare")
	_view.cursor_at = _cursor
	_view.cursor_visible = _pad_cursor
	_view.cursor_reach = sim.params.collect_radius if _pad_cursor else 0.0


func _update_ghost() -> void:
	var towers: NightTowers = sim.towers
	_view.held_tower = _held
	_view.hover_tower = -1
	_view.ghost_type = -1
	_view.glare = 0.0
	if bot != null:
		return
	if _held >= 0:
		_view.ghost_type = towers.type[_held]
		_view.ghost_ok = towers.can_place(sim, towers.type[_held], _cursor, _held)
		_view.ghost_range = towers.reach(sim, _held)
	elif towers.at(_cursor) >= 0:
		_view.hover_tower = towers.at(_cursor)
	elif towers.slots_free(sim) > 0 and _cursor.length() < sim.light * 1.5:
		_view.ghost_type = selected_type
		_view.ghost_ok = towers.can_place(sim, selected_type, _cursor)
		_view.ghost_range = TowerTypes.RANGE[selected_type] * sim.params.range_mult
	_view.ghost_at = _cursor
	if _view.ghost_type >= 0:
		_view.glare = towers.nearest(sim)


## The one hint that matters most right now, already translated. "" for none.
func _hint() -> String:
	if bot != null:
		return ""
	var key: String = _post_hint()
	if not key.is_empty():
		return tr(key)
	var lantern: Array[StringName] = _lantern_hint()
	if not lantern.is_empty():
		return _with_key(String(lantern[0]), lantern[1])
	if progress.nights == 0 and sim.time < 14.0:
		return tr("TUTORIAL_LIGHT")
	if progress.nights <= 1 and sim.embers.count >= 4 and not sim.params.auto_collect:
		return tr("TUTORIAL_EMBERS")
	if sim.params.final_night and sim.time < 8.0:
		return tr("TUTORIAL_LAST_NIGHT")
	return ""


## Hints about posts, the side of the horde and the wind.
func _post_hint() -> String:
	if _held >= 0:
		return "TUTORIAL_DROP"
	if sim.towers.count == 0:
		var touch: bool = InputHints.device == InputGlyphs.Device.TOUCH
		return "TUTORIAL_PLACE_TOUCH" if touch else "TUTORIAL_PLACE"
	if sim.towers.slots_free(sim) > 0 and sim.time < 20.0:
		return "TUTORIAL_SLOT"
	if progress.nights <= 2 and sim.director.front_warning:
		return "TUTORIAL_TURN"
	if progress.nights <= 2 and sim.lit_count() >= 2 and sim.towers.side_is_empty(sim):
		return "TUTORIAL_SIDE"
	if progress.depth == NightParams.WIND_DEPTH and sim.time < 7.0:
		return "TUTORIAL_WIND"
	return ""


## Hints that name a lantern control: the text key and the action, or nothing.
func _lantern_hint() -> Array[StringName]:
	if sim.glooms_at_edge > 0 and sim.kills_by_type[EnemyTypes.GLOOM] == 0:
		return [&"TUTORIAL_GLOOM", &"flare"]
	if progress.nights <= 1 and not _has_flared and sim.lit_count() >= 3:
		return [&"TUTORIAL_FLARE", &"flare"]
	if sim.params.pulse_unlocked and not _has_pulsed and sim.pulse_ready():
		if sim.count_within(sim.light * 0.6) >= 3:
			return [&"TUTORIAL_PULSE", &"action_secondary"]
	return []


func _with_key(key: String, action: StringName) -> String:
	var glyph: String = InputHints.glyph(action)
	if glyph.is_empty():
		return tr(key + "_TOUCH")
	return tr(key).format({"key": glyph})


func _placed(at: Vector2) -> void:
	Audio.play_sfx(&"place", 0.05)
	for spark: int in 6:
		_view.spawn_fx(NightView.FX_SPARK, at, 12.0)
	_view.spawn_fx(NightView.FX_BLAST, at, 70.0)
	progress.set_towers(sim.towers.layout())


func _denied() -> void:
	Audio.play_ui(&"ui_error")
	if sim.towers.slots_free(sim) <= 0 and _held < 0:
		Events.toast_requested.emit("TOAST_NO_SLOT")


func _begin_ending() -> void:
	state = State.ENDING
	_ending = 0.0
	_view.ghost_type = -1
	_view.held_tower = -1
	_view.glare = 0.0
	_hud.set_hint("")
	progress.set_towers(sim.towers.layout())
	_last_result = sim.result()
	_last_records = progress.apply_result(_last_result)
	save_progress()
	_report_platform(_last_result)
	var tween: Tween = create_tween()
	if _last_result.survived:
		Audio.play_sfx(&"dawn" if _last_result.final_night else &"night_won")
		var height: float = 1.0 if _last_result.final_night else 0.55
		var seconds: float = DAWN_SECONDS if _last_result.final_night else ENDING_SECONDS
		tween.tween_property(_view, "dawn", height, seconds).set_ease(Tween.EASE_OUT)
	else:
		Audio.play_sfx(&"night_lost")
		_shake.add_trauma(0.8)
		tween.tween_property(_view, "out_amount", 1.0, 0.5)
	if _last_result.final_night and _last_result.survived:
		_ending = ENDING_SECONDS - DAWN_SECONDS


func _show_outcome() -> void:
	_hud.visible = false
	if _last_result.final_night and _last_result.survived:
		state = State.END
		var screen: EndScreen = EndScreen.new()
		screen.progress = progress
		screen.demo = Platform.entitlements.is_demo()
		screen.continued.connect(open_tree)
		screen.menu_requested.connect(_on_menu_requested)
		_set_overlay(screen)
		return
	state = State.SUMMARY
	var summary: SummaryPanel = SummaryPanel.new()
	summary.result = _last_result
	summary.records = _last_records
	summary.night_number = progress.nights
	summary.embers_to_next = progress.embers_to_next(Platform.entitlements.is_full_game())
	summary.continued.connect(open_tree)
	_set_overlay(summary)


func _report_platform(result: NightResult) -> void:
	if not GameConfig.may_write_to_platform(Platform.backend.backend_name()):
		return
	Platform.backend.add_stat_int(GameConfig.STAT_KILLS, result.kills)
	Platform.backend.add_stat_int(GameConfig.STAT_NIGHTS, 1)
	if result.survived:
		Platform.backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_NIGHT)
		if result.final_night:
			Platform.backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_DAWN)
	Platform.backend.store_stats()


func _set_overlay(screen: Control) -> void:
	_close_overlay()
	_overlay = screen
	_content.add_child(screen)


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_content.remove_child(_overlay)
		_overlay.queue_free()
	_overlay = null


func _on_bought(_id: String) -> void:
	save_progress()
	_show_next_night()


## The lantern under the tree already burns in the light and the wind of the next night.
func _show_next_night() -> void:
	var params: NightParams = progress.build_params()
	_view.idle_light = params.light_radius
	_view.idle_wind = Vector2.RIGHT.rotated(params.wind_angle) * params.wind_power
	_view.frame_light(_view.idle_light)


func _on_flare_button(held: bool) -> void:
	_flare_button = held


func _on_resumed() -> void:
	_pause_menu = null
	get_tree().paused = false
	Events.pause_changed.emit(false)


## Leaving in the middle of a night keeps the embers gathered so far.
func _on_menu_requested() -> void:
	_leaving = true
	if state == State.NIGHT and sim != null:
		sim.embers.bank_all()
		progress.set_towers(sim.towers.layout())
		progress.apply_result(sim.result())
	save_progress()
	SceneRouter.go_to_menu()
