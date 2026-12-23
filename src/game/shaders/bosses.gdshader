shader_type canvas_item;
render_mode unshaded;
// The boss of a night over its horde. It is computed in every frame, see boss_shapes.gdshaderinc.

#include "res://src/game/shaders/horde_walk.gdshaderinc"
#include "res://src/game/shaders/horde_shapes.gdshaderinc"
#include "res://src/game/shaders/boss_shapes.gdshaderinc"
#include "res://src/game/shaders/old_boss_shapes.gdshaderinc"

// 1 measures the bend of the body twice more: no steps of pixels on it.
uniform float fine = 1.0;

// Thirds of its health a boss has lost, 0 to 2: each one opens another glowing crack in it.
float lost_thirds() {
	return clamp(floor((1.0 - boss_hp) * 3.0 + 0.02), 0.0, 2.0);
}

// The body of a kind at p, its distance in units of the quad.
Creature creature(int type, vec2 p, float beat, float edge) {
	float lost = lost_thirds();
	float attack = boss_mood == 2 ? 1.0 : 0.0;
	switch (type) {
		case 5:
			return moth(p, beat, v_slow, attack, boss_warn, lost, edge);
		case 9: {
			// Its crown reaches far over its back: it is drawn smaller in its quad.
			vec2 q = p * 1.28 - vec2(0.0, 0.2);
			Creature c = stag(q, beat, v_slow, boss_stolen, max(boss_warn, attack), attack, lost, edge * 1.28);
			c.body /= 1.28;
			return c;
		}
		case 12:
			return weaver(p, p.y < 0.0 ? -1.0 : 1.0, beat, v_slow, boss_mood, boss_warn, lost, edge);
		case 16:
			return fifth_stone(p, beat, 1.0 - v_slow, boss_mood == 3 ? 1.0 : 0.0, boss_form, boss_lean, lost, edge);
		case 17:
			return last_ship(p, beat, (1.0 - v_slow) * 5.0, boss_mood == 3 ? 1.0 : 0.0, 0.0, lost, edge);
	}
	vec2 q = p * NIGHT_FIT;
	if (boss_mood != 3) {
		float breathe = attack * (1.0 - v_slow);
		return night_shroud(q, beat, breathe, boss_warn * (1.0 - breathe), lost, edge);
	}
	// Choked, it has to take a body, see night_body.gdshaderinc.
	float gasp = night_gasp(beat);
	float body = night_body(q, beat, gasp) / NIGHT_FIT;
	float light_out = max(night_light(q, body, beat, gasp, lost), night_corona(q, body, beat, lost));
	return Creature(body, light_out, night_glow_color(lost), night_ink(q, body * NIGHT_FIT, lost), 0.0, vec3(0.0), 0.0);
}

