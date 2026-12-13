extends RefCounted
## The walk through all places of the journey: the grown tree of each oath, a busy night, a
## march, the trick of the place, the twists, the last night, the moth, the dawn and the
## map. Progress is set by hand, the nights are played by the bot and by scripted hands.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")
const DRILL: PackedStringArray = ["tower_bell", "tower_beam", "tower_mortar", "drill", "watch"]

var _hands: Hands


func _init(hands: Hands) -> void:
	_hands = hands


func play() -> void:
	await _hands.wait(2.0)
	var progress: Progress = Progress.new()
	progress.nights = 5
	progress.run_seed = 5
	progress.seen_types = 63
	progress.embers = 5200
	progress.write_save(Save.data)
	SceneRouter.go_to(SceneRouter.GAME)
	await _hands.wait(1.5)
	var game: Game = _hands.current_game()
	if game == null:
		return
	for place: int in Places.COUNT:
		await _place(game, place)
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


func _place(game: Game, place: int) -> void:
	var id: String = Places.IDS[place]
	var progress: Progress = game.progress
	_grow(progress, SkillTree.OATHS[place])
	progress.place = place
	progress.depth = Places.NIGHTS_TO_DAWN[place] - 1
	progress.tries = 0
	game.open_tree()
	var tree: TreeScreen = game.overlay()
	tree.node_button("oath_" + SkillTree.OATHS[place]).grab_focus()
	await _hands.wait(0.6)
	await _hands.shot(id + "_tree")
	game.start_night(Progress.PLAIN_NIGHT)
	game.bot = BotPlayer.new()
	game.bot.place_towers(game.sim)
	await _until_time(game, 27.0)
	await _hands.shot(id + "_night")
	await _march(game, id)
	await _trick(game, place)
	game.sim.flame = 0.0
	await _hands.wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 20.0)
	await _hands.wait(1.2)
	await _hands.shot(id + "_summary")
	progress.depth = Places.NIGHTS_TO_DAWN[place]
	game.open_tree()
	game.ask_night()
	await _hands.wait(0.6)
	await _hands.shot(id + "_twists")
	game.twists().cards()[-1].pressed.emit()
	game.bot = BotPlayer.new()
	game.bot.place_towers(game.sim)
	if place == Places.BOSS_PLACE:
		await _moth(game)
	else:
		await _until_time(game, 100.0)
		await _hands.shot(id + "_last_night")
	game.bot = null
	game.sim.flame = 1000.0
	game.sim.time = game.sim.params.duration
	if game.sim.boss != null:
		game.sim.boss.mood = NightBoss.Mood.DEAD
	await _hands.wait(4.6)
	await _hands.shot(id + "_dawn")
	await _hands.wait_until(func() -> bool: return game.state == Game.State.END, 12.0)
	await _hands.wait(1.2)
	await _hands.shot(id + "_end")
	game.open_map()
	await _hands.wait(0.8)
	await _hands.shot(id + "_map")


## Lights everything that fits one oath.
func _grow(progress: Progress, oath: String) -> void:
	progress.unlight_all()
	var purse: int = progress.embers
	progress.embers = 10000000
	for node: String in SkillTree.ids():
		var of: String = SkillTree.oath(node)
		if (of.is_empty() or of == oath) and SkillTree.dawns(node) == 0:
			progress.buy(node, true)
	progress.embers = maxi(purse, 5200)


func _until_time(game: Game, seconds: float) -> void:
	Engine.time_scale = 4.0
	await _hands.wait_until(
		func() -> bool:
			if game.sim != null and not game.sim.over:
				game.sim.flame = maxf(game.sim.flame, game.sim.params.flame_max * 0.5)
			return game.sim == null or game.sim.over or game.sim.time > seconds,
		60.0
	)
	Engine.time_scale = 1.0
	await _hands.wait(0.2)
	if game.sim == null or game.sim.over:
		_hands.fail("the night ended before second %d" % int(seconds))


func _march(game: Game, id: String) -> void:
	Engine.time_scale = 4.0
	await _hands.wait_until(
		func() -> bool: return game.sim.director.front_warning or game.sim.over, 40.0
	)
	Engine.time_scale = 1.0
	game.bot = null
	var sim: NightSim = game.sim
	sim.oil = sim.params.oil_max
	var side: Vector2 = Vector2.RIGHT.rotated(sim.director.next_front_angle)
	await _hands.mouse_move(game.view().to_screen(side * sim.light * 0.7))
	await _press(KEY_R, true)
	await _hands.wait(0.4)
	await _hands.shot(id + "_march_aim")
	await _press(KEY_R, false)
	await _hands.wait(0.35)
	if sim.towers.march_wait <= 0.0:
		_hands.fail("the march key did not move the posts")
	await _hands.shot(id + "_march_done")


func _press(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await _hands.wait(0.05)


## The rule of the place, done by hand.
func _trick(game: Game, place: int) -> void:
	var sim: NightSim = game.sim
	sim.oil = sim.params.oil_max
	sim.flame = sim.params.flame_max
	match place:
		Places.STONES:
			var stone: Vector3 = Places.STONES_AT[0]
			await _hands.mouse_move(game.view().to_screen(Vector2(stone.x, stone.y)))
			Input.action_press(&"flare")
			await _hands.wait(1.3)
			Input.action_release(&"flare")
			if sim.terrain.lamps == 0:
				_hands.fail("the stone was not kindled")
		Places.FEN:
			var pool: Vector3 = Places.POOLS_AT[0]
			await _hands.mouse_move(game.view().to_screen(Vector2(pool.x, pool.y)))
			Input.action_press(&"flare")
			await _hands.wait(0.7)
			if sim.mirror <= 0.0:
				_hands.fail("the pool did not mirror the flare")
		Places.BRIDGE:
			for step: int in 14:
				var y: float = -60.0 + 9.0 * float(step)
				sim.spawn_enemy(EnemyTypes.MITE, 262.0 + float(step % 3) * 9.0, y)
			sim.pulse_wait = 0.0
			await _hands.key(KEY_Q)
	await _hands.shot(Places.IDS[place] + "_trick")
	Input.action_release(&"flare")


func _moth(game: Game) -> void:
	await _until_time(game, 13.5)
	game.bot = null
	var sim: NightSim = game.sim
	await _hands.wait(5.0)
	await _hands.shot("fen_moth_wrapped")
	Input.action_press(&"flare")
	for step: int in 80:
		sim.oil = sim.params.oil_max
		sim.flame = sim.params.flame_max
		await _hands.mouse_move(game.view().to_screen(sim.boss.position()))
		if sim.boss.mood == NightBoss.Mood.BARE:
			break
	Input.action_release(&"flare")
	if sim.boss.mood != NightBoss.Mood.BARE:
		_hands.fail("the flare did not burn the shroud off")
	await _hands.wait(0.7)
	await _hands.shot("fen_moth_bare")
