extends GdUnitTestSuite
## The climax of a night: while a boss falls and the dawn comes, no advice, news or toasts. And
## the way on from a night that paid for nothing.

const GAME: String = "res://src/game/game.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("night_climax")
	DevTools.force_automated = true


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0


func after() -> void:
	DevTools.force_automated = false
	Settings.set_reduced_motion(false)


func _open(progress: Progress) -> GdUnitSceneRunner:
	progress.write_save(Save.data)
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	return runner


func _wait_for(runner: GdUnitSceneRunner, wanted: Game.State) -> void:
	var game: Game = runner.scene()
	Engine.time_scale = 8.0
	for wait: int in 1200:
		await runner.simulate_frames(1)
		if game.state == wanted:
			break
	Engine.time_scale = 1.0


func test_a_falling_boss_ends_the_night_without_advice_or_news() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 20
	progress.place = Places.FEN
	progress.place_dawn[Places.STONES] = 1
	progress.depth = Places.NIGHTS_TO_DAWN[Places.FEN]
	var runner: GdUnitSceneRunner = await _open(progress)
	var game: Game = runner.scene()
	var tree: TreeScreen = runner.find_child("TreeScreen")
	tree.begin_button().pressed.emit()
	await runner.simulate_frames(3)
	if game.twists() != null:
		game.twists().cards()[-1].pressed.emit()
		await runner.simulate_frames(3)
	var sim: NightSim = game.sim
	assert_object(sim.boss).is_not_null()
	var spot: Vector2 = sim.towers.free_spot(sim, Vector2(110.0, 0.0), PackedVector2Array())
	assert_bool(game.click(spot)).is_true()
	# A snuffed post would ask for a hint in any other moment.
	sim.towers.snuff(0)
	game.hud().note("NIGHT_RUSH")
	sim.boss.mood = NightBoss.Mood.DEAD
	sim.time = sim.params.duration
	await _wait_for(runner, Game.State.ENDING)
	assert_int(game.state).is_equal(Game.State.ENDING)
	Events.toast_requested.emit("TOAST_NO_SLOT")
	await runner.simulate_frames(2)
	assert_str(game.hud().hint_text()).is_empty()
	assert_int(game.hud().notes().texts().size()).is_equal(0)
	await _wait_for(runner, Game.State.END)
	var end: EndScreen = runner.find_child("EndScreen")
	end.continue_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_int(game.state).is_equal(Game.State.MAP)
	# What came during the fall is told on the calm screen after it.
	assert_str(SceneRouter.toast_text()).contains(tr("TOAST_NO_SLOT"))


func test_a_boss_hint_of_the_night_before_points_at_no_boss() -> void:
	var sim: NightSim = NightSim.new(NightParams.new())
	assert_object(sim.boss).is_null()
	var hints: NightHints = NightHints.new()
	hints.shown = &"TUTORIAL_BOSS_BARE"
	assert_float(hints.target(sim).z).is_greater(0.0)


func test_the_hush_keeps_toasts_and_gives_them_back_once() -> void:
	var told: Array[String] = []
	var hush: NightHush = NightHush.new(func(text: String) -> void: told.append(text))
	hush.tell("first")
	assert_array(told).contains_exactly(["first"])
	hush.begin(NightHush.BOSS_FALLS)
	hush.tell("second")
	assert_array(told).contains_exactly(["first"])
	hush.tick(1.0)
	assert_bool(hush.is_quiet()).is_true()
	hush.tick(NightHush.BOSS_FALLS)
	assert_bool(hush.is_quiet()).is_false()
	assert_array(Array(hush.release())).contains_exactly(["second"])
	assert_int(hush.release().size()).is_equal(0)


func test_a_night_that_pays_for_nothing_leads_right_into_the_next_one() -> void:
	var runner: GdUnitSceneRunner = await _open(Progress.new())
	var game: Game = runner.scene()
	game.sim.embers.bank = 0.0
	game.sim.flame = 0.5
	game.sim.spawn_enemy(EnemyTypes.HULK, 30.0, 0.0)
	await _wait_for(runner, Game.State.SUMMARY)
	var summary: SummaryPanel = runner.find_child("SummaryPanel")
	assert_int(summary.embers_to_next).is_greater(0)
	assert_object(summary.continue_button()).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(summary.next_button())
	runner.simulate_key_pressed(KEY_ENTER)
	await runner.await_input_processed()
	await runner.simulate_frames(3)
	assert_int(game.state).is_equal(Game.State.NIGHT)
	assert_float(game.sim.time).is_less(1.0)
	assert_object(runner.find_child("SummaryPanel", true, false)).is_null()
