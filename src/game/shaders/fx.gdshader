shader_type canvas_item;
render_mode blend_add;
// Short lived effects from a ring buffer of quads.
// INSTANCE_CUSTOM: x = birth time, y = kind, z = seed, w = size in pixels.
// Kinds: 0 violet puff, 1 warm spark, 2 blast ring, 3 bite flash, 4 collect glint.

uniform float time = 0.0;
// 1 in a great horde: deaths add up there, so each of them shines less.
uniform float crowd = 0.0;

varying float v_age;
varying float v_kind;
varying float v_seed;

const float LIFE[5] = float[5](0.5, 0.55, 0.45, 0.4, 0.3);

void vertex() {
	v_kind = INSTANCE_CUSTOM.y;
	v_seed = INSTANCE_CUSTOM.z;
	int kind = int(v_kind + 0.5);
	v_age = clamp((time - INSTANCE_CUSTOM.x) / LIFE[kind], 0.0, 1.0);
	float size = INSTANCE_CUSTOM.w;
	vec2 drift = vec2(0.0);
	if (kind == 0) {
		size *= 0.5 + 0.9 * sqrt(v_age);
	} else if (kind == 1) {
		float angle = v_seed * 6.2831 * 7.0;
		float speed = 60.0 + 110.0 * fract(v_seed * 31.0);
		drift = vec2(cos(angle), sin(angle)) * speed * (1.0 - pow(1.0 - v_age, 2.0)) * 0.6;
		size *= 1.0 - 0.6 * v_age;
	} else if (kind == 2) {
		size *= 0.3 + 0.7 * sqrt(v_age);
	} else if (kind == 3) {
		size *= 0.6 + 0.6 * v_age;
	} else {
		size *= 1.0 - 0.5 * v_age;
	}
	if (INSTANCE_CUSTOM.x < 0.0) {
		size = 0.0;
	}
	VERTEX = VERTEX * size + drift;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	int kind = int(v_kind + 0.5);
	float fade = 1.0 - v_age;
	vec3 color = vec3(0.0);
	if (kind == 0) {
		float ring = exp(-pow((d - 0.55 - 0.2 * v_age) / 0.16, 2.0));
		float wisp = 0.6 + 0.4 * sin(atan(p.y, p.x) * 5.0 + v_seed * 20.0);
		color = vec3(0.46, 0.36, 1.0) * ring * wisp * fade * 0.8;
		color += vec3(0.75, 0.8, 1.0) * (1.0 - smoothstep(0.0, 0.35, d)) * fade * fade * 0.6;
		color *= 1.0 - 0.7 * crowd;
	} else if (kind == 1) {
		color = vec3(1.0, 0.7, 0.3) * pow(max(1.0 - d, 0.0), 2.0) * fade * (1.4 - 0.6 * crowd);
	} else if (kind == 2) {
		float ring = exp(-pow((d - 0.8) / 0.09, 2.0));
		float fill = (1.0 - smoothstep(0.0, 0.85, d)) * fade * fade;
		color = vec3(1.0, 0.66, 0.3) * (ring * fade + fill * (0.7 - 0.45 * crowd));
	} else if (kind == 3) {
		color = vec3(1.0, 0.22, 0.16) * pow(max(1.0 - d, 0.0), 1.5) * fade;
	} else {
		float star = max(1.0 - abs(p.x) * 6.0, 0.0) * max(1.0 - abs(p.y), 0.0);
		star += max(1.0 - abs(p.y) * 6.0, 0.0) * max(1.0 - abs(p.x), 0.0);
		color = vec3(1.0, 0.88, 0.55) * (star + pow(max(1.0 - d, 0.0), 3.0)) * fade;
	}
	COLOR = vec4(color, 1.0);
}
