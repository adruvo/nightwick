shader_type canvas_item;
render_mode blend_add;
// Embers on the ground and in flight. Their state comes from a texture that SwarmTexture
// fills, a block of rows each: x, y, age, seconds in flight, value.

uniform sampler2D swarm : filter_nearest, repeat_disable;
uniform int rows = 1;
// An ember on the ground starts to die at this age.
uniform float fade_from = 7.0;
uniform float time = 0.0;

varying float v_seed;
varying float v_fly;
varying float v_fade;

float read(int channel, int id) {
	return texelFetch(swarm, ivec2(id & 255, (id >> 8) + channel * rows), 0).r;
}

void vertex() {
	vec2 at = vec2(read(0, INSTANCE_ID), read(1, INSTANCE_ID));
	float age = read(2, INSTANCE_ID);
	v_seed = fract(read(4, INSTANCE_ID) * 0.37 + float(INSTANCE_ID) * 0.618);
	v_fly = step(0.00005, read(3, INSTANCE_ID));
	v_fade = 1.0;
	if (v_fly < 0.5 && age > fade_from) {
		v_fade = 0.35 + 0.65 * abs(sin(age * 9.0)) * (1.0 - (age - fade_from) * 0.4);
	}
	v_fade *= min(age * 8.0 + 0.2, 1.0);
	float size = 26.0 * (0.8 + min(read(4, INSTANCE_ID), 12.0) * 0.07) * (1.0 + 0.5 * v_fly);
	VERTEX = at + VERTEX * size;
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
