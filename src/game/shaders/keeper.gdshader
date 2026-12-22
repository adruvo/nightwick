shader_type canvas_item;
render_mode unshaded;
// The keeper of the light: a hooded wanderer with a long red scarf and a crooked staff with the
// lantern on it. One quad, everything in units of the world, the light of the night stands at
// 0, 0, the feet at y 24. The keeper turns to what matters, leans into the flare, cowers when the
// flame is low, kneels when it is out and puts the hood back in the morning.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"

const float SPAN = 230.0;
const vec2 MIDDLE = vec2(0.5, 0.66);

uniform float time = 0.0;
// How bright the flame burns, 0 to 1.
uniform float heat = 0.8;
uniform float flare = 0.0;
uniform float danger = 0.0;
uniform float dawn = 0.0;
uniform float gone = 0.0;
// 1 while the lantern walks up the last hill.
uniform float walks = 0.0;
// 1 looks to the right, -1 to the left, in between it turns.
uniform float side = 1.0;
// Where the flare points.
uniform vec2 aim = vec2(1.0, 0.0);
// Direction of the wind times its strength.
uniform vec2 wind = vec2(0.0);
// Fresh from a bite: it flinches. 1 fading to 0.
uniform float hurt = 0.0;
// Where the morning sun stands, seen from the middle of the screen.
uniform vec2 sun = vec2(0.0, -1.0);
// 1 draws only its shadow, for the morning.
uniform float shade = 0.0;
uniform float shade_strength = 0.0;
// 1 in a great horde: a line of light around the whole figure.
uniform float stands_out = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0, 0.8, 0.6);

float cloth(vec2 p, float sway) {
	return sin(p.x * 0.42 + p.y * 0.06 + sway) * 0.5 + sin(p.x * 0.83 - p.y * 0.05 + 1.7 + sway * 1.3) * 0.3;
}

