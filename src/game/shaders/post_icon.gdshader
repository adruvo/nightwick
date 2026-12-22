shader_type canvas_item;
render_mode unshaded;
// One post as a picture for the interface, see post_picture.gdshaderinc.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/post_picture.gdshaderinc"

uniform int type = 0;
uniform float lit = 1.0;
uniform float beat = 0.0;
uniform float kick = 0.0;

void fragment() {
	vec2 u = (UV - vec2(0.5, 0.76)) * 82.0;
	vec4 seen = post_picture(u, Post(type, lit, kick, normalize(vec2(1.0, -0.5)), vec2(-1.0, -0.6), beat));
	COLOR = vec4(seen.rgb, seen.a * COLOR.a);
}
