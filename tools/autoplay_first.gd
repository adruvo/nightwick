extends RefCounted
## The first minutes of a new player: a fresh save, mouse and keys only, every hint as it
## comes, no embers from nowhere. A slow player puts posts towards the horde, moves one when
## nothing stands there, chases embers, flares in a crowd and buys the cheapest node, until
## the first dawn and one night of the second place. Made for looking at the pictures in order.

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")

const PACE: float = 3.0
const SPREAD: PackedFloat32Array = [0.0, 0.9, -0.9, 1.8]
const MOVE_EVERY: float = 5.0
const MOST_NIGHTS: int = 40
## After so many nights a bot takes over until the first dawn: by then everything new was seen.
const HELP_FROM: int = 99
## Nights seen second by second; later ones get two pictures each.
const CLOSE_LOOK: int = 2

var _hands: Hands
var _shopper: BotPlayer = BotPlayer.new()
var _night: int = 0
var _moved: int = 0
var _next_move: float = 0.0


func _init(hands: Hands) -> void:
	_hands = hands


func play() -> void:
	await _hands.wait(2.5)
	await _hands.shot("menu")
	await _hands.key(KEY_ENTER)
	await _hands.wait(1.4)
	var game: Game = _hands.current_game()
	if game == null:
		return
	while _night < MOST_NIGHTS and not game.progress.dawn_reached:
		game.bot = BotPlayer.new() if _night >= HELP_FROM else null
		await _play_night(game)
		if game.state == Game.State.SUMMARY:
			await _shop(game)
	if not game.progress.dawn_reached:
		_hands.fail("no dawn in %d nights" % MOST_NIGHTS)
		return
	game.bot = null
	await _hands.wait(2.0)
	await _hands.shot("end")
	await _hands.key(KEY_ENTER)
	await _hands.wait(0.9)
	await _hands.shot("map")
	await _hands.key(KEY_ENTER)
	await _hands.wait(0.9)
	await _hands.shot("second_place_tree")
	await _hands.key(KEY_Q)
	await _hands.key(KEY_ENTER)
	await _hands.wait(0.6)
	_night = 1
	await _play_night(game)
	await _hands.shot("second_place_summary")
	if not _hands.has_failed():
		print("AUTOPLAY OK: %d screenshots in %s" % [_hands.shots(), Hands.OUT_DIR])
		_hands.get_tree().quit(0)


func _play_night(game: Game) -> void:
	_night += 1
	_next_move = MOVE_EVERY * 2.0
	var name: String = "n%02d" % _night
	if game.twists() != null:
		await _hands.shot(name + "_twists")
		if game.progress.may_rest():
			await _hands.key(KEY_RIGHT)
			await _hands.key(KEY_RIGHT)
		await _hands.key(KEY_ENTER)
		await _hands.wait(0.5)
	await _hands.shot(name + "_start")
	var times: PackedFloat32Array = [5.0, 10.0, 16.0, 24.0, 32.0, 42.0, 55.0]
	if _night > CLOSE_LOOK:
		times = [25.0, 60.0]
	var next: int = 0
	Engine.time_scale = PACE
	while game.state == Game.State.NIGHT:
		if game.bot == null:
			await _use_hands(game)
		else:
			await _hands.wait(0.2)
		if game.sim != null and next < times.size() and game.sim.time >= times[next]:
			Engine.time_scale = 1.0
			await _hands.shot("%s_%02ds" % [name, int(times[next])])
			Engine.time_scale = PACE
			next += 1
	_let_go()
	await _hands.wait_until(
		func() -> bool: return game.state in [Game.State.SUMMARY, Game.State.END], 40.0
	)
	Engine.time_scale = 1.0
	await _hands.wait(1.4)
	if game.state == Game.State.SUMMARY:
		await _hands.shot(name + "_summary")


## One glance and one act, about what a person does in a moment.
func _use_hands(game: Game) -> void:
	var sim: NightSim = game.sim
	if sim.towers.slots_free(sim) > 0 and sim.time > 2.5:
		var turn: float = sim.director.front_angle + SPREAD[sim.towers.count % 4]
		await _click(game, _free(sim, turn))
		return
	if _night > CLOSE_LOOK and sim.time > _next_move and sim.towers.can_march(sim):
		if sim.towers.count >= 2 and sim.towers.side_is_empty(sim):
			# Later nights: the player has learned to march.
			_next_move = sim.time + MOVE_EVERY
			var front: Vector2 = Vector2.RIGHT.rotated(sim.director.front_angle) * sim.light
			await _hands.mouse_move(game.view().to_screen(front))
			await _hands.key(KEY_R)
			return
	if sim.time > _next_move and sim.towers.side_is_empty(sim) and not sim.params.rooted:
		_next_move = sim.time + MOVE_EVERY
		await _click(game, sim.towers.position(_moved % sim.towers.count))
		if game.sim != null and game.state == Game.State.NIGHT:
			await _click(game, _free(sim, sim.director.front_angle))
		_moved += 1
		return
	var oil: float = sim.oil / maxf(sim.params.oil_max, 1.0)
	if sim.lit_count() >= 5 and oil > 0.3:
		Input.action_press(&"flare")
	elif sim.lit_count() < 2 or oil < 0.05:
		Input.action_release(&"flare")
	if sim.pulse_ready() and sim.count_within(sim.light * 0.45) >= 3:
		await _hands.key(KEY_Q)
	if sim.embers.count > 0 and game.state == Game.State.NIGHT:
		var ember: Vector2 = Vector2(sim.embers.x[0], sim.embers.y[0])
		await _hands.mouse_move(game.view().to_screen(ember))
	else:
		await _hands.wait(0.05)


func _free(sim: NightSim, turn: float) -> Vector2:
	var way: Vector2 = Vector2.RIGHT.rotated(turn)
	var taken: PackedVector2Array = PackedVector2Array()
	for index: int in sim.towers.count:
		taken.append(sim.towers.position(index))
	return sim.towers.free_spot(sim, way * sim.light_towards(way.x, way.y) * 0.75, taken)


func _click(game: Game, at: Vector2) -> void:
	await _hands.mouse_move(game.view().to_screen(at))
	await _hands.mouse_click(game.view().to_screen(at))


func _let_go() -> void:
	Input.action_release(&"flare")


func _shop(game: Game) -> void:
	var summary: SummaryPanel = game.overlay()
	summary.continue_button().grab_focus()
	await _hands.key(KEY_ENTER)
	await _hands.wait(0.8)
	var name: String = "n%02d" % _night
	var tree: TreeScreen = game.overlay()
	if _night <= 4:
		await _hands.shot(name + "_tree")
	var id: String = _shopper.choose_purchase(game.progress, false)
	while not id.is_empty():
		tree.node_button(id).grab_focus()
		await _hands.wait(0.1)
		await _hands.key(KEY_ENTER)
		id = _shopper.choose_purchase(game.progress, false)
	await _hands.wait(0.4)
	if _night <= 4 or _night % 3 == 0:
		await _hands.shot(name + "_tree_bought")
	await _hands.key(KEY_Q)
	await _hands.key(KEY_ENTER)
	await _hands.wait(0.7)