void fragment() {
	vec2 u = (UV - MIDDLE) * SPAN;
	float turn = sign(side + 0.0001);
	vec2 w = vec2(u.x * turn, u.y);
	// Turning around squeezes the figure for a moment, like a paper doll.
	w.x /= max(abs(side), 0.12);
	float air = wind.x * turn;
	vec2 to_aim = vec2(aim.x * turn, aim.y);

	float breath = sin(time * 1.9);
	float step_at = time * 5.2;
	float bob = breath * 0.7 + walks * 1.5 * abs(sin(step_at));
	float fear = danger * (1.0 - gone);
	float cower = 7.0 * fear + 15.0 * gone + 4.0 * hurt;
	float lean = 4.0 * flare - 5.0 * fear - 7.0 * hurt + 1.2 * sin(time * 0.7) + 5.0 * gone;
	float shake = fear * 0.7 * sin(time * 31.0);

	vec2 hip = vec2(-20.0, -4.0);
	vec2 neck = vec2(-20.0 + lean + shake, -46.0 - bob * 0.8 + cower);
	vec2 head = neck + vec2(2.0 + 2.0 * flare + 2.0 * gone, -13.0 + 3.0 * fear + 5.0 * gone);
	// The staff stands on the ground; in the flare it is thrust towards the enemy.
	vec2 foot = vec2(-1.0 + 2.0 * flare, 23.0);
	vec2 crown = vec2(-1.0 + 6.0 * flare + 3.0 * fear + 6.0 * gone, -74.0 + 11.0 * gone + 4.0 * fear - 3.0 * flare);
	vec2 up = normalize(crown - foot);
	vec2 grip = foot - vec2(0.0, 0.0) + (crown - foot) * (0.6 + 0.06 * flare);
	vec2 hook = crown + vec2(12.0, -1.0);
	float swing = (0.1 + 0.1 * walks) * sin(time * 2.3) + 0.05 * sin(time * 3.7) + air * 0.35;
	swing += fear * 0.18 * sin(time * 9.0) + hurt * 0.6 * sin(time * 24.0);
	swing += flare * 0.6 * to_aim.x;
	vec2 hang = hook + vec2(0.0, 3.0);
	vec2 l = turned(w - hang, swing);
	vec2 flame_at = hang + vec2(sin(-swing) * -21.0, 21.0 * cos(swing));

	float bright = clamp(heat, 0.0, 1.4) * (1.0 - gone);
	bright *= 1.0 + 0.05 * sin(time * 13.0) + 0.04 * sin(time * 7.7) - fear * 0.25 * step(0.6, sin(time * 17.0));
	vec3 warm = mix(vec3(2.3, 0.85, 0.35), vec3(2.3, 1.5, 0.78), clamp(bright, 0.0, 1.0)) * (0.25 + 1.0 * bright + 0.5 * flare);
	vec3 cold = vec3(0.36, 0.36, 0.56);
	vec2 lamp = flame_at;
	// In the morning the sun takes over from the flame.
	vec2 morning = head + vec2(sun.x * turn, sun.y - 0.25) * 44.0;
	lamp = mix(lamp, morning, smoothstep(0.25, 0.75, dawn));
	warm = mix(warm, sun_color * 2.7, smoothstep(0.25, 0.8, dawn));
	cold = mix(cold, vec3(0.62, 0.58, 0.72), dawn);

	vec4 acc = vec4(0.0);
	// Distance to the whole figure.
	float whole = 1000.0;
	// Its shadow on the ground, soft and wide.
	vec2 floor_at = (w - vec2(-14.0, 24.0)) * vec2(1.0, 2.6);
	lay(acc, -1000.0, vec3(0.0), 0.55 * (1.0 - shade) * (1.0 - 0.5 * dawn) * smoothstep(36.0, 22.0, length(floor_at)));

	// The scarf: two long tails that fly behind it, longer in the wind.
	float gale = clamp(0.35 + abs(air) * 1.8 + 0.5 * walks + 0.6 * flare, 0.0, 1.3);
	for (int tail = 0; tail < 2; tail++) {
		float t0 = float(tail);
		vec2 from = neck + vec2(-7.0, 1.0 + 2.0 * t0);
		vec2 q = w - from;
		float along = clamp(-q.x / (38.0 - 9.0 * t0), 0.0, 1.0);
		float fall = (30.0 - 26.0 * gale) * along * along + (5.0 + 5.0 * t0) * along;
		float wave = (2.0 + 5.0 * along) * sin(along * 6.0 - time * (4.0 + 3.0 * gale) + t0 * 1.4) * along;
		float wide = 3.6 + 1.6 * along - t0;
		float tail_d = max(abs(q.y - fall - wave) - wide, max(q.x, -q.x - (38.0 - 9.0 * t0) + 4.0 * abs(fract((q.y - fall - wave) / 6.0) - 0.5)));
		vec3 red = vec3(0.82, 0.13, 0.09) * (0.75 + 0.35 * sin(along * 9.0 - time * 5.0 + t0)) * (1.0 - 0.25 * t0);
		whole = min(whole, tail_d * 0.8);
		part(acc, tail_d * 0.8, w, red, lamp, warm, cold * 1.2, 4.0, 1.5);
	}

	// Boots under the hem.
	float walk = walks * 6.0 * sin(step_at);
	part(acc, box(w, vec2(-26.0 - walk, 21.5 - max(walks * 3.0 * cos(step_at), 0.0)), vec2(5.5, 3.6), 3.0), w, vec3(0.24, 0.15, 0.12), lamp, warm, cold, 3.0, 1.4);
	part(acc, box(w, vec2(-14.0 + walk, 21.5 - max(-walks * 3.0 * cos(step_at), 0.0)), vec2(5.5, 3.6), 3.0), w, vec3(0.28, 0.17, 0.13), lamp, warm, cold, 3.0, 1.4);

	// The long cloak, wide at the hem, torn there, blown by the wind.
	float low = 20.0 - 1.5 * gone;
	float high = neck.y - 2.0;
	float down = clamp((w.y - high) / (low - high), 0.0, 1.0);
	float middle = mix(neck.x, hip.x - 1.0, smoothstep(0.0, 0.8, down)) - (3.0 * gale + 7.0 * flare) * down * down;
	float wide = mix(9.0, 20.0 + 4.0 * gone, pow(down, 0.8)) + 1.2 * sin(down * 5.0 + time * 1.3) * down;
	float rag = 1.6 * sin(w.x * 0.9 + time * 0.8) + 2.2 * abs(fract(w.x * 0.11 + 0.3) - 0.5);
	float cloak = max(abs(w.x - middle) - wide, max(high - w.y, w.y - low + rag));
	float folds = cloth(w - vec2(middle, 0.0), time * 0.6);
	vec3 wool = mix(vec3(0.17, 0.2, 0.36), vec3(0.26, 0.29, 0.48), 0.5 + 0.5 * folds);
	wool *= 0.92 + 0.16 * mottle(w * 0.8);
	// A band of pale stitches above the hem.
	float band = abs(w.y - low + 6.0 + 0.4 * rag) - 0.8;
	wool = mix(wool, vec3(0.78, 0.6, 0.34), (1.0 - smoothstep(-soft, soft, band)) * step(0.3, fract(w.x * 0.2)));
	whole = min(whole, cloak * 0.9);
	part(acc, cloak * 0.9, w, wool, lamp, warm, cold, 11.0, 1.7);
	// The opening in front: the dark lining and a lit edge.
	float gap = bar(w, neck + vec2(6.0, 8.0), vec2(middle + 6.0, low - 1.0), 0.5, 4.2);
	lay(acc, max(gap, cloak + 1.0), vec3(0.07, 0.05, 0.1), 0.85);

	// The staff behind the hand, in front of the cloak.
	vec3 wood = vec3(0.5, 0.31, 0.17) * (0.8 + 0.3 * mottle(vec2(w.x, w.y * 0.25)));
	float staff = bar(w, foot, crown, 1.9, 2.2);
	vec2 bend = w - (crown + vec2(6.0, 0.0));
	float crook = max(abs(length(bend) - 6.2) - 1.9, bend.y - 0.5);
	staff = min(staff, crook);
	staff = min(staff, length(w - crown - vec2(12.4, 1.0)) - 2.3);
	whole = min(whole, staff);
	part(acc, staff, w, wood, lamp, warm, cold, 2.4, 1.5);
	part(acc, box(turned(w - grip, 0.0), vec2(0.0, 7.0), vec2(2.8, 2.2), 1.0), w, vec3(0.7, 0.45, 0.2), lamp, warm, cold, 2.0, 1.0);

	// The arm: a wide sleeve and a hand in a glove.
	vec2 shoulder = neck + vec2(4.0, 9.0);
	vec2 elbow = mix(shoulder, grip, 0.55) + vec2(-1.0, 6.0 - 4.0 * flare);
	float sleeve = smin(bar(w, shoulder, elbow, 6.0, 5.6), bar(w, elbow, grip - vec2(3.4, -1.0), 5.6, 5.0), 3.0);
	whole = min(whole, sleeve);
	part(acc, sleeve, w, vec3(0.24, 0.27, 0.45) * (0.9 + 0.2 * cloth(w * 1.6, 0.0)), lamp, warm, cold, 6.0, 1.5);
	part(acc, length(w - grip) - 3.7, w, vec3(0.62, 0.38, 0.24), lamp, warm, cold, 3.0, 1.3);
	// The other hand comes up against the dark when the flame is low, and greets the sun.
	float raised = max(fear, 0.0) * (1.0 - dawn) + smoothstep(0.7, 1.0, dawn);
	if (raised > 0.01) {
		vec2 palm = mix(neck + vec2(8.0, 14.0), head + vec2(14.0, -3.0), raised);
		part(acc, bar(w, neck + vec2(1.0, 9.0), palm - vec2(2.0, -3.0), 5.4, 4.4), w, vec3(0.22, 0.25, 0.42), lamp, warm, cold, 5.0, 1.5);
		part(acc, length(w - palm) - 3.5, w, vec3(0.62, 0.38, 0.24), lamp, warm, cold, 3.0, 1.3);
	}

	// The mantle over the shoulders and the scarf around the neck.
	vec2 m = w - neck - vec2(0.0, 7.0);
	float mantle = max(oval(m, vec2(0.0, 0.0), vec2(15.5, 12.0)), m.y - 6.5 + 1.6 * abs(fract(m.x * 0.16) - 0.5) * 2.0);
	whole = min(whole, mantle);
	part(acc, mantle, w, vec3(0.2, 0.23, 0.4) * (0.95 + 0.18 * cloth(m * 1.4, 2.0)), lamp, warm, cold, 7.0, 1.6);
	float knot = oval(w, neck + vec2(0.5, 0.0), vec2(11.0, 5.6));
	part(acc, knot, w, vec3(0.86, 0.15, 0.1) * (0.85 + 0.25 * sin(w.y * 1.5 + w.x * 0.35)), lamp, warm, cold * 1.2, 4.0, 1.5);

	// The hood with its long bent tip. In the morning it slides back and shows the hair.
	float bare = smoothstep(0.62, 0.92, dawn);
	vec2 h = turned(w - head, -0.1 * flare + 0.25 * gone + 0.12 * fear);
	float tip = smin(bar(h, vec2(-4.0, -6.0), vec2(-13.0, -14.0), 7.5, 3.4), bar(h, vec2(-13.0, -14.0), vec2(-22.0, -10.0 + 1.6 * sin(time * 2.0) - 5.0 * gale), 3.4, 0.6), 3.0);
	float hood = smin(length(h * vec2(1.0, 0.95)) - 12.6, tip, 5.0);
	vec3 felt = vec3(0.24, 0.27, 0.46) * (0.95 + 0.16 * cloth(h * 1.5, 1.0));
	whole = min(whole, hood);
	if (bare < 0.5) {
		part(acc, hood, w, felt, lamp, warm, cold, 8.0, 1.7);
		// The dark under it, and two eyes that have looked into a flame for too long.
		vec2 f = h - vec2(4.2, 1.6);
		float face = oval(f, vec2(0.0), vec2(8.2, 8.8));
		lay(acc, face, vec3(0.045, 0.028, 0.055), 1.0);
		float glow_in = smoothstep(9.0, 0.0, length(f - vec2(6.0, 4.0)));
		lay(acc, face + 1.0, vec3(0.5, 0.24, 0.12), glow_in * 0.55 * bright);
		float lid = step(0.045, fract(time * 0.21)) * (1.0 - 0.75 * gone);
		float open = mix(2.6, 3.6, fear) * max(lid, 0.12) * (1.0 - 0.35 * flare);
		vec3 gaze = mix(vec3(1.0, 0.82, 0.46), vec3(1.0, 0.95, 0.8), flare) * (0.45 + 0.65 * min(bright, 1.0));
		lay(acc, oval(f, vec2(3.9, 0.2), vec2(1.55, open)), gaze, 1.0);
		lay(acc, oval(f, vec2(-1.7, 0.2), vec2(1.45, open)), gaze, 1.0);
	} else {
		part(acc, oval(w, neck + vec2(-7.0, -3.0), vec2(11.0, 6.0)), w, felt, lamp, warm, cold, 6.0, 1.6);
		vec3 skin = vec3(0.78, 0.5, 0.36);
		part(acc, length((h - vec2(1.5, 0.0)) * vec2(1.04, 0.94)) - 9.6, w, skin, lamp, warm, cold * 1.3, 8.0, 1.6);
		// Hair white from many nights, tied back.
		float hair = max(length(h - vec2(-0.6, -1.6)) - 11.0, -(length((h - vec2(6.2, 3.4)) * vec2(1.0, 0.9)) - 9.0));
		hair = smin(hair, bar(h, vec2(-9.0, -1.0), vec2(-17.0, 7.0 + 1.5 * sin(time * 2.0)), 3.6, 1.0), 2.0);
		part(acc, hair, w, vec3(0.9, 0.86, 0.8) * (0.85 + 0.2 * sin(h.x * 1.2 + h.y * 0.9)), lamp, warm, cold * 1.2, 5.0, 1.4);
		// Eyes closed against the sun, a small smile.
		for (int e = 0; e < 2; e++) {
			vec2 c = h - vec2(8.0 - 5.6 * float(e), 0.6);
			lay(acc, max(abs(length(c) - 1.7) - 0.45, c.y), INK, 1.0);
		}
		vec2 lip = h - vec2(5.2, 3.6);
		lay(acc, max(abs(length(lip) - 2.0) - 0.4, -lip.y + 0.6), vec3(0.35, 0.12, 0.1), 0.9);
	}

	// The lantern on its ring: cap, cage, glass and the living flame.
	vec3 brass = vec3(0.68, 0.46, 0.22);
	part(acc, ring(l, vec2(0.0, 2.0), 3.0, 0.9), w, brass, flame_at, warm, cold, 1.5, 1.2);
	float cage = taper(l - vec2(0.0, 0.0), 12.0, 31.0, 7.6, 9.6);
	whole = min(whole, cage);
	lay(acc, cage - 1.6, INK, 1.0);
	vec3 glass = mix(vec3(0.1, 0.1, 0.17), mix(vec3(0.95, 0.42, 0.1), vec3(1.0, 0.68, 0.24), bright), clamp(bright * 1.4, 0.0, 1.0));
	glass += vec3(0.5, 0.36, 0.16) * bright * exp(-dot(l - vec2(0.0, 22.0), l - vec2(0.0, 22.0)) / 40.0);
	lay(acc, cage, glass, 1.0);
	float burning = tongue(l, vec2(0.0, 30.0), 11.0 + 6.0 * bright + 4.0 * flare, 5.6 + flare, time * 1.3);
	lay(acc, (0.1 - burning) * 20.0, mix(vec3(1.0, 0.75, 0.3), vec3(1.0, 0.98, 0.86), smoothstep(0.15, 0.5, burning)), step(0.02, bright) * step(0.02, burning));
	float cap = max(taper(l, 5.0, 12.5, 3.0, 11.0), -l.y + 4.0);
	part(acc, cap, w, brass * 0.85, flame_at, warm * 0.7, cold * 1.3, 3.0, 1.4);
	part(acc, box(l, vec2(0.0, 32.5), vec2(11.4, 2.3), 1.2), w, brass * 0.85, flame_at, warm * 0.8, cold * 1.2, 2.0, 1.4);
	for (int i = 0; i < 3; i++) {
		float x = (float(i) - 1.0) * (8.0 + (l.y - 12.0) * 0.09);
		lay(acc, max(abs(l.x - x) - (i == 1 ? 0.55 : 1.1), abs(l.y - 21.5) - 9.5), vec3(0.16, 0.09, 0.06), 0.95);
	}
	if (stands_out > 0.0 && shade < 0.5) {
		float ring_of_light = 1.0 - smoothstep(3.0, 4.6, whole);
		float haze = exp(-max(whole - 3.0, 0.0) / 7.0) * 0.5;
		float a = max(ring_of_light, haze) * stands_out;
		float all = acc.a + a * (1.0 - acc.a);
		acc = vec4(mix(mix(vec3(1.0, 0.6, 0.22), vec3(1.0, 0.9, 0.62), ring_of_light), acc.rgb, acc.a / max(all, 0.0001)), all);
	}
	if (shade > 0.5) {
		float high = clamp((24.0 - u.y) / 110.0, 0.0, 1.0);
		acc = vec4(0.02, 0.008, 0.035, acc.a * shade_strength * (1.0 - 0.7 * high) * smoothstep(30.0, 24.0, u.y));
	}
	COLOR = acc;
}
