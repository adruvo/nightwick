shader_type canvas_item;
render_mode blend_disabled, unshaded;
// The ground for phones: the same light on a baked surface and a noise texture.
#define LITE

#include "res://src/game/shaders/ground_light.gdshaderinc"
