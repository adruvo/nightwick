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
	progress.owned[SkillTree.DAWN] = true
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	tree.begin_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(game.sim.params.final_night).is_true()
	game.sim.time = game.sim.params.duration - 0.05
	await _wait_for(runner, Game.State.END)
	assert_int(game.state).is_equal(Game.State.END)
	assert_bool(Progress.from_save(Save.data).dawn_reached).is_true()
	var end: EndScreen = runner.find_child("EndScreen")
	assert_bool(end.demo).is_equal(Platform.entitlements.is_demo())
	end.continue_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_int(game.state).is_equal(Game.State.TREE)


func test_demo_end_screen_offers_the_wishlist() -> void:
	var end: EndScreen = auto_free(EndScreen.new())
	end.progress = Progress.new()
	end.demo = true
	add_child(end)
	await get_tree().process_frame
	var wishlist: Button = end.find_child("Wishlist", true, false)
	assert_object(wishlist).is_not_null()
	wishlist.pressed.emit()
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
