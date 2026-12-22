extends GdUnitTestSuite
## The card of the tree late in the game: every button is there, oaths have many words, and still
## light, oil, flame and posts are always told.

const GAME: String = "res://src/game/game.tscn"
## A window with its title bar on a 1080p screen is a little lower than the screen.
const WINDOWS: Array[Vector2i] = [Vector2i(1920, 1061), Vector2i(1280, 800)]

var _dir: String


func before() -> void:
	_dir = create_temp_dir("tree_card")
	DevTools.force_automated = true


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()


func after() -> void:
	DevTools.force_automated = false
	Settings.set_reduced_motion(false)
	Settings.set_language("en")


func test_the_card_always_tells_the_four_main_numbers() -> void:
	var progress: Progress = Progress.new()
	progress.nights = 12
	progress.place_dawn[Places.STONES] = 1
	progress.embers = 100000
	for id: String in SkillTree.ids():
		if SkillTree.cost(id) <= 4000 and SkillTree.oath(id) in ["", "march"]:
			progress.buy(id, true)
	progress.embers = 5200
	progress.write_save(Save.data)
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for size: Vector2i in WINDOWS:
			var runner: GdUnitSceneRunner = scene_runner(GAME)
			get_window().size = size
			await runner.simulate_frames(3)
			var game: Game = runner.scene()
			game.open_tree()
			await runner.simulate_frames(3)
			var tree: TreeScreen = game.overlay()
			for id: String in SkillTree.ids():
				tree.choose(id)
				await runner.simulate_frames(3)
				var note: String = "%s %s %s" % [id, language, size]
				assert_int(tree.numbers().shown()).override_failure_message(note).is_greater_equal(
					4
				)
				var bottom: float = tree.begin_button().get_global_rect().end.y
				assert_float(bottom).override_failure_message(note).is_less_equal(
					tree.get_global_rect().end.y
				)
