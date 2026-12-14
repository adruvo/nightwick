extends RefCounted
## Measures flashes on the rendered frames. Plays the same wild twenty seconds twice, once as
## it is and once with the no flash setting: the last night on the ice, the brightest ground,
## with the whole tree lit: the flare on and off, bursts, backdrafts, the rays of the lens, a
## flame that comes back, the dawn and screens that open. Run with --fixed-fps 60 so a frame is
## always 1/60 s: tools\autoplay.cmd flash

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")
const COLUMNS: int = 32
const ROWS: int = 18
const PICTURE: Vector2i = Vector2i(128, 72)
## Thin bright lines of the HUD run ahead of the mean the guard measures, so a cell that holds
## one is allowed more than FlashGuard.RATE. Without the setting cells reach 5.9.
const MOST_SPEED: float = 1.2

var _hands: Hands
var _meter: FlashMeter
## Fastest change during the flares and the dawn, before any screen opens.
var _night_speed: float = 0.0


func _init(hands: Hands) -> void:
	_hands = hands


func play() -> void:
	await _frames(30)
	var open: FlashMeter = await _run(false)
	var safe: FlashMeter = await _run(true)
	print("FLASH setting off: " + open.report())
	print("FLASH setting on:  " + safe.report())
	print("FLASH setting on, flares and dawn: fastest cell %.2f/s" % _night_speed)
	if open.worst_share <= 0.0:
		_hands.fail("the scene does not flash even without the setting, so it proves nothing")
	if safe.worst_share > 0.0 or _night_speed > MOST_SPEED:
		_hands.fail("the no flash mode let a flash through")
	if not _hands.has_failed():
		print("AUTOPLAY OK: flash capture")
		_hands.get_tree().quit(0)


func _run(safe: bool) -> FlashMeter:
	var progress: Progress = Progress.new()
	progress.nights = 5
	progress.seen_types = (1 << EnemyTypes.COUNT) - 1
	progress.place_dawn.fill(1)
	progress.place_dawn[Places.ICE] = 0
	progress.place = Places.ICE
	progress.embers = 1000000
	for id: String in SkillTree.ids():
		progress.buy(id, true)
	progress.depth = Places.NIGHTS_TO_DAWN[Places.ICE]
	progress.write_save(Save.data)
	SceneRouter.go_to(SceneRouter.GAME)
	await _frames(90)
	var game: Game = _hands.current_game()
	game.bot = BotPlayer.new()
	game.start_night(Progress.LAST_NIGHT)
	game.bot.place_towers(game.sim)
	Settings.set_no_flash(safe)
	Engine.time_scale = 4.0
	while game.sim.time < 60.0:
		game.sim.flame = game.sim.params.flame_max
		await _frames(1)
	Engine.time_scale = 1.0
	game.bot = null
	await _frames(60)
	_meter = FlashMeter.new(60)
	await _hands.mouse_move(game.view().to_screen(Vector2(150.0, 60.0)))
	for turn: int in 12:
		Input.action_press(&"flare")
		game.sim.oil = game.sim.params.oil_max
		game.sim.flame = game.sim.params.flame_max
		await _watch(8)
		Input.action_release(&"flare")
		game.sim.pulse_wait = 0.0
		if turn % 2 == 1:
			game.ask_pulse()
		await _watch(8)
		if turn == 8:
			# The second wind throws everything back.
			game.sim.flame = 0.0
	if safe:
		await _hands.shot("flash_safe_flare")
	game.sim.boss.mood = NightBoss.Mood.DEAD
	await _watch(310)
	await _hands.shot("flash_%s_dawn" % ("safe" if safe else "open"))
	_night_speed = _meter.fastest_cell
	await _watch(60)
	game.open_tree()
	await _watch(60)
	game.open_map()
	await _watch(60)
	Settings.set_no_flash(false)
	return _meter


func _frames(count: int) -> void:
	for frame: int in count:
		await _hands.get_tree().process_frame


func _watch(count: int) -> void:
	for frame: int in count:
		await RenderingServer.frame_post_draw
		var picture: Image = _hands.get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_TRILINEAR)
		_meter.add(FlashMeter.grid_of(picture, COLUMNS, ROWS))
