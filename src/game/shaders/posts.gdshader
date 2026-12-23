shader_type canvas_item;
render_mode unshaded;
// The posts of a night, one quad each from a MultiMesh. COLOR: type, awake, kick, how solid.
// INSTANCE_CUSTOM: where it aims, where the lamp is seen from it.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/post_picture.gdshaderinc"

uniform float time = 0.0;
// 1 draws only the shadow: the shape of the post in black, thinner towards its head.
uniform float shade = 0.0;
// 1 draws only the line around it, see grow: gold for one that burns, cold for one that sleeps.
uniform float line = 0.0;

varying flat vec4 v_state;
varying flat vec4 v_ways;
varying flat float v_seed;

void vertex() {
	v_state = COLOR;
	v_ways = INSTANCE_CUSTOM;
	v_seed = float(INSTANCE_ID) * 1.7;
}

void fragment() {
	vec2 u = (UV - vec2(0.5, 0.74)) * 92.0;
	vec4 seen = post_picture(u, Post(int(v_state.r + 0.5), v_state.g, v_state.b, v_ways.xy, v_ways.zw, time + v_seed));
	if (shade > 0.5) {
		float high = clamp((6.0 - u.y) / 64.0, 0.0, 1.0);
		COLOR = vec4(0.02, 0.008, 0.035, seen.a * v_state.a * (1.0 - 0.75 * high) * smoothstep(12.0, 6.0, u.y));
	} else if (line > 0.5) {
		vec3 gold = mix(vec3(0.66, 0.84, 1.0), vec3(1.0, 0.84, 0.5), v_state.g);
		COLOR = vec4(gold, smoothstep(0.6, 0.9, seen.a) * v_state.a);
	} else {
		COLOR = vec4(seen.rgb, seen.a * v_state.a);
	}
}
