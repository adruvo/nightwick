shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Limits how fast each part of the screen changes its brightness. See FlashGuard.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// The last picture in full, and small for measuring.
uniform sampler2D last_full : filter_nearest, repeat_disable;
uniform sampler2D last_picture : filter_linear, repeat_disable;
// Size of a cell as a share of the screen: brightness is measured over about two of them, so
// a lone spark does not dim its surroundings.
uniform vec2 cell = vec2(0.015625, 0.0277777);
// Detail level of the screen that is as coarse as last_picture.
uniform float coarse = 3.0;
// Most change of relative luminance this frame.
uniform float step_now = 10.0;

float luminance(vec3 c) {
	return dot(pow(max(c, vec3(0.0)), vec3(2.2)), vec3(0.2126, 0.7152, 0.0722));
}

void fragment() {
	float change = 0.0;
	float moved = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 at = clamp(SCREEN_UV + vec2(float(x), float(y)) * 0.36 * cell, vec2(0.004), vec2(0.996));
			float off = luminance(textureLod(screen, at, coarse).rgb);
			off -= luminance(textureLod(last_picture, at, 0.0).rgb);
			change += off;
			moved += abs(off);
		}
	}
	// A bright thing that jumps aside leaves the mean as it was, but it still flashes.
	change = max(abs(change), moved * 0.8) / 25.0;
	// Too much change here: only as much of the new picture as fits, over the old one.
	float part = min(step_now / max(change, 0.00001), 1.0);
	vec3 fresh = textureLod(screen, SCREEN_UV, 0.0).rgb;
	if (part < 1.0) {
		vec3 old = pow(max(textureLod(last_full, SCREEN_UV, 0.0).rgb, vec3(0.0)), vec3(2.2));
		fresh = pow(mix(old, pow(max(fresh, vec3(0.0)), vec3(2.2)), part), vec3(1.0 / 2.2));
	}
	COLOR = vec4(fresh, 1.0);
}
