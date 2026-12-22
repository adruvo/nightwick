class_name NightFall
extends Node2D
## The end of the Night Itself, drawn where it fell: its choked body cracks, bursts and burns
## away in night_fall.gdshader. The rules are done with it in one step; this only shows it.
## Emits burst when the body breaks apart, for the rings, the sound and the shake.

signal burst(at: Vector2)

const SHADER: Shader = preload("res://src/game/shaders/night_fall.gdshader")
## Seconds of each part, the same as BURST and GONE in the shader.
const BURST_AT: float = 0.55
const SECONDS: float = 2.2
## The quad is this many times the body of the Night, see REACH in the shader, whose quad is
## BODY units wide in enemies.gdshader.
const REACH: float = 2.4
const BODY: float = 380.0

var age: float = SECONDS

var _material: ShaderMaterial = ShaderMaterial.new()
var _half: float = 0.0
var _burst_told: bool = true


func _ready() -> void:
	_material.shader = SHADER
	material = _material
	_half = BODY * 0.5 * REACH
	visible = false


## It fell at this place of the world, its face upright as in the fight.
func start(at: Vector2) -> void:
	position = at
	rotation = PI * 0.5
	age = 0.0
	_burst_told = false
	visible = true
	_material.set_shader_parameter("brightness", 0.45 if Juice.no_flash else 1.0)
	queue_redraw()


func stop() -> void:
	age = SECONDS
	visible = false


func is_playing() -> bool:
	return visible


func _process(delta: float) -> void:
	if not visible:
		return
	age += delta
	_material.set_shader_parameter("age", age)
	_material.set_shader_parameter("time", age)
	if not _burst_told and age >= BURST_AT:
		_burst_told = true
		burst.emit(position)
	if age >= SECONDS:
		visible = false


func _draw() -> void:
	draw_rect(Rect2(-_half, -_half, _half * 2.0, _half * 2.0), Color.WHITE)
