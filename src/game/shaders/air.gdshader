shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The air over a night: dust and smoke in the light of the lantern, banks of fog that drift over
// the horde far outside, and in the morning the sun with its rays. Colour is added, alpha covers.

uniform sampler2D noise_map : filter_linear, repeat_enable;
uniform vec2 rect_size = vec2(1920.0, 1080.0);
uniform vec2 center = vec2(960.0, 540.0);
uniform float zoom = 1.4;
uniform float light = 165.0;
uniform vec2 flame_at = vec2(0.0, -46.0);
uniform vec2 aim = vec2(0.0, -1.0);
uniform vec2 wind = vec2(0.0);
uniform float flare = 0.0;
uniform float dawn = 0.0;
uniform float out_amount = 0.0;
uniform float time = 0.0;
// 0 on weak machines: only the morning is left.
uniform float rich = 1.0;
// How thick the horde is: the light in the smoke would lie over it like a grey cloth.
uniform float crowd = 0.0;
uniform vec3 mist_color : source_color = vec3(0.16, 0.14, 0.36);
uniform vec3 sun_low : source_color = vec3(1.0, 0.5, 0.3);
uniform vec3 sun_high : source_color = vec3(1.0, 0.86, 0.66);
uniform vec2 sun_from = vec2(0.0, -1.0);

float cloud(vec2 p) {
	return texture(noise_map, p).g;
}

// Small lights that float: a cell each, most of them empty.
float motes(vec2 p, float size, float rate) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 h = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
	float on = step(0.62, h.x);
	vec2 at = (h - 0.5) * 0.6 + 0.12 * vec2(sin(time * rate + h.y * 40.0), cos(time * rate * 0.8 + h.x * 40.0));
	return on * smoothstep(size, 0.0, length(f - at)) * (0.55 + 0.45 * sin(time * 2.0 + h.y * 60.0));
}

void fragment() {
	vec2 px = UV * rect_size;
	vec2 world = (px - center) / zoom;
	vec3 added = vec3(0.0);
	float cover = 0.0;
	float night = 1.0 - smoothstep(0.0, 0.5, dawn);
	if (rich > 0.5 && night > 0.0) {
		vec2 off = world - flame_at;
		float away = length(off);
		vec2 way = off / max(away, 0.001);
		float alive = 1.0 - out_amount;
		// Light in the smoke: soft shafts turn slowly around the flame.
		float turn = atan(way.y, way.x) / 6.2831853;
		float shafts = texture(noise_map, vec2(turn * 1.0 + time * 0.004, 0.31 + time * 0.006)).r;
		shafts = smoothstep(0.35, 0.75, shafts);
		float smoke = cloud(world / 520.0 - vec2(time * 0.012, time * 0.007) + wind * time * 0.05);
		float reach = exp(-away / (light * 0.62));
		vec3 warm = vec3(1.0, 0.56, 0.24);
		added += warm * reach * (0.1 + 0.3 * smoke * smoke + 0.17 * shafts) * alive * night * (1.0 - 0.7 * crowd);
		float cone = flare * pow(max(dot(way, aim), 0.0), 5.0);
		added += warm * cone * (0.35 + 0.65 * shafts) * exp(-away / (light * 1.5)) * 0.42 * alive * (1.0 - 0.7 * crowd);
		// Dust that catches the light.
		vec2 rise = vec2(sin(time * 0.3) * 4.0, time * 9.0) - wind * time * 60.0;
		float dust = motes((world + rise) / 34.0, 0.075, 0.9);
		added += vec3(1.0, 0.7, 0.36) * dust * smoothstep(light * 1.1, light * 0.2, away) * 0.8 * alive * night;
		// Fog outside. It hides the far horde a little, so the front stands before it.
		float far = smoothstep(light * mix(1.12, 1.7, crowd), light * 2.3, length(world));
		float bank = cloud(world / vec2(900.0, 520.0) + vec2(time * 0.011, 0.0) - wind * time * 0.09);
		bank = smoothstep(0.36, 0.72, bank * 0.7 + 0.3 * cloud(world / 310.0 - vec2(time * 0.017, 0.2)));
		float fog = bank * far * 0.5 * night;
		added += mist_color * fog * 0.5;
		cover = fog;
	}
	if (dawn > 0.0) {
		// The sun stands just outside of the picture, its rays run over everything.
		float up = smoothstep(0.0, 0.55, dawn);
		vec2 ratio = vec2(rect_size.x / rect_size.y, 1.0);
		vec2 sun_at = 0.5 + sun_from / max(max(abs(sun_from.x), abs(sun_from.y)), 0.001) * mix(0.8, 0.6, up);
		vec2 off = (UV - sun_at) * ratio;
		float away = length(off);
		float turn = atan(off.y, off.x) / 6.2831853;
		float shafts = texture(noise_map, vec2(turn * 2.0 + time * 0.0012, 0.13)).r;
		shafts = 0.6 * shafts + 0.4 * texture(noise_map, vec2(turn * 5.0 - time * 0.002, 0.57)).r;
		shafts = smoothstep(0.38, 0.72, shafts);
		vec3 sun = mix(sun_low, sun_high, 0.35);
		added += sun * shafts * exp(-away * 1.3) * 0.3 * up;
		added += sun_low * exp(-away * 3.2) * 0.6 * up;
		added += sun_high * exp(-away * away * 38.0) * 0.9 * up;
		float seeds = motes((world + vec2(time * 7.0, time * 5.0)) / 46.0, 0.085, 0.6);
		added += sun_high * seeds * (0.3 + 0.7 * shafts) * 0.75 * up;
	}
	COLOR = vec4(added, cover);
}
