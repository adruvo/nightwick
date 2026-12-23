// How nightmares walk: the quad of every one of them, its gait, the light that falls on it and how
// much of it the eye should get. Shared by enemies.gdshader and bosses.gdshader. Everything about
// them comes from a texture that SwarmTexture fills, a block of rows each:
// x, y, type plus seed, hit flash, seconds slowed, turn away from the lantern, whom the quad draws.

uniform sampler2D swarm : filter_nearest, repeat_disable;
uniform int rows = 1;
uniform int count = 1;
// How much of the shroud of the moth is left.
uniform float shroud = 1.0;
// What the boss does (NightBoss.Mood: 1 circles, 2 attacks, 3 lies bare), 1 while its attack is
// announced, its health as a share, and 1 while it runs with stolen light.
uniform int boss_mood = 1;
uniform float boss_warn = 0.0;
uniform float boss_hp = 1.0;
uniform float boss_stolen = 0.0;
// How much of its body is there, how far it leans, which way it looks on the screen.
uniform float boss_form = 1.0;
uniform float boss_lean = 0.0;
uniform float boss_way = 1.0;
uniform float boss_far = 1.0;
uniform float light = 165.0;
// Reach of the light per direction as a share of light, 64 directions from east.
uniform float shape[64];
// Kindled stones: x, y, radius, strength.
uniform vec4 lamps[16];
uniform int lamp_count = 0;
// The posts: x, y. Bodies step back for them.
uniform vec3 posts[12];
uniform int post_count = 0;
// How hard a hit lights a body up, lower while flashes are off.
uniform float hit_light = 0.85;
// Where the ring of a backdraft runs now, below zero without one. It strikes everybody in the same
// tick, but a whole crowd that lights up at once is a flash: here each one is hit as the ring passes.
uniform float backdraft_at = -1.0;
uniform float time = 0.0;
// How far from the lantern the morning has burnt the night away, below zero in the night.
uniform float burn = -1.0;
uniform float far_fade = 780.0;
// The mesh is drawn three times: the crowd, the dangers over it, the bosses on top. Each pass
// folds the quads of the others away.
uniform int layer = 0;
// 0 with few nightmares around, 1 in a great horde. The small ones then take less room.
uniform float crowd = 0.0;
// 0 with a few of the great ones, 1 when they stand like a wall.
uniform float wall = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.6, 0.28);

varying flat int v_type;
varying flat float v_seed;
varying flat float v_hit;
varying flat float v_slow;
varying flat float v_lit;
varying flat float v_far;
varying flat float v_veil;
// 1 at the front of the horde and in the light, in two steps down to 0 far behind it.
varying flat float v_front;
// 1 for one that is close to the flame: the nearest danger.
varying flat float v_near;
// In a crowd in the light: 0 beside the flame, 1 at the edge of the light.
varying flat float v_deep;
// 1 where a body stands before the keeper or a post, and has to let them be seen.
varying flat float v_yields;
// How far the morning has burnt it: 0 whole, 1 ash.
varying flat float v_burnt;
// Which way is down on the screen, in the frame of the body: its shadow falls there.
varying flat vec2 v_down;
// Where the lantern is, in the frame of the body.
varying flat vec2 v_lamp;
varying flat float v_size;
varying flat float v_beat;
// Where the body is looked up: -1 to 1 over the quad, more while its ash flies.
varying vec2 v_at;

const int LAYERS[18] = int[18](0, 0, 0, 1, 1, 2, 0, 1, 1, 2, 1, 0, 2, 2, 1, 1, 2, 2);
const float SIZES[18] = float[18](
	48.0, 66.0, 92.0, 138.0, 112.0, 310.0, 96.0, 86.0, 112.0, 350.0, 108.0, 88.0, 310.0, 400.0,
	66.0, 128.0, 230.0, 380.0
);
// Seen from above and turned to the lantern. All others stand upright and walk to it.
const int FROM_ABOVE = (1 << 5) | (1 << 12);
// How many of a great horde lead it. The others are the dark mass behind them, until they come near.
const float LEADERS = 0.34;
// Width of the ring in which the morning burns a body.
const float BURNING = 210.0;

