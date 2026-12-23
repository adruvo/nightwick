// Painting with distances: every part of a figure is laid over the last one with a dark ink line
// around it, lit on the side of the lamp. Needs shapes.gdshaderinc. Units are those of the figure.

const vec3 INK = vec3(0.028, 0.02, 0.045);

// How soft an edge is: about 0.7 of a pixel of the screen, in units of the figure.
uniform float soft = 0.6;
// Everything is so much wider: the shape alone, laid under the figure, is a line around it.
uniform float grow = 0.0;

// Lays a flat colour over the picture. acc is not multiplied by its alpha.
void lay(inout vec4 acc, float d, vec3 color, float strength) {
	float a = (1.0 - smoothstep(-soft, soft, d - grow)) * strength;
	float all = a + acc.a * (1.0 - a);
	acc.rgb = mix(acc.rgb, color, a / max(all, 0.0001));
	acc.a = all;
}

// Which way the edge of a shape faces, from how its distance changes over the screen.
vec2 facing(float d, vec2 u) {
	vec2 along = dFdx(u);
	vec2 down = dFdy(u);
	vec2 way = dFdx(d) * along + dFdy(d) * down;
	return way / max(length(way), 0.00001);
}

// A part with volume: its edge turns to the lamp or away from it. lamp is where the light stands,
// power how bright it is there, round how wide the edge bends, cold the light of the sky.
void part(inout vec4 acc, float d, vec2 u, vec3 color, vec2 lamp, vec3 warm, vec3 cold, float round_by, float line) {
	lay(acc, d - line, INK, 1.0);
	vec2 to_lamp = lamp - u;
	float away = length(to_lamp);
	vec2 n = facing(d, u);
	float bend = clamp(1.0 + d / round_by, 0.0, 1.0);
	float side = dot(n, to_lamp / max(away, 0.001)) * bend;
	float reach = 1.0 / (1.0 + away * away * 0.0005);
	vec3 seen = color * (cold * (0.55 + 0.75 * max(-n.y, 0.0) * bend) + warm * reach * (0.34 + 0.95 * max(side, 0.0)));
	// A hot line where the edge looks right into the flame.
	seen += warm * reach * smoothstep(0.55, 1.0, side) * 0.5 * (0.25 + color);
	lay(acc, d, seen, 1.0);
}

float box(vec2 p, vec2 c, vec2 size, float corner) {
	vec2 q = abs(p - c) - size + corner;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
}

// A body that is wide a at the height top and wide b at the height low, straight between them.
float taper(vec2 p, float top, float low, float a, float b) {
	float at = clamp((p.y - top) / (low - top), 0.0, 1.0);
	float side = abs(p.x) - mix(a, b, at);
	return max(side * 0.92, max(top - p.y, p.y - low));
}

float ring(vec2 p, vec2 c, float r, float thick) {
	return abs(length(p - c) - r) - thick;
}

float grain(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float mottle(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + 1.0), f.x), f.y);
}

// A burning tongue that stands on foot, 1 in its heart, 0 outside.
float tongue(vec2 p, vec2 foot, float high, float wide, float beat) {
	vec2 q = (p - foot) / vec2(wide, high);
	float up = clamp(-q.y, 0.0, 1.0);
	q.x += (0.35 * sin(beat * 7.0 + up * 4.0) + 0.2 * sin(beat * 12.7 + up * 7.0)) * up * up * 1.4;
	float body = (1.0 - pow(up, 1.6)) * sqrt(clamp(up * 5.0 + 0.35, 0.0, 1.0));
	float inside = 1.0 - abs(q.x) / max(body, 0.001);
	return clamp(inside, 0.0, 1.0) * step(-q.y, 1.0) * smoothstep(-0.16, 0.02, -q.y);
}

vec3 fire(float heart) {
	vec3 color = mix(vec3(0.95, 0.2, 0.04), vec3(1.0, 0.55, 0.12), smoothstep(0.05, 0.4, heart));
	return mix(color, vec3(1.0, 0.94, 0.7), smoothstep(0.35, 0.8, heart));
}
