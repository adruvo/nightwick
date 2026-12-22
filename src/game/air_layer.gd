class_name AirLayer
extends ColorRect
## The air over a night, see air.gdshader: haze in the light, fog over the far horde and the sun
## of the morning. Lies over the world and under the texts. The noise is made once and shared.

const SHADER: Shader = preload("res://src/game/shaders/air.gdshader")
const NOISE_SIZE: int = 256

static var _noise: ImageTexture

var _look: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = SHADER
	_look.set_shader_parameter("noise_map", _noise_texture())
	material = _look


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_look(key: StringName, value: Variant) -> void:
	_look.set_shader_parameter(key, value)


## On weak machines the air of the night is left out and only the morning is drawn.
func breathe(rich: bool, dawn: float) -> void:
	visible = rich or dawn > 0.0
	_look.set_shader_parameter("rich", 1.0 if rich else 0.0)


func show_place(place: int) -> void:
	PlacePainter.dress(_look, place)


## Red holds one octave, green five of them. Both repeat without a seam.
static func _noise_texture() -> ImageTexture:
	if _noise != null:
		return _noise
	var plain: FastNoiseLite = FastNoiseLite.new()
	plain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	plain.seed = 5
	plain.frequency = 0.035
	plain.fractal_type = FastNoiseLite.FRACTAL_NONE
	var rough: FastNoiseLite = FastNoiseLite.new()
	rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rough.seed = 9
	rough.frequency = 0.014
	rough.fractal_octaves = 5
	var one: PackedByteArray = plain.get_seamless_image(NOISE_SIZE, NOISE_SIZE).get_data()
	var many: PackedByteArray = rough.get_seamless_image(NOISE_SIZE, NOISE_SIZE).get_data()
	var both: PackedByteArray = PackedByteArray()
	both.resize(NOISE_SIZE * NOISE_SIZE * 2)
	for index: int in NOISE_SIZE * NOISE_SIZE:
		both[index * 2] = one[index]
		both[index * 2 + 1] = many[index]
	var image: Image = Image.create_from_data(NOISE_SIZE, NOISE_SIZE, false, Image.FORMAT_RG8, both)
	_noise = ImageTexture.create_from_image(image)
	return _noise


## Takes the flame, the wind and the morning from the keeper, and where the picture stands.
func follow(keeper: KeeperFigure, frame: Dictionary[StringName, Variant]) -> void:
	for key: StringName in frame:
		set_look(key, frame[key])
	set_look(&"flame_at", keeper.flame_at())
	set_look(&"aim", keeper.aim)
	set_look(&"wind", keeper.wind)
	set_look(&"flare", keeper.flare)
	set_look(&"dawn", keeper.dawn)
	set_look(&"out_amount", keeper.gone)
