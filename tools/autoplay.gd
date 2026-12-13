extends Node
## Scripted visual playtest. Walks the menu and settings, plays night 1 by mouse, spends
## embers in the tree, lets the bot win a night and the last night, sees the dawn, then
## resumes from the save. A PNG of every screen goes to out/autoplay/.
## Needs a real window (not --headless), screenshots come from the rendered viewport.
##
## Run: tools\autoplay.cmd            (or: godot --path . -- --autoplay=smoke)
## Exit code 0 means every step saw the screen it expected.

const OUT_DIR: String = "res://out/autoplay"
const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"

## Scenario name from --autoplay=NAME. Only "smoke" exists; add more as functions.
var argument: String = "smoke"

var _shot_index: int = 0
var _failed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save.
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	Save.use_path(SAVE_PATH)
	await _smoke()
	if _failed:
		get_tree().quit(1)


func _smoke() -> void:
	await _wait(2.5)
	_expect_scene("MainMenu")
	await _shot("menu")
	await _key(KEY_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("menu_gamepad_hints")
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.5)
	_expect_node("SettingsScreen")
	await _shot("settings")
	for step: int in 6:
		await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	await _wait(0.3)
	await _shot("settings_slovak")
	await _key(KEY_LEFT)
	for step: int in 7:
		await _key(KEY_DOWN)
	await _wait(0.3)
	await _shot("settings_controls")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _wait(1.2)
	_expect_scene("Game")
	await _first_night()
	await _first_tree()
	await _bot_nights()
	await _last_night()
	await _resume_from_save()
	if _failed:
		return
	print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, OUT_DIR])
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	_expect_node("ConfirmDialog")
	await _shot("quit_confirm")
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)


func _game() -> Game:
	var scene: Node = get_tree().current_scene
	if scene is Game:
		var game: Game = scene
		return game
	_fail("the game scene is not open")
	return null


## Night 1 by hand: place a post with the mouse, flare, lose, read the summary.
func _first_night() -> void:
	var game: Game = _game()
	if game == null:
		return
	await _wait(0.6)
	await _mouse_move(game.view().to_screen(Vector2(104.0, -48.0)))
	await _shot("night1_place_hint")
	await _mouse_click(game.view().to_screen(Vector2(104.0, -48.0)))
	await _wait(0.4)
	if game.sim.towers.count != 1:
		_fail("the click did not place a post")
	await _shot("night1_post_placed")
	await _mouse_move(game.view().to_screen(Vector2(-120.0, 60.0)))
	Engine.time_scale = 2.0
	await _wait_until(func() -> bool: return game.sim == null or game.sim.lit_count() >= 3, 40.0)
	Engine.time_scale = 1.0
	await _shot("night1_first_nightmares")
	Input.action_press(&"flare")
	await _wait(0.8)
	await _shot("night1_flare")
	await _wait(1.0)
	Input.action_release(&"flare")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	_expect_node("PauseMenu")
	await _shot("pause")
	await _key(KEY_ESCAPE)
	await _wait(0.3)
	Engine.time_scale = 4.0
	await _wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 120.0)
	Engine.time_scale = 1.0
	await _wait(1.4)
	_expect_node("SummaryPanel")
	await _shot("summary_lost")
	await _mouse_move(Vector2(1900.0, 20.0))
	await _key(KEY_ENTER)
	await _wait(0.6)


## Spend the first embers with the keyboard and start night 2.
func _first_tree() -> void:
	var game: Game = _game()
	if game == null:
		return
	_expect_node("TreeScreen")
	await _shot("tree_first_visit")
	var before: int = game.progress.owned_count()
	await _key(KEY_ENTER)
	await _wait(0.5)
	if game.progress.owned_count() != before + 1:
		_fail("Enter on the focused node did not light it")
	await _shot("tree_first_light")
	await _key(KEY_Q)
	await _key(KEY_ENTER)
	await _wait(0.8)
	if game.state != Game.State.NIGHT:
		_fail("the next night did not start")


