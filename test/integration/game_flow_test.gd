extends GdUnitTestSuite
## Runs the game scene: a night, placing posts, pause, the summary, the tree, the dawn.

const GAME: String = "res://src/game/game.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("game_flow")
	DevTools.force_automated = true


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()


func after_test() -> void:
	get_tree().paused = false
	Input.action_release(&"flare")
	Engine.time_scale = 1.0


func after() -> void:
	DevTools.force_automated = false
	Settings.set_reduced_motion(false)


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func _open(progress: Progress = null) -> GdUnitSceneRunner:
	if progress != null:
		progress.write_save(Save.data)
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	return runner


func _game(runner: GdUnitSceneRunner) -> Game:
	var game: Game = runner.scene()
	return game


func _wait_for(runner: GdUnitSceneRunner, wanted: Game.State) -> void:
	var game: Game = _game(runner)
	Engine.time_scale = 8.0
	for wait: int in 1200:
		await runner.simulate_frames(1)
		if game.state == wanted:
			break
	Engine.time_scale = 1.0


func test_fresh_game_starts_in_night_one_with_a_hint() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	assert_int(game.state).is_equal(Game.State.NIGHT)
	assert_object(game.sim).is_not_null()
	await runner.simulate_frames(20)
	assert_int(game.sim.ticks).is_greater(0)
	assert_str(game.hud().hint_text()).is_not_empty()
	assert_int(game.hud().tower_button_count()).is_equal(1)


func test_click_places_a_post_and_a_second_click_moves_it() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	assert_bool(game.click(Vector2(5.0, 0.0))).is_false()
	assert_bool(game.click(Vector2(110.0, 0.0))).is_true()
	assert_int(game.sim.towers.count).is_equal(1)
	assert_bool(game.click(Vector2(0.0, 115.0))).is_false()
	assert_bool(game.click(Vector2(110.0, 0.0))).is_true()
	assert_bool(game.click(Vector2(0.0, 115.0))).is_true()
	assert_vector(game.sim.towers.position(0)).is_equal(Vector2(0.0, 115.0))


func test_a_press_is_one_order() -> void:
	var controls: NightControls = NightControls.new()
	var input: NightInput = NightInput.new()
	controls.pulse_asked = true
	controls.flare_button = true
	controls.steer(Vector2.RIGHT, 10.0, 80.0)
	controls.fill(input)
	assert_bool(input.pulse and input.flare and controls.pad_cursor).is_true()
	assert_float(input.cursor.length()).is_equal_approx(80.0, 0.01)
	controls.fill(input)
	assert_bool(input.pulse).is_false()
	controls.march_button = true
	assert_bool(controls.is_aiming()).is_true()
	controls.reset()
	assert_bool(controls.is_aiming() or controls.flare_button).is_false()


func test_the_first_post_is_offered_towards_the_horde() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	while game.sim.ticks < 2:
		await runner.simulate_frames(1)
	await _key(runner, KEY_E)
	assert_int(game.sim.towers.count).is_equal(1)
	var at: float = game.sim.towers.position(0).angle()
	assert_float(absf(angle_difference(at, game.sim.director.front_angle))).is_less(0.6)


func test_the_hint_to_move_posts_stays_until_one_was_moved() -> void:
	var hints: NightHints = NightHints.new()
	var progress: Progress = Progress.new()
	progress.nights = 6
	var sim: NightSim = NightSim.new(progress.build_params())
	sim.towers.place(sim, TowerTypes.SPARK, Vector2(110.0, 0.0))
	sim.director.front_warning = true
	var turn: String = TranslationServer.translate(&"TUTORIAL_TURN")
	assert_str(hints.pick(sim, progress, false, false)).is_equal(turn)
	# It points at the eyes, the side the horde comes from next.
	sim.director.next_front_angle = 2.0
	var eyes: Vector3 = hints.target(sim)
	assert_float(Vector2(eyes.x, eyes.y).angle()).is_equal_approx(2.0, 0.01)
	hints.has_moved = true
	assert_str(hints.pick(sim, progress, false, false)).is_not_equal(turn)


func test_the_road_and_put_all_out_wait_until_they_are_useful() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 1
	var runner: GdUnitSceneRunner = await _open(progress)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	assert_bool(tree.map_button().visible).is_false()
	assert_bool(tree.clear_button().visible).is_false()


