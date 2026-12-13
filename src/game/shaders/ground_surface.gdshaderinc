// What the ground of each place is made of, without any light on it. Shared by the full
// ground shader and by the one that bakes it into a texture for phones.

// 0 the ring of stones, 1 the fen, 2 the bridge.
uniform int place = 0;
// Pools of the fen: x, y, radius in world units.
uniform vec3 pools[3];
uniform float deck_half = 92.0;
// Loose planks on the bridge: west from, west to, east from, east to along x.
uniform vec4 planks = vec4(-330.0, -268.0, 238.0, 292.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float value_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

// Cobble pattern: x = distance to the stone edge, y = random per stone.
vec2 cobbles(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float best = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash21(cell + g), hash21(cell + g + 31.7));
			float d = length(g + o * 0.8 + 0.1 - f);
			if (d < best) {
				second = best;
				best = d;
				id = hash21(cell + g + 7.3);
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec2(second - best, id);
}

vec4 stones_ground(vec2 world) {
	float dist = length(world);
	vec2 stone = cobbles(world / 34.0);
	float grain = value_fbm(world / 9.0);
	float crack = smoothstep(0.0, 0.11, stone.x);
	vec3 rock = mix(vec3(0.42, 0.36, 0.33), vec3(0.6, 0.52, 0.44), stone.y);
	rock *= 0.72 + 0.4 * grain;
	rock *= mix(0.3, 1.0, crack);
	// Between the stones of the ring the paving breaks up into old turf.
	float patches = value_fbm(world / 46.0 + 3.0);
	float blades = value_noise(vec2(world.x / 2.1, world.y / 7.0)) * 0.5 + grain * 0.5;
	vec3 turf = mix(vec3(0.16, 0.2, 0.12), vec3(0.4, 0.44, 0.22), blades);
	float grown = smoothstep(0.0, 0.16, patches - 0.52 + (dist - 150.0) / 420.0);
	grown = max(grown * smoothstep(0.25, 0.05, stone.x - stone.y * 0.25 + 0.1), grown * grown);
	// A worn ring of bright flags where the old procession walked.
	float walk = exp(-pow((dist - 170.0) / 15.0, 2.0));
	rock *= 1.0 + 0.3 * walk;
	return vec4(mix(rock, turf, grown * (1.0 - 0.75 * walk)), 1.0);
}

vec4 fen_ground(vec2 world) {
	float grain = value_fbm(world / 11.0);
	float wide = value_fbm(world / 60.0 + 7.0);
	float tuft = value_noise(vec2(world.x / 2.4, world.y / 8.0 + wide * 9.0));
	vec3 mud = mix(vec3(0.2, 0.17, 0.13), vec3(0.4, 0.33, 0.23), grain);
	vec3 moss = mix(vec3(0.13, 0.22, 0.13), vec3(0.4, 0.5, 0.22), tuft * 0.65 + grain * 0.35);
	vec3 color = mix(mud, moss, smoothstep(0.36, 0.56, wide));
	float water = 0.0;
	float shore = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 off = world - pools[i].xy;
		float ragged = (value_noise(off / 19.0 + 3.0) - 0.5) * 13.0;
		float gap = length(off) - pools[i].z + ragged;
		water = max(water, 1.0 - smoothstep(-2.0, 2.0, gap));
		shore = max(shore, exp(-pow((gap - 5.0) / 7.0, 2.0)));
	}
	color = mix(color, vec3(0.16, 0.13, 0.1), shore * 0.75);
	vec3 deep = mix(vec3(0.035, 0.12, 0.14), vec3(0.08, 0.2, 0.2), value_fbm(world / 70.0 + 21.0));
	return vec4(mix(color, deep, water), 1.0 - 0.5 * water);
}

vec4 bridge_ground(vec2 world) {
	float across = abs(world.y);
	float rough = (value_noise(vec2(world.x / 13.0, sign(world.y) * 4.0)) - 0.5) * 8.0;
	float deck = 1.0 - smoothstep(deck_half + rough - 1.0, deck_half + rough + 1.0, across);
	// Long slabs in rows, each row shifted.
	float row = floor((world.y + 400.0) / 31.0);
	vec2 cell = vec2(world.x / 58.0 + hash21(vec2(row, 3.0)), (world.y + 400.0) / 31.0);
	vec2 f = abs(fract(cell) - 0.5);
	float joint = max(smoothstep(0.47, 0.5, f.x), smoothstep(0.44, 0.49, f.y));
	float tone = hash21(floor(cell) + 5.0);
	float grain = value_fbm(world / 8.0);
	vec3 slab = mix(vec3(0.33, 0.34, 0.38), vec3(0.54, 0.52, 0.5), tone);
	slab *= (0.68 + 0.5 * grain) * mix(1.0, 0.28, joint);
	slab *= mix(1.0, 0.75, smoothstep(0.55, 0.75, value_fbm(world / 40.0 + 11.0)));
	float solid = deck;
	// The broken part: old boards with the gorge between them.
	float west = step(planks.x, world.x) * step(world.x, planks.y);
	float east = step(planks.z, world.x) * step(world.x, planks.w);
	if (west + east > 0.0) {
		float board = world.x / 11.0;
		float id = floor(board);
		float seam = smoothstep(0.3, 0.42, abs(fract(board) - 0.5));
		float reach = deck_half - 10.0 - 26.0 * hash21(vec2(id, 1.0));
		float wood = value_noise(vec2(world.x / 2.0, world.y / 30.0 + id * 5.0));
		slab = mix(vec3(0.24, 0.15, 0.09), vec3(0.5, 0.34, 0.2), wood);
		float lost = step(0.86, hash21(vec2(id, 9.0))) * step(18.0, across);
		solid = (1.0 - seam) * (1.0 - smoothstep(reach - 1.0, reach + 1.0, across)) * (1.0 - lost);
	}
	// The side of the bridge falls away into the dark below its near edge.
	float below = world.y - deck_half - rough;
	float span = 0.5 + 0.5 * cos(world.x / 62.0);
	float side = step(0.0, below) * (1.0 - smoothstep(16.0 + 60.0 * span * span, 20.0 + 64.0 * span * span, below));
	side *= 1.0 - min(west + east, 1.0);
	float courses = smoothstep(0.42, 0.5, abs(fract(below / 14.0) - 0.5));
	vec3 wall = vec3(0.2, 0.2, 0.24) * (0.6 + 0.5 * grain) * (1.0 - 0.5 * courses);
	wall *= exp(-max(below, 0.0) / 46.0);
	vec3 color = mix(wall * side, slab, solid);
	return vec4(color, max(solid, side * 0.95));
}

// rgb = colour in white light, a = 1 firm ground, 0.5 water, 0 the open gorge.
vec4 surface(vec2 world) {
	if (place == 1) {
		return fen_ground(world);
	}
	if (place == 2) {
		return bridge_ground(world);
	}
	return stones_ground(world);
}
