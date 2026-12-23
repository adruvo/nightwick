extends RefCounted
## The walk through all places of the journey: the grown tree of each oath, a busy night, a
## march, the trick of the place, the twists, the last night, the bosses, the dawn, the map
## and a deep night. Progress is set by hand, the nights are played by the bot and by hand.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

var _hands: Hands
var _from: int


## from: the first place of the walk, to look only at the far ones.
func _init(hands: Hands, from: int = 0) -> void:
	_hands = hands
	_from = from


func play() -> void:
	await _hands.wait(2.0)
	var progress: Progress = Progress.new()
	progress.nights = 5
	progress.run_seed = 5
	progress.seen_types = (1 << EnemyTypes.COUNT) - 1
	progress.embers = 5200
	progress.write_save(Save.data)
	SceneRouter.go_to(SceneRouter.GAME)
	await _hands.wait_until(func() -> bool: return _hands.get_tree().current_scene is Game, 10.0)
	await _hands.wait(1.5)
	var game: Game = _hands.current_game()
	if game == null:
		return
	progress = game.progress
	for place: int in _from:
		progress.place_dawn[place] = 1
	for place: int in range(_from, Places.COUNT):
		await _place(game, place)
	await _deep(game)
	await _way_back(game)
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


func _place(game: Game, place: int) -> void:
	var id: String = Places.IDS[place]
	var progress: Progress = game.progress
	var oath: String = SkillTree.OATHS[place % SkillTree.OATHS.size()]
	_hands.grow(progress, oath)
	progress.place = place
	progress.depth = Places.NIGHTS_TO_DAWN[place] - 1
	progress.tries = 0
	game.open_tree()
	var tree: TreeScreen = game.overlay()
	tree.node_button("oath_" + oath).grab_focus()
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
	if Places.BOSS[place] == EnemyTypes.MOTH:
		await _moth(game)
	elif Places.BOSS[place] == EnemyTypes.STAG:
		await _stag(game)
	elif Places.BOSS[place] == EnemyTypes.WEAVER:
		await _weaver(game)
	elif Places.BOSS[place] == EnemyTypes.NIGHT:
		await _night(game)
	elif Places.BOSS[place] == EnemyTypes.STONE:
		await _stone(game)
	elif Places.BOSS[place] == EnemyTypes.SHIP:
		await _ship(game)
	else:
		await _until_time(game, 0.835 * game.sim.params.duration)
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
	if place == Places.COUNT - 1:
		await _closing(game)
	else:
		await _hands.shot(id + "_end")
	game.open_map()
	await _hands.wait(1.5)
	await _hands.shot(id + "_map")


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
	sim.towers.march_wait = 0.0
	var side: Vector2 = Vector2.RIGHT.rotated(sim.director.next_front_angle)
	await _hands.mouse_move(game.view().to_screen(side * sim.light * 0.7))
	await _press(KEY_R, true)
	await _hands.wait(0.4)
	await _hands.shot(id + "_march_aim")
	await _press(KEY_R, false)
	# One slow frame after a picture is longer than any short wait: look for the march itself.
	var marched: Array[bool] = [false]
	await _hands.wait_until(
		func() -> bool:
			marched[0] = sim.towers.march_wait > 0.0
			return marched[0] or sim.over,
		3.0
	)
	if not marched[0]:
		_hands.fail("the march key did not move the posts")
	await _hands.wait(0.35)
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
		Places.MILL:
			var turned: float = sim.terrain.sail_heading()
			sim.pulse_wait = 0.0
			await _hands.key(KEY_Q)
			if sim.terrain.sail_heading() * turned > 0.0:
				_hands.fail("the backdraft did not turn the sails")
		Places.ICE:
			for index: int in sim.towers.count:
				sim.towers.stood[index] = Places.ICE_SINKS * (0.7 + 0.12 * float(index))
			sim.towers.snuff(0)
			await _hands.wait(0.2)
		Places.LIGHTHOUSE:
			sim.towers.type[0] = TowerTypes.TORCH
			sim.towers.type[1] = TowerTypes.WIRE
			var away: float = sim.terrain.beam_angle + PI * 0.6
			await _hands.mouse_move(game.view().to_screen(Vector2.RIGHT.rotated(away) * 120.0))
			await _hands.wait(2.4)
			if absf(angle_difference(sim.terrain.beam_angle, away)) > 0.5:
				_hands.fail("the beam did not follow the pointer")
		Places.WOOD:
			for step: int in 60:
				var side: Vector2 = Vector2.RIGHT.rotated(sim.director.front_angle)
				sim.terrain.add_smoke(side.x, side.y, 1.0)
			await _hands.wait(0.4)
			var darkest: float = 1.0
			for share: float in sim.terrain.shade:
				darkest = minf(darkest, share)
			if darkest > 0.7:
				_hands.fail("the smoke did not eat the light")
		Places.HILL:
			sim.towers.type[0] = TowerTypes.TORCH
			sim.towers.type[1] = TowerTypes.WIRE
			var stood: float = sim.towers.x[0]
			await _hands.wait(2.0)
			if sim.towers.x[0] > stood - 8.0:
				_hands.fail("the post did not fall behind")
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