func test_mouse_click_on_the_field_places_a_post() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	var at: Vector2 = game.view().to_screen(Vector2(-100.0, 45.0))
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await runner.simulate_frames(2)
	assert_int(game.sim.towers.count).is_equal(1)
	assert_float(game.sim.towers.position(0).distance_to(Vector2(-100.0, 45.0))).is_less(3.0)


func test_flare_key_and_tower_keys() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 3
	progress.owned["slot_2"] = true
	progress.owned["bell"] = true
	progress.owned["pulse"] = true
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	assert_int(game.state).is_equal(Game.State.TREE)
	game.start_night()
	await runner.simulate_frames(2)
	assert_int(game.hud().tower_button_count()).is_equal(2)
	await _key(runner, KEY_2)
	assert_int(game.selected_type).is_equal(TowerTypes.BELL)
	await _key(runner, KEY_TAB)
	assert_int(game.selected_type).is_equal(TowerTypes.SPARK)
	game.cycle_tower(-1)
	assert_int(game.selected_type).is_equal(TowerTypes.BELL)
	game.select_tower(TowerTypes.MORTAR)
	assert_int(game.selected_type).is_equal(TowerTypes.BELL)
	Input.action_press(&"flare")
	await runner.simulate_frames(20)
	assert_bool(game.sim.flaring).is_true()
	Input.action_release(&"flare")
	await runner.simulate_frames(5)
	assert_bool(game.sim.flaring).is_false()
	await _key(runner, KEY_Q)
	await runner.simulate_frames(3)
	assert_bool(game.sim.pulse_ready()).is_false()


func test_leaving_the_app_opens_a_visible_pause_menu_and_back_closes_it() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	DevTools.force_automated = false
	# The way the engine sends it: to the whole tree, which is locked meanwhile.
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await runner.simulate_frames(4)
	DevTools.force_automated = true
	assert_bool(game.is_pause_open()).is_true()
	assert_object(runner.find_child("PauseMenu", true, false)).is_not_null()
	Mobile.press_back()
	await runner.simulate_frames(3)
	assert_bool(game.is_pause_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_pause_stops_the_night_and_escape_resumes() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	await _key(runner, KEY_ESCAPE)
	var menu: PauseMenu = runner.find_child("PauseMenu")
	assert_object(menu).is_not_null()
	assert_bool(get_tree().paused).is_true()
	assert_bool(game.is_pause_open()).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(menu.resume_button())
	var ticks: int = game.sim.ticks
	await runner.simulate_frames(10)
	assert_int(game.sim.ticks).is_equal(ticks)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(5)
	assert_bool(get_tree().paused).is_false()
	assert_object(runner.find_child("PauseMenu", true, false)).is_null()
	assert_int(game.sim.ticks).is_greater(ticks)


func test_pause_menu_opens_settings_and_main_menu_asks_first() -> void:
	var runner: GdUnitSceneRunner = await _open()
	await _key(runner, KEY_ESCAPE)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	assert_object(runner.find_child("SettingsScreen")).is_not_null()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("PauseMenu")).is_not_null()
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	assert_object(runner.find_child("ConfirmDialog")).is_not_null()
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ConfirmDialog", true, false)).is_null()
	assert_bool(get_tree().paused).is_true()
	await _key(runner, KEY_ESCAPE)


