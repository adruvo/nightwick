// What the ground of each place is made of, without any light on it. Shared by the full
// ground shader and by the one that bakes it into a texture for phones.

// 0 the ring of stones, 1 the fen, 2 the bridge, 3 the mill, 4 the ice, 5 the drowned light,
// 6 the charcoal wood, 7 the last hill.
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
	// Further out the procession went on: six paved avenues run from the ring into the dark,
	// and a second, older ring of great slabs closes them, so the place keeps its drawing
	// where the turf has taken the rest.
	float spoke = 1.0471976;
	float turn = atan(world.y, world.x) + 0.26;
	float off_way = dist * abs(sin(turn - spoke * floor(turn / spoke + 0.5)));
	float avenue = (1.0 - smoothstep(22.0, 34.0, off_way)) * smoothstep(190.0, 240.0, dist);
	float outer = exp(-pow((dist - 470.0) / 26.0, 2.0));
	vec2 slab = cobbles(world / 58.0 + 9.0);
	float great = max(avenue, outer);
	vec3 flags = mix(vec3(0.5, 0.45, 0.42), vec3(0.7, 0.62, 0.54), slab.y) * (0.8 + 0.3 * grain);
	flags *= mix(0.22, 1.0, smoothstep(0.0, 0.08, slab.x));
	rock = mix(rock, flags, great);
	rock *= 1.0 + 0.3 * walk;
	float bare = max(walk, great * 0.85);
	return vec4(mix(rock, turf, grown * (1.0 - 0.85 * bare)), 1.0);
}

vec4 fen_ground(vec2 world) {
	float grain = value_fbm(world / 11.0);
	float wide = value_fbm(world / 60.0 + 7.0);
	float tuft = value_noise(vec2(world.x / 2.4, world.y / 8.0 + wide * 9.0));
	vec3 mud = mix(vec3(0.2, 0.17, 0.13), vec3(0.4, 0.33, 0.23), grain);
	vec3 moss = mix(vec3(0.13, 0.22, 0.13), vec3(0.4, 0.5, 0.22), tuft * 0.65 + grain * 0.35);
	vec3 color = mix(mud, moss, smoothstep(0.36, 0.56, wide));
	// Wet runnels wind through the moss and catch the moon, and dark tussocks stand between
	// them: the fen reads as a fen also where no light falls.
	vec2 bend = world / 150.0 + vec2(value_noise(world / 90.0), value_noise(world / 90.0 + 5.0)) * 1.4;
	float off_line = abs(value_fbm(bend) - 0.5);
	float far_out = smoothstep(160.0, 280.0, length(world));
	float runnel = (1.0 - smoothstep(0.012, 0.034, off_line)) * far_out;
	// Dark peat banks on both sides and a pale sheen of the moon along the middle.
	float bank = (1.0 - smoothstep(0.03, 0.06, off_line)) * (1.0 - runnel) * far_out;
	float sheen = (1.0 - smoothstep(0.0, 0.01, off_line)) * far_out;
	vec3 wet = mix(vec3(0.3, 0.35, 0.38), vec3(0.38, 0.43, 0.46), grain);
	vec2 tussock = cobbles(world / 26.0 + 4.0);
	float hump = smoothstep(0.05, 0.3, tussock.x) * step(0.55, tussock.y) * (1.0 - runnel);
	color = mix(color, vec3(0.1, 0.13, 0.08), hump * 0.55);
	color = mix(color, vec3(0.07, 0.07, 0.05), bank * 0.6);
	color = mix(color, wet, runnel * 0.8);
	color += vec3(0.06, 0.08, 0.1) * sheen * (0.6 + 0.4 * grain);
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
	// Far below in the gorge a river winds over pale stones. It is only seen in the dark, through
	// the mist (ground_light.gdshaderinc lifts it there), never as ground that takes a post.
	float course = world.y - 330.0 * sin(world.x / 610.0 + 0.7) - 90.0 * sin(world.x / 230.0);
	float bed = 1.0 - smoothstep(48.0, 64.0, abs(course));
	float bank = exp(-pow((abs(course) - 72.0) / 20.0, 2.0));
	float glint = smoothstep(0.62, 0.8, value_noise(vec2(world.x / 40.0 - course / 9.0, course / 6.0)));
	vec2 scree = cobbles(world / 21.0 + 2.0);
	vec3 below_color = vec3(0.12, 0.16, 0.26) * bed * (0.7 + 0.9 * glint);
	below_color += vec3(0.17, 0.17, 0.2) * bank * smoothstep(0.0, 0.12, scree.x) * (0.6 + 0.6 * scree.y);
	below_color *= 1.0 - side;
	vec3 color = mix(wall * side + below_color, slab, solid);
	return vec4(color, max(solid, side * 0.95));
}

