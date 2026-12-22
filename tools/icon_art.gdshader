shader_type canvas_item;
render_mode unshaded;
// The keeper on the app icon, close up: hood, two eyes, the red scarf and the lantern, in the same
// hand as keeper.gdshader but with fewer and larger parts, so that it reads at 16 pixels. A layer is
// 100 units wide with 0, 0 in the middle; launchers and the plain icon show the middle 66.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"

const vec2 LANTERN = vec2(-17.5, 9.0);

void lit(inout vec4 acc, float d, vec2 u, vec3 color, float bend) {
	part(acc, d, u, color, LANTERN, vec3(2.1, 1.25, 0.66), vec3(0.62, 0.54, 0.8), bend, 1.5);
}

void fragment() {
	vec2 u = (UV - 0.5) * 100.0;
	vec4 acc = vec4(0.0);
	// The light behind everything.
	float glow = exp(-length(u - LANTERN) / 13.0);
	acc = vec4(1.0, 0.56, 0.18, clamp(glow * 0.9, 0.0, 0.85) * smoothstep(50.0, 30.0, length(u)));

	// Shoulders and hood.
	float cloak = taper(u - vec2(5.0, 0.0), 13.0, 60.0, 14.0, 38.0) - 2.0;
	lit(acc, cloak, u, vec3(0.34, 0.27, 0.46), 12.0);
	float scarf_end = bar(u, vec2(16.0, 13.0), vec2(29.0, 19.0 + 1.5 * sin(u.x * 0.5)), 3.6, 4.6);
	lit(acc, scarf_end, u, vec3(0.86, 0.14, 0.11), 4.0);
	float hood = length((u - vec2(5.0, -4.0)) * vec2(1.0, 0.92)) - 16.0;
	hood = smin(hood, bar(u, vec2(6.0, -9.0), vec2(15.0, -27.0), 11.0, 1.2), 5.0);
	lit(acc, hood, u, vec3(0.42, 0.33, 0.56), 11.0);
	float scarf = smin(bar(u, vec2(-8.0, 12.0), vec2(5.0, 15.5), 4.4, 5.0), bar(u, vec2(5.0, 15.5), vec2(18.0, 11.5), 5.0, 4.4), 2.0);
	lit(acc, scarf, u, vec3(0.92, 0.16, 0.12), 5.0);

	// The dark in the hood and what looks out of it.
	float face = length((u - vec2(2.5, -2.5)) * vec2(1.06, 0.86)) - 11.0;
	lay(acc, face, vec3(0.03, 0.018, 0.045), 1.0);
	for (int i = 0; i < 2; i++) {
		vec2 at = vec2(-2.2 + 8.8 * float(i), -2.6);
		float eye_d = length((u - at) * vec2(1.0, 0.72)) - 2.7;
		lay(acc, eye_d - 1.3, vec3(0.75, 0.3, 0.05), 0.55);
		lay(acc, eye_d, mix(vec3(1.0, 0.76, 0.26), vec3(1.0, 0.96, 0.74), smoothstep(0.0, -2.0, eye_d)), 1.0);
	}

	// The lantern on its hook.
	vec2 q = u - LANTERN;
	lit(acc, ring(q, vec2(0.0, -13.6), 3.0, 1.0), u, vec3(0.7, 0.46, 0.2), 1.0);
	float pane = box(q, vec2(0.0, 0.0), vec2(6.8, 8.4), 2.0);
	lay(acc, pane - 1.7, INK, 1.0);
	lay(acc, pane, mix(vec3(1.0, 0.62, 0.16), vec3(1.0, 0.86, 0.42), smoothstep(8.0, 0.0, length(q))), 1.0);
	float flame = smin(length(q - vec2(0.0, 3.0)) - 3.4, bar(q, vec2(0.0, 3.0), vec2(0.4, -5.6), 3.0, 0.3), 1.0);
	lay(acc, flame, vec3(1.0, 0.98, 0.86), 1.0);
	lit(acc, taper(q, -12.6, -7.4, 3.0, 9.6), u, vec3(0.62, 0.38, 0.17), 3.0);
	lit(acc, box(q, vec2(0.0, 9.6), vec2(8.8, 2.0), 1.0), u, vec3(0.62, 0.38, 0.17), 2.0);
	// Below what an icon shows it fades away: the first screen has no edge to cut it.
	acc.a *= 1.0 - smoothstep(35.0, 48.0, u.y);
	COLOR = acc;
}
