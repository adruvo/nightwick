shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Tiling noise for the phone version of the ground: r = value noise with 32 cells,
// g = four octaves of it that start at 12 cells.

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float tiled(vec2 p, float cells) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(mod(i, cells));
	float b = hash21(mod(i + vec2(1.0, 0.0), cells));
	float c = hash21(mod(i + vec2(0.0, 1.0), cells));
	float d = hash21(mod(i + vec2(1.0, 1.0), cells));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float cells = 12.0;
	float weight = 0.5;
	float total = 0.0;
	for (int i = 0; i < 4; i++) {
		total += weight * tiled(UV * cells, cells);
		cells *= 2.0;
		weight *= 0.5;
	}
	COLOR = vec4(tiled(UV * 32.0, 32.0), total, 0.0, 1.0);
}
