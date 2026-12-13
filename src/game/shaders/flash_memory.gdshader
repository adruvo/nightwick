shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Shrinks the last picture without dropping pixels: the mean of 16 points per pixel.

uniform vec2 memory = vec2(480.0, 270.0);

void fragment() {
	vec3 total = vec3(0.0);
	for (int y = 0; y < 4; y++) {
		for (int x = 0; x < 4; x++) {
			vec2 off = (vec2(float(x), float(y)) - 1.5) * 0.25 / memory;
			total += textureLod(TEXTURE, UV + off, 0.0).rgb;
		}
	}
	COLOR = vec4(total / 16.0, 1.0);
}
