shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The land of the journey, seen from a hill: eight grounds that run into each other, the road
// through them, trees and rocks along it and the morning at its end. Painted once by JourneyMap
// when it opens or changes its size, never every frame. Units of the interface.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"

const int STOPS = 8;
const int STEPS = 97;

uniform vec2 area = vec2(1920.0, 1080.0);
// The upper left corner of the part with the places, and its size.
uniform vec2 origin = vec2(0.0);
uniform vec2 room = vec2(1360.0, 1080.0);
uniform vec2 stops[8];
// 0 in the fog, 1 open and at night, 2 the sun has risen.
uniform float states[8];
uniform vec2 road[97];
// Steps of the road that have been walked.
uniform float walked = 0.0;
// How many of the places have their morning, 0 to 1: the sky follows.
uniform float risen = 0.0;

const vec3 FOG = vec3(0.115, 0.1, 0.19);

float waves(vec2 p) {
	return mottle(p) * 0.5 + mottle(p * 2.1 + 7.3) * 0.3 + mottle(p * 4.3 + 2.9) * 0.2;
}

// The two nearest places, and how far the point is from the border between them.
void nearest(vec2 p, out int one, out int two, out float border) {
	vec2 w = p + (vec2(waves(p / 90.0), waves(p / 90.0 + 31.0)) - 0.5) * 150.0;
	float d1 = 1.0e9;
	float d2 = 1.0e9;
	one = 0;
	two = 0;
	for (int i = 0; i < STOPS; i++) {
		float d = length((w - stops[i] - vec2(0.0, 20.0)) * vec2(1.35, 0.8));
		if (d < d1) {
			d2 = d1;
			two = one;
			d1 = d;
			one = i;
		} else if (d < d2) {
			d2 = d;
			two = i;
		}
	}
	border = d2 - d1;
}

float tufts(vec2 p, vec2 cell) {
	vec2 i = floor(p / cell);
	vec2 f = fract(p / cell) - 0.5;
	f += (vec2(grain(i), grain(i + 9.0)) - 0.5) * vec2(0.6, 0.5);
	float d = min(abs(f.x + f.y * 0.4), min(abs(f.x), abs(f.x - f.y * 0.4)));
	return (1.0 - smoothstep(0.02, 0.07, d)) * step(abs(f.y), 0.24) * step(0.72, grain(i * 1.7 + 5.0));
}

vec3 ground_of(int kind, vec2 p) {
	float w = waves(p / 60.0);
	vec3 color;
	if (kind == 0) {
		color = mix(vec3(0.34, 0.44, 0.22), vec3(0.52, 0.58, 0.31), w);
		color *= 1.0 - 0.35 * tufts(p, vec2(26.0, 20.0));
	} else if (kind == 1) {
		color = mix(vec3(0.27, 0.36, 0.2), vec3(0.42, 0.48, 0.26), w);
		float pool = waves(p / vec2(120.0, 56.0) + 3.0) - 0.53;
		color = mix(color, vec3(0.16, 0.24, 0.16), smoothstep(-0.025, 0.0, pool));
		vec3 water = mix(vec3(0.2, 0.42, 0.44), vec3(0.46, 0.68, 0.64), step(0.62, mottle(p / vec2(34.0, 5.0))));
		color = mix(color, water, smoothstep(0.0, 0.012, pool));
		color *= 1.0 - 0.3 * tufts(p, vec2(22.0, 26.0)) * step(pool, 0.0);
	} else if (kind == 2) {
		// Cliffs in layers, a river far below them.
		float level = w * 7.0 + p.y / 90.0;
		color = mix(vec3(0.5, 0.38, 0.33), vec3(0.68, 0.53, 0.43), fract(level));
		color *= 1.0 - 0.45 * smoothstep(0.1, 0.0, fract(level));
	} else if (kind == 3) {
		vec2 q = turned(p, -0.32 + 0.5 * floor(waves(p / 210.0) * 4.0));
		float row = abs(fract(q.y / 15.0 + 0.1 * sin(q.x / 24.0)) - 0.5) * 2.0;
		color = mix(vec3(0.5, 0.33, 0.15), vec3(0.78, 0.6, 0.29), smoothstep(0.15, 0.7, row));
		color *= 0.88 + 0.24 * w;
	} else if (kind == 4) {
		color = mix(vec3(0.6, 0.75, 0.88), vec3(0.88, 0.94, 1.0), smoothstep(0.35, 0.62, w));
		float crack = abs(waves(p / 84.0 + 11.0) - 0.5);
		color = mix(color, vec3(0.26, 0.45, 0.64), 1.0 - smoothstep(0.004, 0.014, crack));
	} else if (kind == 5) {
		color = mix(vec3(0.12, 0.31, 0.41), vec3(0.2, 0.45, 0.52), w);
		vec2 q = vec2(p.x + 14.0 * step(0.5, fract(p.y / 44.0)), p.y);
		float crest = abs(fract(q.y / 22.0) - 0.5 + 0.16 * abs(sin(q.x / 15.0))) * 22.0;
		color = mix(color, vec3(0.56, 0.78, 0.8), (1.0 - smoothstep(0.8, 2.2, crest)) * step(0.52, mottle(p / vec2(50.0, 20.0))));
	} else if (kind == 6) {
		color = mix(vec3(0.26, 0.19, 0.18), vec3(0.44, 0.33, 0.29), w);
		color = mix(color, vec3(0.95, 0.36, 0.1), step(0.985, grain(floor(p / 5.0))) * smoothstep(0.55, 0.7, w));
	} else {
		float level = w * 6.0;
		color = mix(vec3(0.36, 0.42, 0.3), vec3(0.58, 0.58, 0.4), w);
		color *= 1.0 - 0.4 * smoothstep(0.09, 0.02, abs(fract(level) - 0.5));
	}
	return color;
}

