extends RefCounted
## The thickest moment of every place, at the same tick of the same night in every run, so two
## builds can be compared picture by picture. The bot and the rules run ahead without a picture,
## then the game shows the last steps and stands still for the photograph. Run with --fixed-fps.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

## Share of the night at which it is thick: right after its great wave.
const AT: float = 0.835
## Frames the game plays by itself before it stands still.
const LIVE: int = 40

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
		if _is_wanted(place):
			await _place(game, place)
		game.progress.place_dawn[place] = 1
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


## --place=wood takes that picture alone.
func _is_wanted(place: int) -> bool:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--place="):
			return word == "--place=" + Places.IDS[place]
	return true


func _place(game: Game, place: int) -> void:
	game.progress.place = place
	_hands.grow(game.progress, SkillTree.OATHS[place % SkillTree.OATHS.size()])
	game.progress.depth = Places.NIGHTS_TO_DAWN[place]
	game.bot = BotPlayer.new()
	game.start_night(Progress.LAST_NIGHT)
	var sim: NightSim = game.sim
	while sim.time < AT * sim.params.duration and not sim.over:
		_keep(sim)
		sim.step(game.bot.decide(sim))
	for frame: int in LIVE:
		_keep(sim)
		await _hands.get_tree().process_frame
	if sim.over:
		_hands.fail("the night in %s was over too soon" % Places.IDS[place])
		return
	game.set_process(false)
	print("AUTOPLAY crowd %s: %d nightmares" % [Places.IDS[place], sim.e_count])
	await _hands.shot(Places.IDS[place] + "_crowd")
	game.set_process(true)


## Neither the flame nor the boss may end the night before the photograph.
func _keep(sim: NightSim) -> void:
	sim.flame = maxf(sim.flame, sim.params.flame_max * 0.6)
	if sim.boss != null:
		sim.boss.hp = maxf(sim.boss.hp, sim.boss.hp_max * 0.4)
