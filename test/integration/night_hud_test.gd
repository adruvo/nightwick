extends GdUnitTestSuite
## The frame around a night: on every screen and in both languages everything fits into it,
## nothing overlaps and nothing reaches into the window, where the light and the horde are.

const GAME: String = "res://src/game/game.tscn"
## Canvas sizes of 1920x1080, 1280x800, 2560x1080 and a phone held sideways.
const CANVASES: Dictionary[String, Vector2] = {
	"desktop": Vector2(1920.0, 1080.0),
	"deck": Vector2(1920.0, 1200.0),
	"wide": Vector2(2560.0, 1080.0),
	"phone": Vector2(2340.0, 1080.0),
}
## Space the camera hole of the phone takes on the left.
const HOLE: float = 96.0

var _dir: String


func before() -> void:
	_dir = create_temp_dir("night_hud")
	DevTools.force_automated = true


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Save.use_path(_dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()


func after() -> void:
	Settings.set_language("en")
	DevTools.force_automated = false


## The fullest night there is: every post, every power, wind, a twist, a boss, two messages.
func _full_night(boss: int = EnemyTypes.MOTH) -> NightSim:
	var params: NightParams = NightParams.new()
	params.place = Places.FEN
	params.boss = boss
	params.final_night = true
	params.pulse_unlocked = true
	params.wind_power = 0.3
	params.modifier = NightModifiers.TWO_FRONTS
	params.tower_slots = 8
	params.tower_unlocked.fill(true)
	var sim: NightSim = NightSim.new(params, 1.0 / 30.0)
	while not sim.boss.is_awake():
		sim.step(NightInput.new())
	return sim


func _longest(prefix: String) -> String:
	var longest: String = ""
	var file: FileAccess = FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	while not file.eof_reached():
		var key: String = file.get_csv_line()[0]
		var text: String = TranslationServer.translate(key) if key.begins_with(prefix) else ""
		if text.length() > longest.length():
			longest = text
	return longest


func test_everything_fits_into_the_frame_and_leaves_the_window_free() -> void:
	for boss: int in [EnemyTypes.MOTH, EnemyTypes.STAG]:
		await _look_at(_full_night(boss))


func _look_at(sim: NightSim) -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for id: String in CANVASES:
			var canvas: Vector2 = CANVASES[id]
			var frame: Control = auto_free(Control.new())
			frame.size = canvas
			add_child(frame)
			var hole: float = HOLE if id == "phone" else 0.0
			var hud: NightHud = NightHud.new()
			frame.add_child(hud)
			hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			hud.position = Vector2(hole, 0.0)
			hud.size = canvas - Vector2(hole, 0.0)
			hud.setup(sim.params, 12)
			hud.refresh(sim, TowerTypes.SPARK)
			hud.note(_longest("TOAST_"))
			hud.note(_longest("NIGHT_"), true)
			for wait: int in 3:
				await get_tree().process_frame
			_check(hud, canvas, "%s %s" % [language, id])
			remove_child(frame)


func _check(hud: NightHud, canvas: Vector2, note: String) -> void:
	var window: Rect2 = Rect2(hud.global_position + hud.field().position, hud.field().size)
	# The boss with its wings always has room, at the zoom of a boss night.
	var wings: float = EnemyTypes.RADIUS[EnemyTypes.MOTH]
	var room: float = (NightBoss.FARTHEST + wings) * NightView.ZOOM_BOSS
	room *= minf(window.size.y / NightView.FULL_HEIGHT, 1.0)
	var half: float = minf(window.size.x, window.size.y) * 0.5
	assert_float(half).override_failure_message(note).is_greater(room)
	var found: Array[Control] = hud.parts()
	for index: int in found.size():
		var area: Rect2 = found[index].get_global_rect()
		var told: String = "%s: part %d at %s" % [note, index, area]
		assert_bool(found[index].is_visible_in_tree()).override_failure_message(told).is_true()
		var inside: bool = Rect2(Vector2.ZERO, canvas).encloses(area)
		assert_bool(inside).override_failure_message(told).is_true()
		assert_bool(area.intersects(window)).override_failure_message(told).is_false()
		for other: int in range(index + 1, found.size()):
			var against: String = "%s over %s" % [told, found[other].get_global_rect()]
			var both: bool = area.intersects(found[other].get_global_rect())
			assert_bool(both).override_failure_message(against).is_false()


## The hint stands in the window beside what it talks about, on every side of the
## light, but never on the lantern, on the thing itself or on the HUD.
func test_a_hint_stands_beside_its_thing_and_covers_nothing_that_matters() -> void:
	var sim: NightSim = _full_night()
	for id: String in CANVASES:
		var canvas: Vector2 = CANVASES[id]
		var frame: Control = auto_free(Control.new())
		frame.size = canvas
		add_child(frame)
		var view: NightView = NightView.new()
		frame.add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		view.size = canvas
		view.frame_light(sim.params.light_radius, true)
		var card: HintCard = HintCard.new()
		frame.add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		card.size = canvas
		var walls: Array[Rect2] = [Rect2(32.0, 32.0, 372.0, 200.0)]
		for way: int in 8:
			var at: Vector2 = Vector2.RIGHT.rotated(float(way) * TAU / 8.0) * sim.light
			card.say("%s %d" % [_longest("TUTORIAL_"), way])
			await get_tree().process_frame
			for frames: int in 3:
				card.follow(1.0, sim, view, at, 20.0, walls)
			var area: Rect2 = card.area()
			var told: String = "%s, way %d: %s" % [id, way, area]
			var thing: Vector2 = view.to_screen(at)
			(
				assert_bool(Rect2(Vector2.ZERO, canvas).encloses(area))
				. override_failure_message(told)
				. is_true()
			)
			assert_bool(area.has_point(thing)).override_failure_message(told).is_false()
			assert_bool(area.has_point(view.to_screen(Vector2.ZERO))).is_false()
			assert_bool(area.intersects(walls[0])).override_failure_message(told).is_false()
			var gap: float = thing.clamp(area.position, area.end).distance_to(thing)
			assert_float(gap).override_failure_message(told).is_less(260.0)
		# A boss far out in the dark, a post the lantern walked away from: the thread ends inside
		# the window in an arrow, it never leaves the picture.
		card.field = Rect2(132.0, 96.0, canvas.x - 264.0, canvas.y - 96.0)
		for way: int in 8:
			card.say("%s %d" % [_longest("TUTORIAL_"), way + 10])
			await get_tree().process_frame
			var far: Vector2 = Vector2.RIGHT.rotated(float(way) * TAU / 8.0) * 4000.0
			card.follow(1.0, sim, view, far, 90.0, walls)
			var told: String = "%s, far %d: %s" % [id, way, card.target()]
			(
				assert_bool(card.field.has_point(card.target()))
				. override_failure_message(told)
				. is_true()
			)
			assert_bool(card.field.encloses(card.area())).override_failure_message(told).is_true()
			var over: bool = card.area().has_point(card.target())
			assert_bool(over).override_failure_message(told).is_false()
		remove_child(frame)


func test_messages_go_to_the_bar_and_the_oldest_leaves() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	var game: Game = runner.scene()
	var lane: NightNotes = game.hud().notes()
	Events.toast_requested.emit("TOAST_NO_OIL")
	assert_array(lane.texts()).contains(["TOAST_NO_OIL"])
	for text: String in ["one", "two", "three", "three"]:
		game.hud().note(text)
	assert_array(lane.texts()).contains_exactly(["two", "three"])
	lane.clear()
	assert_int(lane.texts().size()).is_equal(0)


func test_a_running_count_stays_one_note() -> void:
	var lane: NightNotes = auto_free(NightNotes.new())
	add_child(lane)
	lane.say("other")
	for count: int in 3:
		lane.say("%d fell" % (count + 1), false, "fallen")
	assert_array(lane.texts()).contains_exactly(["other", "3 fell"])


func test_a_deep_night_counts_the_time_it_was_held() -> void:
	var params: NightParams = NightParams.new()
	params.endless = true
	params.depth = 5
	var sim: NightSim = NightSim.new(params)
	var hud: NightHud = auto_free(NightHud.new())
	add_child(hud)
	hud.setup(params, 30)
	sim.time = 75.0
	hud.refresh(sim, TowerTypes.SPARK)
	var told: bool = false
	for label: Label in hud.find_children("*", "Label", true, false):
		told = told or label.text.contains("1:15")
	assert_bool(told).is_true()


func test_nobody_outside_of_the_picture_is_spoken_of() -> void:
	var hints: NightHints = NightHints.new()
	hints.has_moved = true
	hints.view = Rect2(-400.0, -200.0, 800.0, 400.0)
	var progress: Progress = Progress.new()
	progress.nights = 30
	var sim: NightSim = NightSim.new(progress.build_params())
	sim.towers.place(sim, TowerTypes.SPARK, Vector2(110.0, 0.0))
	sim.time = 30.0
	var howler: String = TranslationServer.translate(&"TUTORIAL_HOWLER")
	sim.spawn_enemy(EnemyTypes.HOWLER, 60.0, 230.0)
	assert_str(hints.pick(sim, progress, false, false)).is_not_equal(howler)
	# A post in trouble is the one that was put out, not the first one that is silent.
	sim.params.tower_slots = 2
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(-110.0, 0.0))).is_equal(1)
	sim.towers.snuffed[1] = 5.0
	hints.shown = &"TUTORIAL_SNUFFED"
	assert_float(hints.target(sim).x).is_equal_approx(sim.towers.position(1).x, 0.1)
	sim.towers.snuffed[1] = 0.0
	# Farther from the lantern, but there it is seen.
	sim.spawn_enemy(EnemyTypes.HOWLER, 380.0, 0.0)
	assert_str(hints.pick(sim, progress, false, false)).is_equal(howler)
	assert_float(hints.target(sim).x).is_equal_approx(380.0, 0.1)
