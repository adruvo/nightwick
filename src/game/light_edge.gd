class_name LightEdge
extends Node2D
## The edge of the light as a line over the horde. However many stand there, the player sees where
## the light ends and on which side they press hardest: there the gold line grows broad and red. It
## only reads the sim, a part of the horde in every frame, and eases what it finds.

const SHADER: Shader = preload("res://src/game/shaders/light_edge.gdshader")
const WAYS: int = 32
## The horde is counted over so many looks. A look is taken when the rules made a step: between two
## steps nothing moved, so a fast screen does not count more than a slow one.
const PARTS: int = 12
## Who counts: from this share of the way to the edge, to so far behind it.
const FROM: float = 0.3
const BEHIND: float = 120.0
## Bites that wait in one direction and its neighbours before the line starts to redden, and when it
## is as red as it gets.
const CALM: float = 5.0
const HARD: float = 46.0
## A boss presses like so many bites.
const BOSS: float = 24.0
## How fast the line turns red and gold again, per second: a warning, not a blinker.
const EASE: float = 0.9
const MARGIN: float = 130.0

## How clearly the line is drawn where nobody presses.
var shown: float = 0.4

var _look: ShaderMaterial = ShaderMaterial.new()
var _press: PackedFloat32Array = PackedFloat32Array()
var _found: PackedFloat32Array = PackedFloat32Array()
var _sum: PackedFloat32Array = PackedFloat32Array()
## How far the light reaches in each direction.
var _edge: PackedFloat32Array = PackedFloat32Array()
var _part: int = 0
var _waited: float = 0.0
var _seen_step: int = -1
var _span: float = 0.0


func _ready() -> void:
	_look.shader = SHADER
	material = _look
	_press.resize(WAYS)
	_found.resize(WAYS)
	_sum.resize(WAYS)
	_edge.resize(WAYS)
	visible = false


## How hard they press in a direction, 0 to 1.
func press_at(angle: float) -> float:
	return _press[posmod(roundi(angle / TAU * WAYS), WAYS)]


func clear() -> void:
	_press.fill(0.0)
	_found.fill(0.0)
	_sum.fill(0.0)
	_part = 0
	_seen_step = -1


## crowd is how full the night is, fade 1 shows the line and 0 hides it.
func watch(delta: float, sim: NightSim, crowd: float, fade: float) -> void:
	visible = sim != null and fade > 0.0
	if not visible:
		return
	modulate.a = fade
	_waited += delta
	if sim.ticks == _seen_step:
		return
	_seen_step = sim.ticks
	_count(sim)
	for way: int in WAYS:
		_press[way] = move_toward(_press[way], _found[way], _waited * EASE)
	_waited = 0.0
	_look.set_shader_parameter("press", _press)
	shown = lerpf(0.3, 0.8, crowd)
	var longest: float = 0.0
	for share: float in sim.shape:
		longest = maxf(longest, share)
	var span: float = (sim.light * longest * 1.1 + MARGIN) * 2.0
	if absf(span - _span) > 1.0:
		_span = span
		queue_redraw()
	_look.set_shader_parameter("span", _span)
	_look.set_shader_parameter("light", sim.light)
	_look.set_shader_parameter("shape", sim.shape)
	_look.set_shader_parameter("shown", shown)


func set_time(time: float) -> void:
	_look.set_shader_parameter("time", time)


func set_noise(noise: Texture2D) -> void:
	_look.set_shader_parameter("noise_map", noise)


func _count(sim: NightSim) -> void:
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	var widest: float = 0.0
	for way: int in WAYS:
		_edge[way] = sim.light * sim.shape_at(float(way) * TAU / WAYS)
		widest = maxf(widest, _edge[way] + BEHIND)
	widest *= widest
	var count: int = sim.e_count
	var index: int = _part
	while index < count:
		var x: float = xs[index]
		var y: float = ys[index]
		var far: float = x * x + y * y
		if far < widest:
			var way: int = roundi(atan2(y, x) * WAYS / TAU) & (WAYS - 1)
			var edge: float = _edge[way]
			if far > edge * edge * FROM * FROM and far < (edge + BEHIND) * (edge + BEHIND):
				var type: int = types[index]
				_sum[way] += BOSS if EnemyTypes.IS_BOSS[type] == 1 else EnemyTypes.BITE[type]
		index += PARTS
	_part += 1
	if _part < PARTS:
		return
	_part = 0
	for way: int in WAYS:
		var near: float = _sum[way] * 2.0 + _sum[(way + 1) % WAYS] + _sum[(way + WAYS - 1) % WAYS]
		_found[way] = smoothstep(CALM, HARD, near * 0.5)
	_sum.fill(0.0)


func _draw() -> void:
	draw_rect(Rect2(-Vector2.ONE * _span * 0.5, Vector2.ONE * _span), Color.WHITE)
