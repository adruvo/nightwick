extends GdUnitTestSuite
## The second road through the real game scene: the card, the candle, a new oath.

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


func test_a_candle_night_lasts_until_its_morning_and_lights_the_candle() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 40
	progress.dawn_reached = true
	progress.place_dawn.fill(1)
	progress.embers = 10000000
	for id: String in SkillTree.ids():
		if SkillTree.oath(id).is_empty() or SkillTree.oath(id) == "ash":
			progress.buy(id, true)
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	game.open_tree()
	game.ask_night()
	await runner.simulate_frames(3)
	var card: Button = game.twists().cards()[-1]
	assert_str(card.name).is_equal("Card_candle_ash")
	card.pressed.emit()
	await runner.simulate_frames(3)
	assert_str(game.sim.params.candle).is_equal("ash")
	assert_int(game.sim.params.boss).is_equal(WayBack.BOSS[Places.STONES])
	# The morning waits for the boss, and the boss alone does not bring the morning.
	game.sim.flame = 100000.0
	game.sim.boss.mood = NightBoss.Mood.DEAD
	await runner.simulate_frames(5)
	assert_bool(game.sim.over).is_false()
	game.sim.time = game.sim.params.duration
	await _wait_for(runner, Game.State.SUMMARY)
	assert_int(WayBack.candles(game.progress)).is_equal(1)
	assert_int(WayBack.candles(Progress.from_save(Save.data))).is_equal(1)


func test_another_oath_is_sworn_in_one_step() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 12
	progress.place_dawn[Places.STONES] = 1
	progress.dawn_reached = true
	progress.embers = 10000000
	for id: String in SkillTree.ids():
		if SkillTree.oath(id).is_empty() or SkillTree.oath(id) == "flame":
			progress.buy(id, true)
	var runner: GdUnitSceneRunner = await _open(progress)
	var tree: TreeScreen = runner.find_child("TreeScreen")
	tree.node_button("oath_march").grab_focus()
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(2)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	dialog.finished.emit(true)
	dialog.queue_free()
	await runner.simulate_frames(2)
	assert_array(Array(_game(runner).progress.oaths())).contains_exactly(["march"])


func test_the_cards_of_the_way_back_hold_their_words_and_fit_the_screen() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 40
	progress.dawn_reached = true
	progress.place_dawn.fill(1)
	progress.place_lost.fill(5)
	progress.embers = 10000000
	var before: String = TranslationServer.get_locale()
	# Two oaths that wait for their candle: the most cards there are.
	progress.place_candles.fill(1)
	for id: String in SkillTree.ids():
		if SkillTree.oath(id) != "flame":
			progress.buy(id, true)
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for place: int in Places.COUNT:
			progress.travel(place, true)
			var panel: TwistPanel = TwistPanel.new()
			panel.progress = progress
			add_child(panel)
			await await_idle_frame()
			assert_int(panel.cards().size()).is_equal(4)
			var wide: float = 0.0
			for card: Button in panel.cards():
				var margin: MarginContainer = card.get_child(0)
				wide += card.size.x + 26.0
				var note: String = "%s %s %s" % [locale, Places.IDS[place], card.name]
				(
					assert_float(margin.get_combined_minimum_size().y)
					. override_failure_message(note)
					. is_less_equal(card.size.y)
				)
			assert_float(wide).is_less(1900.0)
			panel.free()
	TranslationServer.set_locale(before)