#ifdef FROM_SHEET
#include "res://src/game/shaders/horde_sheet.gdshaderinc"
// Two cells of the sheet for the two steps of the gait it is between, how far from the first and the
// size of a cell, and the colour of what glows.
varying flat vec4 v_cells;
varying flat vec2 v_step;
varying flat vec3 v_glow;
#endif

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/night_body.gdshaderinc"

bool is_boss(int type) {
	return type == 5 || type == 9 || type == 12 || type == 13 || type >= 16;
}

float light_towards(vec2 world) {
	float at = fract(atan(world.y, world.x) / 6.2831853 + 1.0) * 64.0;
	int first = int(at) % 64;
	return light * mix(shape[first], shape[(first + 1) % 64], fract(at));
}

float read(int channel, int id) {
	return texelFetch(swarm, ivec2(id & 255, (id >> 8) + channel * rows), 0).r;
}

void vertex() {
	// Backwards: who came first is drawn last, so the front of the horde covers its tail.
	int id = int(read(6, count - 1 - INSTANCE_ID) + 0.5);
	float look = read(2, id);
	int type = int(floor(look) + 0.5);
	v_type = type;
	vec2 corner = VERTEX;
	VERTEX = vec2(0.0);
	if (LAYERS[type] == layer) {
		vec2 world = vec2(read(0, id), read(1, id));
		v_seed = fract(look);
		v_hit = read(3, id);
		// Below zero: a shade that nobody can see.
		v_veil = step(v_hit, -0.5);
		v_hit = max(v_hit, 0.0);
		if (backdraft_at >= 0.0 && !is_boss(type)) {
			v_hit *= 0.2 + 0.8 * (1.0 - smoothstep(14.0, 60.0, abs(length(world) - backdraft_at)));
		}
		v_slow = step(0.0001, read(4, id));
		if (is_boss(type)) {
			v_slow = shroud;
		}
		float dist = max(length(world), 0.001);
		// The morning reaches one a little earlier than its neighbour.
		v_burnt = burn < 0.0 ? 0.0 : (burn - dist + 90.0 * (fract(v_seed * 31.7) - 0.5)) / (is_boss(type) ? BURNING * 1.6 : BURNING);
		v_burnt = clamp(v_burnt, 0.0, 1.0);
		vec2 forward = -world / dist;
		float turn = read(5, id);
		forward = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * forward;
		vec2 to_lamp = forward;
		if (type == 13) {
			// It looks at the player, upright on every side of the lantern.
			forward = vec2(0.0, 1.0);
		} else if (type == 17) {
			// A ship that comes about is seen from its bow for a moment.
			forward = vec2(boss_way < 0.0 ? -1.0 : 1.0, 0.0);
		} else if ((FROM_ABOVE & (1 << type)) == 0) {
			forward = vec2(forward.x < 0.0 ? -1.0 : 1.0, 0.0);
		}
		vec2 side = type == 13 ? vec2(-1.0, 0.0) : vec2(0.0, 1.0);
		if ((FROM_ABOVE & (1 << type)) != 0) {
			side = vec2(-forward.y, forward.x);
		}
		float size = SIZES[type];
		// No two are of one size.
		size *= is_boss(type) ? 1.0 : 0.86 + 0.3 * fract(v_seed * 17.3);
		// A struck body jumps a little, the bosses barely: the blow is felt in the shape.
		size *= 1.0 + min(v_hit, 1.0) * (is_boss(type) ? 0.05 : 0.16);
		// How far outside the light it stands, and what the eye gets of it there: all, half, little.
		float reach = light_towards(world);
		float outside = dist - reach;
		float mass = 0.0;
		v_front = 1.0;
		if (layer < 2) {
			size *= 1.0 - 0.3 * crowd;
			v_front -= 0.45 * smoothstep(46.0, 84.0, outside) + 0.55 * smoothstep(150.0, 210.0, outside);
			v_front = mix(1.0, v_front, max(crowd, wall));
			// A wall of equal bodies becomes a few that lead and a dark mass behind them.
			float many = type == 3 ? wall : crowd * 0.6;
			mass = step(LEADERS, fract(v_seed * 53.1)) * many * smoothstep(16.0, 120.0, outside);
			size *= 1.0 - 0.3 * mass;
			size *= type == 3 ? 1.0 - 0.12 * wall : 1.0;
			v_front *= 1.0 - 0.75 * mass;
		}
		// A pack on a phone, see NightSim.PACK_LOOK: one body for two or three.
		size *= v_seed > 0.9 ? 1.3 : 1.0;
		v_size = size;
		float beat = time * (1.0 - 0.5 * v_slow) + v_seed * 40.0;
		v_beat = beat;
		// Ash flies up and out of the quad of its body, so the quad grows while it burns.
		float grown = 1.0 + 0.8 * v_burnt;
		vec2 quad = corner * grown;
		v_at = quad * 2.0;
		vec2 local = quad * size;
		// The gaits: x is ahead, y down the screen. The legs move in the shapes.
		if (type == 0) {
			local.y -= 5.0 * abs(sin(beat * 7.0));
		} else if (type == 1) {
			// Skitter: darts ahead and waits.
			local.x += 8.0 * sin(beat * 6.5);
		} else if (type == 2) {
			// Brood: drags its sack in long pulls.
			local.x += 4.0 * sin(beat * 3.2);
			local.y *= 1.0 + 0.03 * sin(beat * 3.2);
		} else if (type == 3) {
			// Hulk: every step lands, the body squats wide.
			float stomp = pow(abs(cos(beat * 1.9)), 6.0);
			local *= vec2(1.0 + 0.05 * stomp, 1.0 - 0.05 * stomp);
			local.y += size * 0.02 * stomp;
		} else if (type == 5) {
			// Moth: beats its wings, heavy while wrapped, frantic when bare.
			local.y *= 0.86 + 0.14 * sin(beat * mix(9.0, 3.0, v_slow));
		} else if (type == 4 || type == 6) {
			// Gloom and shade: hover without a step.
			local += vec2(3.0 * sin(beat * 1.1), 5.0 * sin(beat * 1.7));
		} else if (type == 12) {
			// Weaver: hangs and sways, it twitches when a thread tears.
			local += vec2(3.0 * sin(beat * 2.3), 5.0 * sin(beat * 1.4));
		} else if (type == 13) {
			if (boss_mood == 3) {
				// The Night choked: it heaves at every gasp, and shudders in its last third.
				local *= 1.0 + 0.06 * night_gasp(beat);
				float last = night_last(clamp(floor((1.0 - boss_hp) * 3.0 + 0.02), 0.0, 2.0));
				local += vec2(2.5 * sin(time * 37.0), 2.0 * sin(time * 29.0)) * last;
			} else {
				// It swells like a held breath, and grows with what it drinks.
				local *= 1.0 + mix(0.12 + 0.05 * sin(beat * 9.0), 0.035 * sin(beat * 1.2), v_slow);
			}
		} else if (type == 17) {
			local.x *= mix(0.42, 1.0, abs(boss_way));
			// Smaller far out, on the same keel, see BossTraces.far_size.
			local = local * boss_far + vec2(0.0, 92.0 * (1.0 - boss_far));
		} else if (type == 14) {
			// Wisp: drifts in loose loops like a moth around a candle.
			local += vec2(3.0 * sin(beat * 4.7), 6.0 * sin(beat * 3.1));
		} else if (type == 15) {
			// Howler: a loping gait.
			local.x += 6.0 * max(sin(beat * 5.6), 0.0);
		}
		v_lamp = vec2(dot(to_lamp, forward), dot(to_lamp, side));
		// Nothing is left of what has burnt.
		VERTEX = v_burnt >= 1.0 ? vec2(0.0) : world + forward * local.x + side * local.y;
		v_down = vec2(forward.y, side.y);
		v_lit = 1.0 - smoothstep(reach - 30.0, reach + 26.0, dist);
		for (int i = 0; i < lamp_count; i++) {
			float away = length(world - lamps[i].xy);
			v_lit = max(v_lit, (1.0 - smoothstep(lamps[i].z - 20.0, lamps[i].z, away)) * lamps[i].w);
		}
		if (is_boss(type)) {
			// The stone and the ship are solid things: the light that falls on them is seen.
			v_lit = max(1.0 - v_slow, type >= 16 ? v_lit * 0.8 : 0.0);
		}
		v_far = 1.0 - smoothstep(far_fade - 140.0, far_fade, dist);
		v_front = max(v_front, v_lit);
		v_near = v_lit * (1.0 - smoothstep(0.3, 0.8, dist / max(reach, 1.0)));
		v_deep = v_lit * crowd * smoothstep(0.22, 0.8, dist / max(reach, 1.0));
		v_yields = 0.0;
		if (layer < 2) {
			v_yields = 1.0 - smoothstep(38.0, 92.0, length((world - vec2(-6.0, -22.0)) * vec2(1.0, 0.74)));
			for (int i = 0; i < post_count; i++) {
				vec2 off = world - posts[i].xy - vec2(0.0, -18.0);
				v_yields = max(v_yields, 1.0 - smoothstep(20.0, 52.0, length(off * vec2(1.0, 0.7))));
			}
		}
	}
#ifdef FROM_SHEET
	// Tables are read here: in fragment() a table is built again for every pixel.
	vec2 one;
	vec2 other;
	float part;
	step_of_gait(type, v_beat, v_lamp, one, other, part);
	v_cells = vec4(one, other) / SHEET.xyxy;
	v_step = vec2(part, CELLS[type].z);
	v_glow = GLOWS[type];
#endif
}

