extends RefCounted
## The pictures a release is judged by: the menu, every place in its night, its thickest moment,
## its boss and its dawn, all posts lit and unlit, the figures in motion, the tree and the map. The
## rules run ahead without a picture and with --fixed-fps every frame is the same length, so the
## same picture of two builds shows the same moment.
## Only some of it: --only=stones,ice,posts,menu,motion,screens,finds,kept

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

const NIGHT_AT: float = 27.0
## Share of a last night at which it is thick: right after its great wave.
const CROWD_AT: float = 0.835
## Frames of a dawn that are looked at, counted from its first one.
const DAWN_FRAMES: PackedInt32Array = [20, 40, 65, 95, 130, 160, 220, 300]

var _hands: Hands
var _only: PackedStringArray


func _init(hands: Hands) -> void:
	_hands = hands
	_only = DevTools.argument(DevTools.user_arguments(), "--only").split(",", false)


func play() -> void:
	await _hands.wait(1.0)
	if _wants("menu"):
		await _menu()
	var progress: Progress = Progress.new()
	progress.nights = 5
	progress.run_seed = 5
	progress.seen_types = (1 << EnemyTypes.COUNT) - 1
	progress.write_save(Save.data)
	SceneRouter.go_to(SceneRouter.GAME)
	await _hands.wait_until(func() -> bool: return _hands.get_tree().current_scene is Game, 10.0)
	await _hands.wait(1.5)
	var game: Game = _hands.current_game()
	if game == null:
		return
	for place: int in Places.COUNT:
		if _wants(Places.IDS[place]):
			await _place(game, place)
		game.progress.place_dawn[place] = 1
	if _wants("posts"):
		await _posts(game)
	if _wants("motion"):
		await _motion(game)
	if _wants("screens"):
		await _screens(game)
	if _wants("finds"):
		await _finds(game)
	if _wants("kept"):
		await _kept(game)
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


func _wants(part: String) -> bool:
	return _only.is_empty() or _only.has(part)


func _frames(count: int) -> void:
	for frame: int in count:
		await _hands.get_tree().process_frame


func _menu() -> void:
	await _hands.shot("menu")
	var menu: Node = _hands.get_tree().current_scene
	for screen: String in ["Settings", "Records"]:
		var button: Button = menu.find_child(screen, true, false)
		button.pressed.emit()
		await _hands.wait(0.8)
		await _hands.shot(screen.to_lower())
		await _hands.key(KEY_ESCAPE)
		await _hands.wait(0.4)


## Starts a night of a place with the tree of its oath and lets the rules run to a second of it.
func _night(game: Game, place: int, choice: String, seconds: float) -> BotPlayer:
	if game.sim != null and game.sim.over:
		# Its dawn would go on over the next night.
		await _hands.wait_until(
			func() -> bool: return game.state in [Game.State.END, Game.State.SUMMARY], 14.0
		)
	game.progress.place = place
	game.progress.place_dawn[place] = 0
	_hands.grow(game.progress, SkillTree.OATHS[place % SkillTree.OATHS.size()])
	game.progress.depth = Places.NIGHTS_TO_DAWN[place]
	game.bot = null
	game.start_night(choice)
	var bot: BotPlayer = BotPlayer.new()
	bot.place_towers(game.sim)
	_run(game, bot, func() -> bool: return game.sim.time >= seconds)
	await _frames(3)
	return bot


func _run(game: Game, bot: BotPlayer, until: Callable) -> void:
	var sim: NightSim = game.sim
	for step: int in 60 * 180:
		var done: bool = until.call()
		if done or sim.over:
			return
		sim.flame = maxf(sim.flame, sim.params.flame_max * 0.7)
		if sim.boss != null:
			# It must live until its picture is taken.
			sim.boss.hp = maxf(sim.boss.hp, sim.boss.hp_max * 0.4)
		sim.step(bot.decide(sim))


func _place(game: Game, place: int) -> void:
	var id: String = Places.IDS[place]
	await _night(game, place, Progress.PLAIN_NIGHT, NIGHT_AT)
	await _frames(40)
	await _hands.shot(id + "_night")
	var thick: float = CROWD_AT * Places.LAST_SECONDS[place]
	var bot: BotPlayer = await _night(game, place, Progress.LAST_NIGHT, thick)
	await _frames(40)
	await _hands.shot(id + "_crowd")
	if Places.BOSS[place] != EnemyTypes.NONE:
		bot = await _night(game, place, Progress.LAST_NIGHT, NightBoss.WAKE_AT + 3.0)
		await _boss(game, bot, id)
	await _dawn(game, id)