vec4 mill_ground(vec2 world) {
	float dist = length(world);
	float grain = value_fbm(world / 9.0);
	float wide = value_fbm(world / 85.0 + 5.0);
	// Stubble in long rows that bend a little with the land.
	float row = world.y * 0.94 + world.x * 0.34 + (wide - 0.5) * 30.0;
	float furrow = abs(fract(row / 30.0) - 0.5) * 2.0;
	float along = world.x * 0.94 - world.y * 0.34;
	// Cut stalks stand in tufts along a row, whole patches of it lie bare.
	float tuft = value_noise(vec2(along / 6.0, floor(row / 30.0) * 7.3));
	float stalk = value_noise(vec2(along / 2.2, row / 3.4)) * 0.55 + grain * 0.45;
	float bare = smoothstep(0.52, 0.7, value_fbm(world / 62.0 + 31.0));
	vec3 soil = mix(vec3(0.27, 0.2, 0.14), vec3(0.44, 0.33, 0.22), grain);
	vec3 straw = mix(vec3(0.4, 0.31, 0.16), vec3(0.68, 0.55, 0.3), stalk);
	float cut = smoothstep(0.45, 0.8, furrow + (tuft - 0.5) * 0.7 + (stalk - 0.5) * 0.5);
	vec3 color = mix(soil, straw, cut * (0.75 - 0.6 * bare));
	// Cart tracks that lead to the mill.
	float track = world.y * 0.5 - world.x * 0.85 + 26.0 * sin(world.x / 170.0);
	float ruts = exp(-pow((abs(track) - 13.0) / 4.5, 2.0)) * smoothstep(60.0, 120.0, dist);
	color = mix(color, soil * 0.75, ruts * 0.8);
	// Sheaves that were left lying.
	vec2 cell = floor(world / 96.0);
	vec2 spot = (cell + 0.3 + 0.4 * vec2(hash21(cell), hash21(cell + 9.0))) * 96.0;
	vec2 off = world - spot;
	float turn = hash21(cell + 4.0) * 6.28;
	off = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * off;
	float sheaf = length(off * vec2(0.5, 1.25 + 0.5 * cos(off.x / 7.0))) - 8.0;
	float there = step(0.62, hash21(cell + 2.0)) * step(150.0, length(spot));
	float ends = value_noise(vec2(off.x / 12.0, off.y / 1.6));
	color = mix(color, soil * 0.5, there * (1.0 - smoothstep(0.0, 5.0, sheaf)) * 0.7);
	color = mix(color, mix(vec3(0.55, 0.4, 0.16), vec3(0.92, 0.74, 0.36), ends), there * (1.0 - smoothstep(-1.0, 1.0, sheaf)));
	// The round floor of the mill: flags laid in rings around the lantern.
	float ring = dist / 21.0;
	float at = atan(world.y, world.x) / 6.2831853 * (6.0 * floor(ring) + 5.0) + floor(ring) * 0.37;
	float joint = max(smoothstep(0.42, 0.5, abs(fract(ring) - 0.5)), smoothstep(0.44, 0.5, abs(fract(at) - 0.5)));
	float tone = hash21(vec2(floor(at), floor(ring)));
	vec3 flag = mix(vec3(0.4, 0.33, 0.28), vec3(0.6, 0.5, 0.4), tone) * (0.7 + 0.45 * grain) * mix(1.0, 0.32, joint);
	float floor_edge = 1.0 - smoothstep(84.0, 88.0, dist + (grain - 0.5) * 14.0);
	color = mix(color, flag, floor_edge);
	return vec4(color, 1.0);
}