// What a hide looks like in the dark: ink, a cold edge of moonlight from above.
vec3 in_the_dark(vec3 skin, float rim, float up) {
	vec3 color = skin * vec3(0.34, 0.33, 0.46) + vec3(0.012, 0.01, 0.03);
	return color + vec3(0.34, 0.42, 0.78) * rim * up * 0.6 * (0.4 + skin);
}

// And in the light: its own colours, the side of the flame burns, the other one falls to violet.
vec3 in_the_light(vec3 skin, vec2 p, float rim, float bend, float to_lamp) {
	float faces = clamp(to_lamp * bend * 0.5 + 0.5, 0.0, 1.0);
	vec3 color = skin * mix(vec3(0.42, 0.34, 0.6), vec3(2.1, 1.45, 0.85), faces * faces);
	float smoulder = 0.55 + 0.45 * sin(p.x * 21.0 + p.y * 17.0 + v_beat * 9.0);
	return color + rim_color * rim * smoothstep(0.1, 0.9, to_lamp) * (0.7 + 0.5 * smoulder);
}

// A common nightmare in the light is a dark shape before the bright ground, only the edge that looks at
// the flame shines. The bosses keep their colours, see in_the_light.
vec3 against_the_light(vec3 skin, float rim, float bend, float to_lamp) {
	float faces = clamp(to_lamp * bend * 0.5 + 0.5, 0.0, 1.0);
	vec3 color = skin * mix(vec3(0.22, 0.24, 0.38), vec3(0.95, 0.74, 0.62), faces * faces * faces);
	color *= 1.0 - 0.3 * crowd;
	return color + rim_color * rim * smoothstep(0.35, 1.0, to_lamp) * 0.85;
}

