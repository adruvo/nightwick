extends RefCounted
## The thickest moment of every place, at the same tick of the same night in every run, so two
## builds can be compared picture by picture. Nothing is played on screen: the bot and the
## rules run ahead to the moment, then the game shows it.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

## Share of the night at which it is thick: right after its great wave.
const AT: float = 0.835

var _hands: Hands


func _init(hands: Hands) -> void:
	_hands = hands


func play() -> void:
	await _hands.wait(1.5)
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
		game.progress.place = place
		_hands.grow(game.progress, SkillTree.OATHS[place % SkillTree.OATHS.size()])
		game.progress.depth = Places.NIGHTS_TO_DAWN[place]
		game.start_night(Progress.LAST_NIGHT)
		var bot: BotPlayer = BotPlayer.new()
		bot.place_towers(game.sim)
		var sim: NightSim = game.sim
		while sim.time < AT * sim.params.duration and not sim.over:
			sim.flame = maxf(sim.flame, sim.params.flame_max * 0.5)
			sim.step(bot.decide(sim))
		print("AUTOPLAY crowd %s: %d nightmares" % [Places.IDS[place], sim.e_count])
		# The frames after a long calculation carry its whole time, a timer would end at once.
		for frame: int in 3:
			await _hands.get_tree().process_frame
		await _hands.wait(0.8)
		await _hands.shot(Places.IDS[place] + "_crowd")
		game.progress.place_dawn[place] = 1
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)
