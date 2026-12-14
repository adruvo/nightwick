extends Node
## Performance bench of the real hot path: one night with N nightmares kept alive, five
## posts firing, embers flying, the whole view drawn. Prints frame times and monitors.
##
## Run: tools\bench.cmd 3000          (or: godot --path . -- --bench=3000)
## Works with --headless too (then only script time is measured, nothing is drawn).

const WARMUP_FRAMES: int = 90
## Long enough for the night to settle: ten seconds of it.
const MEASURED_STEPS: int = 600

## From --bench=N or --bench=N,place,lite: nightmares, place id, the cheap light.
var argument: String = "3000"

var _count: int = 3000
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
var _draw_ms: float = 0.0


func _ready() -> void:
	var words: PackedStringArray = argument.split(",")
	_place = Places.IDS.find(words[1]) if words.size() > 1 else Places.STONES
	if words.size() > 2 and words[2] == "lite":
		Settings.data.light_quality = SettingsData.LightQuality.LOW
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
	params.depth = 18
	params.place = _place
	params.duration = 100000.0
	params.flame_max = 1000000000.0
	params.light_radius = 300.0
	params.horde_mult = 0.0
	params.tower_slots = 6
	params.tower_unlocked.fill(true)
	params.lens_line = true
	params.wake = 4.0
	params.cinder = 5.0
	params.ember_burn = 0.44
	params.pulse_unlocked = true
	_sim = NightSim.new(params)
	_bot.place_towers(_sim)
	_view = NightView.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.sim = _sim
	add_child(_view)
	_view.show_place(_place)
	_view.frame_light(params.light_radius)
	_refill()
	_last_usec = Time.get_ticks_usec()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	var steps: int = mini(_ticker.advance(delta), 2)
	for tick: int in steps:
		var before: int = Time.get_ticks_usec()
		var order: NightInput = _bot.decide(_sim)
		var decided: int = Time.get_ticks_usec()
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
		if steps > 0:
			_tick_usec.append(now - _last_usec)
		var screen: RID = get_viewport().get_viewport_rid()
		_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(screen)
		_draw_ms += RenderingServer.viewport_get_measured_render_time_cpu(screen)
	_last_usec = now
	if _tick_usec.size() >= MEASURED_STEPS:
		_report()
		get_tree().quit(0)


## Keeps the horde at full size: every killed nightmare is replaced.
func _refill() -> void:
	while _sim.e_count < _count:
		var type: int = _sim.director.pick_type(_sim)
		var angle: float = _rng.range_float(0.0, TAU)
		var far: float = _rng.range_float(200.0, NightSim.SPAWN_RADIUS)
		_sim.spawn_enemy(type, cos(angle) * far, sin(angle) * far)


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
			"BENCH place=%s light=%s nightmares=%d embers=%d towers=%d frames=%d"
			% [
				Places.IDS[_place],
				"lite" if Settings.wants_cheap_light() else "full",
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
