extends RefCounted
## Places 3 to 7 played through, not looked at in set moments: a journey is played to the bridge
## without pictures, then every night until the dawn of the wood runs in the real game with its
## tree, cards, summaries, dawns and maps. The bot has the hands and buys as it does in the
## balance suite. Prints a THROUGH line for every night and place, and fails when a place gives
## no dawn, a night leaves the picture without a nightmare for long, or the flow gets stuck.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

const FROM: int = Places.BRIDGE
const TO: int = Places.WOOD
const PACE: float = 6.0
const SEED: int = 5
const OATH: String = "march"
const MOST_NIGHTS: int = 40
## Shares of a night at which the pictures are taken, one after another over the nights.
const MOMENTS: PackedFloat32Array = [0.25, 0.5, 0.75, 0.9]
const LAST_MOMENTS: PackedFloat32Array = [0.15, 0.4, 0.65, 0.85]
## Seconds a night may go on with nothing near the light.
const MOST_QUIET: float = 12.0

var _hands: Hands
var _bot: BotPlayer = BotPlayer.new()
var _quiet: float = 0.0
var _most_quiet: float = 0.0
var _seen: float = 0.0


func _init(hands: Hands) -> void:
	_hands = hands
	_bot.oath = OATH


func play() -> void:
	await _hands.wait(2.0)
	var before: JourneyRun = JourneyRun.play(SEED, OATH, MOST_NIGHTS, FROM)
	if not before.reached(FROM - 1):
		_hands.fail("the journey did not come to the bridge")
		return
	before.progress.write_save(Save.data)
	SceneRouter.go_to(SceneRouter.GAME)
	await _hands.wait_until(func() -> bool: return _hands.get_tree().current_scene is Game, 10.0)
	await _hands.wait(1.5)
	var game: Game = _hands.current_game()
	if game == null:
		return
	for place: int in range(FROM, TO + 1):
		await _place(game, place)
		if _hands.has_failed():
			return
	print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
	_hands.get_tree().quit(0)


func _place(game: Game, place: int) -> void:
	var id: String = Places.IDS[place]
	var progress: Progress = game.progress
	progress.travel(place, true)
	var nights: int = 0
	var seconds: float = progress.play_seconds
	while not progress.dawn_reached and nights < MOST_NIGHTS:
		nights += 1
		var bought: PackedStringArray = _bot.shop(progress, true)
		game.open_tree()
		await _hands.wait(0.5)
		if nights == 1:
			await _hands.shot(id + "_tree")
		var choice: String = _bot.choose_night(progress)
		game.ask_night()
		await _hands.wait(0.6)
		if game.twists() != null:
			if nights <= 3:
				await _hands.shot("%s_%02d_cards" % [id, nights])
			for card: Button in game.twists().cards():
				if card.name == "Card_" + choice:
					card.pressed.emit()
					break
		if game.state != Game.State.NIGHT:
			_hands.fail("%s night %d: no card for '%s'" % [id, nights, choice])
			return
		var sim: NightSim = game.sim
		await _night(game, id, nights)
		var result: NightResult = NightResult.of(sim)
		print(
			(
				"THROUGH %s night %d %s: %s held %d%%, %d banished, quiet %.1f s, bought %s"
				% [
					id,
					nights,
					choice,
					"won" if result.survived else "lost",
					int(result.held * 100.0),
					result.kills,
					_most_quiet,
					" ".join(bought),
				]
			)
		)
		if _most_quiet > MOST_QUIET:
			_hands.fail("%s night %d: nothing near the light for long" % [id, nights])
		if game.state == Game.State.SUMMARY:
			if nights % 3 == 1:
				await _hands.shot("%s_%02d_summary" % [id, nights])
			_take_find(game)
	if not progress.dawn_reached:
		_hands.fail("no dawn in %s" % id)
		return
	await _hands.wait(1.2)
	await _hands.shot(id + "_dawn")
	print(
		"THROUGH %s: %d nights, %.1f min" % [id, nights, (progress.play_seconds - seconds) / 60.0]
	)
	game.open_map()
	await _hands.wait(1.5)
	await _hands.shot(id + "_map")


## Presses the card of what the bot would take of the things the night left.
func _take_find(game: Game) -> void:
	var summary: SummaryPanel = game.overlay()
	var wanted: String = _bot.choose_find(game.progress)
	if wanted.is_empty():
		return
	for card: Button in summary.finds_cards().cards():
		if card.name == "Keep_" + wanted:
			card.pressed.emit()
	if game.progress.find_owed:
		_hands.fail("no card for what the night left: " + wanted)


func _night(game: Game, id: String, night: int) -> void:
	game.bot = BotPlayer.new()
	game.bot.oath = OATH
	game.bot.place_towers(game.sim)
	var sim: NightSim = game.sim
	var moments: PackedFloat32Array = [MOMENTS[night % MOMENTS.size()]]
	if sim.params.final_night:
		moments = LAST_MOMENTS
	_quiet = 0.0
	_most_quiet = 0.0
	_seen = 0.0
	for moment: float in moments:
		Engine.time_scale = PACE
		await _hands.wait_until(_reached.bind(game, sim, moment * sim.params.duration), 90.0)
		Engine.time_scale = 1.0
		if sim.over:
			break
		await _hands.shot("%s_%02d_%02ds" % [id, night, int(sim.time)])
	Engine.time_scale = PACE
	await _hands.wait_until(_reached.bind(game, sim, INF), 90.0)
	Engine.time_scale = 1.0
	await _hands.wait_until(
		func() -> bool: return game.state in [Game.State.SUMMARY, Game.State.END], 30.0
	)
	if game.state not in [Game.State.SUMMARY, Game.State.END]:
		_hands.fail("%s night %d did not end" % [id, night])
	await _hands.wait(1.3)


func _reached(game: Game, sim: NightSim, until: float) -> bool:
	if game.sim != sim or sim.over:
		return true
	_quiet = 0.0 if sim.count_within(sim.light * 1.4) > 0 else _quiet + sim.time - _seen
	_seen = sim.time
	_most_quiet = maxf(_most_quiet, _quiet)
	return sim.time >= until
