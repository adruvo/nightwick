extends GdUnitTestSuite
## The lanes of the night HUD: on every screen and in both languages nothing overlaps and
## nothing reaches into the middle, where the light, the horde and the boss are.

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
	params.tower_slots = 6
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


func test_lanes_never_overlap_and_leave_the_middle_free() -> void:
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
	var areas: Array[Rect2] = hud.areas()
	assert_int(areas.size()).override_failure_message(note).is_greater_equal(6)
	# The boss with its wings, at the zoom of a boss night.
	var wings: float = EnemyTypes.RADIUS[EnemyTypes.MOTH]
	var room: float = (NightBoss.FARTHEST + wings) * NightView.ZOOM_BOSS
	for index: int in areas.size():
		var area: Rect2 = areas[index]
		var told: String = "%s: part %d at %s" % [note, index, area]
		var inside: bool = Rect2(Vector2.ZERO, canvas).encloses(area)
		assert_bool(inside).override_failure_message(told).is_true()
		var middle: float = canvas.x * 0.5
		var free: bool = area.end.x <= middle - room or area.position.x >= middle + room
		assert_bool(free).override_failure_message(told).is_true()
		for other: int in range(index + 1, areas.size()):
			var against: String = "%s over %s" % [told, areas[other]]
			assert_bool(area.intersects(areas[other])).override_failure_message(against).is_false()


## The hint leaves the lanes and stands beside what it talks about, on every side of the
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
		remove_child(frame)


func test_messages_go_to_the_lane_and_the_oldest_leaves() -> void:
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