func _stag(game: Game) -> void:
	await _until_time(game, 13.5)
	game.bot = null
	var sim: NightSim = game.sim
	await _hands.wait(2.0)
	await _hands.shot("ice_stag_prowls")
	await _hands.wait_until(func() -> bool: return sim.boss.wants_flare(), 20.0)
	await _hands.wait(0.4)
	await _hands.shot("ice_stag_warns")
	Input.action_press(&"flare")
	for step: int in 80:
		sim.oil = sim.params.oil_max
		sim.flame = sim.params.flame_max
		await _hands.mouse_move(game.view().to_screen(sim.boss.position()))
		if sim.boss.mood == NightBoss.Mood.BARE:
			break
	Input.action_release(&"flare")
	if sim.boss.mood != NightBoss.Mood.BARE or sim.boss.stolen > 0.0:
		_hands.fail("the flare did not fill the stag")
	await _hands.wait(0.7)
	await _hands.shot("ice_stag_full")
	await _hands.wait_until(
		func() -> bool:
			sim.flame = sim.params.flame_max
			return sim.boss.stolen > 0.0 or sim.over,
		40.0
	)
	await _hands.wait(1.4)
	await _hands.shot("ice_stag_thief")


func _weaver(game: Game) -> void:
	await _until_time(game, 13.5)
	game.bot = null
	var sim: NightSim = game.sim
	await _hands.wait(2.6)
	await _hands.shot("wood_weaver_waits")
	await _kept(game, func() -> bool: return sim.boss.mood == NightBoss.Mood.DIVE)
	await _hands.wait(1.2)
	await _hands.shot("wood_weaver_tied")
	sim.oil = sim.params.oil_max
	await _hands.mouse_move(game.view().to_screen(sim.boss.position() * 0.6))
	await _press(KEY_R, true)
	await _press(KEY_R, false)
	await _hands.wait(0.5)
	if sim.boss.mood != NightBoss.Mood.BARE:
		_hands.fail("the march did not tear the threads")
	await _hands.shot("wood_weaver_fell")


func _night(game: Game) -> void:
	await _until_time(game, 13.5)
	game.bot = null
	var sim: NightSim = game.sim
	await _hands.wait(2.6)
	await _hands.shot("hill_night_waits")
	await _kept(game, func() -> bool: return sim.boss.mood == NightBoss.Mood.DIVE)
	await _hands.wait(1.3)
	await _hands.shot("hill_night_breathes")
	await _kept(game, func() -> bool: return sim.boss.wants_pulse())
	await _hands.wait(0.2)
	await _hands.shot("hill_night_full")
	sim.pulse_wait = 0.0
	await _hands.key(KEY_Q)
	await _hands.wait(0.4)
	if sim.boss.mood != NightBoss.Mood.BARE:
		_hands.fail("the backdraft did not make the night choke")
	await _hands.shot("hill_night_chokes")


## The fifth stone walks until the flare lies on it. Then it stands, grows hot and splits.
func _stone(game: Game) -> void:
	await _until_time(game, 10.5)
	game.bot = null
	var sim: NightSim = game.sim
	await _hands.wait(2.6)
	await _hands.shot("stones_fifth_walks")
	await _kept(game, func() -> bool: return sim.boss.wants_flare())
	Input.action_press(&"flare")
	for step: int in 160:
		sim.oil = sim.params.oil_max
		sim.flame = sim.params.flame_max
		await _hands.mouse_move(game.view().to_screen(sim.boss.position()))
		if step == 24:
			await _hands.shot("stones_fifth_held")
		if sim.boss.mood == NightBoss.Mood.BARE:
			break
	Input.action_release(&"flare")
	if sim.boss.mood != NightBoss.Mood.BARE:
		_hands.fail("the flare did not split the stone")
	await _hands.wait(0.7)
	await _hands.shot("stones_fifth_open")


