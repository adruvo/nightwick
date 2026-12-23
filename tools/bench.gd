extends Node
## Performance bench of the real hot path: one night with N nightmares kept alive, eight
## posts firing, embers flying, the whole view drawn. Prints frame times and monitors.
##
## Run: tools\bench.cmd 3000          (or: godot --path . -- --bench=3000)
## Works with --headless too (then only script time is measured, nothing is drawn).

const WARMUP_FRAMES: int = 90
## Long enough for the night to settle: ten seconds of it.
const MEASURED_STEPS: int = 600

## The strong nodes of the far branches. Set by name, so the bench also runs on old versions
## and the same scene can be compared.
const STRONG: Dictionary[String, Variant] = {
	"lens_line": true,
	"wake": 4.0,
	"cinder": 5.0,
	"ember_burn": 0.44,
	"torch_burn": 2.0,
	"wire_ends": 2,
	"wire_hold": true,
	"mortar_twin": true,
}
const LATE_DEPTH: int = 24
const LATE_TOWERS: int = 8
const EASY_DEPTH: int = 4
const EASY_TOWERS: int = 5
## The first five kinds and the first four posts: the scene of the first measurements.
const EASY_KINDS: int = 5
const EASY_TYPES: int = 4

## From --bench=N or --bench=N,place,lite,easy: nightmares, place id, the cheap light and the
## early night without strong nodes. With packs N is thinned like on a phone. With boss the last
## boss of the place lies bare in its last third all the time: its costliest picture.
var argument: String = "3000"

var _count: int = 3000
var _easy: bool = false
var _packs: bool = false
var _boss: bool = false
var _place: int = Places.STONES
var _sim: NightSim
var _view: NightView
var _bot: BotPlayer = BotPlayer.new()
var _ticker: FixedTick = FixedTick.new(60)
var _rng: SimRng = SimRng.new(42)
var _frame: int = 0
var _frame_usec: PackedInt64Array = PackedInt64Array()
var _last_usec: int = 0
var _sim_usec: int = 0
var _bot_usec: int = 0
## Frames in which the night moved on. At 60 frames per second every frame is one, so this
## is the number a player feels. The plain average hides it between empty frames.
var _tick_usec: PackedInt64Array = PackedInt64Array()
var _sim_steps: int = 0
var _gpu_ms: float = 0.0
var _screens: Array[RID] = []
var _draw_ms: float = 0.0
## When the parts of the running frame ended: scripts and picture building, drawing, waiting.
var _drawing_from: int = 0
var _drawing_to: int = 0
var _view_usec: int = 0
var _worst: int = 0
var _worst_told: String = "none"


func _ready() -> void:
	var words: PackedStringArray = argument.split(",")
	_place = Places.IDS.find(words[1]) if words.size() > 1 else Places.STONES
	if words.has("lite"):
		Settings.data.light_quality = SettingsData.LightQuality.LOW
	_easy = words.has("easy")
	_packs = words.has("packs")
	_boss = words.has("boss")
	_count = clampi(words[0].to_int(), 1, NightSim.MAX_ENEMIES - 100)
	var scene: Node = get_tree().current_scene
	if scene is CanvasItem:
		var canvas: CanvasItem = scene
		canvas.visible = false
	if scene != null:
		scene.process_mode = Node.PROCESS_MODE_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var params: NightParams = NightParams.new()
	params.seed_value = 42
	params.depth = EASY_DEPTH if _easy else LATE_DEPTH
	params.place = _place
	params.duration = 100000.0
	params.flame_max = 1000000000.0
	params.light_radius = 300.0
	params.horde_mult = 0.0
	params.tower_slots = EASY_TOWERS if _easy else LATE_TOWERS
	for type: int in params.tower_unlocked.size():
		params.tower_unlocked[type] = type < EASY_TYPES or not _easy
	if not _easy:
		for key: String in STRONG:
			params.set(key, STRONG[key])
	params.pulse_unlocked = true
	if _boss:
		params.boss = Places.BOSS[_place]
	if _packs:
		params.pack_from = NightParams.PHONE_PACK_FROM
		_count = _bodies(params, _count)
	_sim = NightSim.new(params)
	if _boss:
		_sim.time = NightBoss.WAKE_AT
	_bot.place_towers(_sim)
	_view = NightView.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.sim = _sim
	add_child(_view)
	_view.show_place(_place)
	_view.frame_light(params.light_radius)
	_leave_out(words)
	_refill()
	_last_usec = Time.get_ticks_usec()
	_screens = [get_viewport().get_viewport_rid()]
	# The engine counts every viewport for itself: the small one of the cheap light belongs to it.
	for node: Node in _view.find_children("*", "SubViewport", true, false):
		var inner: SubViewport = node as SubViewport
		if inner != null and inner.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			_screens.append(inner.get_viewport_rid())
	for screen: RID in _screens:
		RenderingServer.viewport_set_measure_render_time(screen, true)
	RenderingServer.frame_pre_draw.connect(func() -> void: _drawing_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _drawing_to = Time.get_ticks_usec())


