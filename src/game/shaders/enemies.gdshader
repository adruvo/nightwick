shader_type canvas_item;
// Nightmares: dark bodies with cold glowing eyes. One quad per nightmare from a MultiMesh.
// Everything about them comes from a texture that SwarmTexture fills, a block of rows each:
// x, y, type plus seed, hit flash, seconds slowed, turn away from the lantern.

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
uniform float light = 165.0;
// Reach of the light per direction as a share of light, 64 directions from east.
uniform float shape[64];
// Kindled stones: x, y, radius, strength.
uniform vec4 lamps[16];
uniform int lamp_count = 0;
// How hard a hit lights a body up, lower while flashes are off.
uniform float hit_light = 0.85;
// 1 measures the bend of every body in the light twice more: no steps of pixels on it.
uniform float fine = 1.0;
uniform float time = 0.0;
uniform float dawn = 0.0;
uniform float far_fade = 780.0;
// The mesh is drawn three times: the crowd, the dangers over it, the bosses on top. Each pass
// folds the quads of the others away.
uniform int layer = 0;
// 0 with few nightmares around, 1 in a great horde. The small ones then take less room.
uniform float crowd = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.6, 0.28);

varying float v_type;
varying float v_seed;
varying float v_hit;
varying float v_slow;
varying float v_lit;
varying float v_far;
varying float v_veil;
// 1 at the front of the horde and in the light, less far behind it.
varying float v_front;
// Which way is down on the screen, in the frame of the body: its shadow falls there.
varying vec2 v_down;
// Where the lantern is, in the frame of the body.
varying vec2 v_lamp;
varying float v_size;

const int LAYERS[16] = int[16](0, 0, 0, 1, 1, 2, 0, 1, 1, 2, 1, 0, 2, 2, 1, 1);
// What is left of a nightmare far behind the front, per layer.
const float BEHIND[3] = float[3](0.4, 0.55, 1.0);
const float SIZES[16] = float[16](
	48.0, 66.0, 92.0, 138.0, 112.0, 310.0, 96.0, 86.0, 112.0, 350.0, 108.0, 88.0, 310.0, 400.0,
	66.0, 128.0
);
// Seen from above and turned to the lantern. All others stand upright and walk to it.
const int FROM_ABOVE = (1 << 5) | (1 << 12);

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"
#include "res://src/game/shaders/night_body.gdshaderinc"
#include "res://src/game/shaders/horde_shapes.gdshaderinc"

bool is_boss(int type) {
	return type == 5 || type == 9 || type == 12 || type == 13;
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
	int id = count - 1 - INSTANCE_ID;
	float look = read(2, id);
	v_type = floor(look);
	int type = int(v_type + 0.5);
	if (LAYERS[type] != layer) {
		VERTEX = vec2(0.0);
	} else {
		vec2 world = vec2(read(0, id), read(1, id));
		v_seed = fract(look);
		v_hit = read(3, id);
		// Below zero: a shade that nobody can see.
		v_veil = step(v_hit, -0.5);
		v_hit = max(v_hit, 0.0);
		v_slow = step(0.0001, read(4, id));
		if (is_boss(type)) {
			v_slow = shroud;
		}
		float dist = max(length(world), 0.001);
		vec2 forward = -world / dist;
		float turn = read(5, id);
		forward = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * forward;
		vec2 to_lamp = forward;
		if (type == 13) {
			// It looks at the player, upright on every side of the lantern.
			forward = vec2(0.0, 1.0);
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
		if (layer == 0) {
			size *= 1.0 - 0.3 * crowd;
		} else if (layer == 1) {
			size *= 1.0 - 0.3 * crowd;
		}
		// A pack on a phone, see NightSim.PACK_LOOK: one body for two or three.
		size *= v_seed > 0.9 ? 1.3 : 1.0;
		v_size = size;
		float beat = time * (1.0 - 0.5 * v_slow) + v_seed * 40.0;
		vec2 local = VERTEX * size;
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
		} else if (type == 14) {
			// Wisp: drifts in loose loops like a moth around a candle.
			local += vec2(3.0 * sin(beat * 4.7), 6.0 * sin(beat * 3.1));
		} else if (type == 15) {
			// Howler: a loping gait.
			local.x += 6.0 * max(sin(beat * 4.0), 0.0);
		}
		v_lamp = vec2(dot(to_lamp, forward), dot(to_lamp, side));
		VERTEX = world + forward * local.x + side * local.y;
		v_down = vec2(forward.y, side.y);
		float reach = light_towards(world);
		v_lit = 1.0 - smoothstep(reach - 30.0, reach + 26.0, dist);
		for (int i = 0; i < lamp_count; i++) {
			float away = length(world - lamps[i].xy);
			v_lit = max(v_lit, (1.0 - smoothstep(lamps[i].z - 20.0, lamps[i].z, away)) * lamps[i].w);
		}
		if (is_boss(type)) {
			v_lit = 1.0 - v_slow;
		}
		v_far = 1.0 - smoothstep(far_fade - 140.0, far_fade, dist);
		float behind = smoothstep(50.0, 230.0, dist - reach) * crowd * (1.0 - v_lit);
		v_front = mix(1.0, BEHIND[layer], behind);
	}
}