## The beam rests on the last ship until its five lanterns burn.
func _ship(game: Game) -> void:
	await _until_time(game, 10.5)
	game.bot = null
	var sim: NightSim = game.sim
	await _hands.wait(2.0)
	await _hands.shot("lighthouse_ship_dark")
	for step: int in 900:
		sim.flame = sim.params.flame_max
		await _hands.mouse_move(game.view().to_screen(sim.boss.position()))
		if step == 170:
			await _hands.shot("lighthouse_ship_lit")
		if sim.boss.mood == NightBoss.Mood.BARE:
			break
	if sim.boss.mood != NightBoss.Mood.BARE:
		_hands.fail("the beam did not lead the ship in")
	await _hands.wait(1.0)
	await _hands.shot("lighthouse_ship_aground")


## Waits for a moment of the night while the flame is kept alive.
func _kept(game: Game, moment: Callable) -> void:
	await _hands.wait_until(
		func() -> bool:
			game.sim.flame = game.sim.params.flame_max
			return moment.call() or game.sim.over,
		30.0
	)


## The end of the road: the places wake up, the flame is put out, the names roll up, the words
## of the end.
func _closing(game: Game) -> void:
	var closing: ClosingScene = game.overlay()
	await _hands.wait(2.2)
	await _hands.shot("ending_road")
	await _hands.wait_until(func() -> bool: return closing.button() != null, 20.0)
	await _hands.wait(1.0)
	await _hands.shot("ending_flame")
	await _hands.key(KEY_ENTER)
	await _hands.wait(2.4)
	await _hands.shot("ending_rest")
	await _hands.wait_until(func() -> bool: return closing.step == ClosingScene.Step.CREDITS, 12.0)
	await _hands.wait(6.0)
	await _hands.shot("ending_credits")
	await _hands.wait(9.0)
	await _hands.shot("ending_licenses")
	await _hands.key(KEY_ENTER)
	await _hands.wait_until(func() -> bool: return closing.step == ClosingScene.Step.END, 12.0)
	await _hands.wait(1.4)
	await _hands.shot("ending_words")


## A night of the way back: the card, the boss where it never stood, the candle and the map.
func _way_back(game: Game) -> void:
	var progress: Progress = game.progress
	progress.travel(Places.LIGHTHOUSE, true)
	_hands.grow(progress, "flame")
	for place: int in WayBack.SECOND_OATH - 1:
		progress.place_candles[place] = 2
	game.open_tree()
	await _hands.wait(0.6)
	await _hands.shot("back_tree")
	game.ask_night()
	await _hands.wait(0.6)
	await _hands.shot("back_cards")
	game.twists().cards()[-1].pressed.emit()
	if game.sim.params.candle != "flame":
		_hands.fail("the last card did not start the night of a candle")
	game.bot = BotPlayer.new()
	game.bot.place_towers(game.sim)
	await _until_time(game, 26.0)
	await _hands.shot("back_night")
	game.bot = null
	game.sim.flame = 1000.0
	game.sim.boss.mood = NightBoss.Mood.DEAD
	game.sim.time = game.sim.params.duration
	await _hands.wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 20.0)
	await _hands.wait(1.4)
	await _hands.shot("back_summary")
	if WayBack.candles(progress) != WayBack.SECOND_OATH:
		_hands.fail("the candle does not burn")
	game.open_map()
	await _hands.wait(1.2)
	await _hands.shot("back_map")


## A deep night from the card to the best list.
func _deep(game: Game) -> void:
	game.open_tree()
	game.ask_night()
	await _hands.wait(0.6)
	for card: Button in game.twists().cards():
		if card.name == "Card_" + Progress.DEEP_NIGHT:
			card.pressed.emit()
			break
	if not game.sim.params.endless:
		_hands.fail("the card did not start a deep night")
	game.bot = BotPlayer.new()
	game.bot.place_towers(game.sim)
	await _until_time(game, 60.0)
	await _hands.shot("deep_night")
	game.sim.flame = 0.0
	game.sim.params.second_wind = 0.0
	await _hands.wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 20.0)
	await _hands.wait(1.2)
	await _hands.shot("deep_summary")
