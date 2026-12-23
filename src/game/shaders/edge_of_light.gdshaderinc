// Where the light of the lantern ends. The ground is lit up to here and LightEdge draws its line here,
// over the horde: both must say the same.

uniform sampler2D noise_map : filter_linear, repeat_enable;
uniform float light = 165.0;
// Reach of the light per direction as a share of light, 64 directions from east.
uniform float shape[64];
uniform float time = 0.0;

float noise(vec2 p) {
	return texture(noise_map, p / 32.0).r;
}

float light_towards(float angle) {
	float at = fract(angle / 6.2831853 + 1.0) * 64.0;
	int first = int(at) % 64;
	return light * mix(shape[first], shape[(first + 1) % 64], smoothstep(0.0, 1.0, fract(at)));
}

// The flame breathes, it does not flicker: this moves the border of the whole light, and a border
// that trembles makes the whole picture tremble.
float flame_breath() {
	return 1.0 + 0.005 * sin(time * 2.3) + 0.004 * sin(time * 3.7 + 1.7);
}

// The border is torn a little, like the edge of burnt paper.
float ragged_edge(vec2 way, float radius) {
	float ragged = (noise(way * 2.5 + vec2(10.0, time * 0.7)) - 0.5) * 0.07 * radius;
	return radius + ragged + (noise(way * 9.0 + vec2(3.0, time * 1.6 + 4.0)) - 0.5) * 0.03 * radius;
}
