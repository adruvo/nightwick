// The eight posts, each a thing of its own: other outline, other material, other motion. Drawn in
// units of a post: its foot stands at 0, 6, it is about 58 high. Used by the night (posts.gdshader)
// and by the interface (post_icon.gdshader), so a button shows what it builds.

struct Post {
	int type;
	// 1 awake, 0 asleep in the dark.
	float lit;
	// 1 right after a shot, fading to 0.
	float kick;
	// Where it looks, length 1.
	vec2 aim;
	// Where the lamp of the keeper is, seen from the foot of the post.
	vec2 lamp;
	float beat;
};

// Light on the posts: warm of the lamp and cold of the sky.
void post_light(Post post, out vec3 warm, out vec3 cold) {
	warm = mix(vec3(0.0), vec3(1.75, 1.16, 0.62), post.lit);
	cold = mix(vec3(0.82, 0.98, 1.45), vec3(0.34, 0.3, 0.42), post.lit);
}

// A low round of cut stone in the grass, the same under every post: this is a thing of the keeper.
void post_foot(inout vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold) {
	vec2 flat_u = vec2(u.x, (u.y - 6.0) * 1.9);
	float shade = length(flat_u - vec2(0.0, 5.0)) - 20.0;
	lay(acc, shade - 2.0, vec3(0.0), 0.42);
	float low = length(flat_u - vec2(0.0, 5.0)) - 17.0;
	float top = length(flat_u) - 16.0;
	lay(acc, min(low, top) - 1.2, INK, 1.0);
	lay(acc, low, vec3(0.2, 0.18, 0.2) * (warm * 0.5 + cold), 1.0);
	float joint = smoothstep(0.42, 0.5, abs(fract(atan(flat_u.y, flat_u.x) * 1.43) - 0.5)) * step(9.0, length(flat_u));
	vec3 stone = vec3(0.44, 0.4, 0.4) * (0.75 + 0.4 * mottle(u * 0.6)) * (1.0 - 0.55 * joint);
	lay(acc, top, stone * (warm * 0.62 + cold * 0.9), 1.0);
	// A rim of light that says from afar whether it is awake.
	float rim = abs(top + 1.4) - 0.8;
	lay(acc, rim, mix(vec3(0.5, 0.64, 1.0), vec3(1.0, 0.7, 0.28), post.lit), mix(0.5, 0.85, post.lit));
}

vec4 spark_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A forged fork that holds a ball of living light between its prongs.
	vec3 iron = vec3(0.34, 0.33, 0.42);
	part(acc, bar(u, vec2(0.0, 5.0), vec2(0.0, -24.0), 4.2, 2.4), u, iron, lamp, warm, cold, 3.0, 1.2);
	for (int i = 0; i < 3; i++) {
		part(acc, box(u, vec2(0.0, -4.0 - 6.5 * float(i)), vec2(6.4 - float(i), 1.7), 1.6), u, vec3(0.72, 0.42, 0.2), lamp, warm, cold, 2.0, 1.0);
	}
	vec2 h = vec2(abs(u.x), u.y);
	float fork = bar(h, vec2(0.0, -23.0), vec2(9.5, -30.0), 2.4, 2.2);
	fork = min(fork, bar(h, vec2(9.5, -30.0), vec2(9.0, -44.0), 2.2, 1.2));
	fork = min(fork, bar(h, vec2(9.0, -44.0), vec2(5.0, -49.0), 1.2, 0.5));
	part(acc, fork, u, iron * 1.15, lamp, warm, cold, 2.4, 1.2);
	vec2 heart = vec2(0.0, -36.0 + 0.8 * sin(post.beat * 3.0));
	float r = 5.4 + 3.0 * post.kick;
	float d = length(u - heart);
	lay(acc, d - r - 1.0, INK, 1.0 - post.lit * 0.7);
	vec3 asleep = vec3(0.16, 0.2, 0.32) + vec3(0.3, 0.36, 0.5) * smoothstep(3.0, 0.0, length(u - heart + 1.8));
	vec3 awake = mix(vec3(1.0, 0.98, 0.86), vec3(1.0, 0.72, 0.2), smoothstep(1.5, r, d));
	lay(acc, d - r, mix(asleep, awake, post.lit), 1.0);
	// Threads of lightning run from the ball to the prongs.
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		float t = (u.x * s) / 9.0;
		float way = heart.y - 6.0 * t + 2.6 * sin(t * 9.0 + post.beat * 23.0 + float(i) * 2.0);
		float arc = abs(u.y - way) - 0.55 - 0.7 * post.kick;
		arc = max(arc, max(-t, t - 1.0) * 9.0);
		lay(acc, arc, vec3(1.0, 0.93, 0.66), post.lit * (0.55 + 0.45 * post.kick));
	}
	return acc;
}

