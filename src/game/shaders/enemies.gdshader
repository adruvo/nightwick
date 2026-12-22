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

const int LAYERS[16] = int[16](0, 0, 0, 1, 1, 2, 0, 1, 1, 2, 1, 0, 2, 2, 1, 1);
// What is left of a nightmare far behind the front, per layer.
const float BEHIND[3] = float[3](0.4, 0.55, 1.0);
const float SIZES[16] = float[16](
	46.0, 64.0, 78.0, 128.0, 96.0, 300.0, 72.0, 66.0, 104.0, 300.0, 96.0, 58.0, 300.0, 380.0,
	62.0, 108.0
);

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/night_body.gdshaderinc"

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
		if (type == 13 && boss_mood == 3) {
			// The mask it has to take looks at the player, upright on every side of the lantern.
			forward = vec2(0.0, 1.0);
		}
		vec2 side = vec2(-forward.y, forward.x);
		float size = SIZES[type];
		// A struck body jumps a little, the bosses barely: the blow is felt in the shape.
		size *= 1.0 + min(v_hit, 1.0) * (is_boss(type) ? 0.05 : 0.18);
		if (layer == 0) {
			size *= 1.0 - 0.3 * crowd;
		} else if (layer == 1) {
			size *= 1.0 - 0.42 * crowd;
		}
		// A pack on a phone, see NightSim.PACK_LOOK: one body for two or three.
		size *= v_seed > 0.9 ? 1.3 : 1.0;
		float beat = time * (1.0 - 0.5 * v_slow) + v_seed * 40.0;
		vec2 local = VERTEX * size;
		if (type == 0) {
			// Mite: small quick hops.
			float hop = abs(sin(beat * 7.0));
			local *= 0.92 + 0.14 * hop;
			local.x += hop * 3.0;
		} else if (type == 1) {
			// Skitter: darts from side to side and stretches into every dart.
			float dart = sin(beat * 6.5);
			float lean = cos(beat * 6.5) * 0.45;
			local = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * local;
			local.y += dart * 11.0;
		} else if (type == 2) {
			// Brood: a heavy sack that swells and sags.
			float swell = 0.08 * sin(beat * 3.2);
			local *= vec2(1.0 - swell, 1.0 + swell);
		} else if (type == 3) {
			// Hulk: rocks from one arm to the other, a step at a time.
			float rock = 0.16 * sin(beat * 1.9);
			local = mat2(vec2(cos(rock), sin(rock)), vec2(-sin(rock), cos(rock))) * local;
			// Every step lands: the body squats wide and pushes on.
			float stomp = pow(abs(cos(beat * 1.9)), 6.0);
			local *= vec2(1.0 - 0.07 * stomp, 1.0 + 0.09 * stomp);
			local.x += 3.0 * abs(cos(beat * 1.9));
		} else if (type == 5) {
			// Moth: beats its wings, heavy while wrapped, frantic when bare.
			float wing = sin(beat * mix(9.0, 3.0, v_slow));
			local.y *= 0.86 + 0.14 * wing;
		} else if (type == 6) {
			// Shade: slides without a step, its cloak billows.
			local.y *= 1.0 + 0.1 * sin(beat * 2.7);
			local.y += 5.0 * sin(beat * 1.7);
		} else if (type == 7) {
			// Snuffer: hurried steps, nodding its long cap.
			float nod = 0.14 * sin(beat * 9.0);
			local = mat2(vec2(cos(nod), sin(nod)), vec2(-sin(nod), cos(nod))) * local;
			local.x += 3.0 * abs(sin(beat * 9.0));
		} else if (type == 8) {
			// Gleaner: waddles under its full belly.
			float sway = 0.12 * sin(beat * 2.6);
			local = mat2(vec2(cos(sway), sin(sway)), vec2(-sin(sway), cos(sway))) * local;
			local *= 1.0 + 0.04 * sin(beat * 5.2);
		} else if (type == 9) {
			// Stag: a slow heavy gait, nervous once there is light in it.
			float gait = sin(beat * mix(7.0, 2.2, v_slow));
			local.x += 4.0 * gait;
			local.y *= 1.0 + 0.02 * gait;
		} else if (type == 10) {
			// Shieldback: leans into its shield, a heavy push with every step.
			float push = sin(beat * 3.4);
			local.x += 4.0 * max(push, 0.0);
			local.y += 2.0 * cos(beat * 3.4);
		} else if (type == 11) {
			// Whisperer: trembles in place, upright and thin.
			local.y += 2.5 * sin(beat * 23.0);
			local *= 1.0 + 0.05 * sin(beat * 5.0);
		} else if (type == 12) {
			// Weaver: hangs and sways, it twitches when a thread tears.
			local.y += 5.0 * sin(beat * 1.4);
			local.x += 3.0 * sin(beat * 2.3);
		} else if (type == 13) {
			if (boss_mood == 3) {
				// The Night choked: it heaves at every gasp, and shudders in its last third.
				local *= 1.0 + 0.06 * night_gasp(beat);
				float last = night_last(clamp(floor((1.0 - boss_hp) * 3.0 + 0.02), 0.0, 2.0));
				local += vec2(2.5 * sin(time * 37.0), 2.0 * sin(time * 29.0)) * last;
			} else {
				// Without a body it swells like a held breath.
				local *= 1.0 + mix(0.07 * sin(beat * 9.0), 0.04 * sin(beat * 1.2), v_slow);
			}
		} else if (type == 14) {
			// Wisp: drifts in loose loops like a moth around a candle.
			local.y += 6.0 * sin(beat * 3.1);
			local.x += 3.0 * sin(beat * 4.7);
			local *= 1.0 + 0.08 * sin(beat * 9.0);
		} else if (type == 15) {
			// Howler: a loping gait, the head thrown up at every second stride.
			float lope = sin(beat * 4.0);
			local.x += 5.0 * max(lope, 0.0);
			local.y *= 1.0 + 0.04 * cos(beat * 4.0);
		} else {
			// Gloom: hovers, opening and closing like a jellyfish.
			local *= 1.0 + 0.1 * sin(beat * 2.1);
		}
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