vec4 ice_ground(vec2 world) {
	float grain = value_fbm(world / 8.0);
	float wide = value_fbm(world / 120.0 + 13.0);
	// Deep clear ice with cracks that run through it at two sizes, faint enough that the thin
	// legs of the horde and the white cracks under a post stay the brightest lines on it.
	vec3 deep = mix(vec3(0.17, 0.21, 0.29), vec3(0.38, 0.45, 0.54), value_fbm(world / 52.0 + 2.0));
	vec2 bend = vec2(value_noise(world / 30.0), value_noise(world / 30.0 + 40.0)) * 0.35;
	vec2 plate = cobbles(world / 118.0 + bend);
	vec2 chip = cobbles(world / 41.0 + bend * 2.0 + 7.0);
	float crack = 1.0 - smoothstep(0.0, 0.022, plate.x);
	float fine = (1.0 - smoothstep(0.0, 0.03, chip.x)) * smoothstep(0.45, 0.7, chip.y);
	float halo = exp(-plate.x * 16.0) * 0.2;
	vec3 ice = deep * (0.85 + 0.35 * plate.y) + vec3(0.62, 0.68, 0.76) * (crack * 0.42 + fine * 0.14 + halo * 0.7);
	// Bubbles caught under the surface.
	vec2 cell = floor(world / 17.0);
	vec2 spot = fract(world / 17.0) - 0.3 - 0.4 * vec2(hash21(cell), hash21(cell + 3.0));
	float bubble = 1.0 - smoothstep(0.02, 0.1 + 0.08 * hash21(cell + 8.0), length(spot));
	ice += vec3(0.4, 0.56, 0.62) * bubble * step(0.72, hash21(cell + 5.0)) * 0.45;
	// Wind-blown snow in long drifts.
	float drift = value_fbm(vec2(world.x / 120.0 + world.y / 300.0, world.y / 34.0) + wide);
	float snow = smoothstep(0.53, 0.66, drift + (grain - 0.5) * 0.14);
	vec3 powder = mix(vec3(0.56, 0.6, 0.68), vec3(0.8, 0.83, 0.9), grain);
	return vec4(mix(ice, powder, snow), mix(0.74, 1.0, snow));
}

// A rock in the sea with the stump of a lighthouse on it: wet slabs, weed, pools of the tide.
vec4 lighthouse_ground(vec2 world) {
	float dist = length(world);
	float grain = value_fbm(world / 8.0);
	float wide = value_fbm(world / 74.0 + 19.0);
	// Rock in long tilted layers.
	float layer = (world.x * 0.42 + world.y * 0.9 + (wide - 0.5) * 70.0) / 26.0;
	float step_edge = smoothstep(0.8, 1.0, fract(layer));
	float tone = hash21(vec2(floor(layer), 2.0));
	vec3 rock = mix(vec3(0.24, 0.27, 0.3), vec3(0.47, 0.48, 0.46), tone * 0.6 + grain * 0.4);
	rock *= 1.0 - 0.55 * step_edge;
	float weed = smoothstep(0.5, 0.64, value_fbm(world / 31.0 + 41.0)) * (0.5 + 0.5 * grain);
	float blade = value_noise(vec2(world.x / 9.0 + world.y / 14.0, world.y / 2.2));
	rock = mix(rock, mix(vec3(0.12, 0.17, 0.1), vec3(0.36, 0.36, 0.14), blade), weed * 0.8);
	// Barnacles in white crusts.
	vec2 shell = cobbles(world / 7.0);
	float crust = smoothstep(0.56, 0.7, value_fbm(world / 25.0 + 3.0)) * smoothstep(0.3, 0.5, shell.x);
	rock = mix(rock, vec3(0.72, 0.7, 0.62), crust * 0.55);
	// The tide stands in the hollows, and beyond the rock there is only the sea.
	float hollow = smoothstep(0.585, 0.6, value_fbm(world / 58.0 + 8.0)) * smoothstep(96.0, 130.0, dist);
	float shore = 455.0 + 90.0 * (value_fbm(world / 90.0 + 60.0) - 0.5) + 40.0 * abs(world.x) / 500.0;
	float sea = smoothstep(shore - 3.0, shore + 3.0, length(world * vec2(0.72, 1.18)));
	float foam = exp(-pow((length(world * vec2(0.72, 1.18)) - shore + 6.0) / 8.0, 2.0)) * (0.4 + grain);
	float water = max(hollow, sea);
	vec3 deep = mix(vec3(0.03, 0.09, 0.13), vec3(0.07, 0.17, 0.22), wide);
	vec3 color = mix(rock, deep, water);
	color += vec3(0.5, 0.58, 0.6) * foam * 0.7;
	// The floor of the old tower: rings of cut stone, its wall broken down to the first course.
	float ring = dist / 19.0;
	float at = atan(world.y, world.x) / 6.2831853 * (5.0 * floor(ring) + 4.0) + floor(ring) * 0.41;
	float joint = max(smoothstep(0.4, 0.5, abs(fract(ring) - 0.5)), smoothstep(0.45, 0.5, abs(fract(at) - 0.5)));
	vec3 cut = mix(vec3(0.5, 0.49, 0.46), vec3(0.68, 0.64, 0.57), hash21(vec2(floor(at), floor(ring))));
	cut *= (0.66 + 0.5 * grain) * mix(1.0, 0.34, joint);
	float tower = 1.0 - smoothstep(93.0, 95.0, dist);
	float course = smoothstep(78.0, 79.5, dist) * tower;
	float stone_at = atan(world.y, world.x) * 5.4;
	float kept = step(0.3, hash21(vec2(floor(stone_at), 4.0)));
	cut = mix(cut, vec3(0.78, 0.73, 0.65) * (0.7 + 0.4 * grain) * (1.0 - 0.6 * smoothstep(0.42, 0.5, abs(fract(stone_at) - 0.5))), course * kept);
	color = mix(color, cut, tower);
	return vec4(color, 1.0 - 0.5 * water * (1.0 - tower));
}

