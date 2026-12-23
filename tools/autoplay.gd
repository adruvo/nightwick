extends "res://tools/autoplay_hands.gd"
## Scripted visual playtest. Walks the menu and settings, plays night 1 by mouse, spends
## embers in the tree, lets the bot win a night and the last night, sees the dawn, then
## resumes from the save. A PNG of every screen goes to out/autoplay/.
## Needs a real window (not --headless), screenshots come from the rendered viewport.
##
## Run: tools\autoplay.cmd            (or: godot --path . -- --autoplay=smoke)
##      tools\autoplay.cmd places     every place, its trick, its last night and dawn
##      tools\autoplay.cmd late       the same from the lighthouse to the end of the road
##      tools\autoplay.cmd through    every night of places 3 to 7 to its end, played by the bot
##      tools\autoplay.cmd first      a new player from an empty save to the second place
##      tools\autoplay.cmd crowd      the thickest moment of every place, always the same one
##      tools\autoplay.cmd end        the Night Itself in frame sequences, the end, the credits
##      tools\autoplay.cmd climax     films the bosses of the first and of the drowned place
##      tools\autoplay.cmd look       the pictures a release is judged by, the same moments always
##      tools\autoplay.cmd still      films a heavy night and a boss fight, nothing may shake
##      tools\autoplay.cmd flash      measures flashes with the no flash setting off and on
## Exit code 0 means every step saw the screen it expected.

const PlacesWalk: GDScript = preload("res://tools/autoplay_places.gd")
const FirstWalk: GDScript = preload("res://tools/autoplay_first.gd")
const CrowdWalk: GDScript = preload("res://tools/autoplay_crowd.gd")
const FlashWalk: GDScript = preload("res://tools/autoplay_flash.gd")
const EndWalk: GDScript = preload("res://tools/autoplay_end.gd")
const ClimaxWalk: GDScript = preload("res://tools/autoplay_climax.gd")
const StillWalk: GDScript = preload("res://tools/autoplay_still.gd")
const ThroughWalk: GDScript = preload("res://tools/autoplay_through.gd")
const LookWalk: GDScript = preload("res://tools/autoplay_look.gd")


func _play(scenario: String) -> void:
	match scenario:
		"places":
			var places: PlacesWalk = PlacesWalk.new(self)
			await places.play()
		"late":
			var late: PlacesWalk = PlacesWalk.new(self, Places.LIGHTHOUSE)
			await late.play()
		"first":
			var first: FirstWalk = FirstWalk.new(self)
			await first.play()
		"crowd":
			var crowd: CrowdWalk = CrowdWalk.new(self)
			await crowd.play()
		"end":
			var end: EndWalk = EndWalk.new(self)
			await end.play()
		"climax":
			var climax: ClimaxWalk = ClimaxWalk.new(self)
			await climax.play()
		"look":
			var look: LookWalk = LookWalk.new(self)
			await look.play()
		"through":
			var through: ThroughWalk = ThroughWalk.new(self)
			await through.play()
		"still":
			var still: StillWalk = StillWalk.new(self)
			await still.play()
		"flash":
			var flash: FlashWalk = FlashWalk.new(self)
			await flash.play()
		_:
			await _smoke()


func _smoke() -> void:
	await wait(2.5)
	expect_scene("MainMenu")
	await shot("menu")
	await key(KEY_DOWN)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await shot("menu_gamepad_hints")
	await key(KEY_UP)
	await key(KEY_UP)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await wait(0.5)
	expect_node("SettingsScreen")
	await shot("settings")
	for step: int in 7:
		await key(KEY_DOWN)
	await key(KEY_RIGHT)
	await wait(0.3)
	await shot("settings_slovak")
	await key(KEY_LEFT)
	for step: int in 7:
		await key(KEY_DOWN)
	await wait(0.3)
	await shot("settings_controls")
	await key(KEY_ESCAPE)
	await wait(0.5)
	await key(KEY_UP)
	await key(KEY_ENTER)
	await wait(0.5)
	expect_node("RecordsScreen")
	await shot("records")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await wait(0.4)
	await shot("records_boards")
	await key(KEY_ESCAPE)
	await wait(0.5)
	await key(KEY_UP)
	await key(KEY_ENTER)
	await wait(1.2)
	expect_scene("Game")
	await _first_night()
	await _first_tree()
	await _bot_nights()
	await _last_night()
	await _resume_from_save()
	if has_failed():
		return
	print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, OUT_DIR])
	await key(KEY_ESCAPE)
	await wait(0.5)
	expect_node("ConfirmDialog")
	await shot("quit_confirm")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)