void fragment() {
	// p.x points ahead, for those seen from above at the lantern, for the Night down the screen.
	vec2 p = v_at;
	int type = v_type;
	bool choked = type == 13 && boss_mood == 3;
	float edge = max(length(dFdx(p)), 0.004) * 0.8;
	Creature c = creature(type, p, v_beat, edge);
	float body = c.body;
	float solid = solid_at(body, edge);
	float unit = 2.0 / max(v_size, 1.0);
	vec2 n = facing(body, p);
	// Derivatives of the screen come in blocks of pixels, so the bend is measured twice more where
	// there is a body and it matters: near its edge.
	if (fine > 0.5 && body > -0.2 && body < edge * 2.0) {
		float e = edge * 1.2;
		n.x = creature(type, p + vec2(e, 0.0), v_beat, edge).body - body;
		n.y = creature(type, p + vec2(0.0, e), v_beat, edge).body - body;
		n /= max(length(n), 0.00001);
	}
	float bend = smoothstep(-0.3, 0.0, body);
	float rim = smoothstep(-7.0 * unit, -0.5 * unit, body);
	float to_lamp = dot(n, normalize(v_lamp + vec2(0.0001)));
	float up = max(-dot(n, v_down), 0.0);
	vec3 skin = mix(c.skin, c.pale_color, c.pale);
	skin *= 0.8 + 0.4 * mottle(p * 8.0 + v_seed * 19.0);
	// Darker towards the ground they stand on.
	skin *= 1.14 - 0.5 * smoothstep(-0.5, 0.85, dot(p, v_down));
	skin *= 1.0 - 0.85 * c.deep;
	// The bosses are seen in the dark as well, they are what the night is about.
	vec3 night_look = skin * vec3(0.62, 0.64, 0.86) + vec3(0.3, 0.38, 0.7) * rim * up * 0.7;
	float lit = type == 9 ? max(v_lit, boss_stolen) : v_lit;
	vec3 color = mix(night_look, in_the_light(skin, p, rim, bend, to_lamp), lit);
	if (choked) {
		color = c.skin;
	}
	// A hit lights the inside up and leaves the edge.
	float struck = clamp(v_hit, 0.0, 1.0) * hit_light * (1.0 - 0.6 * rim) * 0.62 * (1.0 - 0.6 * crowd);
	vec3 heat = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.93, 0.8), clamp(v_hit * 1.3, 0.0, 1.0));
	color = mix(color, heat, struck * 0.35);
	float glow = clamp(c.glow * 1.5, 0.0, 1.0);
	color = mix(color, c.glow_color * mix(1.0, 1.45, glow), glow);

	// An ink line around everything.
	float inked = solid_at(body - 3.2 * unit, edge) * (choked ? 0.0 : 1.0);
	float alpha = solid * mix(0.96, 1.0, lit);
	color = mix(INK, color, solid);
	alpha = max(alpha, inked);
	// Light that leaves the body: a soft halo of eyes and coals.
	float spill = glow * (1.0 - solid);
	color = mix(color, c.glow_color * 1.3, spill);
	alpha = max(alpha, spill);
	vec4 seen = vec4(color, alpha);
	if (v_burnt > 0.0) {
		seen = charred(seen, p, solid);
	}

	float foot = type == 17 ? 0.5 : 0.76;
	float shadow = shadow_at(p, (FROM_ABOVE & (1 << type)) != 0 || type == 13 ? 0.2 : foot) * (1.0 - v_burnt);
	if (type == 13 || type == 17) {
		shadow *= 0.4;
	}
	seen = vec4(mix(vec3(0.012, 0.006, 0.02), seen.rgb, seen.a / max(seen.a + shadow * (1.0 - seen.a), 0.0001)), seen.a + shadow * (1.0 - seen.a));
	if (type == 13 && !choked) {
		// A haze without an edge until it chokes and has to take a body.
		float haze = 1.0 - smoothstep(0.4, 1.0, length(p));
		haze *= 0.6 + 0.4 * mottle(p * 3.0 + vec2(time * 0.3, -time * 0.2));
		seen.rgb = mix(vec3(0.1, 0.07, 0.2), seen.rgb, seen.a);
		seen.a = max(seen.a, haze * 0.75 * (1.0 - v_burnt));
	}
	if (type == 5) {
		// The shroud: rags of dust that hang over the wings and thin out as it burns.
		float rag = sin(p.x * 7.0 + v_beat * 1.1 + sin(p.y * 5.0 - v_beat * 0.7) * 1.6);
		rag = rag * 0.5 + 0.5 * sin(length(p) * 13.0 - v_beat * 1.6);
		float veil = smoothstep(0.98, 0.35, length(p)) * smoothstep(-0.5, 0.7, rag) * v_slow * (1.0 - v_burnt);
		seen.rgb = mix(seen.rgb, vec3(0.24, 0.2, 0.46) + 0.14 * rag, veil * 0.6);
		seen.a = max(seen.a, veil * 0.75);
	}
	if (v_burnt > 0.0) {
		seen = ash(seen, p, solid_at(creature(type, flake_from(p), v_beat, edge).body, 0.03));
	}
	COLOR = vec4(seen.rgb, seen.a * v_far);
}
