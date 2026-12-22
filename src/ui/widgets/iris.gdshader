shader_type canvas_item;
// The way from one scene to the next: the dark closes around the light like around a lamp that
// goes out, with a glowing edge, and opens again. plain only dims, for calm motion.

uniform float shut : hint_range(0.0, 1.0) = 0.0;
uniform float plain = 0.0;
uniform float ratio = 1.7777;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(ratio, 1.0);
	float a = atan(p.y, p.x);
	float torn = 0.02 * sin(a * 7.0 + shut * 6.0) + 0.012 * sin(a * 17.0 - shut * 9.0);
	float reach = (1.0 - shut) * (length(vec2(ratio, 1.0)) * 0.5 + 0.2) - 0.08;
	float past = length(p) + torn - reach;
	float dark = smoothstep(0.0, 0.08, past);
	float edge = exp(-pow((past - 0.02) / 0.035, 2.0)) * smoothstep(0.0, 0.15, shut) * (1.0 - shut);
	dark = max(dark, step(0.999, shut));
	COLOR.rgb = mix(COLOR.rgb + vec3(1.0, 0.45, 0.12) * edge * 0.9, COLOR.rgb, plain);
	COLOR.a *= mix(max(dark, edge), shut, plain);
}
