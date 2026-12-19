extends RefCounted
## The end of the game, looked at closely: the last night on the hill, the Night Itself breathing,
## choked, in its last third and as frame sequences of its gasp and its fall, the dawn, the end of
## the road and the credits from the main menu. Faster than the late walk; for motion checks.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

## Real seconds between the frames of a sequence. The game runs slower while one is taken.
const FRAME_GAP: float = 0.12
const SLOW: float = 0.35

var _hands: Hands


func _init(hands: Hands) -> void:
	_hands = hands


func play() -> void:
	await _hands.wait(2.0)
	var progress: Progress = Progress.new()
	progress.nights = 90
	progress.run_seed = 5
	progress.seen_types = (1 << EnemyTypes.COUNT) - 1
	for place: int in Places.COUNT - 1:
		progress.place_dawn[place] = 1
	progress.write_save(Save.data)
	SceneRouter.go_to(SceneRouter.GAME)
	await _hands.wait_until(func() -> bool: return _hands.get_tree().current_scene is Game, 10.0)
	await _hands.wait(1.5)
	var game: Game = _hands.current_game()
	if game == null:
		return
	await _last_night(game)
	await _closing(game)
	await _menu_credits()
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


func _last_night(game: Game) -> void:
	var progress: Progress = game.progress
	progress.place = Places.HILL
	_hands.grow(progress, "flame")
	progress.depth = Places.NIGHTS_TO_DAWN[Places.HILL]
	progress.tries = 0
	game.open_tree()
	game.ask_night()
	await _hands.wait(0.6)
	if game.twists() != null:
		game.twists().cards()[-1].pressed.emit()
	game.bot = BotPlayer.new()
	game.bot.place_towers(game.sim)
	Engine.time_scale = 4.0
	await _hands.wait_until(func() -> bool: return game.sim.time > 13.5 or game.sim.over, 60.0)
	Engine.time_scale = 1.0
	game.bot = null
	var sim: NightSim = game.sim
	await _kept(game, func() -> bool: return sim.boss.mood == NightBoss.Mood.DIVE)
	await _hands.wait(1.3)
	await _hands.shot("night_breathes")
	if not await _choke(game):
		return
	await _sequence(game, "choke", 8)
	await _hands.wait(0.6)
	await _hands.shot("night_choked")
	# Its last third, every crack open: the next breath, with most of its health gone.
	await _kept(game, func() -> bool: return sim.boss.mood == NightBoss.Mood.DIVE)
	sim.boss.hp = sim.boss.hp_max * 0.2
	if not await _choke(game):
		return
	await _hands.wait(0.5)
	await _hands.shot("night_last_third")
	# It falls, and the dawn waits for nothing more.
	sim.time = sim.params.duration
	sim.boss.hp = 0.0
	await _sequence(game, "falls", 30)
	await _hands.wait_until(func() -> bool: return game.state == Game.State.END, 20.0)
	await _hands.wait(1.0)


## Waits for its fullest breath and lets the backdraft go.
func _choke(game: Game) -> bool:
	var sim: NightSim = game.sim
	await _kept(game, func() -> bool: return sim.boss.wants_pulse())
	sim.pulse_wait = 0.0
	await _hands.key(KEY_Q)
	if sim.boss.mood != NightBoss.Mood.BARE:
		_hands.fail("the backdraft did not make the night choke")
		return false
	return true


## Frames of what moves, with the game slowed so the steps between them are small.
func _sequence(game: Game, label: String, frames: int) -> void:
	Engine.time_scale = SLOW
	for frame: int in frames:
		game.sim.flame = game.sim.params.flame_max
		await _hands.shot("%s_%02d" % [label, frame])
		await _hands.wait(FRAME_GAP)
	Engine.time_scale = 1.0


func _kept(game: Game, moment: Callable) -> void:
	await _hands.wait_until(
		func() -> bool:
			game.sim.flame = game.sim.params.flame_max
			return moment.call() or game.sim.over,
		30.0
	)


func _closing(game: Game) -> void:
	var closing: ClosingScene = game.overlay()
	if closing == null:
		_hands.fail("the end of the road did not open")
		return
	await _hands.wait_until(func() -> bool: return closing.button() != null, 20.0)
	await _hands.wait(0.8)
	await _hands.key(KEY_ENTER)
	await _hands.wait_until(func() -> bool: return closing.step == ClosingScene.Step.CREDITS, 12.0)
	await _hands.wait(5.0)
	await _hands.shot("ending_credits")
	await _hands.key(KEY_ENTER)
	await _hands.wait_until(func() -> bool: return closing.step == ClosingScene.Step.END, 12.0)
	await _hands.wait(2.0)
	await _hands.shot("ending_words")
	closing.menu_requested.emit()
	await _hands.wait_until(
		func() -> bool:
			var scene: Node = _hands.get_tree().current_scene
			return scene != null and scene.name == "MainMenu",
		12.0
	)
	await _hands.wait(2.0)


## The credits can be read again from the main menu.
func _menu_credits() -> void:
	await _hands.shot("menu")
	var menu: Node = _hands.get_tree().current_scene
	var credits: Button = menu.find_child("Credits", true, false)
	if credits == null:
		_hands.fail("the main menu has no credits")
		return
	credits.grab_focus()
	await _hands.wait(0.3)
	await _hands.shot("menu_credits_focus")
	await _hands.key(KEY_ENTER)
	await _hands.wait(4.0)
	_hands.expect_node("CreditsScreen")
	await _hands.shot("menu_credits")
	await _hands.key(KEY_ESCAPE)
	await _hands.wait(0.5)
	if menu.find_child("CreditsScreen", true, false) != null:
		_hands.fail("Escape did not close the credits")
	var focused: Control = menu.get_viewport().gui_get_focus_owner()
	if focused != credits:
		_hands.fail("the focus did not come back to the credits button")
