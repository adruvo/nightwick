shader_type canvas_item;
render_mode blend_disabled, unshaded;
// The eight places of the road as painted landmarks, for the journey map, the closing scene and the
// bar of a night. In the order of Places. tools\build_pictures.cmd renders them into
// assets\pictures. Units of a cell: 128 by 128, the middle at 0, 0, the ground at y 44.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"

uniform vec2 cells = vec2(4.0, 2.0);

const vec2 LAMP = vec2(-46.0, -52.0);
const vec3 WARM = vec3(2.9, 2.5, 2.0);
const vec3 COLD = vec3(0.42, 0.42, 0.58);
const vec3 STONE = vec3(0.56, 0.53, 0.56);
const vec3 WOOD = vec3(0.5, 0.33, 0.2);

// The distance to an ellipse that keeps an ink line even all around it.
float egg(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	float k = length(q);
	return k * (k - 1.0) / max(length(q / r), 0.0001);
}

void body(inout vec4 acc, float d, vec2 u, vec3 color, float bend) {
	part(acc, d, u, color * (0.86 + 0.28 * mottle(u * 0.35)), LAMP, WARM, COLD, bend, 1.7);
}

// Only on what is there already: moss, bricks, snow.
void over_it(inout vec4 acc, float d, vec3 color, float strength) {
	acc.rgb = mix(acc.rgb, color, (1.0 - smoothstep(-soft, soft, d)) * strength * step(0.5, acc.a));
}

void mound(inout vec4 acc, vec2 u, vec3 color, float wide, float high) {
	float top = 44.0 - high * exp(-u.x * u.x / (wide * wide * 0.32)) + 1.6 * sin(u.x * 0.21);
	float d = max(top - u.y, egg(u, vec2(0.0, 42.0), vec2(wide, 15.0)));
	d = max(d, -100.0);
	body(acc, min(d, max(egg(u, vec2(0.0, 45.0), vec2(wide, 12.0)), -9.0)), u, color, 9.0);
}

float standing(vec2 u, vec2 foot, float high, float wide, float lean) {
	vec2 q = u - foot;
	q.x += q.y * lean;
	float d = taper(q, -high, 4.0, wide * 0.62, wide);
	return max(d, dot(q - vec2(wide * 0.2, -high + 2.0), normalize(vec2(0.55, -1.0))));
}

void pine(inout vec4 acc, vec2 u, vec2 foot, float high, vec3 color, float snow) {
	vec2 q = u - foot;
	body(acc, bar(q, vec2(0.0, 2.0), vec2(0.0, -high * 0.3), 2.2, 1.8), u, WOOD * 0.7, 2.0);
	for (int i = 0; i < 3; i++) {
		float low = -high * (0.14 + 0.24 * float(i));
		float wide = high * (0.32 - 0.075 * float(i));
		float d = taper(q, low - high * 0.4, low + 1.5 * sin(q.x * 0.9), 0.4, wide);
		body(acc, d, u, color, 5.0);
		over_it(acc, max(d + 1.0, q.x - 0.1 * high + (q.y - low + high * 0.3) * 0.4), vec3(0.92, 0.95, 1.0), snow);
	}
}

void dead_tree(inout vec4 acc, vec2 u, vec2 foot, float high, float side) {
	vec2 q = (u - foot) * vec2(side, 1.0);
	float d = bar(q, vec2(0.0, 3.0), vec2(2.0, -high), 3.8, 0.8);
	d = min(d, bar(q, vec2(1.0, -high * 0.42), vec2(13.0, -high * 0.72), 2.0, 0.5));
	d = min(d, bar(q, vec2(1.0, -high * 0.58), vec2(-11.0, -high * 0.86), 1.8, 0.5));
	d = min(d, bar(q, vec2(8.0, -high * 0.6), vec2(9.0, -high * 0.86), 1.2, 0.4));
	d = min(d, bar(q, vec2(-6.0, -high * 0.74), vec2(-5.0, -high * 0.98), 1.0, 0.4));
	body(acc, d, u, vec3(0.3, 0.24, 0.25), 3.0);
}

void window(inout vec4 acc, vec2 u, vec2 at, vec2 size) {
	float d = box(u, at, size, 1.6);
	lay(acc, d - 1.4, INK, 1.0);
	lay(acc, d, mix(vec3(1.0, 0.56, 0.16), vec3(1.0, 0.92, 0.62), smoothstep(0.0, -size.x, d)), 1.0);
}