// Night, morning or fog over a colour. state is one of states, smooth between two places.
vec3 in_state(vec3 color, float state, vec2 p) {
	vec3 night = color * vec3(0.38, 0.41, 0.72);
	float bank = waves(p / vec2(150.0, 70.0));
	vec3 lost = mix(color * vec3(0.2, 0.2, 0.34), FOG * 1.7, 0.45 + 0.5 * smoothstep(0.35, 0.65, bank));
	vec3 day = color * mix(vec3(1.12, 0.92, 0.78), vec3(1.16, 1.0, 0.86), bank) + vec3(0.05, 0.02, 0.02);
	vec3 seen = mix(lost, night, clamp(state, 0.0, 1.0));
	return mix(seen, day, clamp(state - 1.0, 0.0, 1.0));
}

void thing(inout vec4 acc, float d, vec2 q, vec3 color, float bend) {
	part(acc, d, q, color, vec2(-26.0, -40.0), vec3(1.5, 1.4, 1.2), vec3(0.62, 0.6, 0.7), bend, 1.5);
}

// One tree, rock or reed that belongs to a ground, its foot at 0.
vec4 grown(int kind, vec2 q, float h) {
	vec4 acc = vec4(0.0);
	float s = 0.8 + 0.5 * fract(h * 17.0);
	q /= s;
	lay(acc, oval(q, vec2(3.0, 1.0), vec2(14.0, 5.0)), vec3(0.03, 0.02, 0.06), 0.4);
	if (kind == 0 || kind == 7) {
		thing(acc, bar(q, vec2(0.0), vec2(0.0, -14.0), 2.4, 1.8), q, vec3(0.4, 0.27, 0.18), 2.0);
		float d = min(length(q - vec2(0.0, -24.0)) - 11.0, min(length(q - vec2(-8.0, -17.0)) - 8.0, length(q - vec2(8.0, -16.0)) - 8.0));
		thing(acc, d + 1.2 * sin(q.x * 1.1) * sin(q.y * 1.1), q, kind == 0 ? vec3(0.32, 0.48, 0.22) : vec3(0.48, 0.5, 0.24), 8.0);
	} else if (kind == 1) {
		for (int i = 0; i < 5; i++) {
			float x = -10.0 + 5.0 * float(i);
			vec2 tip = vec2(x + 2.0 * sin(h * 30.0 + float(i)), -18.0 - 8.0 * fract(h * 9.0 + float(i) * 0.4));
			thing(acc, bar(q, vec2(x * 0.6, 0.0), tip, 1.1, 0.7), q, vec3(0.44, 0.54, 0.24), 1.0);
			thing(acc, bar(q, tip, tip + vec2(0.0, 5.0), 2.0, 1.8), q, vec3(0.46, 0.27, 0.17), 2.0);
		}
	} else if (kind == 2) {
		thing(acc, taper(q - vec2(6.0, 0.0), -19.0, 1.0, 3.0, 10.0), q, vec3(0.58, 0.46, 0.4), 6.0);
		thing(acc, taper(q - vec2(-5.0, 0.0), -30.0, 3.0, 3.0, 11.0), q, vec3(0.64, 0.51, 0.43), 7.0);
	} else if (kind == 3) {
		thing(acc, max(length((q - vec2(0.0, 0.0)) * vec2(1.0, 0.72)) - 14.0, q.y - 1.0), q, vec3(0.82, 0.62, 0.27), 9.0);
		lay(acc, max(length(q * vec2(1.0, 0.72)) - 13.0, max(abs(fract(q.y / 5.0) - 0.5) * 5.0 - 0.5, q.y)), vec3(0.5, 0.33, 0.14), 0.7);
	} else if (kind == 4) {
		for (int i = 0; i < 3; i++) {
			float low = -5.0 - 9.0 * float(i);
			float d = taper(q, low - 16.0, low, 0.4, 13.0 - 3.0 * float(i));
			thing(acc, d, q, vec3(0.26, 0.45, 0.45), 4.0);
			lay(acc, max(d + 1.0, q.x - 2.0 + (q.y - low + 10.0) * 0.4), vec3(0.94, 0.97, 1.0), 0.9);
		}
	} else if (kind == 5) {
		thing(acc, max(length((q - vec2(0.0, 2.0)) * vec2(0.8, 1.0)) - 10.0, q.y - 1.0), q, vec3(0.4, 0.42, 0.45), 6.0);
		lay(acc, abs(oval(q, vec2(0.0, 1.0), vec2(17.0, 4.0))) - 0.8, vec3(0.8, 0.94, 0.96), 0.9);
	} else {
		float d = bar(q, vec2(0.0), vec2(1.0, -40.0), 2.6, 0.7);
		d = min(d, bar(q, vec2(0.0, -17.0), vec2(10.0, -30.0), 1.5, 0.5));
		d = min(d, bar(q, vec2(0.0, -23.0), vec2(-9.0, -35.0), 1.4, 0.5));
		thing(acc, d, q, vec3(0.3, 0.23, 0.23), 2.0);
	}
	return acc;
}