vec4 bell_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A gallows of old oak with a great green bronze bell that swings under its roof.
	vec3 oak = vec3(0.46, 0.29, 0.17) * (0.8 + 0.4 * mottle(vec2(u.x * 0.9, u.y * 0.16)));
	vec2 h = vec2(abs(u.x), u.y);
	part(acc, bar(h, vec2(15.0, 6.0), vec2(12.5, -40.0), 2.7, 2.3), u, oak, lamp, warm, cold, 2.4, 1.2);
	part(acc, bar(h, vec2(14.0, -8.0), vec2(8.0, 4.0), 1.4, 1.4), u, oak * 0.8, lamp, warm, cold, 1.6, 1.0);
	float swing = 0.05 * sin(post.beat * 1.6) + 0.62 * sin(post.kick * 11.0) * post.kick;
	vec2 b = turned(u - vec2(0.0, -39.0), swing);
	float side = 4.6 + 7.5 * smoothstep(3.0, 27.0, b.y) + 3.0 * smoothstep(20.0, 28.0, b.y);
	float bell = max(abs(b.x) - side, max(3.0 - b.y, b.y - 28.0)) * 0.85;
	bell = smin(bell, length(b - vec2(0.0, 6.0)) - 5.6, 3.0);
	part(acc, length(b - vec2(0.0, 30.0)) - 3.2, u, vec3(0.5, 0.36, 0.2), lamp, warm, cold, 2.0, 1.1);
	vec3 bronze = mix(vec3(0.3, 0.56, 0.47), vec3(0.74, 0.5, 0.2), smoothstep(0.3, 0.75, mottle(b * vec2(0.22, 0.12) + 4.0)));
	bronze *= 1.0 - 0.4 * smoothstep(1.2, 0.4, abs(b.y - 21.0)) - 0.35 * smoothstep(1.0, 0.3, abs(b.y - 10.0));
	bronze *= 0.7 + 0.6 * smoothstep(8.0, -5.0, abs(b.x + 4.0));
	part(acc, bell, u, bronze * (1.1 + 0.8 * post.kick), lamp, warm, cold, 6.0, 1.3);
	// The little roof with two layers of shingles.
	float roof = max(abs(u.x) - 21.0, max(-(u.y + 53.0) + abs(u.x) * 0.62, u.y + 39.0 - abs(u.x) * 0.08));
	vec3 shingle = vec3(0.4, 0.24, 0.2) * (0.72 + 0.4 * step(0.5, fract(u.y / 5.0 + 0.2 * floor(u.x / 5.0))));
	part(acc, roof * 0.86, u, shingle, lamp, warm, cold * 1.2, 4.0, 1.3);
	return acc;
}

vec4 beam_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A tall amber crystal in a claw of black iron. It leans into what it burns.
	vec3 iron = vec3(0.27, 0.25, 0.33);
	float lean = post.aim.x * 0.2;
	vec2 c = turned(u - vec2(0.0, -4.0), -lean);
	part(acc, box(u, vec2(0.0, 2.0), vec2(9.0, 4.0), 2.0), u, iron, lamp, warm, cold, 3.0, 1.2);
	float gem = max(abs(c.x) * 1.0 - 8.6, max(-(c.y + 50.0) + abs(c.x) * 1.7, c.y + abs(c.x) * 0.9 - 2.0));
	lay(acc, gem * 0.7 - 1.3, INK, 1.0);
	// Three faces, each catches the light in its own way.
	float face = c.x < -2.6 ? 0.42 : (c.x < 3.4 ? 0.92 : 0.6);
	float cut = smoothstep(0.7, 0.2, min(abs(c.x + 2.6), abs(c.x - 3.4)));
	float tip = step(c.y, -36.0 - 0.6 * c.x);
	vec3 amber = mix(vec3(0.42, 0.05, 0.03), vec3(1.0, 0.36, 0.06), face);
	float heart = exp(-pow(length((c - vec2(0.4, -20.0)) / vec2(5.0, 17.0)), 2.0));
	vec3 awake = amber * (0.9 + 0.35 * tip) + vec3(1.0, 0.62, 0.26) * heart * (0.75 + 0.9 * post.kick + 0.12 * sin(post.beat * 4.0)) + vec3(1.0, 0.8, 0.5) * cut * 0.4;
	vec3 asleep = mix(vec3(0.13, 0.09, 0.17), vec3(0.36, 0.3, 0.46), face + 0.25 * tip) + vec3(0.3, 0.34, 0.5) * cut * 0.5;
	lay(acc, gem * 0.7, mix(asleep, awake, post.lit), 1.0);
	vec2 h = vec2(abs(u.x), u.y);
	float claw = bar(h, vec2(7.0, 3.0), vec2(12.5, -9.0), 2.6, 2.0);
	claw = min(claw, bar(h, vec2(12.5, -9.0), vec2(8.2, -21.0), 2.0, 0.6));
	part(acc, claw, u, iron * 1.2, lamp, warm, cold, 2.4, 1.2);
	return acc;
}