func _boss(game: Game, bot: BotPlayer, id: String) -> void:
	var boss: NightBoss = game.sim.boss
	# The horde of the fen bites a whole flame away while one picture is taken.
	game.sim.params.flame_max = 1000.0
	if not boss.is_awake():
		# The stone comes later than the others.
		_run(game, bot, func() -> bool: return boss.is_awake())
		await _held(game, 150)
	await _held(game, 20)
	await _hands.shot(id + "_boss_waits")
	_run(game, bot, func() -> bool: return boss.is_diving_soon())
	await _held(game, 45)
	await _hands.shot(id + "_boss_warns")
	_run(game, bot, func() -> bool: return boss.mood == NightBoss.Mood.DIVE)
	await _held(game, 70 if boss is VastBoss else 20)
	await _hands.shot(id + "_boss_attacks")
	_run(game, bot, func() -> bool: return boss.mood == NightBoss.Mood.BARE)
	await _held(game, 40)
	await _hands.shot(id + "_boss_bare")


## Frames in which the flame does not go down, else the night would be lost before the picture.
func _held(game: Game, count: int) -> void:
	for frame: int in count:
		game.sim.flame = game.sim.params.flame_max
		if game.sim.boss != null and not game.sim.over:
			game.sim.boss.hp = maxf(game.sim.boss.hp, game.sim.boss.hp_max * 0.4)
		await _frames(1)


func _dawn(game: Game, id: String) -> void:
	var sim: NightSim = game.sim
	sim.flame = 1000.0
	sim.time = sim.params.duration
	if sim.boss != null:
		sim.boss.mood = NightBoss.Mood.DEAD
	var gone: int = 0
	for frame: int in DAWN_FRAMES:
		await _frames(frame - gone)
		gone = frame
		await _hands.shot("%s_dawn_%d" % [id, frame])
	await _hands.wait_until(func() -> bool: return game.state == Game.State.END, 12.0)
	await _hands.wait(1.4)
	await _hands.shot(id + "_end")


## Every post there is around the lantern, awake, asleep and at work.
func _posts(game: Game) -> void:
	await _night(game, Places.STONES, Progress.PLAIN_NIGHT, 0.2)
	var sim: NightSim = game.sim
	sim.towers.count = 0
	sim.params.tower_slots = TowerTypes.COUNT
	sim.params.tower_unlocked.fill(true)
	sim.params.light_radius = 190.0
	for tick: int in 400:
		sim.step(NightInput.new())
	for type: int in TowerTypes.COUNT:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(type) / 8.0 + 0.2) * 128.0
		sim.towers.place(sim, type, way)
	for tick: int in 90:
		sim.step(NightInput.new())
	game.set_process(false)
	await _frames(20)
	await _hands.shot("posts_lit")
	sim.towers.active.fill(0)
	await _frames(20)
	await _hands.shot("posts_dark")
	game.set_process(true)
	for step: int in 24:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(step) / 24.0) * 185.0
		sim.spawn_enemy(EnemyTypes.HULK, way.x, way.y)
	for frame: int in 8:
		await _frames(4)
		await _hands.shot("posts_work_%d" % frame)


## What moves, a few frames apart: the figure at rest, in the flare, in danger, and the horde.
func _motion(game: Game) -> void:
	var bot: BotPlayer = await _night(game, Places.STONES, Progress.PLAIN_NIGHT, NIGHT_AT)
	for frame: int in 6:
		await _frames(8)
		await _hands.shot("rest_%d" % frame)
	Input.action_press(&"flare")
	game.sim.oil = game.sim.params.oil_max
	for frame: int in 6:
		await _frames(6)
		await _hands.shot("flare_%d" % frame)
	Input.action_release(&"flare")
	for frame: int in 5:
		game.sim.flame = game.sim.params.flame_max * 0.12
		await _frames(12)
		await _hands.shot("danger_%d" % frame)
	var thick: float = CROWD_AT * Places.LAST_SECONDS[Places.WOOD]
	bot = await _night(game, Places.WOOD, Progress.LAST_NIGHT, thick)
	game.bot = bot
	for frame: int in 6:
		game.sim.flame = game.sim.params.flame_max
		await _frames(5)
		await _hands.shot("horde_%d" % frame)
	game.bot = null


