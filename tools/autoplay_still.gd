extends RefCounted
## Films a heavy night, a whole boss fight and a lost night and measures whether the picture stands
## still: how far the camera moves, how much the whole picture gets brighter or darker from one
## frame to the next and how it swells to and fro, and whether time runs evenly. The rule: in play
## the camera does not move at all, and a fallen boss or a lost night gives one soft swing.
## Frames go to out/film/. Run: tools\autoplay.cmd still

const Hands: GDScript = preload("res://tools/autoplay_hands.gd")
const FOLDER: String = "res://out/film"
const PICTURE: Vector2i = Vector2i(640, 360)
## The window of the field without the bars, as a share of the picture.
const FIELD: Rect2 = Rect2(0.08, 0.1, 0.84, 0.88)
const HEAVY_AT: float = 70.0
const HEAVY_FRAMES: int = 900
const FIGHT_FRAMES: int = 4200
const AFTER_FRAMES: int = 240
## Most the mean of the field may change from one frame to the next, of 1.
const MOST_STEP: float = 0.015
## A swing is over after ScreenShake.SECONDS, so many frames at most move the camera.
const SWING_FRAMES: int = 30

var _hands: Hands
var _name: String = ""
var _frame: int = 0
var _moved: int = 0
var _farthest: float = 0.0
var _slowed: int = 0
var _means: PackedFloat32Array = PackedFloat32Array()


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
	await _start(game, Places.LIGHTHOUSE, HEAVY_AT)
	_begin("heavy")
	for frame: int in HEAVY_FRAMES:
		game.sim.flame = maxf(game.sim.flame, game.sim.params.flame_max * 0.5)
		await _film(game)
	_report(0)
	if game.state != Game.State.NIGHT:
		_hands.fail("the heavy night ended while it was filmed")
	_begin("low_flame")
	for frame: int in 240:
		game.sim.flame = game.sim.params.flame_max * 0.12
		await _film(game)
	_report(0)
	_begin("lost")
	game.sim.relights = 0
	game.sim.params.second_wind = 0.0
	game.sim.flame = 0.0
	for frame: int in AFTER_FRAMES:
		await _film(game)
	_report(SWING_FRAMES)
	await _hands.wait(3.0)
	await _start(game, Places.FEN, NightBoss.WAKE_AT)
	_begin("boss")
	while game.sim.boss.mood != NightBoss.Mood.DEAD and _frame < FIGHT_FRAMES:
		game.sim.flame = maxf(game.sim.flame, game.sim.params.flame_max * 0.5)
		await _film(game)
	_report(SWING_FRAMES)
	_begin("boss_falls")
	for frame: int in AFTER_FRAMES:
		await _film(game)
	_report(SWING_FRAMES)
	if not _hands.has_failed():
		print("AUTOPLAY OK: the picture stands still")
		_hands.get_tree().quit(0)


func _start(game: Game, place: int, seconds: float) -> void:
	game.progress.place = place
	game.progress.place_dawn[place] = 0
	_hands.grow(game.progress, SkillTree.OATHS[place % SkillTree.OATHS.size()])
	game.progress.depth = Places.NIGHTS_TO_DAWN[place]
	game.bot = BotPlayer.new()
	game.start_night(Progress.LAST_NIGHT)
	# The horde of a late night bites a whole flame away between two frames, and then the film
	# would show a summary, which of course stands still.
	game.sim.params.flame_max = 1000.0
	game.sim.flame = game.sim.params.flame_max
	game.bot.place_towers(game.sim)
	while game.sim.time < seconds and not game.sim.over:
		game.sim.flame = maxf(game.sim.flame, game.sim.params.flame_max * 0.7)
		game.sim.step(game.bot.decide(game.sim))
	for frame: int in 90:
		await _hands.get_tree().process_frame
	if game.sim == null or game.sim.over:
		_hands.fail("the night to film was over before it was filmed")


func _begin(name: String) -> void:
	_name = name
	_frame = 0
	_moved = 0
	_farthest = 0.0
	_slowed = 0
	_means.clear()
	DirAccess.make_dir_recursive_absolute(FOLDER.path_join(name))


func _film(game: Game) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = _hands.get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_BILINEAR)
	picture.save_jpg(FOLDER.path_join(_name).path_join("%04d.jpg" % _frame), 0.85)
	var whole: Vector2 = Vector2(PICTURE)
	var field: Image = picture.get_region(Rect2i(Rect2(FIELD.position * whole, FIELD.size * whole)))
	_means.append(_mean(field))
	var off: float = game.view().shake_offset.length()
	_farthest = maxf(_farthest, off)
	_moved += 1 if off > 0.0 else 0
	_slowed += 1 if Engine.time_scale < 1.0 else 0
	_frame += 1


## A picture resized to one pixel is a sample, not a mean: halving it averages every pixel.
static func _mean(picture: Image) -> float:
	while picture.get_width() > 16 and picture.get_height() > 16:
		picture.shrink_x2()
	var sum: float = 0.0
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			sum += picture.get_pixel(x, y).get_luminance()
	return sum / float(picture.get_width() * picture.get_height())


## most is the number of frames in which the camera may move.
func _report(most: int) -> void:
	var step: float = 0.0
	var sway: float = 0.0
	for index: int in range(1, _means.size()):
		step = maxf(step, absf(_means[index] - _means[index - 1]))
	# To and fro: how far a frame lies from the mean of the third of a second around it.
	for index: int in range(10, _means.size() - 10):
		var around: float = 0.0
		for near: int in range(index - 10, index + 11):
			around += _means[near] / 21.0
		sway += absf(_means[index] - around) / float(maxi(_means.size() - 20, 1))
	print(
		(
			"STILL %s: %d frames, camera moved in %d (most %.1f px), slowed %d, light step %.4f, sway %.5f"
			% [_name, _frame, _moved, _farthest, _slowed, step, sway]
		)
	)
	if _moved > most:
		_hands.fail("%s: the camera moved in %d frames" % [_name, _moved])
	if _slowed > 0:
		_hands.fail("%s: time stood still in %d frames" % [_name, _slowed])
	if step > MOST_STEP:
		_hands.fail("%s: the field jumped in brightness by %.4f" % [_name, step])