vec4 mortar_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A squat iron pot on a sledge of beams. It sits down hard with every shot.
	vec3 iron = vec3(0.25, 0.24, 0.31) * (0.8 + 0.4 * mottle(u * 0.35));
	vec3 oak = vec3(0.45, 0.27, 0.15);
	float tilt = clamp(post.aim.x, -1.0, 1.0) * 0.55;
	vec2 c = turned(u - vec2(0.0, -8.0 + 5.0 * post.kick), -tilt);
	c.y /= 1.0 - 0.22 * post.kick;
	c.x /= 1.0 + 0.12 * post.kick;
	float pot = length(c * vec2(1.0, 0.92)) - 14.5;
	pot = smin(pot, taper(c, -31.0, 0.0, 9.6, 12.5), 3.0);
	part(acc, pot, u, iron, lamp, warm * 1.15, cold, 8.0, 1.4);
	part(acc, box(c, vec2(0.0, -15.0), vec2(12.2, 1.9), 1.2), u, vec3(0.62, 0.4, 0.2), lamp, warm, cold, 2.0, 1.0);
	// The open mouth with coals in it.
	vec2 m = (c - vec2(0.0, -31.0)) * vec2(1.0, 2.3);
	part(acc, length(m) - 12.4, u, iron * 1.35, lamp, warm, cold, 3.0, 1.3);
	float mouth = length(m) - 8.8;
	vec3 coals = mix(vec3(0.05, 0.03, 0.06), mix(vec3(0.9, 0.2, 0.03), vec3(1.0, 0.8, 0.4), mottle(m * 0.5 + post.beat * 0.6) * 0.6 + post.kick), post.lit);
	lay(acc, mouth, coals, 1.0);
	vec2 h = vec2(abs(u.x), u.y);
	part(acc, bar(h, vec2(17.0, 6.0), vec2(9.0, -7.0), 3.4, 2.8), u, oak, lamp, warm, cold, 2.6, 1.3);
	part(acc, box(u, vec2(0.0, 5.0), vec2(18.0, 3.0), 1.5), u, oak * 1.1, lamp, warm, cold, 2.6, 1.3);
	return acc;
}

vec4 lens_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A great burning glass in a brass ring on three thin legs.
	vec3 brass = vec3(0.86, 0.6, 0.25);
	vec3 oak = vec3(0.4, 0.25, 0.16);
	part(acc, bar(u, vec2(0.0, 7.0), vec2(0.0, -20.0), 1.9, 1.9), u, oak * 0.8, lamp, warm, cold, 2.0, 1.1);
	vec2 h = vec2(abs(u.x), u.y);
	part(acc, bar(h, vec2(14.0, 4.0), vec2(1.0, -18.0), 1.9, 2.2), u, oak, lamp, warm, cold, 2.0, 1.1);
	// The disc turns with the aim, so it is an oval most of the time.
	vec2 eye = vec2(0.0, -35.0) + post.aim * 1.5 * (1.0 - post.kick);
	vec2 q = turned(u - eye, -post.aim.x * 0.12);
	q.x /= 0.72 + 0.28 * abs(post.aim.y);
	float d = length(q);
	part(acc, abs(d - 15.6) - 2.6, u, brass, lamp, warm * 1.2, cold * 1.2, 2.4, 1.3);
	for (int i = 0; i < 4; i++) {
		vec2 stud = vec2(cos(float(i) * 1.571 + 0.785), sin(float(i) * 1.571 + 0.785)) * 15.6;
		lay(acc, length(q - stud) - 1.1, INK, 0.7);
	}
	vec3 glass = mix(vec3(0.24, 0.6, 0.66), vec3(0.75, 0.98, 0.9), smoothstep(12.0, -10.0, q.y + q.x * 0.6));
	glass = mix(glass, vec3(1.0, 0.95, 0.72), exp(-d * d / (26.0 + 120.0 * post.kick)) * (0.7 + 0.3 * post.kick));
	vec3 dull = mix(vec3(0.1, 0.13, 0.22), vec3(0.34, 0.44, 0.6), smoothstep(10.0, -12.0, q.y + q.x * 0.6));
	lay(acc, d - 13.0, mix(dull, glass, post.lit), 1.0);
	float shine = max(abs(d - 9.6) - 1.0, dot(q, vec2(0.62, 0.78)) + 5.5);
	lay(acc, shine, vec3(1.0), 0.75);
	return acc;
}