// The floor of a burned wood: ash, black twigs, stumps and the round hearths of the burners.
vec4 wood_ground(vec2 world) {
	float grain = value_fbm(world / 7.0);
	float wide = value_fbm(world / 66.0 + 27.0);
	vec3 ash = mix(vec3(0.2, 0.18, 0.18), vec3(0.45, 0.42, 0.4), grain * 0.7 + wide * 0.3);
	vec3 soil = mix(vec3(0.13, 0.1, 0.08), vec3(0.3, 0.21, 0.14), grain);
	vec3 color = mix(ash, soil, smoothstep(0.42, 0.62, wide));
	// Needles and twigs in two directions.
	float twig = value_noise(vec2((world.x + world.y * 0.4) / 17.0, (world.y - world.x * 0.4) / 1.9));
	float other = value_noise(vec2((world.x - world.y * 0.9) / 15.0, (world.y + world.x * 0.9) / 2.1) + 50.0);
	color = mix(color, vec3(0.07, 0.055, 0.055), smoothstep(0.7, 0.82, max(twig, other)) * 0.8);
	// Roots that run out from the stumps.
	vec2 cell = floor(world / 128.0);
	vec2 spot = (cell + 0.28 + 0.44 * vec2(hash21(cell + 1.0), hash21(cell + 6.0))) * 128.0;
	vec2 off = world - spot;
	float away = length(off * vec2(1.0, 1.25));
	float size = 15.0 + 10.0 * hash21(cell + 2.0);
	float turn = atan(off.y, off.x);
	float there = step(0.4, hash21(cell + 12.0)) * step(140.0, length(spot));
	float arms = pow(abs(sin(turn * 2.5 + hash21(cell) * 6.0 + away / 60.0)), 18.0);
	float root = arms * smoothstep(size * 2.9, size, away) * there;
	color = mix(color, vec3(0.12, 0.09, 0.08), root * 0.85);
	float stump = (1.0 - smoothstep(size - 1.5, size + 1.0, away + 2.5 * sin(turn * 7.0))) * there;
	float rings = 0.5 + 0.5 * sin(away * 1.7 + grain * 4.0);
	vec3 cut = mix(vec3(0.3, 0.2, 0.13), vec3(0.62, 0.45, 0.28), rings) * (0.7 + 0.4 * grain);
	cut = mix(cut, vec3(0.1, 0.075, 0.07), smoothstep(size - 6.0, size - 2.0, away));
	color = mix(color, cut, stump);
	// The hearth under the lantern: a round of charred logs laid side by side.
	float dist = length(world);
	float log_row = world.y / 10.0 + 0.4 * value_noise(vec2(world.x / 40.0, floor(world.y / 10.0)));
	float gap = smoothstep(0.34, 0.5, abs(fract(log_row) - 0.5));
	float bark = value_noise(vec2(world.x / 11.0, log_row * 4.0));
	vec3 logs = mix(vec3(0.16, 0.12, 0.11), vec3(0.4, 0.3, 0.23), bark) * mix(1.0, 0.25, gap);
	float hearth = 1.0 - smoothstep(72.0, 77.0, dist + (grain - 0.5) * 9.0);
	color = mix(color, logs, hearth);
	float ring = exp(-pow((dist - 83.0 + (grain - 0.5) * 10.0) / 6.0, 2.0));
	color = mix(color, vec3(0.55, 0.5, 0.47), ring * 0.55);
	return vec4(color, 1.0);
}

