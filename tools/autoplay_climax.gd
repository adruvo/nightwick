extends RefCounted
## Films the last nights of the standing stones and of the drowned light from the moment the boss
## comes to the end of the dawn, played by the bot with the rules of a real night, and takes
## pictures of the moments that matter. Frames go to out/film/. Run: tools\autoplay.cmd climax

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")
const FOLDER: String = "res://out/film"
const PICTURE: Vector2i = Vector2i(960, 540)
const PLACES: PackedInt32Array = [Places.STONES, Places.LIGHTHOUSE]
## One frame of the film for so many of the game.
const EVERY: int = 3
const MOST_FRAMES: int = 60 * 150
## Pictures of the end: one in so many frames.
const END_EVERY: int = 45

var _hands: Hands
var _frame: int = 0
var _seen: Dictionary[String, bool] = {}
var _wait: int = -1
var _next: String = ""


func _init(hands: Hands) -> void:
	_hands = hands


func play() -> void:
	await _hands.wait(1.0)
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
	for place: int in PLACES:
		await _climax(game, place)
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


func _climax(game: Game, place: int) -> void:
	var id: String = Places.IDS[place]
	game.progress.place = place
	for before: int in Places.COUNT:
		game.progress.place_dawn[before] = 1 if before < place else 0
	_hands.grow(game.progress, SkillTree.OATHS[place % SkillTree.OATHS.size()])
	game.progress.depth = Places.NIGHTS_TO_DAWN[place]
	game.bot = BotPlayer.new()
	game.start_night(Progress.LAST_NIGHT)
	game.bot.place_towers(game.sim)
	while game.sim.time < NightBoss.WAKE_AT:
		game.sim.step(game.bot.decide(game.sim))
	_frame = 0
	_seen.clear()
	DirAccess.make_dir_recursive_absolute(FOLDER.path_join(id))
	var ended: int = -1
	while _frame < MOST_FRAMES and (ended < 0 or _frame - ended < 60 * 9):
		await _hands.get_tree().process_frame
		if game.sim != null and not game.sim.over:
			game.sim.flame = maxf(game.sim.flame, game.sim.params.flame_max * 0.35)
			await _watch(game.sim.boss, id)
		elif ended < 0:
			ended = _frame
		if ended >= 0 and (_frame - ended) % END_EVERY == 0:
			await _hands.shot("%s_dawn_%02d" % [id, (_frame - ended) / END_EVERY])
		if _frame % EVERY == 0:
			await _film(id)
		_frame += 1
	print("CLIMAX %s: over at frame %d after %d rounds" % [id, ended, game.sim.boss.rounds])
	if ended < 0 or not game.sim.survived:
		_hands.fail("%s: the bot did not bring the boss down" % id)
	await _hands.wait_until(
		func() -> bool: return game.state in [Game.State.END, Game.State.SUMMARY], 14.0
	)


## A picture a moment after each new thing it does.
func _watch(boss: NightBoss, id: String) -> void:
	var now: String = "%s_%d" % [NightBoss.Mood.keys()[boss.mood], mini(boss.rounds, 2)]
	if boss is StoneBoss:
		var stone: StoneBoss = boss
		if stone.is_closing():
			now = "closing_%02d" % ((_frame / 20) % 100)
		elif stone.is_held():
			now = "held_%d" % mini(boss.rounds, 2)
	elif boss is ShipBoss and boss.mood == NightBoss.Mood.CIRCLE:
		var ship: ShipBoss = boss
		now = "lit_%d_%d" % [ship.burning(), mini(boss.rounds, 2)]
	if boss.is_diving_soon():
		now = "warns_%d" % mini(boss.rounds, 2)
	if not _seen.has(now):
		_seen[now] = true
		_next = now.to_lower()
		_wait = 2 if now.begins_with("closing") else 32
	_wait -= 1
	if _wait == 0:
		await _hands.shot("%s_%s" % [id, _next])


func _film(id: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = _hands.get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_BILINEAR)
	picture.save_jpg(FOLDER.path_join(id).path_join("%05d.jpg" % (_frame / EVERY)), 0.88)