## Let the bot play with a rich tree to see the late game: a win and the busiest moment.
func _bot_nights() -> void:
	var game: Game = _game()
	if game == null:
		return
	game.bot = BotPlayer.new()
	Engine.time_scale = 4.0
	await _wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 120.0)
	Engine.time_scale = 1.0
	await _key(KEY_ENTER)
	await _wait(0.6)
	var tree: TreeScreen = game.overlay()
	game.progress.embers = 40000
	for id: String in SkillTree.ids():
		if id != SkillTree.DAWN and not SkillTree.full_only(id):
			for needed: String in SkillTree.requires(id):
				tree.buy(needed)
			tree.buy(id)
	game.progress.embers = 7000
	tree.refresh()
	tree.node_button("beam").grab_focus()
	await _wait(0.6)
	await _shot("tree_grown")
	tree.begin_button().pressed.emit()
	await _wait(0.5)
	Engine.time_scale = 4.0
	await _wait_until(func() -> bool: return game.sim != null and game.sim.time > 30.0, 60.0)
	Engine.time_scale = 1.0
	await _shot("night_towers_working")
	Engine.time_scale = 4.0
	await _wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 60.0)
	Engine.time_scale = 1.0
	await _wait(1.4)
	if game.progress.depth < 1:
		_fail("the bot with a full tree did not survive a night")
	await _shot("summary_survived")
	await _key(KEY_ENTER)
	await _wait(0.6)
	# A deep night for the biggest horde of the slice.
	game.progress.depth = 5
	tree = game.overlay()
	tree.begin_button().pressed.emit()
	await _wait(0.5)
	await _dark_tricks(game)
	Engine.time_scale = 4.0
	await _wait_until(
		func() -> bool: return game.state != Game.State.NIGHT or game.sim.time > 70.0, 60.0
	)
	Engine.time_scale = 1.0
	await _wait(0.3)
	if game.sim != null:
		print("AUTOPLAY busiest moment: %d nightmares" % game.sim.e_count)
	await _shot("night_busiest")
	Engine.time_scale = 4.0
	await _wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 60.0)
	Engine.time_scale = 1.0
	await _wait(0.5)
	await _key(KEY_ENTER)
	await _wait(0.6)


## The decisions of a deep night: the eyes of the next front, a wedge eaten by a gloom, the
## aimed flare, and all five kinds side by side in the light.
func _dark_tricks(game: Game) -> void:
	Engine.time_scale = 3.0
	await _wait_until(func() -> bool: return _night_is(game, _front_turns), 40.0)
	Engine.time_scale = 1.0
	await _wait(0.9)
	await _shot("night_front_turns")
	if game.sim == null or game.sim.over:
		_fail("the deep night ended too soon")
		return
	var sim: NightSim = game.sim
	# Nobody works the lantern for a moment, so the light-eaters can settle.
	var bot: BotPlayer = game.bot
	game.bot = null
	var away: float = sim.light * 0.96
	for angle: float in [-2.5, -2.3]:
		sim.spawn_enemy(EnemyTypes.GLOOM, cos(angle) * away, sin(angle) * away)
	await _mouse_move(game.view().to_screen(Vector2(-150.0, -125.0)))
	await _wait(1.6)
	await _shot("night_gloom_wedge")
	Input.action_press(&"flare")
	await _wait(0.45)
	await _shot("night_flare_cone")
	Input.action_release(&"flare")
	for type: int in EnemyTypes.COUNT:
		for copy: int in 2:
			var at: Vector2 = Vector2(-170.0 + 85.0 * float(type), 95.0 + 55.0 * float(copy))
			var index: int = sim.spawn_enemy(type, at.x, at.y)
			sim.e_speed[index] = 0.0
			sim.e_hp[index] = 100000.0
	await _wait(0.4)
	await _shot("night_all_kinds")
	for index: int in sim.e_count:
		sim.e_hp[index] = minf(sim.e_hp[index], 1.0)
	game.bot = bot


func _night_is(game: Game, check: Callable) -> bool:
	if game.sim == null or game.state != Game.State.NIGHT:
		return true
	var answer: bool = check.call(game.sim)
	return answer