// Thirds of its health a boss has lost, 0 to 2: each one opens another glowing crack in it.
float lost_thirds() {
	return clamp(floor((1.0 - boss_hp) * 3.0 + 0.02), 0.0, 2.0);
}

// The body of a kind at p, its distance in units of the quad.
Creature creature(int type, vec2 p, float beat, float edge) {
	float lost = lost_thirds();
	float attack = boss_mood == 2 ? 1.0 : 0.0;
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
		case 5:
			return moth(p, beat, v_slow, attack, boss_warn, lost, edge);
		case 6:
			return shade(p, beat, edge);
		case 7:
			return snuffer(p, beat, edge);
		case 8:
			return gleaner(p, beat, edge);
		case 9: {
			// Its crown reaches far over its back: it is drawn smaller in its quad.
			vec2 q = p * 1.28 - vec2(0.0, 0.2);
			Creature c = stag(q, beat, v_slow, boss_stolen, max(boss_warn, attack), attack, lost, edge * 1.28);
			c.body /= 1.28;
			return c;
		}
		case 10:
			return shieldback(p, normalize(v_lamp + vec2(0.0001)), beat, edge);
		case 11:
			return whisperer(p, beat, edge);
		case 12:
			return weaver(p, p.y < 0.0 ? -1.0 : 1.0, beat, v_slow, boss_mood, boss_warn, lost, edge);
		case 14:
			return wisp(p, beat, edge);
		case 15:
			return howler(p, beat, edge);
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
	// The quad of a mesh has its top at UV.y 0 and y 0.5.
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	int type = int(v_type + 0.5);
	bool boss = is_boss(type);
	bool choked = type == 13 && boss_mood == 3;
	float beat = time * (1.0 - 0.5 * v_slow) + v_seed * 40.0;
	float edge = max(length(dFdx(p)), 0.004) * 0.8;
	Creature c = creature(type, p, beat, edge);
	float body = c.body;
	float solid = solid_at(body, edge);
	float unit = 2.0 / max(v_size, 1.0);
	float far = float(layer == 0);
	// How the shape bends: from the middle to the edge, and which way the edge looks.
	vec2 n = facing(body, p);
	// Derivatives of the screen come in blocks of pixels, so what stands in the light and every
	// boss is measured twice more, where there is a body at all. The small ones of a great horde
	// do without.
	bool close_look = boss || (fine > 0.5 && v_lit > 0.02 && (layer == 1 || crowd < 0.5));
	if (close_look && body > -0.32 && body < edge * 2.0) {
		float e = edge * 1.2;
		n.x = creature(type, p + vec2(e, 0.0), beat, edge).body - body;
		n.y = creature(type, p + vec2(0.0, e), beat, edge).body - body;
		n /= max(length(n), 0.00001);
	}
	float bend = smoothstep(-0.3, 0.0, body);
	float rim = smoothstep(-7.0 * unit, -0.5 * unit, body);
	float to_lamp = dot(n, normalize(v_lamp + vec2(0.0001)));
	float up = max(-dot(n, v_down), 0.0);
	vec3 skin = mix(c.skin, c.pale_color, c.pale);
	// No two of a kind have the same hide: rust, moss and slate walk side by side.
	float hide = fract(v_seed * 29.7);
	vec3 hue = mix(vec3(0.8, 0.94, 1.3), vec3(1.3, 0.98, 0.78), smoothstep(0.2, 0.8, hide));
	skin *= boss ? vec3(1.0) : hue * (0.8 + 0.5 * fract(v_seed * 11.3));
	skin *= 0.8 + 0.4 * mottle(p * 8.0 + v_seed * 19.0);
	// Darker towards the ground they stand on.
	skin *= 1.14 - 0.5 * smoothstep(-0.5, 0.85, dot(p, v_down));
	skin *= 1.0 - 0.85 * c.deep;
	// In the dark: ink, a cold edge of moonlight from above, a breath of its own colour.
	vec3 night_look = skin * vec3(0.34, 0.33, 0.46) + vec3(0.012, 0.01, 0.03);
	night_look += vec3(0.34, 0.42, 0.78) * rim * up * 0.6 * (0.4 + skin);
	night_look += c.glow_color * rim * 0.16 * v_front;
	night_look *= mix(vec3(0.55, 0.55, 0.7), vec3(1.0), v_front);
	// In the light: its own colours, the side of the flame burns, the other one falls to violet.
	float faces = clamp(to_lamp * bend * 0.5 + 0.5, 0.0, 1.0);
	vec3 day_look = skin * mix(vec3(0.42, 0.34, 0.6), vec3(2.1, 1.45, 0.85), faces * faces);
	float smoulder = 0.55 + 0.45 * sin(p.x * 21.0 + p.y * 17.0 + beat * 9.0);
	day_look += rim_color * rim * smoothstep(0.1, 0.9, to_lamp) * (0.7 + 0.5 * smoulder);
	float lit = v_lit;
	if (boss) {
		// The bosses are seen in the dark as well, they are what the night is about.
		night_look = skin * vec3(0.62, 0.64, 0.86) + vec3(0.3, 0.38, 0.7) * rim * up * 0.7;
		lit = type == 9 ? max(v_lit, boss_stolen) : v_lit;
	}
	vec3 color = mix(night_look, day_look, lit);
	if (choked) {
		color = c.skin;
	}
	if (!boss) {
		color = mix(color, vec3(0.42, 0.62, 0.95), v_slow * 0.16);
	}
	// A hit lights the inside up and leaves the edge, so a struck crowd is not one white blot.
	float struck = clamp(v_hit, 0.0, 1.0) * hit_light * (1.0 - 0.6 * rim * (1.0 - far));
	struck *= 0.62 * (1.0 - 0.6 * crowd);
	vec3 heat = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.93, 0.8), clamp(v_hit * 1.3, 0.0, 1.0));
	color = mix(color, heat, struck * (boss ? 0.35 : 0.9));
	float blink = boss || type == 2 || type == 8 ? 1.0 : step(0.06, fract(time * 0.23 + v_seed * 7.0));
	float glow = clamp(c.glow * blink * 1.5, 0.0, 1.0);
	glow *= mix(0.5, 1.0, v_front);
	color = mix(color, c.glow_color * mix(1.0, 1.45, glow), glow);

	// An ink line around everything, the dangers have a thin line of their own colour outside it.
	float line = (layer == 0 ? 1.7 : (boss ? 3.2 : 2.6)) * unit;
	float inked = solid_at(body - line, edge) * (choked ? 0.0 : 1.0);
	float alpha = solid * mix(0.96, 1.0, lit);
	float under = inked * mix(0.7, 1.0, max(lit, v_front));
	vec3 under_color = INK;
	if (layer == 1) {
		float seam = solid_at(body - line - 1.5 * unit, edge) * (1.0 - inked);
		under_color = mix(under_color, c.glow_color, seam);
		under = max(under, seam * mix(0.62, 0.8, lit) * v_front);
	}
	// Light that leaves the body: a soft halo of eyes and coals.
	color = mix(under_color, color, solid);
	alpha = max(alpha, under);
	float spill = glow * (1.0 - solid);
	color = mix(color, c.glow_color * 1.3, spill);
	alpha = max(alpha, spill);

	// A shadow under every body, and in the light a long one that falls away from the flame.
	vec2 ground = p - v_down * ((FROM_ABOVE & (1 << type)) != 0 || type == 13 ? 0.2 : 0.76);
	vec2 away = -normalize(v_lamp + vec2(0.0001));
	float along = dot(ground, away);
	float across = dot(ground, vec2(-away.y, away.x));
	float cast = length(vec2(max(abs(along - 0.22) - 0.2, 0.0), across * 1.5)) - 0.12;
	float pool = length(vec2(ground.x, ground.y * 2.6)) - 0.3;
	float shadow = max((1.0 - smoothstep(-0.1, 0.22, pool)) * 0.5, (1.0 - smoothstep(-0.1, 0.24, cast)) * 0.6 * v_lit);
	shadow *= mix(1.0, 0.5, crowd * far) * v_front;
	shadow *= smoothstep(1.0, 0.86, max(abs(p.x), abs(p.y)));
	if (type == 13) {
		shadow *= 0.4;
	}
	color = mix(vec3(0.012, 0.006, 0.02), color, alpha / max(alpha + shadow * (1.0 - alpha), 0.0001));
	alpha = alpha + shadow * (1.0 - alpha);

	if (type == 13 && !choked) {
		// A haze without an edge until it chokes and has to take a body.
		float haze = 1.0 - smoothstep(0.4, 1.0, length(p));
		haze *= 0.6 + 0.4 * mottle(p * 3.0 + vec2(time * 0.3, -time * 0.2));
		color = mix(vec3(0.1, 0.07, 0.2), color, alpha);
		alpha = max(alpha, haze * 0.75);
	}
	if (type == 6) {
		// Unseen it is only a dent in the light: the outline and a hint of the eyes.
		float ghost = solid * 0.16 + rim * solid * 0.25 + glow * 0.35;
		alpha = mix(alpha, ghost, v_veil);
	}
	if (type == 5) {
		// The shroud: rags of dust that hang over the wings and thin out as it burns.
		float rag = sin(p.x * 7.0 + beat * 1.1 + sin(p.y * 5.0 - beat * 0.7) * 1.6);
		rag = rag * 0.5 + 0.5 * sin(length(p) * 13.0 - beat * 1.6);
		float veil = smoothstep(0.98, 0.35, length(p)) * smoothstep(-0.5, 0.7, rag) * v_slow;
		color = mix(color, vec3(0.24, 0.2, 0.46) + 0.14 * rag, veil * 0.6);
		alpha = max(alpha, veil * 0.75);
	}
	// Dawn eats them from the edges, with a glowing seam.
	if (dawn > 0.001) {
		float left = smoothstep(dawn * 1.3 - 0.3, dawn * 1.3, 0.25 + 0.75 * fract(v_seed * 13.0));
		float crumb = mottle(p * 6.0 + v_seed * 31.0) * 0.8 + 0.2 * (0.5 + 0.5 * p.y);
		float keep = smoothstep(1.0 - left - 0.04, 1.0 - left + 0.04, crumb);
		float seam_at = (1.0 - smoothstep(0.0, 0.16, crumb - (1.0 - left))) * (1.0 - left);
		color = mix(color, vec3(1.0, 0.62, 0.22) * 1.4, seam_at * solid);
		alpha *= keep * smoothstep(0.0, 0.05, left);
	}
	COLOR = vec4(color, alpha * v_far * (layer == 0 ? mix(0.7, 1.0, v_front) : 1.0));
}