// How dark the ground is under it: a pool at its feet, in the light a long one away from the flame.
float shadow_at(vec2 p, float foot) {
	vec2 ground = p - v_down * foot;
	vec2 away = -normalize(v_lamp + vec2(0.0001));
	float along = dot(ground, away);
	float across = dot(ground, vec2(-away.y, away.x));
	float cast = length(vec2(max(abs(along - 0.22) - 0.2, 0.0), across * 1.5)) - 0.12;
	float pool = length(vec2(ground.x, ground.y * 2.6)) - 0.3;
	float dark = max((1.0 - smoothstep(-0.1, 0.22, pool)) * 0.5, (1.0 - smoothstep(-0.1, 0.24, cast)) * 0.6 * v_lit);
	return dark * smoothstep(1.0, 0.86, max(abs(p.x), abs(p.y)));
}

// Lays a colour over what is there. acc is not multiplied by its alpha.
vec4 over(vec4 below, vec3 color, float a) {
	float all = a + below.a * (1.0 - a);
	return vec4(mix(below.rgb, color, a / max(all, 0.0001)), all);
}

// The morning eats a body: it chars, glowing seams run through it from the side of the flame, and
// it falls to flakes. Returns what is left of the colour that was there.
vec4 charred(vec4 seen, vec2 p, float solid) {
	float crumb = mottle(p * 6.0 + v_seed * 31.0) * 0.62 + mottle(p * 15.0 + v_seed * 11.0) * 0.2;
	crumb += 0.18 * (0.5 - 0.5 * dot(p, normalize(v_lamp + vec2(0.0001))));
	float left = crumb - v_burnt * 1.25 + 0.08;
	float keep = smoothstep(-0.02, 0.02, left);
	float hot = 1.0 - smoothstep(0.0, 0.13, left);
	vec3 color = mix(seen.rgb, vec3(0.05, 0.035, 0.045), smoothstep(0.0, 0.3, v_burnt) * 0.85);
	color = mix(color, mix(vec3(1.0, 0.34, 0.07), vec3(1.0, 0.8, 0.4), hot), hot * solid);
	return vec4(color, seen.a * keep);
}

