shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The edge of the light, drawn over the horde: a thin gold line where nobody stands, a broad red one
// where they press against it. See LightEdge.

#include "res://src/game/shaders/edge_of_light.gdshaderinc"

// Units of the world the quad is wide and high.
uniform float span = 800.0;
// How hard the horde presses, 32 directions from east, 0 to 1.
uniform float press[32];
// How clearly the calm part of the line is drawn.
uniform float shown = 0.5;

float press_towards(float angle) {
	float at = fract(angle / 6.2831853 + 1.0) * 32.0;
	int first = int(at) % 32;
	return mix(press[first], press[(first + 1) % 32], smoothstep(0.0, 1.0, fract(at)));
}

void fragment() {
	vec2 world = (UV - 0.5) * span;
	float dist = length(world);
	float angle = atan(world.y, world.x);
	float off = dist - ragged_edge(world / max(dist, 0.001), light_towards(angle) * flame_breath());
	float hard = press_towards(angle);
	float wide = mix(1.5, 4.2, hard);
	// Dark on both sides of it, so it is seen on pale bodies as well as on dark ones.
	float bed = exp(-pow(off / (wide * 2.6), 2.0)) * mix(0.5, 0.75, hard) * shown;
	float core = exp(-pow(off / wide, 2.0)) * mix(shown, 1.0, hard);
	vec3 color = mix(vec3(1.0, 0.74, 0.36), vec3(1.0, 0.2, 0.1), smoothstep(0.1, 0.6, hard));
	color = mix(color, vec3(1.0, 0.62, 0.46), smoothstep(0.55, 1.0, core) * hard * 0.7);
	// The glow of the danger lies outside of the light, on those who press.
	float glow = smoothstep(-3.0, 6.0, off) * exp(-max(off, 0.0) / 30.0) * hard * 0.5;
	vec3 seen = color * core + vec3(0.8, 0.07, 0.05) * glow * (1.0 - core);
	COLOR = vec4(seen, max(bed, core)) * COLOR.a;
}
