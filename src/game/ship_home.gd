class_name ShipHome
extends Node2D
## The end of the Last Ship: where it was broken it rights itself, whole again and with light in its
## sails, and glides home over the water into the morning. The rules are done with it in one step;
## this only shows it.

const SHADER: Shader = preload("res://src/game/shaders/ship_home.gdshader")
## Seconds until it is whole, and until it is out of sight. Its size in the fight, see SIZES.
const WHOLE_AT: float = 1.7
const SECONDS: float = 7.4
const SIZE: float = 380.0
## How far it gets, and how small it is there.
const VOYAGE: float = 560.0
const FAR: float = 0.45

var age: float = SECONDS

var _material: ShaderMaterial = ShaderMaterial.new()
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _size: float = 1.0


func _ready() -> void:
	_material.shader = SHADER
	material = _material
	visible = false


## It fell at this place. sun is the way to the morning.
func start(ship: NightBoss, sun: Vector2) -> void:
	_from = BossTraces.seat(ship)
	_size = BossTraces.far_size(ship)
	_to = _from + Vector2(signf(sun.x) * VOYAGE, -VOYAGE * 0.34)
	age = 0.0
	visible = true
	_material.set_shader_parameter("way", -1.0 if sun.x < 0.0 else 1.0)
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
	var sailed: float = clampf((age - WHOLE_AT * 0.7) / (SECONDS - WHOLE_AT * 0.7), 0.0, 1.0)
	sailed = sailed * sailed * (1.6 - 0.6 * sailed)
	position = _from.lerp(_to, sailed)
	var whole: float = smoothstep(0.0, WHOLE_AT, age)
	scale = Vector2.ONE * lerpf(lerpf(_size, 1.0, whole), FAR, sailed)
	_material.set_shader_parameter("time", age)
	_material.set_shader_parameter("whole", whole)
	_material.set_shader_parameter("shown", 1.0 - smoothstep(SECONDS * 0.8, SECONDS, age))
	if age >= SECONDS:
		visible = false


func _draw() -> void:
	draw_rect(Rect2(-SIZE * 0.5, -SIZE * 0.5, SIZE, SIZE), Color.WHITE)