// The net the flakes sit in, turned and shifted for every body so that no two make a pattern.
vec2 flake_cells(vec2 p) {
	return turned(p, v_seed * 40.0) * 7.5 + v_seed * 17.0 + 0.35 * sin(p.yx * 9.0);
}

// The flakes that fly off it, and the smoke that is left. was is how solid the body was where the
// flake at p comes from, see flake_from.
vec4 ash(vec4 seen, vec2 p, float was) {
	vec2 fine_p = flake_cells(p);
	float h = grain(floor(fine_p) + floor(v_seed * 97.0));
	vec2 off = fract(fine_p) - 0.5 - 0.5 * (vec2(fract(h * 13.7), fract(h * 7.3)) - 0.5);
	float size = 0.42 * fract(h * 3.1) * (1.0 - v_burnt * v_burnt) + 0.01;
	float flake = (1.0 - smoothstep(size * 0.6, size, length(off * vec2(1.0, 1.5)))) * step(0.35, fract(h * 23.0)) * was * smoothstep(0.08, 0.3, v_burnt);
	float young = smoothstep(0.75, 0.2, v_burnt + 0.4 * (h - 0.5));
	// Smoke first, the flakes fly in front of it.
	float puff = exp(-dot(p, p) * 1.5) * (0.35 + 0.9 * mottle(p * 2.6 + vec2(v_seed * 40.0, v_burnt * 3.0)));
	puff *= smoothstep(0.1, 0.45, v_burnt) * (1.0 - smoothstep(0.55, 1.0, v_burnt)) * 0.5;
	seen = over(seen, vec3(0.2, 0.17, 0.23), clamp(puff, 0.0, 1.0));
	return over(seen, mix(vec3(0.13, 0.11, 0.13), vec3(1.0, 0.5, 0.14), young), flake * 0.9);
}

// Where the flake that is at p now sat before it flew: lower, and to the side the wind comes from.
vec2 flake_from(vec2 p) {
	float h = grain(floor(flake_cells(p)) + floor(v_seed * 97.0));
	return p + vec2(0.5 * (fract(h * 5.7) - 0.5), 0.35 + 1.1 * h) * v_burnt;
}
