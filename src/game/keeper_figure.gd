class_name KeeperFigure
extends Node2D
## The keeper of the light in the middle of every night, drawn by keeper.gdshader. This class
## tells the picture what goes on: where to look, how the flame does, a flare, a bite, the dawn.

const SHADER: Shader = preload("res://src/game/shaders/keeper.gdshader")
## Units of the quad, the same as in the shader.
const SPAN: float = 230.0
const MIDDLE: Vector2 = Vector2(0.5, 0.66)
const FIGURE: float = 1.12
## Where the flame hangs when the keeper looks to the right.
const FLAME: Vector2 = Vector2(11.0, -51.0)
const FEET: Vector2 = Vector2(-14.0, 23.0)

## It turns to a boss that is this near.
const BOSS_IN_SIGHT: float = 420.0
const THINNEST: float = 0.55

var heat: float = 0.8
var flare: float = 0.0
var danger: float = 0.0
var dawn: float = 0.0
var gone: float = 0.0
var walks: float = 0.0
## 1 in a great horde: a line of light runs around the figure.
var stands_out: float = 0.0
var aim: Vector2 = Vector2.RIGHT
var wind: Vector2 = Vector2.ZERO
## What it looks at, a direction. The keeper turns to it.
var looks: Vector2 = Vector2.RIGHT
var sun: Vector2 = Vector2.UP
var sun_color: Color = Color.WHITE

var _side: float = 1.0
## Which way it is drawn: it turns on its heel and is never seen as thin as paper.
var _facing: float = 1.0
var _hurt: float = 0.0
var _look: ShaderMaterial = ShaderMaterial.new()
var _dark: ShaderMaterial = ShaderMaterial.new()
var _shadow: Node2D = Node2D.new()
var _body: Node2D = Node2D.new()


func _ready() -> void:
	_dark.set_shader_parameter("shade", 1.0)
	for pair: Array in [[_shadow, _dark], [_body, _look]]:
		var node: Node2D = pair[0]
		var look: ShaderMaterial = pair[1]
		look.shader = SHADER
		node.material = look
		node.draw.connect(_draw_sheet.bind(node))
		add_child(node)
	_body.scale = Vector2(FIGURE, FIGURE)


## The keeper flinches.
func bitten() -> void:
	_hurt = 1.0


## Where the flame is now, in the frame of the parent.
func flame_at() -> Vector2:
	var lifted: float = 6.0 * flare - 11.0 * gone
	return Vector2((FLAME.x + 6.0 * flare) * _facing, FLAME.y - lifted) * FIGURE


## Where the danger is: along the flare, at the boss, else where they come from.
func watch(delta: float, sim: NightSim, idle_wind: Vector2, idle_road: Terrain) -> void:
	heat = 0.75
	looks = Vector2.RIGHT
	wind = idle_wind
	if sim != null:
		heat = 0.25 + 0.75 * sim.flame / maxf(sim.params.flame_max, 1.0)
		aim = Vector2.RIGHT.rotated(sim.aim_angle)
		wind = Vector2.RIGHT.rotated(sim.wind_angle) * sim.wind_power
		looks = Vector2.RIGHT.rotated(sim.director.front_angle)
		var boss: NightBoss = sim.boss
		if sim.flaring:
			looks = aim
		elif boss != null and boss.is_awake() and boss.position().length() < BOSS_IN_SIGHT:
			looks = boss.position()
	if dawn > 0.2:
		looks = sun
	var road: Terrain = sim.terrain if sim != null else idle_road
	var on_road: bool = road != null and road.walks and sim != null and not sim.over
	walks = move_toward(walks, 1.0 if on_road else 0.0, delta * 2.0)


func step(delta: float, time: float, pixels: float) -> void:
	_hurt = move_toward(_hurt, 0.0, delta * 2.6)
	var wanted: float = signf(looks.x) if absf(looks.x) > 0.15 else signf(_side)
	_side = move_toward(_side, wanted if wanted != 0.0 else 1.0, delta * 9.0)
	_facing = (1.0 if _side >= 0.0 else -1.0) * maxf(absf(_side), THINNEST)
	_tell(_look, time)
	_look.set_shader_parameter("soft", 0.7 / maxf(pixels * FIGURE, 0.1))
	_shadow.visible = dawn > 0.02
	if _shadow.visible:
		_tell(_dark, time)
		_dark.set_shader_parameter("soft", 2.6)
		_dark.set_shader_parameter("shade_strength", minf(dawn * 1.2, 0.55))
		_lay_shadow()


## Lays the shape down on the ground, away from the sun, hinged at its feet.
func _lay_shadow() -> void:
	var away: Vector2 = Vector2(-sun.x, -sun.y * 0.72)
	var up: Vector2 = away * 2.1 * FIGURE
	var side: Vector2 = Vector2(-sun.y, sun.x * 0.72) * FIGURE
	var hinge: Vector2 = Vector2(FEET.x * signf(_side), FEET.y)
	var frame: Transform2D = Transform2D(side, -up, Vector2.ZERO)
	frame.origin = hinge * FIGURE - frame.basis_xform(hinge)
	_shadow.transform = frame


func _tell(look: ShaderMaterial, time: float) -> void:
	look.set_shader_parameter("time", time)
	look.set_shader_parameter("heat", clampf(heat, 0.0, 1.0))
	look.set_shader_parameter("flare", flare)
	look.set_shader_parameter("danger", danger)
	look.set_shader_parameter("dawn", dawn)
	look.set_shader_parameter("gone", gone)
	look.set_shader_parameter("walks", walks)
	look.set_shader_parameter("side", _facing)
	look.set_shader_parameter("aim", aim)
	look.set_shader_parameter("wind", wind)
	look.set_shader_parameter("hurt", _hurt)
	look.set_shader_parameter("stands_out", stands_out)
	look.set_shader_parameter("sun", sun)
	look.set_shader_parameter("sun_color", sun_color)


func _draw_sheet(node: Node2D) -> void:
	node.draw_rect(Rect2(-MIDDLE * SPAN, Vector2(SPAN, SPAN)), Color.WHITE)
