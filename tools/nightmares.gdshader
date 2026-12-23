shader_type canvas_item;
render_mode blend_disabled, unshaded;
// A portrait of every nightmare for the cards of the road and the tree: the same bodies as in the
// night, held still in a warm light. One cell each, in the order of EnemyTypes.
// tools\build_pictures.cmd renders them into assets\pictures.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/night_body.gdshaderinc"
#include "res://src/game/shaders/horde_shapes.gdshaderinc"
#include "res://src/game/shaders/boss_shapes.gdshaderinc"
#include "res://src/game/shaders/old_boss_shapes.gdshaderinc"

uniform vec2 cells = vec2(4.0, 5.0);

const vec2 LAMP = vec2(-0.62, -0.78);

Creature creature(int type, vec2 p, float edge) {
	switch (type) {
		case 0:
			return mite(p, 0.0, edge);
		case 1:
			return skitter(p, 0.3, edge);
		case 2:
			return brood(p, 0.3, edge);
		case 3:
			return hulk(p, 0.2, edge);
		case 4:
			return gloom(p, 0.4, edge);
		case 5:
			// Seen from above: here it looks down at the reader.
			return moth(p.yx, 0.6, 0.0, 0.0, 0.0, 0.0, edge);
		case 6:
			return shade(p, 0.5, edge);
		case 7:
			return snuffer(p, 0.2, edge);
		case 8:
			return gleaner(p, 0.2, edge);
		case 9: {
			vec2 q = p * 1.28 - vec2(0.0, 0.2);
			Creature c = stag(q, 0.3, 0.0, 0.6, 0.0, 0.0, 0.0, edge * 1.28);
			c.body /= 1.28;
			return c;
		}
		case 10:
			return shieldback(p, vec2(1.0, 0.0), 0.2, edge);
		case 11:
			return whisperer(p, 0.2, edge);
		case 12:
			return weaver(p.yx, p.x < 0.0 ? -1.0 : 1.0, 0.4, 0.0, 1, 0.0, 0.0, edge);
		case 14:
			return wisp(p, 0.4, edge);
		case 15:
			return howler(p, 0.2, edge);
		case 16:
			return fifth_stone(p, 0.3, 0.75, 0.0, 1.0, 0.1, 0.0, edge);
		case 17:
			return last_ship(p * 1.02 - vec2(0.0, 0.12), 0.3, 3.0, 0.0, 0.0, 0.0, edge);
		case 18:
		case 19:
			return Creature(1.0, 0.0, vec3(0.0), vec3(0.0), 0.0, vec3(0.0), 0.0);
	}
	vec2 q = p.yx * NIGHT_FIT;
	float gasp = night_gasp(0.4);
	float body = night_body(q, 0.4, gasp) / NIGHT_FIT;
	float light_out = max(night_light(q, body, 0.4, gasp, 0.0), night_corona(q, body, 0.4, 0.0));
	return Creature(body, light_out, night_glow_color(0.0), night_ink(q, body * NIGHT_FIT, 0.0), 0.0, vec3(0.0), 0.0);
}

void fragment() {
	vec2 at = UV * cells;
	int type = int(at.x) + int(at.y) * int(cells.x);
	vec2 p = (fract(at) - 0.5) * 2.12;
	float edge = soft;
	Creature c = creature(type, p, edge);
	float e = edge * 1.5;
	vec2 n = vec2(
		creature(type, p + vec2(e, 0.0), edge).body - creature(type, p - vec2(e, 0.0), edge).body,
		creature(type, p + vec2(0.0, e), edge).body - creature(type, p - vec2(0.0, e), edge).body
	);
	n /= max(length(n), 0.00001);
	float solid = solid_at(c.body, edge);
	float bend = smoothstep(-0.3, 0.0, c.body);
	float rim = smoothstep(-0.1, -0.01, c.body);
	float faces = clamp(dot(n, normalize(LAMP)) * bend * 0.5 + 0.5, 0.0, 1.0);
	vec3 skin = mix(c.skin, c.pale_color, c.pale) * (0.8 + 0.4 * mottle(p * 8.0 + float(type) * 19.0));
	skin *= 1.0 - 0.85 * c.deep;
	vec3 color = skin * mix(vec3(0.62, 0.56, 0.86), vec3(2.2, 1.6, 1.05), faces * faces);
	color += vec3(1.0, 0.6, 0.28) * rim * smoothstep(0.2, 0.9, dot(n, normalize(LAMP))) * 0.7;
	if (type == 13) {
		color = c.skin;
	}
	float glow = clamp(c.glow * 1.5, 0.0, 1.0);
	color = mix(color, c.glow_color * mix(1.0, 1.35, glow), glow);
	float inked = solid_at(c.body - 0.055, edge);
	color = mix(INK, color, max(solid, glow));
	COLOR = vec4(color, max(max(solid, inked), glow));
}