func _process(delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	var steps: int = mini(_ticker.advance(delta), 2)
	for tick: int in steps:
		var before: int = Time.get_ticks_usec()
		var order: NightInput = _bot.decide(_sim)
		var decided: int = Time.get_ticks_usec()
		if _boss:
			_hold_boss()
		_sim.step(order)
		_sim_usec += Time.get_ticks_usec() - decided
		_bot_usec += decided - before
		_sim_steps += 1
		_view.consume_events(_sim)
		_refill()
	var now: int = Time.get_ticks_usec()
	_frame += 1
	if _frame > WARMUP_FRAMES:
		_frame_usec.append(now - _last_usec)
		_view_usec += _drawing_from - _last_usec
		_tell_worst(now, began, steps)
		if steps > 0:
			_tick_usec.append(now - _last_usec)
		for screen: RID in _screens:
			_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(screen)
			_draw_ms += RenderingServer.viewport_get_measured_render_time_cpu(screen)
	_last_usec = now
	if _tick_usec.size() >= MEASURED_STEPS:
		_report()
		get_tree().quit(0)


## A long frame is worth nothing without knowing what was long in it.
func _tell_worst(now: int, began: int, steps: int) -> void:
	if now - _last_usec <= _worst:
		return
	_worst = now - _last_usec
	_worst_told = (
		"frame %d: view %.1f, drawing %.1f, waiting %.1f, rules %.1f in %d steps, at %.1f s"
		% [
			_frame,
			(_drawing_from - _last_usec) / 1000.0,
			(_drawing_to - _drawing_from) / 1000.0,
			(began - _drawing_to) / 1000.0,
			(now - began) / 1000.0,
			steps,
			_sim.time,
		]
	)


## no-ground, no-horde, no-air and the like: what a layer costs is the time without it.
func _leave_out(words: PackedStringArray) -> void:
	for word: String in words:
		if not word.begins_with("no-"):
			continue
		var layer: Variant = _view.get("_" + word.trim_prefix("no-"))
		if layer is CanvasItem:
			var item: CanvasItem = layer
			# The view shows some of them again in every frame, an empty canvas layer mask stays.
			item.visibility_layer = 0
		else:
			push_error("No layer of the view is called %s" % word)


## Keeps the boss down and wounded, whatever the posts do to it.
func _hold_boss() -> void:
	var boss: NightBoss = _sim.boss
	if boss == null or not boss.is_awake():
		return
	boss.mood = NightBoss.Mood.BARE
	boss.shroud = 0.0
	boss.stolen = 0.0
	boss.hp = boss.hp_max * 0.3
	boss.set("_left", 1000.0)
	boss.set("_bled_at", boss.hp)


## Bodies a phone shows for so many nightmares of the stream.
static func _bodies(params: NightParams, nightmares: int) -> int:
	var bodies: int = 0
	var members: int = 0
	while members < nightmares:
		members += SpawnDirector.pack_size(params, EnemyTypes.MITE, bodies)
		bodies += 1
	return bodies


## Keeps the horde at full size: every killed nightmare is replaced.
func _refill() -> void:
	while _sim.e_count < _count:
		var type: int = _rng.range_int(0, EASY_KINDS - 1)
		if not _easy:
			type = _sim.director.pick_type(_sim)
		var angle: float = _rng.range_float(0.0, TAU)
		var far: float = _rng.range_float(200.0, NightSim.SPAWN_RADIUS)
		var size: int = SpawnDirector.pack_size(_sim.params, type, _sim.e_count)
		var index: int = _sim.spawn_enemy(type, cos(angle) * far, sin(angle) * far)
		if index >= 0 and size > 1:
			_sim.pack(index, size)


func _report() -> void:
	var sorted: Array = Array(_frame_usec)
	sorted.sort()
	var total: int = 0
	for value: int in _frame_usec:
		total += value
	var average_ms: float = float(total) / float(_frame_usec.size()) / 1000.0
	var p95: int = sorted[int(float(sorted.size()) * 0.95)]
	var worst: int = sorted[sorted.size() - 1]
	print(
		(
			"BENCH place=%s night=%s light=%s boss=%s nightmares=%d embers=%d towers=%d frames=%d"
			% [
				Places.IDS[_place],
				"easy" if _easy else "late",
				"lite" if Settings.wants_cheap_light() else "full",
				"bare" if _boss else "none",
				_sim.e_count,
				_sim.embers.count,
				_sim.towers.count,
				_frame_usec.size()
			]
		)
	)
	var steps: float = float(_sim_steps) * 1000.0
	print("BENCH sim step ms: avg=%.3f bot=%.3f" % [_sim_usec / steps, _bot_usec / steps])
	print("BENCH frame ms: avg=%.3f p95=%.3f max=%.3f" % [average_ms, p95 / 1000.0, worst / 1000.0])
	print("BENCH worst %s" % _worst_told)
	_tick_usec.sort()
	var ticks: int = _tick_usec.size()
	var tick_total: int = 0
	for value: int in _tick_usec:
		tick_total += value
	print(
		(
			"BENCH frame with a step ms: avg=%.3f p95=%.3f"
			% [
				tick_total / 1000.0 / maxf(ticks, 1.0),
				_tick_usec[int(ticks * 0.95)] / 1000.0 if ticks > 0 else 0.0
			]
		)
	)
	var frames: float = float(_frame_usec.size())
	print("BENCH view ms: %.3f" % (_view_usec / 1000.0 / frames))
	print("BENCH render ms: gpu=%.3f cpu=%.3f" % [_gpu_ms / frames, _draw_ms / frames])
	print("BENCH avg fps: %.1f" % (1000.0 / maxf(average_ms, 0.001)))
	print(
		(
			"BENCH monitors: process_ms=%.3f nodes=%d draw_calls=%d static_mem_mb=%.1f"
			% [
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			]
		)
	)