## Night 1 by hand: place a post with the mouse, flare, lose, read the summary.
func _first_night() -> void:
	var game: Game = current_game()
	if game == null:
		return
	await wait(0.6)
	await mouse_move(game.view().to_screen(Vector2(104.0, -48.0)))
	await shot("night1_place_hint")
	await mouse_click(game.view().to_screen(Vector2(104.0, -48.0)))
	await wait(0.4)
	if game.sim.towers.count != 1:
		fail("the click did not place a post")
	await shot("night1_post_placed")
	await mouse_move(game.view().to_screen(Vector2(-120.0, 60.0)))
	Engine.time_scale = 2.0
	await wait_until(func() -> bool: return game.sim == null or game.sim.lit_count() >= 3, 40.0)
	Engine.time_scale = 1.0
	await shot("night1_first_nightmares")
	Input.action_press(&"flare")
	await wait(0.8)
	await shot("night1_flare")
	await wait(1.0)
	Input.action_release(&"flare")
	await key(KEY_ESCAPE)
	await wait(0.5)
	expect_node("PauseMenu")
	await shot("pause")
	await key(KEY_ESCAPE)
	await wait(0.3)
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 120.0)
	Engine.time_scale = 1.0
	await wait(1.4)
	expect_node("SummaryPanel")
	await shot("summary_lost")
	await mouse_move(Vector2(1900.0, 20.0))
	await key(KEY_ENTER)
	await wait(0.6)


## Spend the first embers with the keyboard and start night 2.
func _first_tree() -> void:
	var game: Game = current_game()
	if game == null:
		return
	expect_node("TreeScreen")
	await shot("tree_first_visit")
	var before: int = game.progress.owned_count()
	await key(KEY_ENTER)
	await wait(0.5)
	if game.progress.owned_count() != before + 1:
		fail("Enter on the focused node did not light it")
	await shot("tree_first_light")
	await key(KEY_Q)
	await key(KEY_ENTER)
	await wait(0.8)
	if game.state != Game.State.NIGHT:
		fail("the next night did not start")


## Let the bot play with a rich tree to see the late game: a win and the busiest moment.
func _bot_nights() -> void:
	var game: Game = current_game()
	if game == null:
		return
	game.bot = BotPlayer.new()
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 120.0)
	Engine.time_scale = 1.0
	await key(KEY_ENTER)
	await wait(0.6)
	var tree: TreeScreen = game.overlay()
	game.progress.embers = 40000
	for id: String in SkillTree.ids():
		if not SkillTree.full_only(id) and SkillTree.oath(id) in ["", "flame"]:
			for needed: String in SkillTree.requires(id):
				tree.buy(needed)
			tree.buy(id)
	game.progress.embers = 7000
	tree.refresh()
	tree.node_button("oath_flame").grab_focus()
	await wait(0.6)
	await shot("tree_grown")
	await _begin(game)
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return game.sim != null and game.sim.time > 30.0, 60.0)
	Engine.time_scale = 1.0
	await shot("night_towers_working")
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 60.0)
	Engine.time_scale = 1.0
	await wait(1.4)
	if game.progress.depth < 1:
		fail("the bot with a full tree did not survive a night")
	await shot("summary_survived")
	await key(KEY_ENTER)
	await wait(0.6)
	# The deepest night before the last one, for the biggest horde of the first place.
	game.progress.depth = Places.NIGHTS_TO_DAWN[0] - 1
	tree = game.overlay()
	await _begin(game)
	await _dark_tricks(game)
	Engine.time_scale = 4.0
	await wait_until(
		func() -> bool: return game.state != Game.State.NIGHT or game.sim.time > 70.0, 60.0
	)
	Engine.time_scale = 1.0
	await wait(0.3)
	if game.sim != null:
		print("AUTOPLAY busiest moment: %d nightmares" % game.sim.e_count)
	await shot("night_busiest")
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 60.0)
	Engine.time_scale = 1.0
	await wait(0.5)
	await key(KEY_ENTER)
	await wait(0.6)


