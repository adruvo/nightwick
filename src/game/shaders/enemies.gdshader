shader_type canvas_item;
render_mode unshaded;
// Nightmares: dark bodies with cold glowing eyes. One quad per nightmare from a MultiMesh, its
// picture from the sheet of HordeSheet: the shapes are painted once, here only light falls on them.

#define FROM_SHEET
#include "res://src/game/shaders/horde_walk.gdshaderinc"

uniform sampler2D hides : filter_linear, repeat_disable;
uniform sampler2D bends : filter_linear, repeat_disable;
// 1 blends two steps of a gait into each other, 0 shows the nearest: half the looks at the sheet.
uniform float fine = 1.0;
// Pixels of the screen for one unit of the world.
uniform float pixels = 1.4;

float distance_in(float a) {
	return a * (DEEP + FAR) - DEEP;
}

void fragment() {
	vec2 p = v_at;
	vec2 inside = clamp(p * 0.5 + 0.5, 0.006, 0.994) * v_step.y / SHEET;
	vec4 hide = textureLod(hides, v_cells.xy + inside, 0.0);
	vec4 bent = textureLod(bends, v_cells.xy + inside, 0.0);
	if (fine > 0.5) {
		hide = mix(hide, textureLod(hides, v_cells.zw + inside, 0.0), v_step.x);
		bent = mix(bent, textureLod(bends, v_cells.zw + inside, 0.0), v_step.x);
	}
	float body = distance_in(hide.a);
	vec2 n = bent.rg * 2.0 - 1.0;
	float unit = 2.0 / max(v_size, 1.0);
	float edge = 0.8 * unit / max(pixels, 0.1);
	float solid = 1.0 - smoothstep(-edge, edge, body);
	// Warm is what the keeper owns: the ground, the posts, the fire. Whoever comes is cold, and the more
	// of them there are the less each one keeps of its own colour, most of all behind the front.
	float calm = mix(0.55, 0.92, crowd);
	vec3 glow_color = mix(v_glow, vec3(0.42, 0.62, 0.92), calm * mix(0.95, 0.72, v_front));
	glow_color *= 1.0 - 0.3 * crowd;

	float bend = smoothstep(-0.3, 0.0, body);
	float rim = smoothstep(-7.0 * unit, -0.5 * unit, body);
	float to_lamp = dot(n, normalize(v_lamp + vec2(0.0001)));
	float up = max(-dot(n, v_down), 0.0);
	// No two of a kind have the same hide: rust, moss and slate walk side by side.
	vec3 hue = mix(vec3(0.8, 0.94, 1.3), vec3(1.3, 0.98, 0.78), smoothstep(0.2, 0.8, fract(v_seed * 29.7)));
	vec3 skin = hide.rgb * hue * (0.8 + 0.5 * fract(v_seed * 11.3));
	// Darker towards the ground they stand on.
	float low = dot(p, v_down);
	skin *= 1.14 - 0.5 * smoothstep(-0.5, 0.85, low);
	// Great ones overlap. Each has a pale back and legs in the dark, so a back always stands
	// against the legs of the one behind it, whatever the light.
	float great = float(v_type == 3);
	float grade = great * mix(0.55, 1.0, wall);
	// A crowd in the light would be one grey mass: every danger in it gets the same pale back and
	// dark legs, and the dark around it that parts it from the next.
	grade = max(grade, (1.0 - float(layer == 0)) * v_lit * crowd * 0.85);
	skin *= mix(1.0, mix(1.4, 0.34, smoothstep(-0.62, 0.42, low)), grade);
	skin = mix(skin, dot(skin, vec3(0.36, 0.5, 0.14)) * vec3(0.82, 0.92, 1.2), calm);

	// Three steps of value: at the edge of the light a body is seen, behind it is a shape of ink with
	// a moonlit edge, and far behind only a darker place in the mist with eyes in it.
	vec3 night_look = in_the_dark(skin, rim, up * v_front) + glow_color * rim * 0.16 * v_front;
	night_look = mix(vec3(0.035, 0.03, 0.07), night_look, max(0.3 + 0.7 * v_front, 0.72 * great));
	night_look += vec3(0.2, 0.25, 0.42) * great * rim * smoothstep(0.1, 0.8, up) * 0.55;
	vec3 lit_look = against_the_light(skin, rim, bend, to_lamp);
	// The light falls off over them: who is close to the flame is seen whole, who stands behind is a
	// dark shape with a burning edge.
	float many = crowd * v_lit;
	float turned_to = clamp(to_lamp * bend * 0.5 + 0.5, 0.0, 1.0);
	float form = mix(0.34, 1.7, smoothstep(0.25, 1.0, turned_to)) * (0.72 + 0.56 * fract(v_seed * 5.1));
	lit_look *= mix(1.0, form, many) * mix(1.0, 0.44, v_deep);
	lit_look += skin * vec3(2.1, 1.05, 0.5) * turned_to * turned_to * many * mix(1.0, 0.1, v_deep);
	lit_look += rim_color * rim * smoothstep(0.35, 1.0, to_lamp) * many * mix(0.7, 0.62, v_deep);
	vec3 color = mix(night_look, lit_look, v_lit);
	color = mix(color, vec3(0.42, 0.62, 0.95), v_slow * 0.16);
	// A hit lights the inside up and leaves the edge, so a struck crowd is not one white blot.
	float small = float(layer == 0);
	float struck = clamp(v_hit, 0.0, 1.0) * hit_light * (1.0 - 0.6 * rim * (1.0 - small));
	struck *= 0.56 * (1.0 - 0.75 * crowd);
	vec3 heat = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.93, 0.8), clamp(v_hit * 1.3, 0.0, 1.0));
	color = mix(color, heat, struck);
	float blink = v_type == 2 || v_type == 8 ? 1.0 : step(0.06, fract(time * 0.23 + v_seed * 7.0));
	float glow = clamp(bent.b * blink * 1.5, 0.0, 1.0) * mix(0.42, 1.0, v_front);
	// The pale spots of sacks and toads are the loudest thing in a crowd, and tell nothing.
	glow *= 1.0 - float(v_type == 2 || v_type == 8) * crowd * v_lit * 0.72;
	color = mix(color, glow_color * mix(1.0, 1.45 - 0.35 * crowd, glow), glow);

	// An ink line around everything. The dangers at the front have a thin line of their own colour
	// outside it, and what is close to the flame a hot one.
	float line = mix(2.6 + 0.8 * grade, 1.7, small) * unit;
	float inked = 1.0 - smoothstep(-edge, edge, body - line);
	float under = inked * mix(0.6, 1.0, v_front);
	float seam = (1.0 - smoothstep(-edge, edge, body - line - 1.5 * unit)) * (1.0 - inked);
	seam *= max((1.0 - small) * mix(0.62, 0.8, v_lit) * v_front * v_front * (1.0 - 0.6 * wall * (1.0 - v_lit)), v_near);
	// Behind the first of them the line of danger would only be a net over the dark.
	seam *= 1.0 - 0.75 * v_deep;
	vec3 under_color = mix(INK, mix(glow_color, vec3(1.0, 0.42, 0.2), v_near), step(inked, 0.5) * step(0.01, seam));
	under = max(under, seam);
	color = mix(under_color, color, solid);
	float alpha = max(solid * mix(0.96, 1.0, v_lit), under);
	// Light that leaves the body: a soft halo of eyes and coals.
	float spill = glow * (1.0 - solid);
	color = mix(color, glow_color * 1.3, spill);
	vec4 seen = vec4(color, max(alpha, spill));
	if (v_burnt > 0.0) {
		seen = charred(seen, p, solid);
	}

	float shadow = shadow_at(p, 0.76) * mix(1.0, 0.5, crowd * small) * v_front * (1.0 - v_burnt);
	// The dark a great one throws on whoever stands behind it.
	// The picture knows no distance beyond FAR, there it must have ended.
	float halo = min(line + 11.0 * unit, FAR * 0.9);
	shadow = max(shadow, grade * 0.62 * (1.0 - smoothstep(line, halo, body)) * (1.0 - v_burnt));
	seen = vec4(mix(vec3(0.012, 0.006, 0.02), seen.rgb, seen.a / max(seen.a + shadow * (1.0 - seen.a), 0.0001)), seen.a + shadow * (1.0 - seen.a));
	if (v_type == 6) {
		// Unseen it is only a dent in the light: the outline and a hint of the eyes.
		seen.a = mix(seen.a, solid * 0.16 + rim * solid * 0.25 + glow * 0.35, v_veil);
	}
	// Nobody hides the keeper or a post.
	seen.rgb *= 1.0 - 0.35 * v_yields * (1.0 - glow);
	seen.a *= 1.0 - 0.5 * v_yields;
	if (v_burnt > 0.0) {
		vec2 from = clamp(flake_from(p) * 0.5 + 0.5, 0.006, 0.994) * v_step.y / SHEET;
		seen = ash(seen, p, step(textureLod(hides, v_cells.xy + from, 0.0).a, DEEP / (DEEP + FAR)));
	}
	COLOR = vec4(seen.rgb, seen.a * v_far * mix(0.62, 1.0, max(v_front, great)));
}