void near_road(vec2 p, out float d, out float at) {
	d = 1.0e9;
	at = 0.0;
	for (int i = 0; i < STEPS - 1; i++) {
		vec2 along = road[i + 1] - road[i];
		float share = clamp(dot(p - road[i], along) / max(dot(along, along), 0.001), 0.0, 1.0);
		float now = length(p - road[i] - along * share);
		if (now < d) {
			d = now;
			at = float(i) + share;
		}
	}
}

vec3 sky(vec2 p, float horizon) {
	float up = clamp(1.0 - p.y / horizon, 0.0, 1.0);
	float along = p.x / area.x;
	vec3 night = mix(vec3(0.17, 0.15, 0.36), vec3(0.05, 0.045, 0.13), up);
	vec3 morning = mix(vec3(1.0, 0.66, 0.42), vec3(0.42, 0.24, 0.46), pow(up, 0.7));
	vec3 color = mix(night, morning, smoothstep(0.35 - 1.6 * risen, 1.0 - 0.5 * risen, along));
	vec2 cell = floor(p / 13.0);
	float star = grain(cell);
	vec2 off = fract(p / 13.0) - 0.5 - 0.6 * (vec2(fract(star * 31.0), fract(star * 57.0)) - 0.5);
	color += vec3(0.8, 0.84, 1.0) * step(0.9, star) * (1.0 - smoothstep(0.03, 0.13, length(off))) * (1.0 - smoothstep(0.3, 0.75, along + risen));
	return color;
}

