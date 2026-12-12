shader_type canvas_item;
render_mode blend_add;
// Embers on the ground and in flight. INSTANCE_CUSTOM: x = seed, y = flying, z = fade, w = size.

uniform float time = 0.0;

varying float v_seed;
varying float v_fly;
varying float v_fade;

void vertex() {
	v_seed = INSTANCE_CUSTOM.x;
	v_fly = INSTANCE_CUSTOM.y;
	v_fade = INSTANCE_CUSTOM.z;
	float size = 26.0 * INSTANCE_CUSTOM.w * (1.0 + 0.5 * v_fly);
	VERTEX *= size;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float flicker = 0.8 + 0.2 * sin(time * (9.0 + v_seed * 8.0) + v_seed * 60.0);
	float core = 1.0 - smoothstep(0.0, 0.3, d);
	float halo = pow(max(1.0 - d, 0.0), 2.4);
	vec3 color = vec3(1.0, 0.55, 0.16) * halo * 0.85 + vec3(1.0, 0.92, 0.62) * core;
	color = mix(color, color * vec3(1.0, 1.1, 0.9), v_fly);
	COLOR = vec4(color * flicker * v_fade, 1.0);
}
