shader_type canvas_item;
// Nightmares: dark bodies with cold glowing eyes. One quad per nightmare from a MultiMesh.
// INSTANCE_CUSTOM: x = type, y = seed, z = hit flash, w = slowed.

uniform vec2 origin = vec2(960.0, 540.0);
uniform float zoom = 1.4;
uniform float light = 165.0;
uniform float time = 0.0;
uniform float dawn = 0.0;
uniform float far_fade = 780.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.6, 0.28);

varying float v_type;
varying float v_seed;
varying float v_hit;
varying float v_slow;
varying float v_lit;
varying float v_far;

const float SIZES[5] = float[5](48.0, 50.0, 70.0, 116.0, 84.0);

void vertex() {
	v_type = INSTANCE_CUSTOM.x;
	v_seed = INSTANCE_CUSTOM.y;
	v_hit = INSTANCE_CUSTOM.z;
	v_slow = INSTANCE_CUSTOM.w;
	vec2 world = (MODEL_MATRIX[3].xy - origin) / zoom;
	float dist = max(length(world), 0.001);
	vec2 forward = -world / dist;
	vec2 side = vec2(-forward.y, forward.x);
	float size = SIZES[int(v_type + 0.5)];
	float breathe = 1.0 + 0.06 * sin(time * (5.0 + v_seed * 4.0) + v_seed * 40.0);
	vec2 local = VERTEX * size;
	local.y *= breathe;
	local.x /= breathe;
	VERTEX = forward * local.x + side * local.y;
	v_lit = 1.0 - smoothstep(light - 30.0, light + 26.0, dist);
	v_far = 1.0 - smoothstep(far_fade - 140.0, far_fade, dist);
}

float circle(vec2 p, vec2 c, float r) {
	return length(p - c) - r;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

void fragment() {
	// p.x points at the lantern.
	vec2 p = (UV - 0.5) * 2.0;
	int type = int(v_type + 0.5);
	float wave = sin(time * (7.0 + v_seed * 5.0) + v_seed * 50.0);
	float body = 1.0;
	float eyes = 0.0;
	vec3 eye_color = vec3(0.62, 0.84, 1.0);
	float blink = step(0.06, fract(time * 0.23 + v_seed * 7.0));
	if (type == 0) {
		// Mite: a small blob with a ragged tail.
		body = circle(p, vec2(0.05, 0.0), 0.36);
		body = smin(body, circle(p, vec2(-0.3, wave * 0.07), 0.22), 0.2);
		body = smin(body, circle(p, vec2(-0.52, -wave * 0.1), 0.1), 0.15);
		eyes = max(eyes, 1.0 - smoothstep(0.05, 0.13, length(p - vec2(0.2, 0.16))));
		eyes = max(eyes, 1.0 - smoothstep(0.05, 0.13, length(p - vec2(0.2, -0.16))));
	} else if (type == 1) {
		// Skitter: thin and fast, one slit eye.
		vec2 q = vec2(p.x, p.y * 2.3);
		body = circle(q, vec2(0.0, 0.0), 0.42);
		body = smin(body, circle(vec2(p.x, p.y * 1.5), vec2(-0.45, wave * 0.12), 0.16), 0.3);
		float slit = length(vec2((p.x - 0.22) * 0.8, p.y * 3.2));
		eyes = 1.0 - smoothstep(0.05, 0.14, slit);
		eye_color = vec3(0.7, 1.0, 0.95);
	} else if (type == 2) {
		// Brood: three lumps stuck together, three eyes.
		body = circle(p, vec2(0.12, 0.0), 0.34);
		body = smin(body, circle(p, vec2(-0.2, 0.26 + wave * 0.03), 0.3), 0.12);
		body = smin(body, circle(p, vec2(-0.2, -0.26 - wave * 0.03), 0.3), 0.12);
		eyes = max(eyes, 1.0 - smoothstep(0.03, 0.08, length(p - vec2(0.26, 0.0))));
		eyes = max(eyes, 1.0 - smoothstep(0.03, 0.07, length(p - vec2(-0.1, 0.3))));
		eyes = max(eyes, 1.0 - smoothstep(0.03, 0.07, length(p - vec2(-0.1, -0.3))));
		eye_color = vec3(0.84, 0.62, 1.0);
	} else if (type == 3) {
		// Hulk: heavy shoulders, horns, one wide eye.
		body = circle(p, vec2(0.0, 0.0), 0.42);
		body = smin(body, circle(p, vec2(-0.12, 0.34), 0.26), 0.15);
		body = smin(body, circle(p, vec2(-0.12, -0.34), 0.26), 0.15);
		body = smin(body, circle(p, vec2(0.36, 0.3), 0.08), 0.12);
		body = smin(body, circle(p, vec2(0.36, -0.3), 0.08), 0.12);
		float lid = length(vec2((p.x - 0.2) * 2.2, p.y * 0.9));
		eyes = (1.0 - smoothstep(0.07, 0.15, lid)) * smoothstep(0.015, 0.05, abs(p.y));
		eye_color = vec3(0.75, 0.92, 1.0);
	} else {
		// Gloom: a hollow ring that drinks the light.
		float ring = abs(length(p) - 0.36) - 0.13;
		float teeth = 0.035 * sin(atan(p.y, p.x) * 9.0 + time * 2.0);
		body = ring + teeth;
		float maw = length(p);
		eyes = (1.0 - smoothstep(0.0, 0.26, maw)) * (0.55 + 0.3 * wave);
		eye_color = vec3(0.55, 0.4, 1.0);
		blink = 1.0;
	}
	float shape = 1.0 - smoothstep(-0.02, 0.03, body);
	// Warm rim on the side that faces the flame, only inside the light.
	float facing = clamp(p.x * 1.4 + 0.35, 0.0, 1.0);
	vec3 flesh = mix(vec3(0.06, 0.05, 0.13), vec3(0.09, 0.07, 0.19), v_lit * 0.8);
	flesh = mix(flesh, vec3(0.3, 0.45, 0.75), v_slow * 0.22);
	vec3 color = flesh;
	color = mix(color, rim_color, (1.0 - smoothstep(-0.1, 0.0, body)) * facing * v_lit * 0.85);
	color = mix(color, vec3(1.0, 0.95, 0.85), clamp(v_hit, 0.0, 1.0) * 0.85);
	float glow = clamp(eyes * blink * 1.6, 0.0, 1.0);
	color = mix(color, eye_color * 1.35, glow);
	// Bodies are solid in the light and only a hint in the dark; the eyes always show.
	float body_alpha = shape * mix(0.7, 1.0, v_lit);
	float alpha = max(body_alpha, glow) * v_far;
	// Dawn burns them away from the edges.
	float burn = smoothstep(dawn * 1.3 - 0.3, dawn * 1.3, 0.25 + 0.75 * fract(v_seed * 13.0));
	alpha *= mix(1.0, burn, step(0.001, dawn));
	COLOR = vec4(color, alpha);
}
