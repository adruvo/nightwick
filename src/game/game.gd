class_name Game
extends Control
## The game screen: runs nights, shows the summary and the ember tree between them, saves.
## It turns input into NightInput and tower orders, steps the sim at a fixed rate and adds
## juice. Every rule lives in src/sim.

enum State { NIGHT, ENDING, SUMMARY, TREE, END, MAP }

const TICKS_PER_SECOND: int = 60
const CURSOR_SPEED: float = 430.0
const ENDING_SECONDS: float = 1.7
const DRAG_DISTANCE: float = 26.0
const DAWN_SECONDS: float = 5.4
## The sun is up this long before the words come, so the place is seen in daylight.
const DAY_SECONDS: float = 1.6
## Enough for double speed on a slow frame.
const MOST_TICKS: int = 8

var progress: Progress
var sim: NightSim
var state: State = State.TREE
var selected_type: int = TowerTypes.SPARK
## When set, the bot plays the nights (autoplay tool, attract runs).
var bot: BotPlayer

var _view: NightView
var _hud: NightHud
var _content: Control
var _ticker: FixedTick = FixedTick.new(TICKS_PER_SECOND, MOST_TICKS)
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
var _ending: float = 0.0
var _hints: NightHints = NightHints.new()
## A march is being aimed: with the key held, or after a press of its button.
var _march_key: bool = false
var _march_button: bool = false
var _march_asked: bool = false
var _twists: TwistPanel
var _feedback: NightFeedback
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
	_feedback = NightFeedback.new(_view, _shake)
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
	_hud.march_pressed.connect(aim_march)
	_hud.speed_pressed.connect(toggle_speed)
	_hud.show_speed(Settings.data.double_speed)
	Events.setting_changed.connect(_on_setting_changed)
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
	elif event.is_action_pressed(&"speed"):
		toggle_speed()
	elif event.is_action_pressed(&"march"):
		_march_key = true
	elif event.is_action_released(&"march"):
		if _march_key:
			order_march()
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


## Starts the next night with the saved tower layout. choice is what the player picked in
## the twist panel, see Progress.build_params.
func start_night(choice: String = "") -> void:
	_close_overlay()
	var params: NightParams = progress.build_params(choice)
	sim = NightSim.new(params, 1.0 / float(TICKS_PER_SECOND))
	for saved: Vector3 in progress.towers:
		sim.towers.restore(sim, int(saved.z), Vector2(saved.x, saved.y))
	for index: int in sim.towers.count:
		sim.towers.cooldown[index] = 0.0
	if not params.tower_unlocked[selected_type]:
		selected_type = TowerTypes.SPARK
	_view.show_place(progress.place)
	_view.sim = sim
	_view.anchor = Vector2(0.5, 0.5)
	_view.dawn = 0.0
	_view.out_amount = 0.0
	_view.clear_effects()
	_view.frame_light(params.light_radius)
	_hud.setup(params, progress.night_number())
	_hud.visible = true
	_hud.modulate.a = 1.0
	_ticker.reset()
	_held = -1
	_flare_key = false
	_flare_button = false
	_flare_mouse = false
	_pulse_asked = false
	_march_key = false
	_march_button = false
	_march_asked = false
	_hud.show_marching(false)
	_feedback.reset()
	state = State.NIGHT
	if bot != null:
		bot.place_towers(sim)


## A post can be moved with two clicks or dragged in one go.
func _press(pressed: bool) -> void:
	if pressed and _march_button:
		order_march()
		_press_at = _cursor
		return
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


## The march button: the next click or tap on the field is where the posts go.
func aim_march() -> void:
	if state != State.NIGHT:
		return
	_held = -1
	_march_button = not _march_button
	Audio.play_ui(&"ui_click")


## Gives the order to march towards the pointer.
func order_march() -> void:
	_march_key = false
	_march_button = false
	if state != State.NIGHT:
		return
	if sim.towers.can_march(sim):
		_march_asked = true
		return
	Audio.play_ui(&"ui_error")
	if sim.params.rooted:
		Events.toast_requested.emit("TOAST_ROOTED")
	elif sim.oil < sim.params.march_oil:
		Events.toast_requested.emit("TOAST_NO_OIL")


func toggle_speed() -> void:
	Settings.set_double_speed(not Settings.data.double_speed)
	Audio.play_ui(&"ui_click")


func open_tree() -> void:
	_leave_night()
	state = State.TREE
	_view.anchor = TreeScreen.lantern_anchor(_view.size)
	var tree: TreeScreen = TreeScreen.new()
	tree.progress = progress
	tree.full_game = Platform.entitlements.is_full_game()
	tree.night_requested.connect(ask_night)
	tree.map_requested.connect(open_map)
	tree.bought.connect(_on_bought)
	_set_overlay(tree)


