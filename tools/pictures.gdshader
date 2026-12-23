shader_type canvas_item;
render_mode blend_disabled, unshaded;
// The painted signs of the ember tree, the powers, the twists and the achievements, in the same hand
// as the keeper and the posts: ink around every part, a lamp at the upper left. One cell each, in
// the order of PictureSheet.NAMES. tools\build_pictures.cmd renders them into assets\pictures.
// Units of a cell: 64 by 64, the middle at 0, 0, y down.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/ink.gdshaderinc"

uniform vec2 cells = vec2(8.0, 5.0);

const vec2 LAMP = vec2(-15.0, -20.0);
const vec3 WARM = vec3(1.9, 1.42, 0.92);
const vec3 COLD = vec3(0.5, 0.46, 0.62);
const vec3 IRON = vec3(0.36, 0.35, 0.44);
const vec3 BRASS = vec3(0.78, 0.52, 0.24);
const vec3 WOOD = vec3(0.52, 0.32, 0.18);
const vec3 BONE = vec3(0.86, 0.8, 0.7);
const vec3 HOT = vec3(1.0, 0.4, 0.08);
const vec3 GOLD = vec3(1.0, 0.74, 0.24);
const vec3 PALE = vec3(1.0, 0.95, 0.76);
const vec3 NIGHT = vec3(0.46, 0.46, 0.9);

void solid_part(inout vec4 acc, float d, vec2 u, vec3 color, float bend) {
	part(acc, d, u, color, LAMP, WARM, COLD, bend, 2.4);
}

// Something that shines: no shadow on it, an ink line, a hotter middle.
void shining(inout vec4 acc, float d, vec3 edge, vec3 middle, float deep) {
	lay(acc, d - 2.4, INK, 1.0);
	lay(acc, d, mix(edge, middle, smoothstep(0.0, -deep, d)), 1.0);
}

// The distance to an ellipse that keeps an ink line even all around it.
float egg(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	float k = length(q);
	return k * (k - 1.0) / max(length(q / r), 0.0001);
}

// A flame that stands on foot.
float flame_at(vec2 u, vec2 foot, float high, float r) {
	vec2 q = u - foot;
	q.x += 0.16 * high * sin(clamp(-q.y / high, 0.0, 1.0) * 3.6) * clamp(-q.y / high, 0.0, 1.0);
	return smin(length(q - vec2(0.0, -r)) - r, bar(q, vec2(0.0, -r), vec2(0.0, -high), r * 0.92, 0.4), 2.0);
}

void burn(inout vec4 acc, vec2 u, vec2 foot, float high, float r) {
	shining(acc, flame_at(u, foot, high, r), HOT, GOLD, r * 0.7);
	lay(acc, flame_at(u, foot - vec2(0.0, r * 0.18), high * 0.52, r * 0.52), PALE, 1.0);
}

float arrow(vec2 u, vec2 from, vec2 to, float thick) {
	vec2 way = normalize(to - from);
	vec2 side = vec2(-way.y, way.x);
	float d = bar(u, from, to - way * thick, thick, thick);
	d = min(d, bar(u, to, to - way * thick * 3.6 + side * thick * 3.0, thick * 0.9, thick * 0.9));
	return min(d, bar(u, to, to - way * thick * 3.6 - side * thick * 3.0, thick * 0.9, thick * 0.9));
}

float bow(vec2 u, vec2 c, float r, float thick, float from, float to) {
	// An arc from one angle to another, round at both ends.
	vec2 q = u - c;
	float middle = (from + to) * 0.5;
	float half_wide = (to - from) * 0.5;
	float a = atan(q.y, q.x) - middle;
	a -= 6.2831853 * floor(a / 6.2831853 + 0.5);
	float d = abs(length(q) - r) - thick;
	if (abs(a) > half_wide) {
		vec2 one = c + r * vec2(cos(from), sin(from));
		vec2 two = c + r * vec2(cos(to), sin(to));
		d = min(length(u - one), length(u - two)) - thick;
	}
	return d;
}