vec4 land(int id, vec2 u) {
	vec4 acc = vec4(0.0);
	if (id == 0) { // the standing stones
		mound(acc, u, vec3(0.4, 0.5, 0.27), 60.0, 13.0);
		body(acc, standing(u, vec2(-14.0, 28.0), 40.0, 8.0, 0.05), u, STONE * 0.74, 6.0);
		body(acc, standing(u, vec2(16.0, 28.0), 38.0, 8.0, -0.04), u, STONE * 0.74, 6.0);
		body(acc, box(turned(u - vec2(0.0, -13.0), -0.05), vec2(0.0), vec2(26.0, 5.5), 2.0), u, STONE * 0.86, 5.0);
		vec4 rows[4] = {vec4(-45.0, 40.0, 40.0, 0.12), vec4(44.0, 41.0, 46.0, -0.1), vec4(-22.0, 47.0, 58.0, -0.04), vec4(25.0, 48.0, 27.0, 0.16)};
		for (int i = 0; i < 4; i++) {
			float d = standing(u, rows[i].xy, rows[i].z, 8.6 + rows[i].z * 0.05, rows[i].w);
			body(acc, d, u, STONE * 1.06, 7.0);
			over_it(acc, max(d + 1.5, rows[i].y - rows[i].z * 0.24 + 4.0 * mottle(u * 0.3) - u.y), vec3(0.36, 0.46, 0.22), 0.55);
			vec2 sign = rows[i].xy - vec2(0.0, rows[i].z * 0.58);
			over_it(acc, min(ring(u, sign, 4.6, 0.8), bar(u, sign + vec2(0.0, -7.0), sign + vec2(0.0, 7.0), 0.7, 0.7)), vec3(0.17, 0.15, 0.2), 0.7);
		}
	} else if (id == 1) { // the fen: a hut on stilts over still water
		float pond = egg(u, vec2(0.0, 40.0), vec2(61.0, 17.0)) + 3.0 * sin(u.x * 0.16);
		body(acc, pond - 3.0, u, vec3(0.33, 0.38, 0.22), 5.0);
		lay(acc, pond, vec3(0.2, 0.42, 0.45), 1.0);
		over_it(acc, max(pond + 2.0, abs(fract(u.y / 6.5 + 0.2 * sin(u.x * 0.12)) - 0.5) * 6.5 - 0.7), vec3(0.55, 0.78, 0.76), 0.6 * step(0.35, mottle(u * vec2(0.09, 0.4))));
		for (int i = 0; i < 4; i++) {
			float x = -21.0 + 14.0 * float(i);
			body(acc, bar(u, vec2(x, 2.0), vec2(x + (float(i) - 1.5) * 2.2, 38.0 + 2.0 * float(i % 2)), 2.2, 1.8), u, WOOD * 0.8, 2.0);
		}
		body(acc, box(u, vec2(0.0, 5.0), vec2(33.0, 3.2), 1.0), u, WOOD * 1.15, 3.0);
		body(acc, box(u, vec2(-1.0, -10.0), vec2(21.0, 13.0), 1.0), u, WOOD, 9.0);
		over_it(acc, max(box(u, vec2(-1.0, -10.0), vec2(20.0, 12.0), 1.0), abs(fract(u.x / 6.0) - 0.5) * 6.0 - 0.5), vec3(0.16, 0.1, 0.1), 0.6);
		body(acc, taper(turned(u - vec2(-1.0, -21.0), 0.04), -25.0, 3.0 + 1.4 * sin(u.x * 0.8), 3.0, 31.0), u, vec3(0.6, 0.5, 0.27), 9.0);
		window(acc, u, vec2(-9.0, -8.0), vec2(4.4, 5.0));
		lay(acc, box(u, vec2(9.0, -5.5), vec2(5.0, 8.5), 2.0), vec3(0.13, 0.08, 0.1), 1.0);
		for (int i = 0; i < 9; i++) {
			float x = i < 5 ? -56.0 + 6.0 * float(i) : 34.0 + 6.4 * float(i - 5);
			float tall = 25.0 + 9.0 * fract(float(i) * 0.618);
			vec2 tip = vec2(x + 3.0 * sin(float(i) * 2.0), 46.0 - tall);
			body(acc, bar(u, vec2(x, 47.0), tip, 1.4, 0.8), u, vec3(0.42, 0.52, 0.24), 1.0);
			body(acc, bar(u, tip, tip + vec2(0.0, 7.0), 2.5, 2.3), u, vec3(0.46, 0.26, 0.16), 2.0);
		}
	} else if (id == 2) { // the broken bridge over the gorge
		for (int k = 0; k < 2; k++) {
			float side = k == 0 ? -1.0 : 1.0;
			vec2 q = vec2(u.x * side, u.y);
			// A pier, half an arch, the deck, its wall.
			float hole = length((q - vec2(33.0, 32.0)) * vec2(1.0, 0.82)) - 15.0;
			float deck = box(q, vec2(38.0, 4.0), vec2(25.0, 11.0), 1.0);
			deck = max(deck, 13.0 + 3.0 * sin(u.y * 0.9 + float(k) * 2.0) - q.x);
			float stonework = min(deck, max(box(q, vec2(38.0, 30.0), vec2(25.0, 24.0), 1.0), -min(hole, box(q, vec2(33.0, 46.0), vec2(15.0, 14.0), 0.0))));
			stonework = max(stonework, 16.0 - q.x + max(u.y - 14.0, 0.0) * 0.1);
			body(acc, stonework, u, STONE * vec3(1.05, 0.95, 0.86), 7.0);
			vec2 brick = vec2(u.x + 5.0 * mod(floor(u.y / 6.0), 2.0), u.y);
			over_it(acc, max(stonework + 1.0, min(abs(fract(brick.x / 10.0) - 0.5) * 10.0, abs(fract(brick.y / 6.0) - 0.5) * 6.0) - 0.45), vec3(0.2, 0.16, 0.2), 0.55);
			for (int i = 0; i < 4; i++) {
				body(acc, box(q, vec2(21.0 + 12.6 * float(i), -10.0), vec2(4.6, 5.0), 1.0), u, STONE * 1.12, 3.0);
			}
			body(acc, box(q, vec2(56.0, -18.0), vec2(5.4, 13.0), 1.0), u, STONE * 1.1, 4.0);
			window(acc, u, vec2(56.0 * side, -34.0), vec2(3.6, 4.6));
			body(acc, taper(u - vec2(56.0 * side, 0.0), -47.0, -39.0, 1.0, 7.4), u, vec3(0.42, 0.3, 0.26), 3.0);
		}
		for (int i = 0; i < 6; i++) {
			float x = -13.0 + 5.2 * float(i);
			float sag = 5.0 - 0.034 * x * x;
			body(acc, box(turned(u - vec2(x, sag - 2.0), 0.14 * sin(float(i) * 2.3)), vec2(0.0), vec2(2.1, 2.6), 0.6), u, WOOD * 1.2, 2.0);
		}
		lay(acc, abs(u.y + 11.0 - 6.0 + 0.026 * u.x * u.x) - 0.7 + max(abs(u.x) - 16.0, 0.0), WOOD * 0.7, 1.0);
		over_it(acc, egg(u, vec2(0.0, 58.0), vec2(70.0, 14.0)), vec3(0.62, 0.5, 0.62), 0.5);
	} else if (id == 3) { // the mill, its sails turn on the map
		mound(acc, u, vec3(0.66, 0.5, 0.25), 60.0, 11.0);
		over_it(acc, max(38.0 - u.y, abs(fract((u.y + 0.1 * u.x) / 5.0) - 0.5) * 5.0 - 0.7), vec3(0.4, 0.26, 0.13), 0.7);
		body(acc, box(u, vec2(31.0, 27.0), vec2(16.0, 11.0), 1.0), u, vec3(0.6, 0.46, 0.34), 7.0);
		body(acc, taper(u - vec2(31.0, 0.0), 2.0, 18.0, 9.0, 20.0), u, vec3(0.56, 0.27, 0.18), 6.0);
		window(acc, u, vec2(34.0, 27.0), vec2(3.4, 4.0));
		body(acc, taper(u - vec2(-6.0, 0.0), -26.0, 39.0, 12.5, 21.0), u, vec3(0.74, 0.62, 0.48), 13.0);
		over_it(acc, max(taper(u - vec2(-6.0, 0.0), -26.0, 39.0, 11.0, 20.0), min(ring(u, vec2(-12.0, 18.0), 6.0, 0.6), min(ring(u, vec2(3.0, 28.0), 7.0, 0.6), ring(u, vec2(1.0, 1.0), 5.0, 0.6)))), vec3(0.36, 0.26, 0.24), 0.6);
		body(acc, taper(u - vec2(-6.0, 0.0), -46.0, -24.0, 2.0, 17.5), u, vec3(0.5, 0.23, 0.17), 8.0);
		window(acc, u, vec2(-6.0, 4.0), vec2(3.6, 5.0));
		lay(acc, box(u, vec2(-6.0, 31.0), vec2(5.4, 8.5), 3.0), vec3(0.14, 0.08, 0.09), 1.0);
	} else if (id == 4) { // the ice: pines, a frozen boat
		mound(acc, u, vec3(0.78, 0.88, 0.98), 61.0, 6.0);
		over_it(acc, min(bar(u, vec2(-40.0, 42.0), vec2(2.0, 50.0), 0.5, 1.0), min(bar(u, vec2(2.0, 50.0), vec2(40.0, 43.0), 1.0, 0.4), bar(u, vec2(2.0, 50.0), vec2(8.0, 39.0), 0.9, 0.3))), vec3(0.24, 0.42, 0.62), 0.9);
		pine(acc, u, vec2(-31.0, 38.0), 74.0, vec3(0.24, 0.42, 0.42), 0.9);
		pine(acc, u, vec2(-49.0, 42.0), 46.0, vec3(0.26, 0.44, 0.44), 0.9);
		pine(acc, u, vec2(46.0, 40.0), 54.0, vec3(0.24, 0.42, 0.42), 0.9);
		vec2 b = turned(u - vec2(8.0, 33.0), 0.16);
		body(acc, bar(b, vec2(2.0, 0.0), vec2(2.0, -52.0), 2.0, 1.2), u, WOOD, 2.0);
		body(acc, bar(b, vec2(-13.0, -36.0), vec2(16.0, -39.0), 1.4, 1.2), u, WOOD, 2.0);
		body(acc, max(max(b.x - 16.0 + (b.y + 36.0) * 0.12, -b.x + 4.0), max(-36.0 - b.y, b.y + 9.0 + 5.0 * sin(b.x * 0.9))), u, vec3(0.68, 0.64, 0.66), 5.0);
		body(acc, max(length((b - vec2(1.0, -16.0)) * vec2(0.86, 1.0)) - 27.0, -4.0 - b.y), u, WOOD * 1.1, 7.0);
		over_it(acc, max(box(b, vec2(1.0, 2.0), vec2(28.0, 6.0), 0.0), abs(fract(b.y / 4.5) - 0.5) * 4.5 - 0.5), vec3(0.18, 0.1, 0.1), 0.6);
		over_it(acc, box(b, vec2(1.0, -3.0), vec2(28.0, 1.7), 1.0), vec3(0.94, 0.97, 1.0), 0.9);
		body(acc, egg(u, vec2(8.0, 46.0), vec2(30.0, 5.0)), u, vec3(0.84, 0.92, 1.0), 4.0);
	} else if (id == 5) { // the lighthouse on its rock
		for (int i = 0; i < 6; i++) {
			vec2 c = vec2(-45.0 + 18.0 * float(i), 40.0 - 7.0 * sin(float(i) * 0.63) + 2.0 * float(i % 2));
			body(acc, box(turned(u - c, 0.7 + 0.4 * float(i)), vec2(0.0), vec2(12.0, 10.0), 4.0), u, vec3(0.38, 0.4, 0.42), 6.0);
		}
		float tower = taper(u - vec2(-6.0, 0.0), -34.0, 34.0, 10.0, 17.0);
		body(acc, tower, u, vec3(0.86, 0.8, 0.74), 11.0);
		over_it(acc, max(tower + 1.0, abs(mod(u.y + 34.0, 34.0) - 24.0) - 7.5), vec3(0.66, 0.2, 0.15), 0.85);
		body(acc, box(u, vec2(-6.0, -35.0), vec2(15.5, 2.8), 1.0), u, vec3(0.34, 0.32, 0.38), 3.0);
		window(acc, u, vec2(-6.0, -44.0), vec2(7.0, 6.6));
		body(acc, box(u, vec2(-6.0, -44.0), vec2(1.0, 7.0), 0.4), u, vec3(0.3, 0.28, 0.34), 1.0);
		body(acc, max(taper(u - vec2(-6.0, 0.0), -60.0, -50.0, 1.4, 11.0), (u.x - 2.0) * 0.8 + (u.y + 55.0) * 0.9), u, vec3(0.62, 0.2, 0.15), 4.0);
		window(acc, u, vec2(-6.0, -6.0), vec2(2.6, 4.0));
		lay(acc, box(u, vec2(-6.0, 27.0), vec2(4.4, 7.0), 3.0), vec3(0.15, 0.09, 0.1), 1.0);
		body(acc, box(u, vec2(25.0, 23.0), vec2(12.0, 8.0), 1.0), u, vec3(0.74, 0.68, 0.62), 5.0);
		body(acc, taper(u - vec2(25.0, 0.0), 4.0, 16.0, 6.0, 15.0), u, vec3(0.4, 0.3, 0.32), 5.0);
		window(acc, u, vec2(27.0, 23.0), vec2(2.8, 3.2));
		float foam = abs(egg(u, vec2(0.0, 48.0), vec2(57.0, 9.0)) + 2.4 * sin(u.x * 0.42)) - 1.3;
		lay(acc, max(max(foam, 45.0 - u.y), abs(u.x) - 50.0), vec3(0.86, 0.96, 0.98), 0.9);
	} else if (id == 6) { // the burnt wood with its kiln
		mound(acc, u, vec3(0.42, 0.31, 0.28), 60.0, 8.0);
		dead_tree(acc, u, vec2(-47.0, 40.0), 62.0, 1.0);
		dead_tree(acc, u, vec2(-24.0, 36.0), 84.0, -1.0);
		dead_tree(acc, u, vec2(48.0, 38.0), 74.0, -1.0);
		dead_tree(acc, u, vec2(3.0, 35.0), 58.0, 1.0);
		float kiln = max(length((u - vec2(17.0, 45.0)) * vec2(0.95, 0.86)) - 30.0, u.y - 47.0);
		body(acc, box(u, vec2(17.0, 15.0), vec2(6.0, 8.0), 1.0), u, vec3(0.4, 0.27, 0.23), 4.0);
		body(acc, kiln, u, vec3(0.52, 0.34, 0.26), 13.0);
		over_it(acc, max(kiln + 1.0, abs(fract((length(u - vec2(17.0, 45.0))) / 8.0) - 0.5) * 8.0 - 0.6), vec3(0.2, 0.12, 0.12), 0.6);
		float mouth = max(length(u - vec2(17.0, 42.0)) - 10.0, u.y - 47.0);
		lay(acc, mouth - 2.6, INK, 1.0);
		lay(acc, mouth, mix(vec3(1.0, 0.34, 0.06), vec3(1.0, 0.86, 0.46), smoothstep(12.0, 0.0, length(u - vec2(17.0, 48.0)))), 1.0);
		for (int i = 0; i < 4; i++) {
			body(acc, length(u - vec2(-30.0 + 9.0 * float(i % 3) + (i == 3 ? 9.0 : 0.0), i == 3 ? 37.0 : 44.0)) - 4.6, u, WOOD * 1.25, 4.0);
		}
	} else { // the last hill: a path around it to a cold beacon
		float rise = 46.0 - 78.0 * exp(-u.x * u.x / 1050.0);
		float hill = max((rise - u.y) * 0.62, egg(u, vec2(0.0, 6.0), vec2(62.0, 50.0)));
		body(acc, hill, u, vec3(0.46, 0.5, 0.34), 26.0);
		over_it(acc, max(hill + 1.0, abs(fract((u.y - rise) / 15.0) - 0.5) * 15.0 - 0.6), vec3(0.24, 0.26, 0.22), 0.5);
		// The path winds up, narrower the higher it gets.
		float up = clamp((50.0 - u.y) / 80.0, 0.0, 1.0);
		float way = abs(u.x - 34.0 * (1.0 - up) * (1.0 - 0.3 * up) * sin(up * 11.0 + 0.6)) * mix(0.42, 0.62, up) - mix(3.6, 1.9, up);
		way = max(way, hill + 3.0);
		over_it(acc, way - 1.5, INK, 0.8);
		over_it(acc, way, vec3(0.88, 0.72, 0.5) * (0.85 + 0.3 * mottle(u * 0.5)), 1.0);
		body(acc, bar(u, vec2(-8.0, -28.0), vec2(-3.0, -48.0), 1.8, 1.4), u, WOOD, 2.0);
		body(acc, bar(u, vec2(8.0, -28.0), vec2(3.0, -48.0), 1.8, 1.4), u, WOOD, 2.0);
		body(acc, max(length(u - vec2(0.0, -50.0)) - 9.0, -50.0 - u.y), u, vec3(0.42, 0.38, 0.44), 5.0);
		vec2 f = u - vec2(0.0, -50.0);
		float fire_d = smin(length(f - vec2(0.0, -4.0)) - 5.0, bar(f, vec2(0.0, -4.0), vec2(1.5, -13.0), 4.0, 0.3), 1.5);
		lay(acc, fire_d - 1.6, INK, 1.0);
		lay(acc, fire_d, mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.92, 0.6), smoothstep(0.0, -4.0, fire_d)), 1.0);
	}
	return acc;
}

void fragment() {
	vec2 at = UV * cells;
	COLOR = land(int(at.x) + int(at.y) * int(cells.x), (fract(at) - 0.5) * 140.0);
}