## The decisions of a deep night: the eyes of the next front, a wedge eaten by a gloom, the
## aimed flare, and all five kinds side by side in the light.
func _dark_tricks(game: Game) -> void:
	Engine.time_scale = 3.0
	await wait_until(func() -> bool: return night_is(game, front_turns), 40.0)
	Engine.time_scale = 1.0
	await wait(0.9)
	await shot("nightfront_turns")
	if game.sim == null or game.sim.over:
		fail("the deep night ended too soon")
		return
	var sim: NightSim = game.sim
	# Nobody works the lantern for a moment, so the light-eaters can settle.
	var bot: BotPlayer = game.bot
	game.bot = null
	var away: float = sim.light * 0.96
	for angle: float in [-2.5, -2.3]:
		sim.spawn_enemy(EnemyTypes.GLOOM, cos(angle) * away, sin(angle) * away)
	await mouse_move(game.view().to_screen(Vector2(-150.0, -125.0)))
	await wait(1.6)
	await shot("night_gloom_wedge")
	Input.action_press(&"flare")
	await wait(0.45)
	await shot("night_flare_cone")
	Input.action_release(&"flare")
	for type: int in EnemyTypes.COMMON:
		for copy: int in 2:
			var at: Vector2 = Vector2(-170.0 + 85.0 * float(type), 95.0 + 55.0 * float(copy))
			var index: int = sim.spawn_enemy(type, at.x, at.y)
			sim.e_speed[index] = 0.0
			sim.e_hp[index] = 100000.0
	await wait(0.4)
	await shot("night_all_kinds")
	for index: int in sim.e_count:
		sim.e_hp[index] = minf(sim.e_hp[index], 1.0)
	game.bot = bot


func night_is(game: Game, check: Callable) -> bool:
	if game.sim == null or game.state != Game.State.NIGHT:
		return true
	var answer: bool = check.call(game.sim)
	return answer


func front_turns(sim: NightSim) -> bool:
	return sim.time > 30.0 and sim.director.front_warning


## Presses Begin like a player would and takes the last twist card when one is asked for.
func _begin(game: Game) -> void:
	var tree: TreeScreen = game.overlay()
	tree.begin_button().pressed.emit()
	await wait(0.5)
	if game.twists() != null:
		await shot("twists")
		await key(KEY_ENTER)
		await wait(0.5)


## Play the last night until it is won, then the ending screens and the road.
func _last_night() -> void:
	var game: Game = current_game()
	if game == null:
		return
	for attempt: int in 8:
		var tree: TreeScreen = game.overlay()
		if tree == null:
			fail("expected the tree before the last night")
			return
		game.progress.depth = maxi(game.progress.depth, Places.NIGHTS_TO_DAWN[0])
		tree.refresh()
		await _begin(game)
		if attempt == 0:
			await wait(1.5)
			await shot("last_night_start")
		Engine.time_scale = 4.0
		await wait_until(func() -> bool: return game.state != Game.State.NIGHT, 90.0)
		Engine.time_scale = 1.0
		if game.progress.dawn_reached:
			break
		await wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 10.0)
		await key(KEY_ENTER)
		await wait(0.6)
	if not game.progress.dawn_reached:
		fail("the last night was not won in 8 tries")
		return
	await wait(2.5)
	await shot("dawn_rising")
	await wait_until(func() -> bool: return game.state == Game.State.END, 10.0)
	await wait(1.2)
	expect_node("EndScreen")
	await shot("dawn_end_full_game")
	# The demo build shows the same screen with the wishlist button.
	var demo: EndScreen = EndScreen.new()
	demo.progress = game.progress
	demo.demo = true
	demo.full_game = false
	game.progress.place = Places.FEN
	game.overlay().visible = false
	game.add_child(demo)
	await wait(1.2)
	await shot("dawn_end_demo")
	demo.queue_free()
	game.progress.place = Places.STONES
	game.overlay().visible = true
	var end: EndScreen = game.overlay()
	end.continue_button().pressed.emit()
	await wait(0.8)
	expect_node("JourneyScreen")
	await shot("map_after_dawn")
	await key(KEY_ENTER)
	await wait(0.8)
	expect_node("TreeScreen")
	if game.progress.place != Places.FEN:
		fail("Enter on the map did not walk to the next place")
	await shot("tree_after_dawn")


## Back to the menu and in again: the save brings the tree back.
func _resume_from_save() -> void:
	var game: Game = current_game()
	if game == null:
		return
	var nights: int = game.progress.nights
	var lit: int = game.progress.owned_count()
	await key(KEY_ESCAPE)
	await wait(0.4)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await wait(0.4)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await wait(1.5)
	expect_scene("MainMenu")
	await shot("menu_continue")
	Save.load_game()
	await key(KEY_ENTER)
	await wait(1.5)
	expect_scene("Game")
	game = current_game()
	if game == null:
		return
	if game.progress.nights != nights or game.progress.owned_count() != lit:
		fail("the save did not bring the progress back")
	expect_node("TreeScreen")
	await shot("resumed_tree")
	await key(KEY_ESCAPE)
	await wait(0.4)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await wait(0.4)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await wait(1.5)
	expect_scene("MainMenu")