## What a night leaves behind: after a won and after a lost one, both choices, the tree with what
## is kept, and the choice that waited while the game was closed.
func _finds(game: Game) -> void:
	var progress: Progress = game.progress
	for place: int in Places.COUNT:
		progress.place_dawn[place] = 1 if place < Places.MILL else 0
	progress.keepsakes = {"rim": 2, "whistle": 1, "flint": 3}
	for won: bool in [true, false]:
		await _night(game, Places.MILL, Progress.PLAIN_NIGHT, 500.0 if won else 30.0)
		if not won:
			game.sim.flame = 0.0
		await _hands.wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 20.0)
		await _hands.wait(1.4)
		var name: String = "finds_won" if won else "finds_lost"
		await _hands.shot(name)
		await _hands.key(KEY_DOWN)
		await _hands.key(KEY_ENTER)
		await _hands.wait(0.4)
		await _hands.shot(name + "_taken")
	game.open_tree()
	await _hands.wait(1.2)
	await _hands.shot("finds_tree")
	progress.find_owed = true
	KeepsakePanel.ask(progress, game.overlay(), game, game.save_progress)
	await _hands.wait(0.6)
	await _hands.shot("finds_waiting")
	await _hands.key(KEY_ENTER)
	await _hands.key(KEY_ENTER)
	await _hands.wait(0.4)
	if progress.find_owed:
		_hands.fail("the choice that waited was not taken")


## A night with each of the things that change how it is played.
func _kept(game: Game) -> void:
	for place: int in Places.COUNT:
		game.progress.place_dawn[place] = 1 if place < Places.MILL else 0
	for id: String in ["rim", "soot", "glove", "eye", "fuse", "whistle", "mirror", "valve"]:
		game.progress.place = Places.MILL
		game.progress.keepsakes = {id: 1}
		var bot: BotPlayer = await _night(game, Places.MILL, Progress.PLAIN_NIGHT, NIGHT_AT)
		var sim: NightSim = game.sim
		var input: NightInput = bot.decide(sim)
		if id == "valve":
			sim.finds.feel_pulse(sim)
		elif id == "whistle" and sim.towers.count > 0:
			sim.finds.land_wait = 0.0
			sim.finds.set_down(sim, 0)
			game.view().consume_events(sim)
		elif id == "mirror":
			input.flare = true
			for tick: int in 30:
				sim.step(input)
		game.set_process(false)
		await _frames(6)
		await _hands.shot("kept_" + id)
		game.set_process(true)


func _screens(game: Game) -> void:
	var progress: Progress = game.progress
	for place: int in Places.COUNT:
		progress.place_dawn[place] = 1 if place < Places.ICE else 0
	progress.place = Places.ICE
	_hands.grow(progress, "flame")
	progress.depth = 3
	game.open_tree()
	await _hands.wait(1.2)
	await _hands.shot("tree")
	game.open_map()
	await _hands.wait(1.2)
	await _hands.shot("map")
	# The first morning: one place behind the keeper, the next one ahead.
	progress.place_dawn.fill(0)
	progress.place_dawn[Places.STONES] = 1
	progress.place = Places.STONES
	game.open_map()
	for part: int in 3:
		await _hands.wait(0.5)
		await _hands.shot("map_walk_%d" % part)
	# The end of the road, with its lamps and candles.
	progress.place_dawn.fill(1)
	progress.place = Places.HILL
	progress.dawn_reached = true
	game.open_map()
	await _hands.wait(1.2)
	await _hands.shot("map_end")
	for place: int in Places.COUNT:
		progress.place_dawn[place] = 1 if place < Places.ICE else 0
	progress.place = Places.ICE
	progress.depth = Places.NIGHTS_TO_DAWN[Places.ICE]
	# The cards come once a last night was tried.
	progress.tries = 1
	game.open_tree()
	game.ask_night()
	await _hands.wait(0.8)
	await _hands.shot("twists")
	if game.twists() != null:
		game.twists().cards()[-1].pressed.emit()
	await _hands.wait(0.5)
	game.open_pause()
	await _hands.wait(0.6)
	await _hands.shot("pause")
	await _hands.key(KEY_ESCAPE)
	await _hands.wait(0.3)
	game.sim.flame = 0.0
	await _hands.wait_until(func() -> bool: return game.state == Game.State.SUMMARY, 20.0)
	await _hands.wait(1.2)
	await _hands.shot("summary")