vec4 horn_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// The curled horn of a great beast on a crutch, its mouth turned to the enemy.
	vec3 oak = vec3(0.4, 0.25, 0.16);
	vec3 iron = vec3(0.3, 0.28, 0.36);
	part(acc, bar(u, vec2(0.0, 6.0), vec2(0.0, -20.0), 3.4, 2.6), u, oak, lamp, warm, cold, 2.6, 1.2);
	vec2 h = vec2(abs(u.x), u.y);
	part(acc, bar(h, vec2(0.0, -16.0), vec2(6.5, -25.0), 2.2, 1.7), u, oak, lamp, warm, cold, 2.0, 1.2);
	float flip = post.aim.x < 0.0 ? -1.0 : 1.0;
	vec2 q = vec2(u.x * flip, u.y) - vec2(-2.0 - 3.5 * post.kick, -29.0);
	q = turned(q, -clamp(post.aim.y, -0.8, 0.8) * 0.45);
	float swell = 1.0 + 0.14 * post.kick;
	float d = 100.0;
	float along = 0.0;
	vec2 last = vec2(-15.0, 9.0);
	for (int i = 1; i <= 7; i++) {
		float t = float(i) / 7.0;
		vec2 next = vec2(-15.0 + 33.0 * t, 9.0 + 7.0 * sin(t * 3.0) - 26.0 * t * t);
		float seg = bar(q, last, next, 1.6 + 9.0 * pow(t - 0.143, 1.7), (1.6 + 9.0 * pow(t, 1.7)) * swell);
		if (seg < d) {
			d = seg;
			along = t;
		}
		last = next;
	}
	vec3 ivory = mix(vec3(0.42, 0.24, 0.15), vec3(0.96, 0.84, 0.62), smoothstep(0.1, 0.85, along));
	ivory *= 0.86 + 0.16 * sin(dot(q, vec2(0.75, -0.5)) * 1.5);
	part(acc, d, u, ivory, lamp, warm, cold * 1.25, 5.0, 1.4);
	part(acc, bar(q, vec2(-1.0, 9.5), vec2(4.5, 13.5), 2.0, 2.0), u, vec3(0.75, 0.5, 0.2), lamp, warm, cold, 2.0, 1.0);
	vec2 m = turned(q - vec2(19.5, -17.5), 0.72);
	m.x *= 1.9;
	part(acc, length(m) - 13.0 * swell, u, vec3(0.95, 0.8, 0.56), lamp, warm, cold * 1.2, 2.5, 1.3);
	lay(acc, length(m) - 9.6 * swell, mix(vec3(0.07, 0.05, 0.1), vec3(0.75, 0.25, 0.08), post.lit * (0.35 + 0.65 * post.kick)), 1.0);
	return acc;
}

