extends GdUnitTestSuite
## The choice of what a night left behind, on the summary and after the game was closed on it.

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


func test_what_the_night_left_is_chosen_on_the_summary() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 30
	for place: int in Places.MILL:
		progress.place_dawn[place] = 1
	progress.place = Places.MILL
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	game.start_night(Progress.PLAIN_NIGHT)
	game.sim.time = game.sim.params.duration - 0.05
	await _wait_for(runner, Game.State.SUMMARY)
	var summary: SummaryPanel = runner.find_child("SummaryPanel")
	var cards: Array[Button] = summary.finds_cards().cards()
	assert_int(cards.size()).is_equal(2)
	# There is no way past the choice, and the first card has the focus.
	assert_bool(summary.continue_button().disabled).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(cards[0])
	assert_bool(Progress.from_save(Save.data).find_owed).is_true()
	await _key(runner, KEY_DOWN)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(cards[1])
	await _key(runner, KEY_ENTER)
	assert_int(game.progress.keepsakes.size()).is_equal(1)
	assert_bool(cards[0].disabled).is_true()
	assert_bool(summary.continue_button().disabled).is_false()
	assert_int(Progress.from_save(Save.data).keepsakes.size()).is_equal(1)
	await _key(runner, KEY_ENTER)
	assert_int(game.state).is_not_equal(Game.State.SUMMARY)


func test_a_choice_that_waited_is_asked_again_when_the_game_opens() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 30
	for place: int in Places.MILL:
		progress.place_dawn[place] = 1
	progress.place = Places.MILL
	progress.find_owed = true
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = _game(runner)
	assert_object(runner.find_child("KeepsakePanel", true, false)).is_not_null()
	# Neither Escape nor the pause leads around it.
	await _key(runner, KEY_ESCAPE)
	assert_bool(game.is_pause_open()).is_false()
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("KeepsakePanel", true, false)).is_null()
	assert_int(game.progress.keepsakes.size()).is_equal(1)
	assert_bool(Progress.from_save(Save.data).find_owed).is_false()


func test_every_card_holds_its_words_in_both_languages() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		var progress: Progress = Progress.new()
		progress.nights = 30
		progress.place = Places.MILL
		var cards: KeepsakeCards = auto_free(KeepsakeCards.new(progress))
		cards.custom_minimum_size.x = 640.0
		add_child(cards)
		for id: String in Keepsakes.ids():
			cards._add_card(id)
		await get_tree().process_frame
		await get_tree().process_frame
		for card: Button in cards.cards():
			var margin: MarginContainer = card.get_child(0)
			var words: float = margin.get_combined_minimum_size().y
			(
				assert_float(words)
				. override_failure_message("%s %s" % [language, card.name])
				. is_less_equal(card.size.y + 0.5)
			)
	Settings.set_language("en")
