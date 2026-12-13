shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Paints the bare ground of a place once into a texture. Phones then read that texture
// instead of computing every stone in every pixel of every frame.

#include "res://src/game/shaders/ground_surface.gdshaderinc"

// World units the texture covers.
uniform vec2 cover = vec2(2400.0, 1200.0);

void fragment() {
	COLOR = surface((UV - 0.5) * cover);
}