// The heads of the posts, not the posts: a medallion of the tree is as small as a fingernail on a
// phone, and there a whole post on its foot is a dark stick. Few parts, large and bright.
const vec3 STEEL = vec3(0.62, 0.64, 0.8);

vec4 post_sign(vec4 acc, vec2 u, int type) {
	vec2 h = vec2(abs(u.x), u.y);
	switch (type) {
		case 0: { // spark: a ball of lightning in a fork
			float fork = min(bar(h, vec2(0.0, 18.0), vec2(17.0, 6.0), 4.0, 4.0), bar(h, vec2(17.0, 6.0), vec2(14.0, -20.0), 4.0, 1.4));
			solid_part(acc, min(fork, bar(u, vec2(0.0, 18.0), vec2(0.0, 28.0), 5.0, 5.0)), u, STEEL, 3.6);
			float star = min(bar(h, vec2(0.0, -6.0), vec2(20.0, -6.0), 4.0, 0.2), bar(u, vec2(0.0, -28.0), vec2(0.0, 13.0), 0.2, 4.0));
			shining(acc, smin(length(u - vec2(0.0, -6.0)) - 10.0, star, 4.0), GOLD, PALE, 5.0);
			break;
		}
		case 1: { // bell
			shining(acc, length(u - vec2(0.0, 20.0)) - 6.0, HOT, GOLD, 5.0);
			solid_part(acc, ring(u, vec2(0.0, -23.0), 5.0, 1.8), u, BRASS, 2.0);
			float side = 9.0 + 11.0 * smoothstep(-14.0, 16.0, u.y) + 4.0 * smoothstep(10.0, 18.0, u.y);
			float bell = max(abs(u.x) - side, max(-12.0 - u.y, u.y - 17.0)) * 0.85;
			bell = smin(bell, length(u - vec2(0.0, -10.0)) - 10.0, 4.0);
			vec3 bronze = vec3(0.42, 0.86, 0.62) * (1.0 - 0.45 * smoothstep(1.8, 0.8, abs(u.y - 9.0)));
			solid_part(acc, bell, u, bronze, 8.0);
			break;
		}
		case 2: { // prism: a crystal
			vec2 c = turned(u, -0.22);
			float gem = max(abs(c.x) - 12.5, max(-(c.y + 29.0) + abs(c.x) * 1.35, c.y - 27.0 + abs(c.x) * 0.9)) * 0.72;
			lay(acc, gem - 2.4, INK, 1.0);
			float face = c.x < -4.0 ? 0.35 : (c.x < 5.0 ? 1.0 : 0.62);
			vec3 amber = mix(vec3(0.72, 0.12, 0.04), vec3(1.0, 0.56, 0.14), face);
			lay(acc, gem, amber + PALE * 0.55 * exp(-pow(length((c - vec2(0.5, 0.0)) / vec2(4.0, 15.0)), 2.0)), 1.0);
			lay(acc, max(gem + 1.5, min(abs(c.x + 4.0), abs(c.x - 5.0)) - 0.9), PALE, 0.8);
			break;
		}
		case 3: { // mortar: a pot that has just thrown its coal
			vec2 c = turned(u - vec2(-3.0, 10.0), -0.5);
			solid_part(acc, min(length(c - vec2(0.0, 6.0)) - 14.0, box(c, vec2(0.0, -3.0), vec2(13.0, 10.0), 2.0)), u, STEEL * 0.86, 8.0);
			solid_part(acc, box(c, vec2(0.0, -11.0), vec2(16.0, 4.0), 2.0), u, BRASS * 1.2, 3.4);
			lay(acc, egg(c, vec2(0.0, -13.0), vec2(11.0, 3.0)), HOT, 1.0);
			shining(acc, length(u - vec2(15.0, -18.0)) - 8.0, HOT, PALE, 6.0);
			break;
		}
		case 4: // burning glass
			solid_part(acc, bar(u, vec2(11.0, 13.0), vec2(22.0, 26.0), 4.4, 5.0), u, WOOD * 1.3, 4.0);
			solid_part(acc, length(u - vec2(-3.0, -5.0)) - 23.0, u, BRASS * 1.15, 4.0);
			shining(acc, length(u - vec2(-3.0, -5.0)) - 16.0, vec3(0.2, 0.68, 0.7), vec3(0.62, 1.0, 0.94), 13.0);
			lay(acc, bow(u, vec2(-3.0, -5.0), 10.5, 2.0, 3.3, 4.5), vec3(1.0), 0.95);
			break;
		case 5: { // horn, and what it blows
			float horn = bar(u, vec2(-25.0, 15.0), vec2(-10.0, 15.0), 3.0, 5.0);
			horn = min(horn, bar(u, vec2(-10.0, 15.0), vec2(4.0, 3.0), 5.0, 8.5));
			horn = min(horn, bar(u, vec2(4.0, 3.0), vec2(8.0, -11.0), 8.5, 13.0));
			solid_part(acc, horn, u, BONE * 1.1, 7.0);
			vec2 mouth = turned(u - vec2(9.5, -14.0), 0.28);
			solid_part(acc, egg(mouth, vec2(0.0), vec2(16.0, 7.0)), u, BRASS * 1.2, 3.0);
			lay(acc, egg(mouth, vec2(0.0), vec2(11.5, 4.2)), vec3(0.24, 0.08, 0.05), 1.0);
			solid_part(acc, box(turned(u - vec2(-9.0, 14.0), 0.35), vec2(0.0), vec2(2.6, 7.6), 1.4), u, BRASS * 1.2, 2.0);
			break;
		}
		case 6: // torch: a basket of fire
			solid_part(acc, bar(u, vec2(0.0, 14.0), vec2(0.0, 28.0), 4.6, 4.0), u, WOOD * 1.3, 4.0);
			burn(acc, u, vec2(0.0, 10.0), 38.0, 14.0);
			solid_part(acc, taper(u, 5.0, 17.0, 17.0, 9.0), u, STEEL * 0.8, 4.0);
			for (int i = 0; i < 3; i++) {
				lay(acc, box(u, vec2(-8.0 + 8.0 * float(i), 10.5), vec2(2.0, 3.0), 0.8), GOLD, 1.0);
			}
			break;
		default: { // ember wire: between two pegs
			for (int i = 0; i < 2; i++) {
				float x = -20.0 + 40.0 * float(i);
				solid_part(acc, bar(u, vec2(x, 26.0), vec2(x, -14.0), 5.0, 4.4), u, WOOD * 1.3, 4.0);
				shining(acc, length(u - vec2(x, -19.0)) - 6.6, GOLD, PALE, 5.0);
			}
			for (int i = 0; i < 2; i++) {
				float y = -8.0 + 17.0 * float(i) + 4.0 * cos(u.x * 0.16);
				shining(acc, max(abs(u.y - y) - 2.6, abs(u.x) - 19.0), HOT, PALE, 2.6);
			}
			break;
		}
	}
	return acc;
}