func test_lost_night_shows_summary_saves_and_opens_the_tree() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	game.click(Vector2(110.0, 0.0))
	game.sim.embers.bank = 40.0
	game.sim.flame = 0.5
	game.sim.spawn_enemy(EnemyTypes.HULK, 30.0, 0.0)
	await _wait_for(runner, Game.State.SUMMARY)
	assert_int(game.state).is_equal(Game.State.SUMMARY)
	var summary: SummaryPanel = runner.find_child("SummaryPanel")
	assert_bool(summary.result.survived).is_false()
	assert_int(summary.result.culprit).is_equal(EnemyTypes.HULK)
	assert_int(game.progress.nights).is_equal(1)
	assert_int(game.progress.embers).is_equal(40)
	var saved: Progress = Progress.from_save(Save.data)
	assert_int(saved.embers).is_equal(40)
	assert_int(saved.towers.size()).is_equal(1)
	summary.continue_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_int(game.state).is_equal(Game.State.TREE)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	assert_str(tree.chosen()).is_equal("ember_1")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(tree.node_button("ember_1"))
	await _key(runner, KEY_ENTER)
	assert_bool(game.progress.has_node("ember_1")).is_true()
	assert_bool(Progress.from_save(Save.data).has_node("ember_1")).is_true()
	assert_bool(tree.buy("flame_3")).is_false()
	tree.choose("slot_2")
	assert_str(tree.chosen()).is_equal("slot_2")
	await runner.simulate_frames(3)
	# The numbers of the lantern take only the room the card has: nothing is pushed off it. But
	# light, oil, flame and posts always stand there, whatever the node has to say.
	assert_int(tree.numbers().shown() % 2).is_equal(0)
	for id: String in SkillTree.ids():
		tree.choose(id)
		await runner.simulate_frames(2)
		assert_int(tree.numbers().shown()).override_failure_message(id).is_greater_equal(4)
		var bottom: float = tree.begin_button().get_global_rect().end.y
		assert_float(bottom).override_failure_message(id).is_less_equal(
			tree.get_global_rect().end.y
		)
	tree.choose("slot_2")
	await _key(runner, KEY_Q)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(tree.begin_button())
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_int(game.state).is_equal(Game.State.NIGHT)
	assert_int(game.sim.towers.count).is_equal(1)
	assert_object(runner.find_child("TreeScreen", true, false)).is_null()


func test_survived_night_goes_deeper() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	game.sim.time = game.sim.params.duration - 0.05
	await _wait_for(runner, Game.State.SUMMARY)
	var summary: SummaryPanel = runner.find_child("SummaryPanel")
	assert_bool(summary.result.survived).is_true()
	assert_int(game.progress.depth).is_equal(1)


func test_winning_the_last_night_shows_the_dawn_and_the_tree_stays_open() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 20
	progress.depth = Places.NIGHTS_TO_DAWN[0]
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	tree.begin_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(game.sim.params.final_night).is_true()
	game.sim.time = game.sim.params.duration - 0.05
	# The sun waits until the boss of the place has fallen.
	await runner.simulate_frames(30)
	assert_int(game.state).is_equal(Game.State.NIGHT)
	game.sim.boss.mood = NightBoss.Mood.DEAD
	await _wait_for(runner, Game.State.END)
	assert_int(game.state).is_equal(Game.State.END)
	assert_bool(Progress.from_save(Save.data).dawn_reached).is_true()
	var end: EndScreen = runner.find_child("EndScreen")
	assert_bool(end.demo).is_equal(Platform.entitlements.is_demo())
	end.continue_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_int(game.state).is_equal(Game.State.MAP)
	var map: JourneyScreen = runner.find_child("JourneyScreen")
	assert_int(map.chosen()).is_equal(Places.FEN)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(map.stop(Places.FEN))
	await _key(runner, KEY_ENTER)
	assert_int(game.state).is_equal(Game.State.TREE)
	assert_int(game.progress.place).is_equal(Places.FEN)
	assert_int(Progress.from_save(Save.data).place).is_equal(Places.FEN)


func test_a_night_tried_before_asks_for_a_twist() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 5
	progress.depth = 1
	progress.tries = 1
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	tree.begin_button().pressed.emit()
	await runner.simulate_frames(2)
	assert_object(game.twists()).is_not_null()
	assert_int(game.twists().cards().size()).is_equal(2)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(game.twists().cards()[0])
	await _key(runner, KEY_ESCAPE)
	assert_object(game.twists()).is_null()
	assert_int(game.state).is_equal(Game.State.TREE)
	tree.begin_button().pressed.emit()
	await runner.simulate_frames(2)
	await _key(runner, KEY_RIGHT)
	await _key(runner, KEY_ENTER)
	assert_int(game.state).is_equal(Game.State.NIGHT)
	assert_str(game.sim.params.modifier).is_equal(progress.choices()[1])


func test_the_last_night_is_a_third_card_once_it_was_lost() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 9
	progress.tries = 1
	progress.depth = Places.NIGHTS_TO_DAWN[0]
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	game.ask_night()
	await runner.simulate_frames(2)
	assert_int(game.twists().cards().size()).is_equal(3)
	await _key(runner, KEY_ENTER)
	assert_bool(game.sim.params.final_night).is_true()


