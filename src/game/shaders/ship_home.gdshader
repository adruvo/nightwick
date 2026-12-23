shader_type canvas_item;
render_mode unshaded;
// The Last Ship on its way home, see ShipHome: the body of the fight heals and catches the morning.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/night_body.gdshaderinc"
#include "res://src/game/shaders/horde_shapes.gdshaderinc"
#include "res://src/game/shaders/boss_shapes.gdshaderinc"
#include "res://src/game/shaders/old_boss_shapes.gdshaderinc"

uniform float time = 0.0;
// 0 as it lay on the rocks, 1 healed.
uniform float whole = 0.0;
uniform float shown = 1.0;
// 1 sails to the right, -1 to the left.
uniform float way = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.x *= way;
	float edge = max(length(dFdx(p)), 0.004) * 0.8;
	Creature c = last_ship(p, time + 2.0, 5.0, 1.0 - whole, whole, 0.0, edge);
	float solid = solid_at(c.body, edge);
	vec2 n = facing(c.body, p);
	float bend = smoothstep(-0.3, 0.0, c.body);
	float rim = smoothstep(-0.05, -0.004, c.body);
	// The morning stands ahead of it.
	float faces = clamp(dot(n, normalize(vec2(1.0, -0.35))) * bend * 0.5 + 0.5, 0.0, 1.0);
	vec3 skin = mix(c.skin, c.pale_color, c.pale) * (0.86 + 0.28 * mottle(p * 8.0));
	skin *= 1.0 - 0.8 * c.deep;
	vec3 color = skin * mix(vec3(0.6, 0.46, 0.62), vec3(1.75, 1.35, 0.95), faces * faces);
	color += vec3(1.0, 0.68, 0.36) * rim * smoothstep(0.1, 0.9, faces) * 0.5;
	float glow = clamp(c.glow * 1.5, 0.0, 1.0);
	color = mix(color, c.glow_color * mix(1.0, 1.4, glow), glow);
	float inked = solid_at(c.body - 0.018, edge) * 0.85;
	color = mix(mix(INK, c.glow_color * 1.2, glow), color, solid);
	COLOR = vec4(color, max(max(solid, inked), glow * (1.0 - solid)) * shown);
}