## The road with all places. Opens from the tree and after a dawn.
func open_map() -> void:
	_leave_night()
	state = State.MAP
	_view.anchor = Vector2(0.5, 0.62)
	var map: JourneyScreen = JourneyScreen.new()
	map.progress = progress
	map.full_game = Platform.entitlements.is_full_game()
	map.demo = Platform.entitlements.is_demo()
	map.place_shown.connect(_view.show_place)
	map.travelled.connect(_on_travelled)
	map.closed.connect(open_tree)
	map.unlock_requested.connect(Platform.entitlements.purchase_full_game)
	_set_overlay(map)


## Begins the next night, or lets the player pick a twist for it first.
func ask_night() -> void:
	if not progress.needs_choice():
		start_night()
		return
	if _twists != null:
		return
	_twists = TwistPanel.new()
	_twists.progress = progress
	_twists.finished.connect(_on_twist)
	UiOverlay.open(_content, _twists, self)


func twists() -> TwistPanel:
	return _twists


func _on_twist(choice: String) -> void:
	_twists = null
	if not choice.is_empty():
		start_night(choice)


func _on_travelled() -> void:
	save_progress()
	open_tree()


## No night runs: the view shows the quiet lantern of the place.
func _leave_night() -> void:
	_close_overlay()
	sim = null
	_view.sim = null
	_view.dawn = 0.0
	_view.out_amount = 0.0
	_view.show_place(progress.place)
	_show_next_night()
	_view.ghost_type = -1
	_view.glare = 0.0
	_view.cursor_visible = false
	_hud.visible = false


func open_pause() -> void:
	if _pause_menu != null or _twists != null or _leaving or SceneRouter.is_transitioning:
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
	var speed: float = 2.0 if Settings.data.double_speed else 1.0
	var steps: int = _ticker.advance(delta * speed)
	for tick: int in steps:
		if bot != null:
			var chosen: NightInput = bot.decide(sim)
			_input.cursor = chosen.cursor
			_input.cursor_active = chosen.cursor_active
			_input.flare = chosen.flare
			_input.pulse = chosen.pulse
			_input.march = chosen.march
		else:
			_input.cursor = _cursor
			_input.cursor_active = true
			_input.flare = _flare_key or _flare_button or _flare_mouse
			_input.pulse = _pulse_asked
			_input.march = _march_asked
		_pulse_asked = false
		_march_asked = false
		var was_flaring: bool = sim.flaring
		sim.step(_input)
		_view.consume_events(sim)
		_feedback.react(sim, progress, was_flaring)
		_hints.watch(sim)
		if sim.over:
			_begin_ending()
			break
	_feedback.count_embers(delta)
	Audio.follow_night(delta, sim.e_count, sim.flame / sim.params.flame_max, sim.flaring)
	_hud.refresh(sim, selected_type)
	_hud.clear_view(delta, sim, _view)
	_hud.show_marching(_march_button or _march_key)
	_hud.set_hint(_hint())
	_update_ghost()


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
	_view.march_spots.clear()
	if bot != null:
		return
	if _march_key or _march_button:
		_view.march_spots = towers.plan_march(sim, _cursor.angle()).duplicate()
		_view.march_ok = towers.can_march(sim)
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


func _hint() -> String:
	if bot != null:
		return ""
	return _hints.pick(sim, progress, _held >= 0, _march_key or _march_button)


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
	_view.march_spots.clear()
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
		var seconds: float = (
			DAWN_SECONDS - DAY_SECONDS if _last_result.final_night else ENDING_SECONDS
		)
		tween.tween_property(_view, "dawn", height, seconds).set_ease(Tween.EASE_OUT)
	else:
		Audio.play_sfx(&"night_lost")
		_shake.add_trauma(0.8)
		tween.tween_property(_view, "out_amount", 1.0, 0.5)
	if _last_result.final_night and _last_result.survived:
		_ending = ENDING_SECONDS - DAWN_SECONDS
		tween.parallel().tween_property(_hud, "modulate:a", 0.0, 0.8)


func _show_outcome() -> void:
	_hud.visible = false
	if _last_result.final_night and _last_result.survived:
		state = State.END
		var screen: EndScreen = EndScreen.new()
		screen.progress = progress
		create_tween().tween_property(_view, "anchor:x", EndScreen.VIEW_X, 0.9).set_trans(
			Tween.TRANS_CUBIC
		)
		screen.demo = Platform.entitlements.is_demo()
		screen.full_game = Platform.entitlements.is_full_game()
		screen.continued.connect(open_map)
		screen.unlock_requested.connect(Platform.entitlements.purchase_full_game)
		screen.menu_requested.connect(_on_menu_requested)
		_set_overlay(screen)
		return
	state = State.SUMMARY
	var summary: SummaryPanel = SummaryPanel.new()
	summary.result = _last_result
	summary.records = _last_records
	summary.night_number = progress.nights
	summary.nights_to_dawn = progress.nights_to_dawn() if not progress.dawn_reached else -1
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
	FlashGuard.screen_changes()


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


func _on_setting_changed(key: StringName) -> void:
	if key == &"double_speed" or key == &"":
		_hud.show_speed(Settings.data.double_speed)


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