// Glowing cracks inside a body, one per lost third.
float cracks(vec2 p, float body) {
	float lost = lost_thirds();
	float glow = 0.0;
	for (int i = 0; i < 2; i++) {
		float on = step(float(i) + 0.5, lost);
		vec2 way = turned(vec2(0.0, 1.0), 0.6 + float(i) * 1.9);
		vec2 off = p - vec2(-0.1 + 0.18 * float(i), 0.05 - 0.12 * float(i));
		float jag = 0.035 * sin(dot(off, way) * 23.0 + float(i) * 3.0) + 0.02 * sin(dot(off, way) * 51.0);
		float gap = abs(dot(off, vec2(-way.y, way.x)) + jag);
		float reach = 1.0 - smoothstep(0.35, 0.6, abs(dot(off, way)));
		glow = max(glow, on * (1.0 - smoothstep(0.008, 0.03, gap)) * reach);
	}
	return glow * (1.0 - smoothstep(-0.05, -0.015, body));
}

void fragment() {
	// p.x points at the lantern (down the screen for the choked Night).
	vec2 p = (UV - 0.5) * 2.0;
	int type = int(v_type + 0.5);
	float beat = time * (1.0 - 0.5 * v_slow) + v_seed * 40.0;
	// Mirrored half for paired limbs, flip tells the halves apart so they do not move as one.
	float flip = p.y < 0.0 ? -1.0 : 1.0;
	vec2 half_p = vec2(p.x, abs(p.y));
	float body = 1.0;
	float eyes = 0.0;
	vec3 eye_color = vec3(0.36, 0.94, 1.0);
	float blink = step(0.06, fract(time * 0.23 + v_seed * 7.0));
	if (type == 0) {
		// Mite: a round bug on six kicking legs, two round eyes.
		body = circle(p, vec2(0.02, 0.0), 0.36);
		for (int leg = 0; leg < 3; leg++) {
			float l = float(leg) - 1.0;
			float kick = 0.16 * sin(beat * 14.0 + l * 2.1 + flip * 1.57);
			vec2 knee = vec2(l * 0.3 + kick * 0.5, 0.55);
			vec2 foot = vec2(l * 0.42 + kick - 0.08, 0.86);
			body = min(body, limb(half_p, vec2(l * 0.16, 0.2), knee, 0.075));
			body = min(body, limb(half_p, knee, foot, 0.06));
		}
		eyes = eye(half_p, vec2(0.2, 0.15), 0.15);
	} else if (type == 1) {
		// Skitter: a lean hunting bug, a plated thorax and a head with two hooked mandibles,
		// six quick legs and a tail that whips behind it with a sting at the end. One slit eye.
		float whip = 0.12 * sin(beat * 13.0 + p.x * 4.0) * smoothstep(0.0, -0.9, p.x);
		body = oval(p, vec2(0.02, 0.0), vec2(0.36, 0.23));
		body = smin(body, circle(p, vec2(0.4, 0.0), 0.17), 0.07);
		body = smin(body, limb(vec2(p.x, p.y - whip), vec2(-0.2, 0.0), vec2(-0.9, 0.0), 0.17), 0.08);
		body = min(body, circle(vec2(p.x, p.y - whip), vec2(-0.9, 0.0), 0.07));
		float snap = 0.05 * sin(beat * 9.0);
		body = min(body, limb(half_p, vec2(0.48, 0.08), vec2(0.7, 0.2 + snap), 0.06));
		body = min(body, limb(half_p, vec2(0.7, 0.2 + snap), vec2(0.82, 0.07), 0.045));
		for (int leg = 0; leg < 3; leg++) {
			float l = float(leg) - 1.0;
			float kick = 0.14 * sin(beat * 16.0 + l * 2.1 + flip * 1.57);
			vec2 knee = vec2(l * 0.24 + kick * 0.5, 0.42);
			body = min(body, limb(half_p, vec2(l * 0.14, 0.12), knee, 0.065));
			body = min(body, limb(half_p, knee, vec2(l * 0.34 + kick - 0.1, 0.66), 0.05));
		}
		eyes = 1.0 - smoothstep(0.04, 0.1, length(vec2((p.x - 0.44) * 1.4, p.y * 0.7)));
		// A pale stripe down the back, so the quick body reads even at its smallest.
		eyes = max(eyes, 0.5 * (1.0 - smoothstep(0.02, 0.05, abs(p.y))) * step(-0.3, p.x) * step(p.x, 0.28));
		eye_color = vec3(0.42, 1.0, 0.72);
		blink = 1.0;
	} else if (type == 2) {
		// Brood: a swollen sack with its young glowing inside, dragging itself on two hooks.
		float lumps = 0.05 * sin(atan(p.y, p.x + 0.18) * 6.0 + beat);
		body = circle(p, vec2(-0.18, 0.0), 0.56) + lumps;
		body = smin(body, circle(p, vec2(0.42, 0.0), 0.2), 0.16);
		float pull = 0.1 * sin(beat * 3.2 + flip * 1.57);
		body = min(body, limb(half_p, vec2(0.3, 0.2), vec2(0.5 + pull, 0.56), 0.08));
		body = min(body, limb(half_p, vec2(0.5 + pull, 0.56), vec2(0.82 + pull, 0.4), 0.07));
		for (int egg = 0; egg < 3; egg++) {
			float turn = float(egg) * 2.094 + 0.5 + 0.25 * sin(beat * 1.3);
			vec2 at = vec2(-0.2, 0.0) + vec2(cos(turn), sin(turn)) * 0.27;
			float throb = 0.75 + 0.25 * sin(beat * 4.0 + float(egg) * 2.0);
			eyes = max(eyes, eye(p, at, 0.2) * throb);
		}
		eyes = max(eyes, eye(p, vec2(0.5, 0.0), 0.08));
		eye_color = vec3(1.0, 0.42, 0.86);
		blink = 1.0;
	} else if (type == 3) {
		// Hulk: shoulders like a wall, horns and two fists that take turns, one wide eye.
		body = smin(circle(p, vec2(-0.24, 0.0), 0.46), circle(half_p, vec2(-0.12, 0.5), 0.3), 0.14);
		body = smin(body, circle(p, vec2(0.16, 0.0), 0.27), 0.1);
		// Three plates on the back.
		body = min(body, limb(half_p, vec2(-0.45, 0.28), vec2(-0.86, 0.42), 0.16));
		body = min(body, limb(p, vec2(-0.5, 0.0), vec2(-0.9, 0.0), 0.17));
		float step_out = 0.2 * sin(beat * 1.9) * flip;
		vec2 fist = vec2(0.46 + step_out, 0.62);
		body = min(body, limb(half_p, vec2(-0.08, 0.62), fist, 0.2));
		body = min(body, circle(half_p, fist, 0.2));
		body = min(body, limb(half_p, vec2(0.28, 0.18), vec2(0.66, 0.34), 0.1));
		float lid = length(vec2((p.x - 0.22) * 2.4, p.y * 1.1));
		eyes = (1.0 - smoothstep(0.1, 0.2, lid)) * smoothstep(0.012, 0.04, abs(p.y));
		eye_color = vec3(1.0, 0.95, 0.85);
	} else if (type == 5) {
		// Shroudmoth: a death's-head moth. Wrapped it folds its wings back into a narrow dart;
		// stripped by the flare it throws them wide open and two great eyes stare from them. In
		// a dive it sweeps them back like a falling blade.
		float open = 1.0 - v_slow;
		float dive = boss_mood == 2 ? 1.0 : 0.0;
		float sweep = max(mix(1.05, 0.0, open), max(dive * 1.2, boss_warn * 0.45));
		sweep += 0.05 * sin(beat * mix(3.0, 9.0, open)) * (1.0 - dive);
		vec2 shoulder = vec2(0.1, 0.07);
		vec2 w = turned(half_p - shoulder, -sweep);
		float scallop = 0.025 * sin(atan(w.y, w.x - 0.1) * 15.0);
		float fore = oval(w, vec2(0.07 + 0.12 * w.y, 0.42), vec2(0.27 - 0.1 * clamp(w.y, 0.0, 0.9), 0.46));
		fore += scallop;
		vec2 h = turned(half_p - vec2(0.0, 0.05), -sweep * 0.7);
		float hind = oval(h, vec2(-0.22, 0.27), vec2(0.24, 0.27)) + scallop;
		// Every lost third tears a notch out of each forewing.
		float lost = lost_thirds();
		fore = max(fore, -(circle(w, vec2(0.24, 0.62), 0.09) + 10.0 * step(lost, 0.5)));
		fore = max(fore, -(circle(w, vec2(-0.12, 0.74), 0.08) + 10.0 * step(lost, 1.5)));
		body = smin(fore, hind, 0.04);
		// A furred thorax, a long ringed abdomen, a small head and feathered horns.
		body = min(body, circle(p, vec2(0.12, 0.0), 0.17));
		float rings = 0.012 * sin(p.x * 38.0);
		body = smin(body, oval(p, vec2(-0.32, 0.0), vec2(0.36, 0.13)) + rings, 0.05);
		body = smin(body, circle(p, vec2(0.33, 0.0), 0.1), 0.04);
		vec2 horn_at = half_p - vec2(0.38, 0.05);
		body = min(body, limb(half_p, vec2(0.38, 0.05), vec2(0.66, 0.3), 0.035));
		float feather = abs(fract(dot(horn_at, vec2(0.66, 0.74)) * 16.0) - 0.5);
		body = min(body, max(limb(half_p, vec2(0.4, 0.07), vec2(0.64, 0.28), 0.08), feather * 0.2 - 0.02));
		eyes = eye(half_p, vec2(0.37, 0.05), 0.05);
		// The eye spots on the forewings: a ring and a pupil, wide open when it is bare.
		float spot = length(w - vec2(0.06, 0.48));
		float stare = mix(0.45, 1.0, open);
		eyes = max(eyes, exp(-pow((spot - 0.12) / 0.03, 2.0)) * 0.9 * stare);
		eyes = max(eyes, (1.0 - smoothstep(0.03, 0.07, spot)) * stare);
		float spot_low = length(h - vec2(-0.26, 0.3));
		eyes = max(eyes, exp(-pow((spot_low - 0.08) / 0.025, 2.0)) * 0.6 * stare);
		eyes = max(eyes, cracks(p, body));
		// Violet while it is wrapped, burning amber once the flare has stripped it, red in a dive.
		eye_color = mix(vec3(1.0, 0.62, 0.2), vec3(0.6, 0.5, 1.0), smoothstep(0.0, 0.35, v_slow));
		eye_color = mix(eye_color, vec3(1.0, 0.3, 0.22), max(dive, boss_warn) * 0.7);
		blink = 1.0;
	} else if (type == 6) {
		// Shade: a hooded cloak that tears into strips behind it, two narrow slits.
		float torn = 0.12 * sin(p.y * 17.0 + beat * 2.4) * smoothstep(0.2, -0.8, p.x);
		float cloak = length(vec2(min(p.x - 0.1, 0.0) * 0.62 + max(p.x - 0.1, 0.0) * 1.25, p.y * 1.5));
		body = cloak - 0.56 + torn;
		body = min(body, limb(half_p, vec2(-0.1, 0.2), vec2(0.42, 0.62), 0.09));
		for (int finger = 0; finger < 3; finger++) {
			float spread = float(finger) * 0.15;
			body = min(body, limb(half_p, vec2(0.4, 0.6), vec2(0.72 - spread * 0.4, 0.5 + spread), 0.035));
		}
		vec2 slit = half_p - vec2(0.34, 0.12);
		eyes = 1.0 - smoothstep(0.02, 0.085, length(vec2(slit.x + slit.y * 0.5, slit.y * 0.55)));
		eye_color = vec3(0.75, 0.9, 1.0);
	} else if (type == 7) {
		// Snuffer: a bent little thief under a tall cap, with the long hook of a candle snuffer.
		float cap = max(abs(p.y) - 0.34 * (0.62 - p.x) * 0.72, max(p.x - 0.5, -0.42 - p.x));
		body = smin(cap, circle(p, vec2(-0.36, 0.0), 0.3), 0.08);
		float steps = 0.16 * sin(beat * 9.0 + flip * 1.57);
		body = min(body, limb(half_p, vec2(-0.4, 0.2), vec2(-0.5 + steps, 0.6), 0.07));
		body = min(body, limb(p, vec2(-0.2, 0.3), vec2(0.66, 0.56), 0.055));
		body = min(body, max(abs(p.y - 0.56) - 0.16 * (p.x - 0.45) * 2.2, max(p.x - 0.86, 0.5 - p.x)));
		eyes = eye(half_p, vec2(-0.16, 0.1), 0.085);
		eye_color = vec3(0.86, 1.0, 0.3);
	} else if (type == 8) {
		// Gleaner: a toad with a wide mouth, what it swallowed glows through its belly.
		body = length(p * vec2(1.0, 0.86) - vec2(-0.16, 0.0)) - 0.56 - 0.03 * sin(beat * 5.2);
		body = smin(body, length((p - vec2(0.36, 0.0)) * vec2(1.35, 0.8)) - 0.38, 0.1);
		float reach_out = 0.1 * sin(beat * 2.6 + flip * 1.57);
		body = min(body, limb(half_p, vec2(0.2, 0.42), vec2(0.6 + reach_out, 0.78), 0.11));
		body = min(body, limb(half_p, vec2(-0.5, 0.4), vec2(-0.78 - reach_out, 0.74), 0.13));
		body = min(body, circle(half_p, vec2(0.42, 0.3), 0.13));
		eyes = eye(half_p, vec2(0.45, 0.3), 0.1);
		float jaw = abs(length(p - vec2(0.2, 0.0)) - 0.5);
		eyes = max(eyes, (1.0 - smoothstep(0.012, 0.035, jaw)) * smoothstep(0.42, 0.5, p.x));
		for (int coal = 0; coal < 5; coal++) {
			float at_turn = float(coal) * 1.257 + beat * 0.25;
			vec2 at = vec2(-0.2, 0.0) + vec2(cos(at_turn), sin(at_turn)) * (0.2 + 0.08 * sin(float(coal) * 2.4));
			eyes = max(eyes, eye(p, at, 0.13) * (0.65 + 0.3 * sin(beat * 3.0 + float(coal))));
		}
		eye_color = vec3(1.0, 0.62, 0.24);
		blink = 1.0;
	} else if (type == 9) {
		// Hollow Stag: seen from above, a long skull between two crowns of antlers and a cage
		// of ribs with nothing inside, until the light gets in.
		// It prowls with its crown held high; before a charge it lowers the head and the crown
		// swings forward like a ram. Filled, a lamp burns in the cage; running with stolen
		// light, the lamp blazes and the bones glow around it.
		float lower = max(boss_warn, boss_mood == 2 ? 1.0 : 0.0);
		vec2 skull_at = vec2(0.24 + 0.1 * lower, 0.0);
		body = limb(p, skull_at, skull_at + vec2(0.36, 0.0), 0.12);
		body = smin(body, circle(p, skull_at, 0.14), 0.06);
		// Antlers: two great crowns, thick at the root, turned forward when it lowers its head.
		vec2 root = skull_at + vec2(0.0, 0.08);
		vec2 a = turned(half_p - root, 0.75 * lower);
		float horn = limb(a, vec2(0.0), vec2(0.02, 0.3), 0.07);
		horn = min(horn, limb(a, vec2(0.02, 0.3), vec2(0.2, 0.56), 0.06));
		horn = min(horn, limb(a, vec2(0.2, 0.56), vec2(0.5, 0.7), 0.05));
		horn = min(horn, limb(a, vec2(0.02, 0.3), vec2(-0.12, 0.48), 0.045));
		horn = min(horn, limb(a, vec2(0.5, 0.7), vec2(0.66, 0.84), 0.04));
		horn = min(horn, limb(a, vec2(0.2, 0.56), vec2(0.16, 0.86), 0.045));
		horn = min(horn, limb(a, vec2(0.36, 0.64), vec2(0.6, 0.5), 0.04));
		horn = min(horn, limb(a, vec2(0.04, 0.16), vec2(0.3, 0.14), 0.045));
		body = min(body, horn);
		// A torn hide over the back, and the open cage of ribs in it.
		float rag = 0.04 * sin(atan(p.y, p.x + 0.4) * 9.0 + beat * 0.8);
		float hide = oval(p, vec2(-0.4, 0.0), vec2(0.48, 0.29)) + rag;
		float cage = oval(p, vec2(-0.36, 0.0), vec2(0.3, 0.18));
		body = min(body, max(hide, -cage));
		body = min(body, limb(p, skull_at, vec2(-0.9, 0.0), 0.06));
		for (int rib = 0; rib < 4; rib++) {
			float at_x = -0.14 - 0.14 * float(rib);
			body = min(body, limb(half_p, vec2(at_x, 0.0), vec2(at_x - 0.04, 0.26), 0.035));
		}
		// Four long legs that stride.
		float stride = 0.12 * sin(beat * mix(7.0, 2.2, v_slow) + flip * 1.57);
		body = min(body, limb(half_p, vec2(-0.08, 0.2), vec2(0.12 + stride, 0.5), 0.06));
		body = min(body, limb(half_p, vec2(-0.66, 0.2), vec2(-0.82 - stride, 0.48), 0.065));
		eyes = eye(half_p, skull_at + vec2(0.08, 0.07), 0.055) * mix(1.0, 1.4, lower);
		// The stolen light burns in the cage.
		float heart = length((p - vec2(-0.36, 0.0)) * vec2(1.0, 1.5));
		float full = max(1.0 - v_slow, boss_stolen);
		float lick = 0.8 + 0.2 * sin(beat * 8.0 + p.x * 12.0);
		// A coal in the cage, not a sun: the ribs stay dark in front of it.
		eyes = max(eyes, (1.0 - smoothstep(0.03, 0.24 + 0.04 * boss_stolen, heart)) * full * lick * 0.5);
		// While it is empty the cage is a cold hollow, a ring of frost light inside.
		eyes = max(eyes, exp(-pow(cage / 0.025, 2.0)) * 0.4 * v_slow);
		eyes = max(eyes, cracks(p, body));
		eye_color = mix(vec3(1.0, 0.56, 0.14), vec3(0.75, 0.92, 1.0), v_slow);
		eye_color = mix(eye_color, vec3(1.0, 0.3, 0.22), lower * v_slow * 0.8);
		blink = 1.0;
	} else if (type == 10) {
		// Shieldback: a low body behind a curved plate that covers its whole front. The plate is
		// a bright thick bow on the side of the lantern, its bare back glows.
		float bow = length(p - vec2(-0.5, 0.0));
		float turn = abs(atan(p.y, p.x + 0.5));
		float plate = max(abs(bow - 1.06) - 0.13, (turn - 0.78) * 0.9);
		body = smin(circle(p, vec2(-0.2, 0.0), 0.34), circle(half_p, vec2(0.04, 0.3), 0.2), 0.12);
		float stride = 0.14 * sin(beat * 3.4 + flip * 1.57);
		body = min(body, limb(half_p, vec2(-0.26, 0.24), vec2(-0.46 + stride, 0.66), 0.11));
		body = min(body, limb(half_p, vec2(0.04, 0.34), vec2(0.42, 0.4), 0.1));
		body = min(body, plate);
		// Rivets and a ridge on the plate.
		float rivet = exp(-pow((bow - 1.06) / 0.035, 2.0)) * (1.0 - smoothstep(0.66, 0.76, turn));
		eyes = rivet * (0.42 + 0.3 * smoothstep(0.4, 0.95, abs(sin(turn * 11.0))));
		eyes = max(eyes, eye(p, vec2(-0.38, 0.0), 0.15) * (0.75 + 0.25 * sin(beat * 3.0)));
		eye_color = vec3(0.98, 0.8, 0.5);
		blink = 1.0;
	} else if (type == 11) {
		// Whisperer: a long narrow head that is nearly all mouth, on a body like a wisp.
		float tail = 0.1 * sin(p.x * 8.0 + beat * 3.0) * smoothstep(0.1, -0.9, p.x);
		body = length(vec2(p.x - 0.28, p.y * 1.35)) - 0.36;
		body = smin(body, limb(vec2(p.x, p.y - tail), vec2(0.1, 0.0), vec2(-0.95, 0.0), 0.24), 0.12);
		body = min(body, limb(half_p, vec2(0.0, 0.16), vec2(0.5, 0.62 + 0.05 * sin(beat * 6.0)), 0.07));
		float mouth = length(vec2((p.x - 0.4) * 1.5, p.y));
		eyes = exp(-pow((mouth - 0.17) / 0.05, 2.0));
		eyes = max(eyes, eye(half_p, vec2(0.12, 0.17), 0.09));
		eye_color = vec3(1.0, 0.46, 0.78);
		blink = 0.7 + 0.3 * sin(beat * 12.0);
	} else if (type == 12) {
		// Weaver: a great spider with a web woven into its back. Prowling, its legs reach wide;
		// before it spins it rears and lifts its front legs; tied to the posts it pulls them in
		// and the web on its back burns with every thread it holds. Fallen, it lies on its back
		// with its legs curled up over it.
		float fallen = boss_mood == 3 ? 1.0 : 0.0;
		float rear = boss_warn;
		float grip = boss_mood == 2 ? 1.0 : 0.0;
		body = oval(p, vec2(-0.38, 0.0), vec2(0.36, 0.3));
		body = smin(body, circle(p, vec2(0.06, 0.0), 0.17), 0.05);
		body = smin(body, circle(p, vec2(0.25, 0.0), 0.09), 0.03);
		body = min(body, limb(half_p, vec2(0.3, 0.05), vec2(0.42 + 0.06 * rear, 0.09), 0.04));
		for (int leg = 0; leg < 4; leg++) {
			float l = float(leg);
			float step_up = 0.05 * sin(beat * 3.0 + l * 1.9 + flip * 1.57) * (1.0 - fallen);
			vec2 hip = vec2(0.14 - 0.08 * l, 0.12);
			vec2 knee = vec2(0.46 - 0.33 * l + step_up, 0.56 + 0.08 * sin(l * 1.3));
			vec2 foot = vec2(0.9 - 0.56 * l + step_up * 1.6, 0.92 - 0.13 * abs(l - 1.5));
			// The front pair rises before it spins.
			float up = rear * step(l, 1.5) * (1.0 - 0.5 * l);
			knee += vec2(0.12, -0.08) * up;
			foot += vec2(0.2, -0.38) * up;
			// Gripping the threads it draws its feet in.
			foot = mix(foot, mix(hip, foot, 0.72), grip);
			// On its back the legs fold up over the belly.
			knee = mix(knee, hip + vec2(0.06 - 0.06 * l, 0.26), fallen);
			foot = mix(foot, vec2(-0.2 - 0.06 * l, 0.12 + 0.03 * l), fallen);
			body = min(body, limb(half_p, hip, knee, 0.065));
			body = min(body, limb(half_p, knee, foot, 0.05));
		}
		// A cluster of eyes on the head.
		eyes = eye(half_p, vec2(0.3, 0.035), 0.04);
		eyes = max(eyes, eye(half_p, vec2(0.25, 0.07), 0.032));
		eyes = max(eyes, eye(half_p, vec2(0.2, 0.05), 0.026));
		eyes *= 1.0 - fallen * 0.8;
		// The web on its back: rings and spokes that burn while it holds threads.
		vec2 back = (p - vec2(-0.38, 0.0)) / vec2(0.36, 0.3);
		float spokes = pow(abs(cos(atan(back.y, back.x) * 3.0)), 30.0);
		float web = max(exp(-pow((fract(length(back) * 3.5) - 0.5) / 0.1, 2.0)), spokes);
		web *= 1.0 - smoothstep(0.8, 0.92, length(back));
		float holds = boss_mood == 2 ? v_slow : 0.0;
		eyes = max(eyes, web * mix(0.45, 1.0, holds) * (1.0 - 0.6 * fallen));
		eyes = max(eyes, cracks(p, body));
		eye_color = mix(vec3(0.86, 0.82, 1.0), vec3(1.0, 0.48, 0.2), max(holds, rear));
		blink = 1.0;
	} else if (type == 13) {
		// The Night: a drifting shroud of torn dark hung with eyes, around a maw of teeth. When
		// it breathes the maw gapes, the mist spirals into it and every eye opens on the flame.
		// Choked, it has to take a body, see night_body.gdshaderinc.
		if (boss_mood == 3) {
			vec2 q = p * NIGHT_FIT;
			float lost = lost_thirds();
			float gasp = night_gasp(beat);
			body = night_body(q, beat, gasp) / NIGHT_FIT;
			eyes = max(night_light(q, body, beat, gasp, lost), night_corona(q, body, beat, lost));
			eye_color = night_glow_color(lost);
		} else {
			float d = length(p);
			float at_turn = atan(p.y, p.x);
			float breathe = boss_mood == 2 ? 1.0 - v_slow : 0.0;
			float swirl = at_turn + breathe * (1.6 * d - beat * 0.9);
			// Arms of mist of every length, so it never reads as a wheel; they twist into the maw.
			float torn = 0.5 * sin(swirl * 5.0 + beat * 0.5) + 0.5 * sin(swirl * 8.0 - beat * 0.7 + 1.0);
			torn = 0.22 * torn * abs(torn) + 0.05 * sin(swirl * 21.0 + d * 9.0 - beat * 1.6);
			body = d - 0.66 - torn;
			float mouth = 0.16 + 0.26 * breathe;
			float teeth = 0.06 * pow(abs(sin(at_turn * 9.0)), 0.6);
			body = max(body, mouth + teeth - d);
			// It turns its eyes on the flame when it is about to breathe.
			float watch = max(boss_warn, breathe);
			for (int look = 0; look < 11; look++) {
				float l = float(look);
				float where = l * 2.399 + 0.12 * sin(beat * 0.5 + l);
				vec2 spot = vec2(cos(where), sin(where)) * (0.43 + 0.16 * fract(l * 0.618));
				float open = mix(smoothstep(-0.2, 0.5, sin(time * 0.9 + l * 2.1)), 1.0, watch);
				vec2 off_eye = p - spot;
				float lid = length(vec2(off_eye.x * 1.1, off_eye.y / max(open, 0.08)));
				float iris = 1.0 - smoothstep(0.03, 0.075, lid);
				// A dark pupil that looks towards the lantern.
				float pupil = 1.0 - smoothstep(0.012, 0.03, length(off_eye - vec2(0.03 * watch, 0.0)));
				eyes = max(eyes, iris * (1.0 - 0.8 * pupil * watch));
			}
			// What it has drunk burns in its throat.
			float throat = exp(-pow((d - mouth - 0.05) / 0.07, 2.0)) * breathe;
			eyes = max(eyes, throat * (0.7 + 0.3 * sin(at_turn * 6.0 - beat * 5.0)));
			eyes = max(eyes, cracks(p, body));
			eye_color = mix(vec3(0.78, 0.8, 1.0), vec3(1.0, 0.6, 0.22), breathe);
			eye_color = mix(eye_color, vec3(1.0, 0.32, 0.25), boss_warn * (1.0 - breathe) * 0.7);
		}
		blink = 1.0;
	} else if (type == 14) {
		// Wisp: a pale drop with a bright heart, two fluttering wings and two long ribbons
		// behind. The heart glows warm: it is hungry for the flare.
		body = length(vec2((p.x - 0.22) * 1.25, p.y * 1.55)) - 0.28;
		vec2 ribbon = vec2(p.x, abs(p.y - 0.13 * sin(p.x * 6.0 + beat * 5.0)));
		body = smin(body, limb(ribbon, vec2(0.12, 0.07), vec2(-0.95, 0.3), 0.11), 0.08);
		float flutter = 0.16 * sin(beat * 11.0 + flip * 1.57);
		float wing = length((half_p - vec2(0.08 + flutter * 0.3, 0.36)) * vec2(1.8, 0.9)) - 0.26;
		body = smin(body, wing, 0.06);
		float heart = 0.8 + 0.2 * sin(beat * 6.0);
		eyes = eye(p, vec2(0.24, 0.0), 0.24) * heart;
		eyes = max(eyes, 0.45 * exp(-pow((length(half_p - vec2(0.08, 0.36)) - 0.16) / 0.03, 2.0)));
		eye_color = vec3(0.95, 0.9, 0.7);
		blink = 1.0;
	} else if (type == 15) {
		// Howler: a hunched wolf of the dark, a mane of spikes along its back and jaws held
		// open, a cold fire in the throat.
		body = length((p - vec2(-0.24, 0.0)) * vec2(0.82, 1.18)) - 0.4;
		body = smin(body, length((p - vec2(0.3, 0.0)) * vec2(1.05, 1.45)) - 0.23, 0.1);
		float gape = 0.07 + 0.05 * sin(beat * 2.0);
		body = min(body, limb(half_p, vec2(0.36, gape), vec2(0.8, gape + 0.09), 0.075));
		for (int spike = 0; spike < 5; spike++) {
			float s = float(spike);
			vec2 root = vec2(0.02 - 0.17 * s, 0.26 - 0.015 * s);
			float sway = 0.04 * sin(beat * 2.0 + s);
			body = min(body, limb(half_p, root, root + vec2(-0.22 + sway, 0.27 - 0.02 * s), 0.06));
		}
		float stride = 0.15 * sin(beat * 4.0 + flip * 1.57);
		body = min(body, limb(half_p, vec2(0.02, 0.3), vec2(0.26 + stride, 0.7), 0.085));
		body = min(body, limb(half_p, vec2(-0.5, 0.3), vec2(-0.72 - stride, 0.64), 0.095));
		body = min(body, limb(p, vec2(-0.6, 0.0), vec2(-0.96, 0.12 * sin(beat * 3.0)), 0.07));
		eyes = eye(half_p, vec2(0.36, 0.12), 0.07);
		float throat = length(vec2((p.x - 0.62) * 1.0, p.y * 1.7));
		eyes = max(eyes, (1.0 - smoothstep(0.0, 0.11, throat)) * (0.6 + 0.4 * sin(beat * 3.0)));
		eye_color = vec3(1.0, 0.32, 0.26);
	} else {
		// Gloom: a hollow mouth in a crown of long arms that slowly turns.
		float d = length(p);
		float angle = atan(p.y, p.x) + beat * 0.35;
		float arms = pow(0.5 + 0.5 * cos(angle * 7.0 + sin(d * 7.0 - beat * 2.0) * 0.9), 2.5);
		body = abs(d - 0.36) - 0.12;
		body = min(body, max(d - 0.42 - 0.5 * arms, 0.3 - d));
		eyes = (1.0 - smoothstep(0.02, 0.24, d)) * (0.7 + 0.25 * sin(beat * 2.1));
		eyes = max(eyes, 0.5 * exp(-pow((d - 0.25) / 0.035, 2.0)));
		eye_color = vec3(0.62, 0.36, 1.0);
		blink = 1.0;
	}
	float solid = 1.0 - smoothstep(-0.02, 0.03, body);
	// A thin outline in the colour of the kind keeps the silhouette readable on every ground.
	float outline = 1.0 - smoothstep(0.0, 0.05, abs(body + 0.02));
	// Warm rim on the side that faces the flame, only inside the light.
	float facing = clamp(p.x * 1.4 + 0.35, 0.0, 1.0);
	// Ink dark bodies, a little lighter towards the edge so a shape reads as a body, and a
	// glow of their own colour under the skin there: the kind is known by its colour too.
	float volume = smoothstep(-0.34, 0.0, body);
	vec3 moonlit = mix(vec3(0.025, 0.02, 0.05), vec3(0.11, 0.09, 0.21), volume * volume);
	moonlit += eye_color * 0.1 * volume * volume * volume;
	vec3 flesh = mix(moonlit, vec3(0.07, 0.055, 0.15), v_lit * 0.7);
	flesh = mix(flesh, vec3(0.3, 0.45, 0.75), is_boss(type) ? 0.0 : v_slow * 0.22);
	if (layer == 1) {
		// In a crowd the edges of their bodies catch more of the night, the middle stays dark.
		flesh += vec3(0.08, 0.08, 0.15) * volume * crowd * (1.0 - v_lit * 0.6);
	}
	vec3 color = flesh;
	// The moon catches the upper edge of every body in the dark, so it has a top and a bottom.
	float moon = (1.0 - smoothstep(-0.13, 0.0, body)) * smoothstep(0.05, 0.85, dot(normalize(p + vec2(0.0001)), -v_down));
	color += vec3(0.2, 0.22, 0.42) * moon * 0.75 * (1.0 - v_lit);
	color = mix(color, rim_color, (1.0 - smoothstep(-0.1, 0.0, body)) * facing * v_lit * 0.85);
	// A hit lights the inside up and leaves the edge, so a struck crowd is not one white blot.
	float struck = clamp(v_hit, 0.0, 1.0) * hit_light * (1.0 - 0.75 * outline * float(layer > 0));
	struck *= 1.0 - 0.65 * crowd;
	vec3 heat = mix(vec3(1.0, 0.5, 0.2), vec3(1.0, 0.95, 0.85), clamp(v_hit * 1.4, 0.0, 1.0));
	color = mix(color, heat, struck * (is_boss(type) ? 0.35 : 1.0));
	color += eye_color * outline * mix(0.5, 0.36, v_lit) * v_front * (layer == 1 ? 1.0 + 0.6 * crowd : 1.0);
	if (type == 5) {
		// Veins and dust on the wings, so the great shape is not flat.
		float vein = smoothstep(0.82, 1.0, abs(sin(atan(half_p.y - 0.05, half_p.x - 0.1) * 11.0)));
		color += eye_color * vein * solid * 0.09;
		color = mix(color, vec3(0.5, 0.26, 0.12), (1.0 - v_slow) * solid * 0.4);
	}
	float glow = clamp(eyes * blink * 1.6, 0.0, 1.0);
	glow *= mix(0.55, 1.0, v_front);
	color = mix(color, eye_color * 1.35, glow);
	// Bodies are solid in the light and let a breath of mist through in the dark.
	float body_alpha = solid * mix(0.96, 1.0, v_lit);
	float alpha = max(body_alpha, glow) * v_far * (layer == 0 ? v_front : 1.0);
	// A shadow under every body cuts it out of the ground, bright ground or dark: a soft halo
	// around the shape and a blob that falls down the screen. Thinner in a great crowd, so the
	// horde does not turn into one stain.
	float halo = (1.0 - smoothstep(0.0, 0.2, body)) * 0.5;
	float blob = (1.0 - smoothstep(0.15, 0.8, length(p - v_down * 0.18))) * 0.45;
	float shadow = max(halo, blob) * (1.0 - solid) * (1.0 - glow) * v_far;
	shadow *= (layer == 0 ? v_front * (1.0 - 0.45 * crowd) : 1.0) * (is_boss(type) ? 0.7 : 1.0);
	color = mix(color, vec3(0.01, 0.008, 0.02), shadow * (1.0 - alpha));
	alpha = max(alpha, shadow);
	if (layer == 1) {
		// A dark seam around every danger cuts it out of the crowd under it.
		float seam = (1.0 - smoothstep(0.03, 0.1, body)) * (1.0 - solid);
		color = mix(color, vec3(0.03, 0.025, 0.07), seam * (1.0 - glow));
		alpha = max(alpha, seam * 0.8 * crowd * v_far);
		// Far behind the front they sink into the dark instead of shining through each other.
		color = mix(color * vec3(0.5, 0.5, 0.62), color, v_front);
	}
	if (type == 9) {
		// Old bone, moon pale while it is hollow and warm once there is light in it: the lightest
		// thing on the ice, so the great shape reads before the horde around it.
		vec3 bone = mix(vec3(0.82, 0.88, 0.97), vec3(1.0, 0.84, 0.58), max(1.0 - v_slow, boss_stolen));
		bone *= 1.0 - 0.35 * smoothstep(-0.02, -0.16, body);
		color = mix(color, bone, solid * (1.0 - glow) * 0.88);
		// Inked edges, so the pale bones read on the pale ice and on the lit ground alike.
		float ink_edge = smoothstep(-0.045, -0.012, body) * solid * (1.0 - glow);
		color = mix(color, vec3(0.04, 0.03, 0.08), ink_edge * 0.9);
	}
	if (type == 12) {
		// Pale as a thing that has never seen the day, its belly paler still when it lies on it.
		vec3 pale = mix(vec3(0.6, 0.36, 0.24), vec3(0.34, 0.32, 0.46), v_slow);
		pale = mix(pale, vec3(0.78, 0.66, 0.6), boss_mood == 3 ? 0.6 : 0.0);
		color = mix(color, pale, solid * (1.0 - glow) * 0.55);
	}
	if (type == 5) {
		// The death's head on its back: a pale skull with two sockets that burn when it is bare.
		float skull = 1.0 - smoothstep(0.1, 0.12, length((p - vec2(0.12, 0.0)) * vec2(1.0, 1.15)));
		float socket = 1.0 - smoothstep(0.022, 0.034, length(half_p - vec2(0.15, 0.045)));
		vec3 bone = mix(vec3(0.86, 0.78, 0.62), vec3(0.6, 0.56, 0.74), v_slow);
		color = mix(color, bone, skull * (1.0 - socket));
		color = mix(color, mix(eye_color * 1.3, vec3(0.03), v_slow), skull * socket);
	}
	if (type == 13 && boss_mood == 3) {
		// Choked: ink and old bone under the light that leaks out of it.
		color = mix(color, night_ink(p * NIGHT_FIT, body * NIGHT_FIT, lost_thirds()), solid * (1.0 - glow) * 0.9);
	} else if (type == 13) {
		// A haze without an edge until it chokes and has to take a body.
		float haze = (1.0 - smoothstep(0.45, 1.0, length(p))) * v_slow;
		alpha = max(mix(alpha, alpha * 0.82, v_slow), haze * 0.5 * v_far);
		color = mix(color, vec3(0.15, 0.07, 0.17), (1.0 - v_slow) * solid * (1.0 - glow) * 0.7);
	}
	if (type == 6) {
		// Unseen it is only a dent in the light: the outline and a hint of the eyes.
		float ghost = solid * 0.2 + outline * 0.3 + glow * 0.3;
		alpha = mix(alpha, ghost * v_far, v_veil);
	}
	if (type == 5) {
		// The shroud: rags of dust that hang over the wings and thin out as it burns.
		float rag = sin(p.x * 7.0 + beat * 1.1 + sin(p.y * 5.0 - beat * 0.7) * 1.6);
		rag = rag * 0.5 + 0.5 * sin(length(p) * 13.0 - beat * 1.6);
		float veil = smoothstep(0.98, 0.35, length(p)) * smoothstep(-0.5, 0.7, rag) * v_slow;
		color = mix(color, vec3(0.2, 0.17, 0.4) + 0.14 * rag, veil * 0.72);
		alpha = max(alpha, veil * 0.8);
	}
	// Dawn burns them away from the edges.
	float burn = smoothstep(dawn * 1.3 - 0.3, dawn * 1.3, 0.25 + 0.75 * fract(v_seed * 13.0));
	alpha *= mix(1.0, burn, step(0.001, dawn));
	COLOR = vec4(color, alpha);
}