func _front_turns(sim: NightSim) -> bool:
	return sim.time > 30.0 and sim.director.front_warning


## Buy the dawn and play the last night until it is won, then the ending screens.
func _last_night() -> void:
	var game: Game = _game()
	if game == null:
		return
	for attempt: int in 8:
		var tree: TreeScreen = game.overlay()
		if tree == null:
			_fail("expected the tree before the last night")
			return
		if not game.progress.has_node(SkillTree.DAWN):
			game.progress.embers = maxi(game.progress.embers, SkillTree.cost(SkillTree.DAWN))
			tree.buy(SkillTree.DAWN)
			await _wait(0.5)
			await _shot("tree_dawn_lit")
		tree.begin_button().pressed.emit()
		await _wait(0.5)
		if attempt == 0:
			await _wait(1.5)
			await _shot("last_night_start")
		Engine.time_scale = 4.0
		await _wait_until(func() -> bool: return game.state != Game.State.NIGHT, 90.0)
		Engine.time_scale = 1.0
		if game.progress.dawn_reached:
			break
		await _wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 10.0)
		await _key(KEY_ENTER)
		await _wait(0.6)
	if not game.progress.dawn_reached:
		_fail("the last night was not won in 8 tries")
		return
	await _wait(2.5)
	await _shot("dawn_rising")
	await _wait_until(func() -> bool: return game.state == Game.State.END, 10.0)
	await _wait(1.2)
	_expect_node("EndScreen")
	await _shot("dawn_end_full_game")
	# The demo build shows the same screen with the wishlist button.
	var demo: EndScreen = EndScreen.new()
	demo.progress = game.progress
	demo.demo = true
	game.overlay().visible = false
	game.add_child(demo)
	await _wait(1.2)
	await _shot("dawn_end_demo")
	demo.queue_free()
	game.overlay().visible = true
	var end: EndScreen = game.overlay()
	end.continue_button().pressed.emit()
	await _wait(0.8)
	_expect_node("TreeScreen")
	await _shot("tree_after_dawn")


## Back to the menu and in again: the save brings the tree back.
func _resume_from_save() -> void:
	var game: Game = _game()
	if game == null:
		return
	var nights: int = game.progress.nights
	var lit: int = game.progress.owned_count()
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("MainMenu")
	await _shot("menu_continue")
	Save.load_game()
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("Game")
	game = _game()
	if game == null:
		return
	if game.progress.nights != nights or game.progress.owned_count() != lit:
		_fail("the save did not bring the progress back")
	_expect_node("TreeScreen")
	await _shot("resumed_tree")
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("MainMenu")


## Waits until the check is true or real seconds run out.
func _wait_until(check: Callable, real_seconds: float) -> void:
	# Slow machines (software rendering in CI) get four times the patience.
	var deadline: int = Time.get_ticks_msec() + int(real_seconds * 4000.0)
	while Time.get_ticks_msec() < deadline:
		var done: bool = check.call()
		if done:
			return
		await get_tree().process_frame
	_fail("timed out waiting")


## Canvas position to the window position mouse events use.
func _window_point(canvas_point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * canvas_point


func _mouse_move(canvas_point: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = _window_point(canvas_point)
	event.global_position = event.position
	Input.parse_input_event(event)
	await _wait(0.1)


func _mouse_click(canvas_point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = _window_point(canvas_point)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _wait(0.06)


## Real seconds, whatever the time scale is.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)
	await _wait(0.12)


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)
	await _wait(0.12)


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_shot_index += 1
	var file: String = "%s/%02d_%s.png" % [OUT_DIR, _shot_index, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		_fail("cannot save %s" % file)


func _expect_scene(scene_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != scene_name:
		_fail("expected scene %s, got %s" % [scene_name, scene.name if scene != null else "null"])


func _expect_node(node_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.find_child(node_name, true, false) == null:
		_fail("expected node %s on screen" % node_name)


func _fail(message: String) -> void:
	_failed = true
	printerr("AUTOPLAY FAIL: %s" % message)