void fragment() {
	vec2 p = UV * area - origin;
	vec2 whole = UV * area;
	float horizon = room.y * 0.15;
	vec3 color;
	float hills = horizon - 44.0 * waves(vec2(p.x / 130.0, 3.0)) + 10.0;
	float far_hills = horizon - 105.0 * pow(waves(vec2(p.x / 150.0, 9.0)), 1.4) + 6.0;
	if (p.y < hills) {
		color = sky(whole, horizon + 10.0);
		float bright = smoothstep(0.35 - 1.6 * risen, 1.0 - 0.5 * risen, whole.x / area.x);
		if (p.y > far_hills) {
			color = mix(vec3(0.13, 0.12, 0.28), vec3(0.6, 0.34, 0.42), bright);
			color = mix(color, color * 1.7 + 0.04, 1.0 - smoothstep(0.0, 3.0, p.y - far_hills));
		}
		color = mix(INK, color, smoothstep(0.0, 2.6, hills - p.y));
	} else {
		int one;
		int two;
		float border;
		nearest(p, one, two, border);
		float share = 0.5 - 0.5 * smoothstep(0.0, 46.0, border);
		float soft_share = 0.5 - 0.5 * smoothstep(0.0, 120.0, border);
		color = mix(ground_of(one, p), ground_of(two, p), share);
		float state = mix(states[one], states[two], soft_share);
		// The road: ink, a dark edge, worn stones.
		float d;
		float at;
		near_road(p, d, at);
		d += (mottle(p / 13.0) - 0.5) * 5.0;
		vec2 stone = p / vec2(13.0, 10.0);
		stone.x += 0.5 * mod(floor(stone.y), 2.0);
		vec2 seam = abs(fract(stone) - 0.5);
		vec3 paved = vec3(0.68, 0.56, 0.44) * (0.75 + 0.45 * grain(floor(stone)));
		paved *= 1.0 - 0.45 * smoothstep(0.36, 0.48, max(seam.x, seam.y));
		color = mix(color, color * 0.62, 1.0 - smoothstep(18.0, 40.0, d));
		color = mix(color, INK, 1.0 - smoothstep(20.0, 22.0, d));
		color = mix(color, paved, 1.0 - smoothstep(16.5, 18.5, d));
		color = in_state(color, state, p);
		// What has been walked keeps the warmth of the lamps.
		float warm = (1.0 - smoothstep(0.0, 95.0, d)) * (1.0 - smoothstep(walked - 0.6, walked + 0.6, at));
		color += (color * vec3(1.5, 0.86, 0.36) + vec3(0.05, 0.022, 0.006)) * warm * (state > 1.5 ? 0.25 : 1.0);
		// A lantern waits at every open place.
		for (int i = 0; i < STOPS; i++) {
			float open_here = clamp(states[i], 0.0, 1.0) * (1.0 - clamp(states[i] - 1.0, 0.0, 1.0));
			float away = length((p - stops[i] - vec2(0.0, 40.0)) * vec2(1.0, 1.35));
			color += color * vec3(1.5, 0.75, 0.2) * open_here * exp(-away * away / 15000.0);
		}
		// Everything that grows here, the far ones first.
		vec2 cell = vec2(78.0, 58.0);
		vec2 home = floor(p / cell);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 id = home + vec2(float(i), float(j));
				float h = grain(id + 3.0);
				vec2 foot = (id + 0.5 + 0.55 * (vec2(fract(h * 41.0), fract(h * 73.0)) - 0.5)) * cell;
				if (h < 0.4 || foot.y < hills + 24.0 || abs(p.x - foot.x) > 30.0 || foot.y + 12.0 < p.y || foot.y - 60.0 > p.y) {
					continue;
				}
				float road_d;
				float road_at;
				near_road(foot, road_d, road_at);
				bool taken = road_d < 42.0;
				for (int k = 0; k < STOPS; k++) {
					taken = taken || length((foot - stops[k] - vec2(0.0, 10.0)) * vec2(1.0, 0.95)) < 122.0;
				}
				if (taken) {
					continue;
				}
				int kind;
				int other;
				float edge;
				nearest(foot, kind, other, edge);
				vec4 seen = grown(kind, p - foot, h);
				if (seen.a > 0.0) {
					vec3 lit = in_state(seen.rgb, states[kind], foot);
					color = mix(color, lit, seen.a);
				}
			}
		}
		// The air grows thick towards the horizon.
		float away = 1.0 - smoothstep(horizon - 20.0, horizon + room.y * 0.2, p.y);
		vec3 air = mix(vec3(0.16, 0.14, 0.33), vec3(0.85, 0.5, 0.44), smoothstep(0.4 - 1.6 * risen, 1.0 - 0.5 * risen, whole.x / area.x));
		color = mix(color, air, away * 0.55);
	}
	// The morning at the end of the road.
	vec2 sun = vec2(area.x * 0.985, origin.y + horizon * 0.8);
	float glow = exp(-length((whole - sun) * vec2(0.7, 1.0)) / (room.y * 0.3));
	color += vec3(1.0, 0.55, 0.26) * glow * 0.75;
	vec2 rim = abs(UV - 0.5) * 2.0;
	color *= 1.0 - 0.5 * pow(max(rim.x, rim.y), 7.0);
	COLOR = vec4(color, 1.0);
}