vec4 torch_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A wide basket of iron on a tall pole with a real fire in it.
	vec3 iron = vec3(0.3, 0.27, 0.33);
	part(acc, bar(u, vec2(0.0, 6.0), vec2(0.0, -20.0), 3.0, 2.2), u, iron, lamp, warm, cold, 2.4, 1.2);
	vec2 h = vec2(abs(u.x), u.y);
	part(acc, bar(h, vec2(12.0, 7.0), vec2(1.5, -8.0), 1.8, 1.8), u, iron, lamp, warm, cold, 2.0, 1.1);
	float one = tongue(u, vec2(0.0, -28.0), 34.0 + 3.0 * sin(post.beat * 9.0), 12.0, post.beat);
	float two = tongue(u, vec2(-6.5, -28.0), 22.0 + 3.0 * sin(post.beat * 7.0 + 2.0), 7.0, post.beat + 3.0);
	float three = tongue(u, vec2(7.0, -28.0), 25.0 + 3.0 * sin(post.beat * 8.0 + 4.0), 7.0, post.beat + 7.0);
	float heart = max(one, max(two, three) * 0.8);
	lay(acc, (0.06 - heart) * 26.0, fire(heart), post.lit * step(0.01, heart));
	vec2 b = u - vec2(0.0, -27.0);
	float basket = max(abs(b.x) - 13.0 + 0.055 * max(b.y, 0.0) * max(b.y, 0.0), max(-b.y - 1.0, b.y - 10.0));
	float bars = min(abs(fract(b.x / 6.5 + 0.5) - 0.5) * 6.5 - 1.3, min(abs(b.y) - 1.7, abs(b.y - 9.0) - 1.6));
	lay(acc, basket, mix(vec3(0.05, 0.05, 0.09), vec3(1.0, 0.42, 0.08) * (0.7 + 0.5 * mottle(b * 0.5 - vec2(0.0, post.beat))), post.lit), 1.0);
	part(acc, max(basket, bars), u, iron * 1.25, lamp, warm, cold * 1.2, 2.0, 0.9);
	return acc;
}

vec4 wire_post(vec4 acc, vec2 u, Post post, vec3 warm, vec3 cold, vec2 lamp) {
	// A great reel of red hot wire between two posts with a crank.
	vec3 oak = vec3(0.43, 0.27, 0.16);
	vec2 h = vec2(abs(u.x), u.y);
	part(acc, bar(h, vec2(14.0, 6.0), vec2(11.0, -34.0), 2.8, 2.3), u, oak, lamp, warm, cold, 2.4, 1.2);
	part(acc, box(u, vec2(0.0, -1.0), vec2(12.0, 1.7), 1.0), u, oak * 0.85, lamp, warm, cold, 2.0, 1.1);
	float drum = box(u, vec2(0.0, -20.0), vec2(8.6, 11.5), 2.0);
	float turn = fract((u.y + u.x * 0.22) / 4.2 + post.beat * (0.1 + 1.6 * post.kick));
	float wound = smoothstep(0.5, 0.12, abs(turn - 0.5));
	vec3 hot = mix(vec3(0.4, 0.05, 0.02), mix(vec3(1.0, 0.34, 0.06), vec3(1.0, 0.86, 0.5), post.kick), wound);
	vec3 dull = mix(vec3(0.08, 0.07, 0.12), vec3(0.4, 0.33, 0.4), wound);
	lay(acc, drum - 1.3, INK, 1.0);
	lay(acc, drum, mix(dull, hot, post.lit), 1.0);
	part(acc, min(box(u, vec2(0.0, -32.5), vec2(10.6, 2.0), 1.2), box(u, vec2(0.0, -7.5), vec2(10.6, 2.0), 1.2)), u, vec3(0.36, 0.33, 0.41), lamp, warm, cold, 2.0, 1.1);
	// The heads the wire hangs from.
	part(acc, length(h - vec2(11.0, -38.0)) - 4.4, u, vec3(0.86, 0.82, 0.74), lamp, warm, cold * 1.2, 3.0, 1.2);
	lay(acc, length(h - vec2(11.0, -38.0)) - 1.7, mix(vec3(0.1, 0.1, 0.16), vec3(1.0, 0.45, 0.12), post.lit), 1.0);
	return acc;
}

vec4 post_picture(vec2 u, Post post) {
	vec3 warm;
	vec3 cold;
	post_light(post, warm, cold);
	// The lamp stands far away: only its side matters, not how far each part is from it.
	vec2 lamp = vec2(0.0, -20.0) + normalize(post.lamp + vec2(0.001, 0.0)) * 26.0;
	vec4 acc = vec4(0.0);
	post_foot(acc, u, post, warm, cold);
	if (post.type == 0) {
		return spark_post(acc, u, post, warm, cold, lamp);
	}
	if (post.type == 1) {
		return bell_post(acc, u, post, warm, cold, lamp);
	}
	if (post.type == 2) {
		return beam_post(acc, u, post, warm, cold, lamp);
	}
	if (post.type == 3) {
		return mortar_post(acc, u, post, warm, cold, lamp);
	}
	if (post.type == 4) {
		return lens_post(acc, u, post, warm, cold, lamp);
	}
	if (post.type == 5) {
		return horn_post(acc, u, post, warm, cold, lamp);
	}
	if (post.type == 6) {
		return torch_post(acc, u, post, warm, cold, lamp);
	}
	return wire_post(acc, u, post, warm, cold, lamp);
}
