// Where every kind of nightmare lies on the sheet that HordeSheet paints. Units are pixels of a
// sheet of SHEET; a smaller one for phones has the same shares.

const vec2 SHEET = vec2(3072.0, 2112.0);
// x, y of the first cell, the size of a cell, cells in a row. By type, zero for the bosses.
const vec4 CELLS[18] = vec4[18](
	vec4(2048.0, 1536.0, 96.0, 8.0), vec4(2048.0, 1728.0, 96.0, 8.0), vec4(0.0, 1536.0, 128.0, 16.0),
	vec4(0.0, 0.0, 192.0, 16.0), vec4(0.0, 192.0, 192.0, 16.0), vec4(0.0), vec4(0.0, 1664.0, 128.0, 16.0),
	vec4(0.0, 1792.0, 128.0, 16.0), vec4(0.0, 384.0, 192.0, 16.0), vec4(0.0),
	vec4(0.0, 768.0, 192.0, 16.0), vec4(0.0, 1920.0, 128.0, 16.0), vec4(0.0), vec4(0.0),
	vec4(2048.0, 1920.0, 96.0, 8.0), vec4(0.0, 576.0, 192.0, 16.0), vec4(0.0), vec4(0.0)
);
// How fast a kind walks: its round takes 2 PI / GAIT seconds.
const float GAITS[18] = float[18](
	7.0, 6.5, 3.2, 1.9, 1.5, 0.0, 1.5, 9.0, 2.6, 0.0, 3.4, 5.0, 0.0, 0.0, 5.0, 5.6, 0.0, 0.0
);
// Pictures of one round. The shieldback has fewer of them for each of the ways to the lantern.
const int FRAMES = 16;
const int SHIELD_FRAMES = 8;
const int SHIELD_WAYS = 8;
// The distance to a body is kept from DEEP inside it to FAR outside.
const float DEEP = 0.32;
const float FAR = 0.28;
// The light of eyes and coals.
const vec3 GLOWS[18] = vec3[18](
	vec3(0.5, 0.96, 1.0), vec3(0.42, 1.0, 0.62), vec3(1.0, 0.42, 0.8), vec3(1.0, 0.86, 0.6),
	vec3(0.72, 0.4, 1.0), vec3(1.0), vec3(0.8, 0.94, 1.0), vec3(0.86, 1.0, 0.3), vec3(1.0, 0.6, 0.2),
	vec3(1.0), vec3(1.0, 0.5, 0.2), vec3(1.0, 0.44, 0.72), vec3(1.0), vec3(1.0), vec3(0.75, 1.0, 0.9),
	vec3(1.0, 0.3, 0.22), vec3(1.0), vec3(1.0)
);

// Two cells of the sheet for the two steps of the gait a body is between, and how far from the first.
void step_of_gait(int type, float beat, vec2 lamp, out vec2 one, out vec2 other, out float part) {
	vec4 cells = CELLS[type];
	int frames = type == 10 ? SHIELD_FRAMES : FRAMES;
	float turn = fract(beat * GAITS[type] / TAU) * float(frames);
	int first = int(turn);
	part = fract(turn);
	int from = 0;
	if (type == 10) {
		// Its shield stands between it and the lantern, wherever that is.
		float way = atan(lamp.y, max(lamp.x, 0.001)) / PI + 0.5;
		from = int(clamp(way, 0.0, 1.0) * float(SHIELD_WAYS - 1) + 0.5) * SHIELD_FRAMES;
	}
	int a = from + first;
	int b = from + (first + 1) % frames;
	int wide = int(cells.w);
	one = cells.xy + cells.z * vec2(float(a % wide), float(a / wide));
	other = cells.xy + cells.z * vec2(float(b % wide), float(b / wide));
}