vec4 picture(int id, vec2 u) {
	vec4 acc = vec4(0.0);
	switch (id) {
		case 0: // flame
			burn(acc, u, vec2(0.0, 25.0), 48.0, 15.0);
			break;
		case 1: { // dawn: the sun over a dark hill
			for (int i = 0; i < 7; i++) {
				float a = PI + PI * (float(i) + 0.5) / 7.0;
				vec2 way = vec2(cos(a), sin(a));
				shining(acc, bar(u, vec2(0.0, 9.0) + way * 20.0, vec2(0.0, 9.0) + way * 28.0, 2.4, 1.2), GOLD, PALE, 2.0);
			}
			shining(acc, max(length(u - vec2(0.0, 9.0)) - 14.0, u.y - 12.0), HOT, PALE, 11.0);
			solid_part(acc, max(length((u - vec2(-2.0, 60.0)) * vec2(0.85, 1.0)) - 50.0, max(abs(u.x) - 28.0, u.y - 24.0)), u, vec3(0.3, 0.34, 0.52), 9.0);
			break;
		}
		case 2: // glass
			solid_part(acc, ring(u, vec2(0.0, -23.0), 5.0, 1.6), u, BRASS, 2.0);
			shining(acc, box(u, vec2(0.0, 1.0), vec2(13.0, 16.0), 4.0), vec3(0.62, 0.3, 0.12), vec3(1.0, 0.7, 0.3), 12.0);
			lay(acc, flame_at(u, vec2(0.0, 14.0), 20.0, 6.0), PALE, 1.0);
			for (int i = 0; i < 2; i++) {
				solid_part(acc, box(u, vec2(-13.0 + 26.0 * float(i), 1.0), vec2(1.6, 17.0), 1.0), u, IRON, 2.0);
			}
			solid_part(acc, taper(u, -21.0, -14.0, 7.0, 18.0), u, BRASS, 4.0);
			solid_part(acc, box(u, vec2(0.0, 20.0), vec2(18.0, 4.0), 2.0), u, BRASS, 4.0);
			break;
		case 3: // pulse: rings that run out from a spark
			shining(acc, ring(u, vec2(0.0), 25.0, 1.8), vec3(0.78, 0.3, 0.1), HOT, 2.0);
			shining(acc, ring(u, vec2(0.0), 16.0, 2.4), HOT, GOLD, 2.4);
			shining(acc, length(u) - 7.5, GOLD, PALE, 5.0);
			break;
		case 4: // oil
			shining(acc, smin(length(u - vec2(0.0, 8.0)) - 16.0, bar(u, vec2(0.0, 6.0), vec2(0.0, -26.0), 14.0, 0.6), 3.0), vec3(0.74, 0.32, 0.06), vec3(1.0, 0.7, 0.2), 14.0);
			lay(acc, bow(u, vec2(0.0, 8.0), 10.5, 1.5, 2.3, 3.6), PALE, 0.9);
			break;
		case 5: // ember
			shining(acc, length(u - vec2(-3.0, -18.0)) - 5.5, HOT, GOLD, 4.0);
			shining(acc, length(u - vec2(13.0, -3.0)) - 8.5, HOT, GOLD, 6.0);
			shining(acc, length((u - vec2(-9.0, 11.0)) * vec2(1.0, 1.06)) - 13.0, vec3(0.9, 0.26, 0.05), GOLD, 10.0);
			lay(acc, length(u - vec2(-11.0, 8.0)) - 4.0, PALE, 1.0);
			lay(acc, length(u - vec2(12.0, -5.0)) - 2.6, PALE, 1.0);
			break;
		case 6: // horde: horned heads in the dark
			for (int i = 0; i < 3; i++) {
				vec2 c = i == 0 ? vec2(-14.0, -8.0) : (i == 1 ? vec2(15.0, -10.0) : vec2(0.0, 10.0));
				float s = i == 2 ? 1.25 : 0.95;
				vec2 q = (u - c) / s;
				float head = length(q * vec2(1.0, 0.94)) - 12.0;
				vec2 h = vec2(abs(q.x), q.y);
				solid_part(acc, bar(h, vec2(7.0, -8.0), vec2(12.0, -18.0), 3.4, 0.6) * s, u, BONE, 3.0);
				solid_part(acc, head * s, u, vec3(0.42, 0.38, 0.7), 9.0);
				lay(acc, (length((h - vec2(4.6, -0.5)) * vec2(1.0, 0.8)) - 2.7) * s, vec3(0.6, 1.0, 1.0), 1.0);
			}
			break;
		case 7: { // slot: a place for one more post
			solid_part(acc, egg(u, vec2(-5.0, 20.0), vec2(21.0, 7.0)), u, vec3(0.5, 0.46, 0.48), 4.0);
			solid_part(acc, bar(u, vec2(-5.0, 19.0), vec2(-5.0, -14.0), 4.6, 3.6), u, WOOD, 4.0);
			shining(acc, length(u - vec2(-5.0, -17.0)) - 8.0, HOT, PALE, 6.0);
			float plus = min(box(u, vec2(18.0, -2.0), vec2(10.0, 3.0), 1.0), box(u, vec2(18.0, -2.0), vec2(3.0, 10.0), 1.0));
			shining(acc, plus, GOLD, PALE, 3.0);
			break;
		}
		case 8: { // damage: a bolt
			float bolt = bar(u, vec2(8.0, -27.0), vec2(-9.0, 1.0), 2.0, 5.6);
			bolt = min(bolt, bar(u, vec2(-9.0, 1.0), vec2(9.0, -2.0), 4.6, 4.6));
			bolt = min(bolt, bar(u, vec2(9.0, -2.0), vec2(-8.0, 27.0), 5.6, 0.6));
			shining(acc, bolt, HOT, PALE, 4.6);
			break;
		}
		case 9: // rate: three darts in flight
			for (int i = 0; i < 3; i++) {
				float y = -16.0 + 16.0 * float(i);
				float x = i == 1 ? 6.0 : -3.0;
				shining(acc, bar(u, vec2(-24.0 + x, y), vec2(14.0 + x, y), 0.6, 2.6), vec3(0.7, 0.26, 0.08), HOT, 2.0);
				shining(acc, length((u - vec2(15.0 + x, y)) * vec2(0.8, 1.0)) - 5.6, HOT, PALE, 4.0);
			}
			break;
		case 10: { // range: a brass sight
			solid_part(acc, ring(u, vec2(0.0), 22.0, 2.8), u, BRASS, 3.0);
			for (int i = 0; i < 4; i++) {
				vec2 way = turned(vec2(1.0, 0.0), 1.5707963 * float(i));
				solid_part(acc, bar(u, way * 13.0, way * 28.0, 2.2, 2.2), u, BRASS, 2.0);
			}
			shining(acc, length(u) - 6.4, HOT, PALE, 5.0);
			break;
		}
		case 11: // march: posts that walk
			for (int i = 0; i < 2; i++) {
				vec2 foot = vec2(-20.0 + 14.0 * float(i), 20.0 - 6.0 * float(i));
				solid_part(acc, bar(u, foot, foot + vec2(4.0, -26.0), 3.2, 2.6), u, WOOD, 3.0);
				shining(acc, length(u - foot - vec2(4.6, -29.0)) - 6.0, HOT, PALE, 4.0);
			}
			solid_part(acc, arrow(u, vec2(-14.0, 14.0), vec2(27.0, 14.0), 4.0), u, BRASS * 1.15, 3.6);
			break;
		case 12: { // eye
			vec2 h = vec2(u.x, abs(u.y));
			float lid = length(h - vec2(0.0, -19.0)) - 33.0;
			solid_part(acc, lid - 3.0, u, BRASS, 4.0);
			lay(acc, lid, vec3(0.94, 0.9, 0.78), 1.0);
			shining(acc, length(u) - 9.0, vec3(0.8, 0.24, 0.04), GOLD, 7.0);
			lay(acc, length(u) - 4.0, INK, 1.0);
			lay(acc, length(u - vec2(-3.4, -3.6)) - 2.0, vec3(1.0), 1.0);
			break;
		}
		case 13: // wind
			for (int i = 0; i < 3; i++) {
				float y = -13.0 + 13.0 * float(i);
				float x = i == 0 ? 8.0 : (i == 1 ? 15.0 : 2.0);
				float d = bar(u, vec2(-26.0 + 4.0 * float(i), y), vec2(x, y), 1.2, 3.0);
				d = min(d, bow(u, vec2(x, y - 6.4), 6.4, 2.8, -2.6, 1.57));
				solid_part(acc, d, u, vec3(0.62, 0.78, 1.0), 3.0);
			}
			break;
		case 14: // gloom: a dark that creeps over a light
			shining(acc, length(u - vec2(-2.0, -6.0)) - 20.0, HOT, PALE, 16.0);
			for (int i = 0; i < 5; i++) {
				vec2 c = vec2(18.0 - 9.5 * float(i), 8.0 + 10.0 * sin(float(i) * 0.75));
				lay(acc, length(u - c) - 12.4 + 1.2 * float(i), INK, 1.0);
			}
			for (int i = 0; i < 5; i++) {
				vec2 c = vec2(18.0 - 9.5 * float(i), 8.0 + 10.0 * sin(float(i) * 0.75));
				vec3 dark = mix(vec3(0.24, 0.16, 0.5), vec3(0.5, 0.34, 0.86), smoothstep(6.0, -10.0, u.y - c.y));
				lay(acc, length(u - c) - 10.0 + 1.2 * float(i), dark, 1.0);
			}
			lay(acc, length(vec2(abs(u.x - 6.0) - 4.6, (u.y - 12.0) * 0.8)) - 2.4, vec3(1.0, 0.86, 1.0), 1.0);
			break;
		case 15: // fronts: they come from both sides
			for (int i = 0; i < 2; i++) {
				float side = i == 0 ? -1.0 : 1.0;
				solid_part(acc, arrow(vec2(u.x * side, u.y), vec2(29.0, 0.0), vec2(12.0, 0.0), 4.0), u, vec3(0.62, 0.42, 1.0), 4.0);
			}
			burn(acc, u, vec2(0.0, 12.0), 26.0, 7.0);
			break;
		case 16: // candle
			solid_part(acc, egg(u, vec2(0.0, 22.0), vec2(21.0, 6.0)), u, BRASS, 4.0);
			solid_part(acc, min(box(u, vec2(0.0, 8.0), vec2(8.5, 14.0), 2.5), bar(u, vec2(7.0, -2.0), vec2(8.0, 10.0), 3.2, 2.6)), u, BONE, 7.0);
			burn(acc, u, vec2(0.0, -5.0), 24.0, 7.0);
			break;
		case 17: // rooted
			for (int i = 0; i < 5; i++) {
				float x = -2.0 + float(i);
				vec2 knee = vec2(x * 7.0, 15.0);
				float d = min(bar(u, vec2(0.0, 6.0), knee, 3.6, 2.8), bar(u, knee, vec2(x * 11.0, 26.0 - abs(x)), 2.8, 0.8));
				solid_part(acc, d, u, WOOD, 3.0);
			}
			solid_part(acc, bar(u, vec2(0.0, 10.0), vec2(0.0, -12.0), 6.0, 3.8), u, WOOD * 1.1, 5.0);
			shining(acc, length(u - vec2(0.0, -17.0)) - 9.0, HOT, PALE, 7.0);
			break;
		case 18: // wake: burning steps
			for (int i = 0; i < 3; i++) {
				float s = float(i);
				burn(acc, u, vec2(-19.0 + 18.0 * s, 24.0 - 10.0 * s), 17.0 + 7.0 * s, 5.0 + 1.8 * s);
			}
			break;
		case 19: { // deep: a moon without a morning
			float moon = max(length(u - vec2(-3.0, 0.0)) - 23.0, 19.0 - length(u - vec2(9.0, -4.0)));
			solid_part(acc, moon, u, vec3(0.78, 0.8, 1.0), 9.0);
			for (int i = 0; i < 3; i++) {
				vec2 c = i == 0 ? vec2(9.0, -11.0) : (i == 1 ? vec2(20.0, 3.0) : vec2(7.0, 8.0));
				vec2 q = abs(u - c);
				float star = min(max(q.x * 3.0 + q.y, 0.0), q.x + q.y * 3.0) * 0.5 - (i == 1 ? 3.6 : 2.6);
				shining(acc, star, PALE, vec3(1.0), 1.0);
			}
			break;
		}
		case 20: // still: embers lie, no air above them
			solid_part(acc, egg(u, vec2(0.0, 20.0), vec2(27.0, 5.0)), u, vec3(0.42, 0.36, 0.44), 3.0);
			for (int i = 0; i < 3; i++) {
				shining(acc, length(u - vec2(-15.0 + 15.0 * float(i), 12.0)) - 6.0, HOT, PALE, 5.0);
			}
			solid_part(acc, min(bar(u, vec2(-20.0, -14.0), vec2(14.0, -14.0), 2.6, 2.6), bow(u, vec2(14.0, -19.0), 5.0, 2.4, -2.4, 1.57)), u, vec3(0.62, 0.78, 1.0), 3.0);
			shining(acc, bar(u, vec2(-12.0, -2.0), vec2(12.0, -26.0), 2.6, 2.6), vec3(0.9, 0.2, 0.12), HOT, 2.0);
			break;
		case 21: // well: a drop over an empty bowl
			solid_part(acc, max(length(u - vec2(0.0, 2.0)) - 23.0, 5.0 - u.y), u, vec3(0.6, 0.5, 0.52), 8.0);
			lay(acc, egg(u, vec2(0.0, 6.0), vec2(19.0, 4.0)), INK, 1.0);
			shining(acc, smin(length(u - vec2(0.0, -10.0)) - 7.0, bar(u, vec2(0.0, -10.0), vec2(0.0, -27.0), 6.0, 0.6), 2.0), HOT, GOLD, 6.0);
			break;
		case 22: // restless: they never stand
			for (int i = 0; i < 2; i++) {
				float turn = PI * float(i);
				vec2 q = turned(u, -turn);
				float d = bow(q, vec2(0.0), 20.0, 3.4, 0.35, 2.5);
				vec2 tip = 20.0 * vec2(cos(2.75), sin(2.75));
				d = min(d, min(bar(q, tip + vec2(-1.0, -5.0), tip + vec2(-8.0, 6.0), 3.0, 3.0), bar(q, tip + vec2(-1.0, -5.0), tip + vec2(9.0, 3.0), 3.0, 3.0)));
				solid_part(acc, d, u, BRASS * 1.1, 3.4);
			}
			burn(acc, u, vec2(0.0, 11.0), 23.0, 6.6);
			break;
		case 23: // eclipse
			for (int i = 0; i < 12; i++) {
				vec2 way = turned(vec2(1.0, 0.0), 0.5235988 * float(i));
				shining(acc, bar(u, way * 19.0, way * (i % 2 == 0 ? 29.0 : 25.0), 2.8, 0.6), HOT, GOLD, 2.0);
			}
			shining(acc, length(u) - 20.0, HOT, PALE, 5.0);
			solid_part(acc, length(u - vec2(1.5, -1.0)) - 15.0, u, vec3(0.16, 0.13, 0.3), 9.0);
			break;
		case 24: { // hungry: a flame with a bite out of it
			float whole = flame_at(u, vec2(-3.0, 25.0), 48.0, 15.0);
			float bite = min(length(u - vec2(13.0, 6.0)) - 9.0, min(length(u - vec2(8.0, -5.0)) - 5.5, length(u - vec2(9.0, 16.0)) - 5.0));
			shining(acc, max(whole, -bite), HOT, GOLD, 9.0);
			for (int i = 0; i < 3; i++) {
				float y = -4.0 + 9.0 * float(i);
				solid_part(acc, bar(u, vec2(25.0, y), vec2(14.0, y + 1.0), 3.8, 0.5), u, BONE, 3.0);
			}
			break;
		}
		case 25: // tides
			for (int i = 0; i < 3; i++) {
				float y = -13.0 + 14.0 * float(i);
				float high = i == 1 ? 6.0 : 3.6;
				float wave = y - high * sin(u.x * 0.23 + float(i) * 1.7);
				float d = max(abs(u.y - wave) * 0.76 - 3.4, abs(u.x) - 26.0);
				solid_part(acc, d, u, mix(vec3(0.4, 0.4, 0.86), vec3(0.66, 0.6, 1.0), float(i == 1)), 3.4);
			}
			break;
		case 34: { // mirror: a round glass on a handle that throws a ray back
			solid_part(acc, bar(u, vec2(-3.0, 8.0), vec2(-13.0, 27.0), 3.6, 4.6), u, WOOD, 3.4);
			solid_part(acc, length(u - vec2(3.0, -6.0)) - 20.0, u, BRASS, 4.0);
			lay(acc, length(u - vec2(3.0, -6.0)) - 15.5, mix(vec3(0.16, 0.14, 0.3), vec3(0.42, 0.4, 0.66), smoothstep(12.0, -22.0, u.x + u.y)), 1.0);
			burn(acc, u, vec2(3.0, 5.0), 19.0, 5.6);
			lay(acc, bow(u, vec2(3.0, -6.0), 12.0, 1.0, 3.5, 4.5), vec3(1.0), 0.8);
			break;
		}
		case 35: { // rim: a lamp on the edge of the light
			lay(acc, max(length(u - vec2(-32.0, 10.0)) - 44.0, length(u) - 29.0), vec3(0.62, 0.32, 0.12), 1.0);
			shining(acc, max(abs(length(u - vec2(-32.0, 10.0)) - 44.0) - 1.6, length(u) - 29.0), HOT, GOLD, 2.0);
			solid_part(acc, bar(u, vec2(9.0, 21.0), vec2(9.0, -6.0), 3.6, 2.8), u, WOOD, 3.0);
			shining(acc, length(u - vec2(9.0, -11.0)) - 9.0, HOT, PALE, 7.0);
			break;
		}
		case 36: { // soot: a glass with a dark breath over it, a flame behind
			solid_part(acc, box(u, vec2(0.0, 0.0), vec2(20.0, 23.0), 4.0), u, IRON * 1.15, 4.0);
			shining(acc, box(u, vec2(0.0, 0.0), vec2(15.0, 18.0), 2.0), vec3(0.4, 0.17, 0.07), vec3(0.72, 0.38, 0.14), 12.0);
			lay(acc, flame_at(u, vec2(0.0, 15.0), 25.0, 8.0), GOLD, 1.0);
			lay(acc, max(box(u, vec2(0.0), vec2(15.0, 18.0), 2.0), u.y + 1.0 + 3.0 * sin(u.x * 0.4) + 2.0 * sin(u.x * 0.9 + 1.0)), vec3(0.09, 0.07, 0.11), 0.88);
			break;
		}
		case 37: { // glove: an open hand of leather
			float palm = box(u, vec2(1.0, 8.0), vec2(12.0, 11.0), 6.0);
			for (int i = 0; i < 4; i++) {
				float x = -7.6 + 5.8 * float(i);
				palm = smin(palm, bar(u, vec2(x + 0.6, 2.0), vec2(x * 1.35, -19.0 + abs(float(i) - 1.6) * 3.4), 3.5, 3.0), 0.8);
			}
			palm = smin(palm, bar(u, vec2(-7.0, 12.0), vec2(-21.0, -1.0), 4.4, 3.4), 1.6);
			solid_part(acc, palm, u, vec3(0.66, 0.4, 0.22), 5.0);
			solid_part(acc, box(u, vec2(1.0, 23.0), vec2(14.0, 4.6), 2.0), u, BRASS, 3.0);
			shining(acc, length(u - vec2(1.0, 8.0)) - 5.0, HOT, PALE, 4.0);
			break;
		}
		case 38: { // whistle: carved from bone, and its call
			float body = min(bar(u, vec2(-24.0, 13.0), vec2(2.0, 1.0), 4.4, 6.0), length(u - vec2(5.0, 4.0)) - 11.0);
			solid_part(acc, body, u, BONE, 5.0);
			lay(acc, length(u - vec2(5.0, 4.0)) - 4.6, INK, 1.0);
			for (int i = 0; i < 3; i++) {
				float r = 17.0 + 7.0 * float(i);
				shining(acc, bow(u, vec2(3.0, 3.0), r, 1.7, -1.25, -0.25), HOT, GOLD, 1.8);
			}
			break;
		}
		case 39: { // fuse: a coil of cord with a burning end
			float cord = ring(u, vec2(-3.0, 9.0), 15.0, 3.0);
			cord = min(cord, ring(u, vec2(-3.0, 9.0), 7.6, 3.0));
			solid_part(acc, cord, u, vec3(0.62, 0.5, 0.34), 3.0);
			solid_part(acc, bow(u, vec2(-6.0, -4.0), 19.0, 2.8, -0.75, 0.75), u, vec3(0.62, 0.5, 0.34), 3.0);
			burn(acc, u, vec2(9.0, -11.0), 19.0, 6.4);
			break;
		}
		default:
			acc = post_sign(acc, u, id - 26);
			break;
	}
	return acc;
}

void fragment() {
	vec2 at = UV * cells;
	int id = int(at.x) + int(at.y) * int(cells.x);
	vec2 u = (fract(at) - 0.5) * 66.0;
	COLOR = id < 40 ? picture(id, u) : vec4(0.0);
}