func test_march_key_shows_the_spots_and_moves_every_post() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 3
	for id: String in ["slot_2", "slot_3", "oil_1"]:
		progress.owned[id] = true
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	game.start_night()
	for x: float in [-110.0, -90.0]:
		assert_bool(game.click(Vector2(x, -60.0 if x < -100.0 else 70.0))).is_true()
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = game.view().to_screen(Vector2(120.0, 0.0))
	event.global_position = event.position
	get_viewport().push_input(event, true)
	runner.simulate_key_press(KEY_R)
	await runner.await_input_processed()
	await runner.simulate_frames(3)
	assert_int(game.view().march_spots.size()).is_greater_equal(2)
	assert_float(game.sim.towers.position(0).x).is_less(0.0)
	runner.simulate_key_release(KEY_R)
	await runner.await_input_processed()
	await runner.simulate_frames(4)
	assert_float(game.sim.towers.position(0).x).is_greater(0.0)
	assert_float(game.sim.towers.position(1).x).is_greater(0.0)
	# The same with the button: press it, then point.
	game.sim.towers.march_wait = 0.0
	game.aim_march()
	await runner.simulate_frames(2)
	assert_str(game.hud().hint_text()).is_equal(tr("TUTORIAL_MARCH_AIM"))
	game.order_march()
	assert_int(game.sim.towers.count).is_equal(2)


func test_double_speed_runs_twice_the_night() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	var ticks: PackedInt32Array = PackedInt32Array()
	for double: bool in [false, true]:
		if Settings.data.double_speed != double:
			game.toggle_speed()
		var from: int = game.sim.ticks
		var started: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - started < 500:
			await runner.simulate_frames(1)
		ticks.append(game.sim.ticks - from)
	Settings.set_double_speed(false)
	assert_float(float(ticks[1]) / float(ticks[0])).is_between(1.5, 2.6)


func test_the_night_is_seen_through_the_window_of_the_frame() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	var hud: NightHud = game.hud()
	var view: NightView = game.view()
	var window: Rect2 = Rect2(hud.global_position + hud.field().position, hud.field().size)
	# The lantern stands in the middle of the window, and the window is free to its lower edge.
	assert_vector(view.to_screen(Vector2.ZERO)).is_equal_approx(
		window.get_center(), Vector2(1.0, 1.0)
	)
	assert_float(window.end.y).is_equal_approx(view.size.y, 1.0)
	for side: Rect2 in hud.areas():
		assert_bool(side.intersects(window)).override_failure_message(str(side)).is_false()


func test_a_lit_node_can_be_put_out_for_free() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 3
	progress.embers = 1000
	progress.buy("ember_1", true)
	progress.buy("pulse", true)
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	tree.node_button("pulse").grab_focus()
	await _key(runner, KEY_ENTER)
	assert_object(runner.find_child("ConfirmDialog")).is_not_null()
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	dialog.finished.emit(true)
	dialog.queue_free()
	await runner.simulate_frames(2)
	assert_bool(game.progress.has_node("pulse")).is_false()
	assert_bool(game.progress.has_node("ember_1")).is_true()
	assert_int(game.progress.embers).is_equal(1000 - SkillTree.cost("ember_1"))
	assert_bool(Progress.from_save(Save.data).has_node("pulse")).is_false()


func test_the_third_place_waits_behind_the_gate_in_the_demo() -> void:
	var progress: Progress = Progress.new()
	progress.place_dawn[Places.STONES] = 1
	progress.place_dawn[Places.FEN] = 1
	progress.place = Places.FEN
	for demo: bool in [true, false]:
		var map: JourneyScreen = auto_free(JourneyScreen.new())
		map.progress = progress
		map.full_game = false
		map.demo = demo
		var asked: Array[bool] = []
		map.unlock_requested.connect(func() -> void: asked.append(true))
		add_child(map)
		await get_tree().process_frame
		assert_int(map.chosen()).is_equal(Places.BRIDGE)
		assert_str(map.go_button().text).is_equal("DEMO_WISHLIST" if demo else "UNLOCK_BUY")
		map.go_button().pressed.emit()
		assert_int(asked.size()).is_equal(0 if demo else 1)
		assert_int(progress.place).is_equal(Places.FEN)
		remove_child(map)


