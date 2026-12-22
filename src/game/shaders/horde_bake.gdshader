shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Paints every nightmare in every step of its gait once, see HordeSheet. What a night then does for
// each of three thousand bodies is to look at two pictures instead of computing them.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/horde_sheet.gdshaderinc"
#include "res://src/game/shaders/horde_shapes.gdshaderinc"

// 0 the hide with the distance to the edge of the body, 1 which way it bends and what glows.
uniform int page = 0;
// Pixels of the sheet for one of its units.
uniform float density = 1.0;

Creature creature(int type, vec2 p, float beat, vec2 lamp, float edge) {
	switch (type) {
		case 0:
			return mite(p, beat, edge);
		case 1:
			return skitter(p, beat, edge);
		case 2:
			return brood(p, beat, edge);
		case 3:
			return hulk(p, beat, edge);
		case 4:
			return gloom(p, beat, edge);
		case 6:
			return shade(p, beat, edge);
		case 7:
			return snuffer(p, beat, edge);
		case 8:
			return gleaner(p, beat, edge);
		case 10:
			return shieldback(p, lamp, beat, edge);
		case 11:
			return whisperer(p, beat, edge);
		case 14:
			return wisp(p, beat, edge);
	}
	return howler(p, beat, edge);
}

void fragment() {
	vec2 at = UV * SHEET;
	int type = -1;
	vec4 cells = vec4(0.0);
	for (int i = 0; i < 16; i++) {
		vec4 c = CELLS[i];
		if (c.z < 1.0) {
			continue;
		}
		float count = i == 10 ? float(SHIELD_FRAMES * SHIELD_WAYS) : float(FRAMES);
		vec2 off = (at - c.xy) / c.z;
		if (off.x >= 0.0 && off.x < c.w && off.y >= 0.0 && off.y < count / c.w) {
			type = i;
			cells = c;
		}
	}
	COLOR = page == 0 ? vec4(0.0, 0.0, 0.0, 1.0) : vec4(0.5, 0.5, 0.0, 1.0);
	if (type >= 0) {
		vec2 off = (at - cells.xy) / cells.z;
		int index = int(off.x) + int(off.y) * int(cells.w);
		vec2 p = (fract(off) - 0.5) * 2.0;
		float turn = float(index) / float(FRAMES);
		vec2 lamp = vec2(1.0, 0.0);
		if (type == 10) {
			turn = float(index % SHIELD_FRAMES) / float(SHIELD_FRAMES);
			float way = (float(index / SHIELD_FRAMES) / float(SHIELD_WAYS - 1) - 0.5) * PI;
			lamp = vec2(cos(way), sin(way));
		}
		float beat = turn * TAU / GAITS[type];
		float edge = 1.3 / (cells.z * density);
		Creature c = creature(type, p, beat, lamp, edge);
		if (page == 0) {
			vec3 skin = mix(c.skin, c.pale_color, c.pale);
			skin *= 0.72 + 0.36 * mottle(p * 8.0 + float(type) * 19.0) + 0.2 * mottle(p * 19.0 + 7.0);
			skin *= 1.0 - 0.85 * c.deep;
			COLOR = vec4(skin, clamp((c.body + DEEP) / (DEEP + FAR), 0.0, 1.0));
		} else {
			float e = edge * 1.5;
			vec2 n = vec2(
				creature(type, p + vec2(e, 0.0), beat, lamp, edge).body - creature(type, p - vec2(e, 0.0), beat, lamp, edge).body,
				creature(type, p + vec2(0.0, e), beat, lamp, edge).body - creature(type, p - vec2(0.0, e), beat, lamp, edge).body
			);
			n /= max(length(n), 0.00001);
			COLOR = vec4(n * 0.5 + 0.5, clamp(c.glow, 0.0, 1.0), 1.0);
		}
	}
}