// Grass of the last hill, with the road in the middle. It repeats every HILL_LONG along x, so
// the phone version can let it run under the lantern for ever.
const float HILL_LONG = 1200.0;

float round_noise(vec2 p, float cells) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, cells);
	float x1 = mod(i.x + 1.0, cells);
	float low = mix(hash21(vec2(x0, i.y)), hash21(vec2(x1, i.y)), f.x);
	float high = mix(hash21(vec2(x0, i.y + 1.0)), hash21(vec2(x1, i.y + 1.0)), f.x);
	return mix(low, high, f.y);
}

float round_fbm(vec2 at, float size) {
	float cells = floor(HILL_LONG / size + 0.5);
	vec2 p = at * cells / HILL_LONG;
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * round_noise(p, cells);
		p = p * 2.0 + vec2(0.0, 9.0);
		cells *= 2.0;
		a *= 0.5;
	}
	return v;
}

vec4 hill_ground(vec2 world) {
	float grain = round_fbm(world, 10.0);
	float wide = round_fbm(world + vec2(0.0, 300.0), 80.0);
	float blade = round_noise(vec2(world.x / 2.4, world.y / 9.0 + wide * 8.0), 500.0);
	vec3 grass = mix(vec3(0.15, 0.19, 0.15), vec3(0.47, 0.46, 0.27), blade * 0.6 + grain * 0.4);
	grass = mix(grass, vec3(0.5, 0.42, 0.3) * (0.6 + 0.5 * grain), smoothstep(0.5, 0.66, wide) * 0.7);
	// White heads of the cotton grass.
	vec2 cell = floor(world / 24.0);
	vec2 id = vec2(mod(cell.x, 50.0), cell.y);
	vec2 tuft = fract(world / 24.0) - 0.3 - 0.4 * vec2(hash21(id), hash21(id + 3.0));
	float head = (1.0 - smoothstep(0.03, 0.12, length(tuft))) * step(0.8, hash21(id + 5.0));
	grass = mix(grass, vec3(0.86, 0.85, 0.8), head * 0.8);
	// The road: two worn tracks of stone, all the way up.
	float bend = 16.0 * sin(world.x / HILL_LONG * 6.2831853) + 7.0 * sin(world.x / HILL_LONG * 18.849556);
	float across = world.y - bend;
	float road = 1.0 - smoothstep(38.0, 50.0, abs(across) + (grain - 0.5) * 22.0);
	vec2 slab = vec2(world.x / 24.0, across / 17.0);
	float row = floor(slab.y);
	slab.x += 0.5 * mod(row, 2.0);
	vec2 edge = abs(fract(slab) - 0.5);
	float joint = max(smoothstep(0.4, 0.5, edge.x), smoothstep(0.36, 0.5, edge.y));
	float tone = hash21(vec2(mod(floor(slab.x), 50.0), row));
	vec3 stone = mix(vec3(0.36, 0.33, 0.33), vec3(0.64, 0.57, 0.5), tone) * (0.66 + 0.5 * grain);
	stone *= mix(1.0, 0.3, joint);
	float lost = step(0.82, hash21(vec2(mod(floor(slab.x), 50.0), row + 9.0)));
	stone = mix(stone, vec3(0.3, 0.24, 0.18) * (0.6 + 0.6 * grain), lost * 0.8);
	vec3 color = mix(grass, stone, road);
	float verge = exp(-pow((abs(across) - 50.0) / 9.0, 2.0));
	color = mix(color, vec3(0.22, 0.18, 0.13), verge * 0.5);
	return vec4(color, 1.0);
}

// rgb = colour in white light, a = 1 firm ground, 0.5 water, 0 the open gorge.
vec4 surface(vec2 world) {
	if (place == 1) {
		return fen_ground(world);
	}
	if (place == 2) {
		return bridge_ground(world);
	}
	if (place == 3) {
		return mill_ground(world);
	}
	if (place == 4) {
		return ice_ground(world);
	}
	if (place == 5) {
		return lighthouse_ground(world);
	}
	if (place == 6) {
		return wood_ground(world);
	}
	if (place == 7) {
		return hill_ground(world);
	}
	return stones_ground(world);
}