func test_demo_end_screen_offers_the_wishlist() -> void:
	var first: EndScreen = auto_free(EndScreen.new())
	first.progress = Progress.new()
	first.demo = true
	first.full_game = false
	add_child(first)
	await get_tree().process_frame
	# After the first dawn the demo goes on, nobody is sold anything yet.
	assert_object(first.find_child("Wishlist", true, false)).is_null()
	remove_child(first)
	var end: EndScreen = auto_free(EndScreen.new())
	end.progress = Progress.new()
	end.progress.place = Places.FEN
	end.demo = true
	end.full_game = false
	add_child(end)
	await get_tree().process_frame
	var wishlist: Button = end.find_child("Wishlist", true, false)
	assert_object(wishlist).is_not_null()
	var toasts: Array[String] = []
	var listen: Callable = func(text: String) -> void: toasts.append(text)
	Events.toast_requested.connect(listen)
	wishlist.pressed.emit()
	Events.toast_requested.disconnect(listen)
	# On the test app 480 no store opens, the player is told it comes later.
	if not StorePage.is_ready():
		assert_array(toasts).is_equal(["DEMO_WISHLIST_SOON"])
	remove_child(end)


func test_bot_can_drive_the_game_scene() -> void:
	var runner: GdUnitSceneRunner = await _open()
	var game: Game = _game(runner)
	game.bot = BotPlayer.new()
	game.start_night()
	Engine.time_scale = 8.0
	await runner.simulate_frames(240)
	Engine.time_scale = 1.0
	assert_int(game.sim.towers.count).is_equal(1)
	assert_int(game.view().enemy_instances()).is_greater(0)


func test_a_deep_night_ends_in_the_best_list() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 9
	progress.run_seed = 77001
	progress.depth = 7
	progress.dawn_reached = true
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	game.open_tree()
	game.ask_night()
	await runner.simulate_frames(3)
	game.twists().cards()[-1].pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(game.sim.params.endless).is_true()
	game.sim.time = 64.0
	game.sim.flame = 0.0
	await _wait_for(runner, Game.State.SUMMARY)
	var runs: Array[LeaderboardEntry] = Platform.deep.top(Places.STONES, 50)
	var found: bool = false
	for entry: LeaderboardEntry in runs:
		found = found or entry.player_id == DeepBoard.run_id(77001, 10)
	assert_bool(found).is_true()
	assert_float(game.progress.place_deep[Places.STONES]).is_greater(63.0)


func test_the_end_of_the_road_waits_for_the_player_to_put_the_flame_out() -> void:
	var closing: ClosingScene = auto_free(ClosingScene.new())
	closing.progress = Progress.new()
	add_child(closing)
	assert_int(closing.step).is_equal(ClosingScene.Step.ROAD)
	assert_object(closing.button()).is_null()
	closing.put_out()
	assert_int(closing.step).is_equal(ClosingScene.Step.ROAD)
	closing._process(ClosingScene.ROAD_SECONDS + 0.1)
	assert_int(closing.step).is_equal(ClosingScene.Step.LIGHT)
	closing._process(ClosingScene.LIGHT_SECONDS + 0.1)
	# Nothing but the button ends it, however long it takes.
	closing._process(60.0)
	assert_int(closing.step).is_equal(ClosingScene.Step.LIGHT)
	closing.button().pressed.emit()
	assert_int(closing.step).is_equal(ClosingScene.Step.OUT)
	closing._process(ClosingScene.OUT_SECONDS + 0.1)
	# The names roll up, and a press ends them.
	assert_int(closing.step).is_equal(ClosingScene.Step.CREDITS)
	assert_object(closing.credits()).is_not_null()
	closing._process(1.0)
	assert_bool(closing.credits().is_done()).is_false()
	var press: InputEventAction = InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	closing._unhandled_input(press)
	assert_int(closing.step).is_equal(ClosingScene.Step.END)
	var went_on: Array[bool] = [false]
	closing.continued.connect(func() -> void: went_on[0] = true)
	closing.button().pressed.emit()
	assert_bool(went_on[0]).is_true()


func test_the_picture_does_not_slide_without_flashes() -> void:
	var view: NightView = auto_free(NightView.new())
	add_child(view)
	var before: bool = Juice.no_flash
	Juice.no_flash = true
	view.slide_to(Vector2(0.3, 0.5), 5.0)
	assert_vector(view.anchor).is_equal(Vector2(0.3, 0.5))
	Juice.no_flash = before
