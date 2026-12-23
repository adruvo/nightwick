// The bodies of the nightmares. Needs shapes.gdshaderinc. They are drawn once into the sheet of
// HordeSheet, a round of their gait each. So every motion of a kind has to come back to its start:
// use whole multiples of its pace in GAITS and nothing else.
// Most of them
// stand on the ground and are seen from the side: p.x points ahead (they walk that way), p.y down
// the screen, the feet at about 0.75. The moth and the weaver are seen from above, p.x points at
// the lantern. The Night looks at the player, p.x points down.

struct Creature {
	// Distance to the body, negative inside.
	float body;
	// Light of its own: eyes, coals, a wound.
	float glow;
	vec3 glow_color;
	vec3 skin;
	// Horn, bone and iron: 1 where the body is made of something paler, and its colour.
	float pale;
	vec3 pale_color;
	// 1 in a mouth, a socket, between ribs.
	float deep;
};

float solid_at(float d, float edge) {
	return 1.0 - smoothstep(-edge, edge, d);
}

// Adds a part of bone or iron to a body and remembers where it is seen.
void horn_on(inout Creature c, float d, float edge) {
	c.pale = max(c.pale, solid_at(d, edge));
	c.body = min(c.body, d);
}

void flesh_on(inout Creature c, float d, float edge) {
	c.pale *= 1.0 - solid_at(d, edge);
	c.body = min(c.body, d);
}

Creature mite(vec2 p, float beat, float edge) {
	// A starved thing on all fours: a ridge of spines, a skull held low, hooks for hands.
	Creature c = Creature(1.0, 0.0, vec3(0.5, 0.96, 1.0), vec3(0.27, 0.3, 0.46), 0.0, vec3(0.74, 0.76, 0.8), 0.0);
	float hop = abs(sin(beat * 7.0));
	float kick = 0.15 * cos(beat * 7.0);
	vec2 q = p - vec2(0.0, 0.1 - 0.18 * hop);
	// The far legs, the back, the ridge.
	c.body = min(limb(q, vec2(-0.24, 0.12), vec2(-0.5 + kick, 0.4), 0.13), limb(p, vec2(-0.5 + kick, 0.46 - 0.18 * hop), vec2(-0.3 + kick, 0.86 - 0.16 * hop), 0.09));
	c.body = min(c.body, smin(oval(q, vec2(-0.26, 0.0), vec2(0.4, 0.33)), circle(q, vec2(0.12, 0.0), 0.25), 0.16));
	for (int i = 0; i < 4; i++) {
		float a = 3.5 + 0.44 * float(i);
		vec2 root = vec2(-0.22, 0.02) + vec2(cos(a) * 0.36, sin(a) * 0.3);
		horn_on(c, limb(q, root, root + vec2(-0.16, -0.27 + 0.03 * float(i)), 0.085), edge);
	}
	flesh_on(c, limb(q, vec2(0.08, 0.1), vec2(0.3 - kick, 0.44), 0.13), edge);
	horn_on(c, limb(p, vec2(0.3 - kick, 0.5 - 0.18 * hop), vec2(0.42 - kick, 0.88 - 0.14 * hop), 0.09), edge);
	// The skull: a long wedge with two horns laid back.
	horn_on(c, min(limb(q, vec2(0.34, -0.18), vec2(0.18, -0.5), 0.1), limb(q, vec2(0.18, -0.48), vec2(-0.16, -0.62), 0.06)), edge);
	horn_on(c, min(limb(q, vec2(0.5, -0.14), vec2(0.5, -0.44), 0.085), limb(q, vec2(0.5, -0.42), vec2(0.26, -0.64), 0.05)), edge);
	flesh_on(c, bar(q, vec2(0.36, -0.04), vec2(0.74, 0.2), 0.25, 0.13), edge);
	float jag = 0.05 * abs(fract(q.x * 9.0) - 0.5);
	float gape = abs(q.y - 0.25 - 0.45 * (q.x - 0.62)) - 0.035 - jag;
	c.deep = solid_at(max(gape, abs(q.x - 0.68) - 0.2), edge);
	c.glow = max(slit(q, vec2(0.28, -0.12), vec2(0.42, 0.0), 0.115), slit(q, vec2(0.68, -0.02), vec2(0.56, 0.04), 0.1));
	return c;
}

Creature skitter(vec2 p, float beat, float edge) {
	// A scorpion: low, quick, its burning sting held over its back.
	Creature c = Creature(1.0, 0.0, vec3(0.42, 1.0, 0.62), vec3(0.2, 0.42, 0.34), 0.0, vec3(0.5, 0.72, 0.5), 0.0);
	vec2 q = p - vec2(0.0, 0.04 * sin(beat * 13.0));
	c.body = oval(q, vec2(0.0, 0.4), vec2(0.46, 0.19));
	c.body = smin(c.body, circle(q, vec2(0.42, 0.34), 0.17), 0.08);
	float sway = 0.07 * sin(beat * 6.5);
	float tail = limb(q, vec2(-0.36, 0.34), vec2(-0.78, 0.0), 0.16);
	tail = min(tail, bar(q, vec2(-0.78, 0.0), vec2(-0.66, -0.46), 0.12, 0.1));
	tail = min(tail, bar(q, vec2(-0.66, -0.46), vec2(-0.2 + sway, -0.68), 0.1, 0.08));
	c.body = min(c.body, tail);
	horn_on(c, limb(q, vec2(-0.2 + sway, -0.7), vec2(0.12 + sway, -0.5), 0.13), edge);
	c.glow = eye(q, vec2(0.06 + sway, -0.54), 0.17);
	float snap = 0.08 * sin(beat * 6.5);
	c.body = min(c.body, limb(q, vec2(0.46, 0.4), vec2(0.72, 0.2), 0.08));
	horn_on(c, limb(q, vec2(0.7, 0.22), vec2(0.96, 0.08 - snap), 0.1), edge);
	horn_on(c, limb(q, vec2(0.7, 0.26), vec2(0.96, 0.26 + snap), 0.08), edge);
	for (int i = 0; i < 4; i++) {
		float l = float(i) - 1.5;
		float kick = 0.1 * sin(beat * 13.0 + l * 2.2);
		vec2 knee = vec2(l * 0.27 + kick, 0.34);
		c.body = min(c.body, limb(p, vec2(l * 0.18, 0.44), knee + vec2(l * 0.06, 0.0), 0.065));
		c.body = min(c.body, limb(p, knee + vec2(l * 0.06, 0.0), vec2(l * 0.38 + kick * 1.5, 0.78), 0.055));
	}
	c.glow = max(c.glow, eye(q, vec2(0.5, 0.3), 0.09));
	return c;
}

Creature brood(vec2 p, float beat, float edge) {
	// A mother bent under a swollen sack. One heart beats in it, and its veins shine through the skin.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.36, 0.62), vec3(0.4, 0.2, 0.28), 0.0, vec3(0.78, 0.66, 0.66), 0.0);
	float swell = 0.03 * sin(beat * 3.2);
	vec2 sack = vec2(-0.26, 0.02);
	vec2 off = p - sack;
	float way = atan(off.y, off.x);
	float away = length(off);
	// It hangs: wide below, drawn together above, with folds.
	c.body = smin(circle(p, sack + vec2(-0.02, 0.1), 0.52 + swell), circle(p, sack + vec2(0.08, -0.3), 0.32), 0.2);
	c.body += 0.02 * sin(way * 11.0) * smoothstep(0.2, 0.5, away);
	vec2 heart = sack + vec2(0.0, 0.16);
	vec2 in_it = p - heart;
	float beaten = 0.75 + 0.25 * sin(beat * 3.2);
	float vein = 0.0;
	for (int i = 0; i < 5; i++) {
		// Up over the sack, each of its own length, forked at the end.
		float a = 3.3 + 0.62 * float(i) + 0.14 * sin(float(i) * 5.0);
		float far = 0.34 + 0.12 * sin(float(i) * 2.7 + 1.0);
		vec2 fork = vec2(cos(a), sin(a)) * far * 0.6;
		vein = max(vein, slit(in_it, vec2(0.0), fork, 0.04));
		vein = max(vein, 0.8 * slit(in_it, fork, vec2(cos(a + 0.35), sin(a + 0.35)) * far, 0.03));
		vein = max(vein, 0.8 * slit(in_it, fork, vec2(cos(a - 0.4), sin(a - 0.4)) * far * 1.1, 0.03));
	}
	c.glow = max(eye(p, heart, 0.2) * beaten, vein * 0.6);
	// Small spines where the sack grew out of the back.
	for (int i = 0; i < 3; i++) {
		vec2 root = vec2(-0.24 + 0.17 * float(i), -0.56 + 0.09 * float(i));
		horn_on(c, limb(p, root, root + vec2(-0.05 + 0.05 * float(i), -0.24), 0.075), edge);
	}
	float pull = 0.1 * sin(beat * 3.2);
	flesh_on(c, limb(p, vec2(0.28, 0.3), vec2(0.36 - pull, 0.5), 0.11), edge);
	horn_on(c, limb(p, vec2(0.36 - pull, 0.48), vec2(0.42 - pull, 0.84), 0.09), edge);
	float neck = smin(circle(p, vec2(0.34, 0.12), 0.24), bar(p, vec2(0.42, 0.1), vec2(0.8, 0.3), 0.2, 0.09), 0.1);
	flesh_on(c, neck, edge);
	c.glow *= 1.0 - solid_at(neck, edge);
	flesh_on(c, limb(p, vec2(0.36, 0.28), vec2(0.62 + pull, 0.48), 0.12), edge);
	horn_on(c, limb(p, vec2(0.62 + pull, 0.46), vec2(0.8 + pull, 0.84), 0.1), edge);
	horn_on(c, limb(p, vec2(0.42, -0.08), vec2(0.22, -0.34), 0.08), edge);
	c.glow = max(c.glow, max(slit(p, vec2(0.44, 0.02), vec2(0.54, 0.1), 0.075), slit(p, vec2(0.68, 0.12), vec2(0.62, 0.15), 0.06)));
	return c;
}

Creature hulk(vec2 p, float beat, float edge) {
	// A walking hill: a stone back, two horns, fists that drag on the ground.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.86, 0.6), vec3(0.46, 0.33, 0.36), 0.0, vec3(0.86, 0.8, 0.7), 0.0);
	float t = beat * 1.9;
	float stride = 0.14 * sin(t);
	vec2 q = p - vec2(0.03 * sin(t), 0.035 * abs(cos(t)));
	c.body = bar(p, vec2(-0.32, 0.3), vec2(-0.36 - stride, 0.78), 0.24, 0.15);
	c.body = min(c.body, bar(p, vec2(-0.02, 0.34), vec2(0.0 + stride, 0.78), 0.2, 0.14));
	// The far arm, the back, the shoulder.
	c.body = min(c.body, limb(q, vec2(0.16, -0.16), vec2(0.5 - stride, 0.62), 0.2));
	float back = smin(circle(q, vec2(-0.16, -0.14), 0.52), circle(q, vec2(0.12, -0.04), 0.4), 0.12);
	// Shaggy: the hide hangs in tufts.
	float hide = atan(q.y + 0.1, q.x + 0.1);
	back -= 0.035 * abs(sin(hide * 13.0)) * smoothstep(-0.2, 0.3, q.y);
	flesh_on(c, back, edge);
	for (int i = 0; i < 4; i++) {
		float a = 3.45 + 0.42 * float(i);
		vec2 root = vec2(-0.16, -0.14) + vec2(cos(a), sin(a)) * 0.46;
		horn_on(c, limb(q, root, root + vec2(cos(a), sin(a)) * (0.3 - 0.03 * float(i)), 0.14), edge);
	}
	// A small head low between the shoulders.
	flesh_on(c, circle(q, vec2(0.46, -0.12), 0.24), edge);
	flesh_on(c, limb(q, vec2(0.48, 0.02), vec2(0.62, 0.12), 0.17), edge);
	horn_on(c, min(limb(q, vec2(0.36, -0.28), vec2(0.4, -0.56), 0.11), limb(q, vec2(0.4, -0.54), vec2(0.64, -0.72), 0.075)), edge);
	horn_on(c, min(limb(q, vec2(0.6, -0.24), vec2(0.78, -0.4), 0.09), limb(q, vec2(0.78, -0.4), vec2(0.96, -0.42), 0.06)), edge);
	horn_on(c, min(limb(q, vec2(0.5, 0.12), vec2(0.52, -0.02), 0.05), limb(q, vec2(0.64, 0.14), vec2(0.68, 0.0), 0.05)), edge);
	c.glow = max(eye(q, vec2(0.46, -0.15), 0.085), eye(q, vec2(0.62, -0.13), 0.075));
	// The near arm with its fist.
	vec2 fist = vec2(0.22 + stride * 1.5, 0.66 - 0.06 * max(sin(t), 0.0));
	float arm = smin(circle(q, vec2(-0.14, -0.06), 0.25), limb(q, vec2(-0.12, 0.0), vec2(0.08 + stride, 0.38), 0.22), 0.08);
	arm = smin(arm, bar(q, vec2(0.08 + stride, 0.36), fist, 0.15, 0.2), 0.06);
	flesh_on(c, arm, edge);
	c.deep = 0.45 * exp(-pow(arm / 0.03, 2.0)) * step(0.0, arm) * smoothstep(-0.25, 0.1, q.y);
	c.deep = max(c.deep, 0.3 * smoothstep(0.55, 1.0, sin(hide * 26.0 + length(q) * 9.0)) * step(0.0, arm));
	return c;
}

Creature gloom(vec2 p, float beat, float edge) {
	// A drifting bell of dark that drinks light, long arms under it.
	Creature c = Creature(1.0, 0.0, vec3(0.72, 0.4, 1.0), vec3(0.34, 0.17, 0.56), 0.0, vec3(0.6, 0.45, 0.85), 0.0);
	float open = 0.06 * sin(beat * 1.5);
	vec2 q = p - vec2(0.0, 0.05 * sin(beat * 1.5 + 1.0) - 0.12);
	float dome = oval(q, vec2(0.0, -0.12), vec2(0.6 + open, 0.54 - open));
	float scallop = 0.07 * abs(sin(q.x * 9.0));
	c.body = max(dome, q.y - 0.12 - scallop);
	for (int i = 0; i < 6; i++) {
		float x = (float(i) - 2.5) * 0.19;
		float down = clamp((q.y - 0.05) / 0.86, 0.0, 1.0);
		float wave = 0.09 * sin(down * 7.0 - beat * 3.0 + float(i) * 1.7) * down;
		float arm = abs(q.x - x * (1.0 - 0.25 * down) - wave) - 0.06 * (1.0 - down);
		c.body = min(c.body, max(arm, max(-q.y, q.y - 0.68 - 0.22 * fract(float(i) * 0.618))));
	}
	float maw = oval(q, vec2(0.0, -0.1), vec2(0.27, 0.22));
	c.deep = solid_at(maw, 0.05);
	float pull = length((q - vec2(0.0, -0.1)) / vec2(0.27, 0.22));
	float swirl = 0.5 + 0.5 * sin(atan(q.y + 0.1, q.x) * 3.0 - pull * 7.0 + beat * 3.0);
	c.glow = max(eye(q, vec2(0.0, -0.1), 0.12), 0.85 * swirl * exp(-pow((pull - 0.85) / 0.16, 2.0)));
	return c;
}

Creature shade(vec2 p, float beat, float edge) {
	// A tall ghost in a torn hood that reaches out with long fingers.
	Creature c = Creature(1.0, 0.0, vec3(0.8, 0.94, 1.0), vec3(0.3, 0.38, 0.52), 0.0, vec3(0.82, 0.88, 0.94), 0.0);
	float down = clamp((p.y + 0.5) / 1.3, 0.0, 1.0);
	float bend = -0.12 * down - 0.1 * sin(beat * 1.5 + down * 3.0) * down;
	float wide = mix(0.2, 0.42, down) + 0.03 * sin(down * 9.0 - beat * 3.0);
	float rag = 0.14 * abs(fract(p.x * 3.1 + 0.2 * sin(beat * 1.5)) - 0.5) + 0.06 * sin(p.x * 11.0 + beat * 3.0);
	c.body = max(abs(p.x - bend) - wide, max(-0.5 - p.y, p.y - 0.74 + rag));
	c.body = smin(c.body, circle(p, vec2(0.04, -0.52), 0.29), 0.1);
	c.body = smin(c.body, limb(p, vec2(-0.06, -0.72), vec2(-0.36, -0.86), 0.13), 0.08);
	float reach = 0.05 * sin(beat * 3.0);
	c.body = smin(c.body, limb(p, vec2(0.06, -0.14), vec2(0.58, -0.2 + reach), 0.14), 0.06);
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		horn_on(c, limb(p, vec2(0.54, -0.2 + reach), vec2(0.86 - 0.05 * f, -0.32 + 0.17 * f + reach), 0.045), edge);
	}
	float face = oval(p, vec2(0.14, -0.5), vec2(0.17, 0.2));
	c.deep = solid_at(face, 0.03);
	c.glow = max(eye(p, vec2(0.1, -0.54), 0.085), eye(p, vec2(0.23, -0.53), 0.075));
	return c;
}

Creature snuffer(vec2 p, float beat, float edge) {
	// A bent thief in a torn coat, no face under the hood, with the long hook of a candle snuffer.
	Creature c = Creature(1.0, 0.0, vec3(0.86, 1.0, 0.3), vec3(0.34, 0.31, 0.2), 0.0, vec3(0.66, 0.58, 0.42), 0.0);
	float t = beat * 9.0;
	float nod = 0.04 * sin(t);
	vec2 q = p - vec2(0.0, -0.04 * abs(sin(t)));
	c.body = min(limb(p, vec2(-0.2, 0.4), vec2(-0.26 - 0.16 * sin(t), 0.86), 0.1), limb(p, vec2(-0.02, 0.4), vec2(0.0 + 0.16 * sin(t), 0.86), 0.1));
	// The coat hangs from a crooked back down to a torn hem.
	float coat = bar(q, vec2(-0.12, -0.12), vec2(-0.14, 0.44), 0.2, 0.31);
	float hem = 0.5 + 0.09 * abs(sin(q.x * 11.0 + nod * 4.0));
	c.body = min(c.body, max(coat, q.y - hem));
	float hood = smin(circle(q, vec2(0.1, -0.3 + nod), 0.25), bar(q, vec2(-0.02, -0.38 + nod), vec2(-0.42, -0.5 + nod), 0.17, 0.03), 0.1);
	flesh_on(c, hood, edge);
	vec2 face = vec2(0.2, -0.26 + nod);
	c.deep = solid_at(oval(q, face, vec2(0.13, 0.17)), edge);
	c.body = min(c.body, limb(q, vec2(-0.02, 0.0), vec2(0.38, 0.12), 0.12));
	float pole = bar(q, vec2(0.02, 0.6), vec2(0.72, -0.6), 0.035, 0.035);
	pole = min(pole, bar(q, vec2(0.72, -0.6), vec2(0.88, -0.5), 0.035, 0.03));
	vec2 b = q - vec2(0.88, -0.48);
	pole = min(pole, max(abs(b.x) - 0.05 - 0.36 * b.y, max(-b.y, b.y - 0.24)));
	horn_on(c, pole, edge);
	horn_on(c, min(limb(q, vec2(0.34, 0.08), vec2(0.46, -0.02), 0.06), limb(q, vec2(0.34, 0.14), vec2(0.48, 0.12), 0.055)), edge);
	c.deep *= 1.0 - c.pale;
	c.glow = max(slit(q, face + vec2(-0.07, -0.03), face + vec2(0.0, 0.01), 0.07), slit(q, face + vec2(0.1, -0.02), face + vec2(0.06, 0.01), 0.06));
	return c;
}

Creature gleaner(vec2 p, float beat, float edge) {
	// A bloated scavenger. What it swallowed burns behind its ribs like a fire behind a grate.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.6, 0.2), vec3(0.32, 0.31, 0.22), 0.0, vec3(0.66, 0.62, 0.5), 0.0);
	float gulp = 0.03 * sin(beat * 5.2);
	c.body = oval(p, vec2(-0.14, 0.18), vec2(0.64 + gulp, 0.55 - gulp));
	c.body = smin(c.body, oval(p, vec2(0.32, -0.12), vec2(0.46, 0.27)), 0.12);
	// Warts along the back.
	for (int i = 0; i < 5; i++) {
		float a = 3.3 + 0.34 * float(i);
		c.body = smin(c.body, circle(p, vec2(-0.14, 0.18) + vec2(cos(a) * 0.64, sin(a) * 0.55), 0.09 - 0.008 * float(i)), 0.04);
	}
	// A heavy brow over sunken eyes.
	flesh_on(c, bar(p, vec2(0.08, -0.4), vec2(0.56, -0.28), 0.13, 0.1), edge);
	float step_out = 0.07 * sin(beat * 2.6);
	flesh_on(c, smin(circle(p, vec2(-0.48, 0.42), 0.28), limb(p, vec2(-0.48, 0.6), vec2(-0.12 + step_out, 0.82), 0.14), 0.08), edge);
	horn_on(c, limb(p, vec2(0.36, 0.36), vec2(0.54 - step_out, 0.84), 0.13), edge);
	vec2 b = (p - vec2(0.0, 0.26)) / vec2(0.36, 0.25);
	float grate = smoothstep(0.25, 0.6, abs(sin(p.x * 17.0 + b.y * b.y * 1.4)));
	c.glow = (1.0 - smoothstep(0.55, 1.0, length(b))) * grate * (0.78 + 0.22 * sin(beat * 2.6));
	float mouth = abs(p.y - 0.03 - 0.3 * pow(abs(p.x - 0.42), 1.5)) - 0.03;
	mouth -= 0.03 * abs(fract(p.x * 8.0) - 0.5);
	c.deep = solid_at(max(mouth, abs(p.x - 0.42) - 0.36), edge);
	c.glow *= 1.0 - c.deep;
	c.glow = max(c.glow, max(slit(p, vec2(0.16, -0.27), vec2(0.28, -0.23), 0.085), slit(p, vec2(0.54, -0.18), vec2(0.46, -0.19), 0.075)));
	return c;
}

Creature shieldback(vec2 p, vec2 lamp, float beat, float edge) {
	// A squat knight of rust. Its great shield always stands between it and the lantern.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.5, 0.2), vec3(0.42, 0.25, 0.22), 0.0, vec3(0.74, 0.76, 0.84), 0.0);
	float t = beat * 3.4;
	c.body = min(limb(p, vec2(-0.24, 0.4), vec2(-0.28 - 0.12 * sin(t), 0.8), 0.17), limb(p, vec2(0.08, 0.4), vec2(0.1 + 0.12 * sin(t), 0.8), 0.17));
	c.body = min(c.body, smin(circle(p, vec2(-0.08, 0.14), 0.42), circle(p, vec2(-0.18, -0.12), 0.34), 0.1));
	float helm = max(circle(p, vec2(0.04, -0.42), 0.25), p.y + 0.26);
	horn_on(c, helm, edge);
	horn_on(c, limb(p, vec2(0.0, -0.62), vec2(-0.12, -0.92), 0.1), edge);
	c.glow = solid_at(max(abs(p.y + 0.4) - 0.035, abs(p.x - 0.12) - 0.13), edge);
	// The soft back that burns: where a post has to hit it.
	c.glow = max(c.glow, eye(p, vec2(-0.1, 0.12) - lamp * 0.24, 0.17) * (0.7 + 0.3 * sin(beat * 3.4)));
	vec2 s = vec2(dot(p - vec2(-0.02, 0.08), lamp), dot(p - vec2(-0.02, 0.08), vec2(-lamp.y, lamp.x)));
	s.x -= 0.03 * sin(t);
	float bow = length(s - vec2(-0.36, 0.0));
	float shield = max(abs(bow - 0.9) - 0.1, max(abs(s.y) - 0.62, 0.1 - s.x));
	horn_on(c, shield, edge);
	float boss_at = length(s - vec2(0.56, 0.0));
	float rivets = min(length(vec2(s.x - 0.48, abs(s.y) - 0.42)), 1.0);
	c.deep = max(c.deep * (1.0 - solid_at(shield, edge)), solid_at(shield, edge) * max(solid_at(abs(bow - 0.9) - 0.02, 0.02) * 0.7, solid_at(rivets - 0.05, edge)));
	c.glow *= 1.0 - solid_at(shield, edge);
	c.glow = max(c.glow, solid_at(shield, edge) * eye(vec2(boss_at, 0.0), vec2(0.0), 0.1) * 0.5);
	return c;
}

Creature whisperer(vec2 p, float beat, float edge) {
	// Thin and far too tall, its head split open from the brow to the breast.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.4, 0.6), vec3(0.42, 0.36, 0.42), 0.0, vec3(0.78, 0.7, 0.72), 0.0);
	float sway = 0.05 * sin(beat * 5.0);
	vec2 q = p - vec2(0.02 * sin(beat * 20.0), 0.0);
	c.body = min(limb(p, vec2(-0.08, 0.22), vec2(0.02, 0.54), 0.09), limb(p, vec2(0.02, 0.5), vec2(-0.16, 0.88), 0.065));
	c.body = min(c.body, min(limb(p, vec2(0.02, 0.22), vec2(0.18, 0.52), 0.09), limb(p, vec2(0.18, 0.5), vec2(0.1, 0.88), 0.065)));
	// Bent forward, every rib and every knot of the spine is seen.
	float trunk = smin(bar(q, vec2(-0.04, 0.24), vec2(-0.12, -0.16), 0.1, 0.17), limb(q, vec2(-0.1, -0.2), vec2(0.06, -0.48), 0.12), 0.08);
	c.body = min(c.body, trunk);
	for (int i = 0; i < 4; i++) {
		vec2 root = vec2(-0.2 + 0.03 * float(i), 0.04 - 0.13 * float(i));
		horn_on(c, limb(q, root, root + vec2(-0.15, -0.07), 0.055), edge);
	}
	flesh_on(c, bar(q, vec2(0.04, -0.72), vec2(0.2, -0.36), 0.17, 0.14), edge);
	// Arms down to the ground, with hooks.
	flesh_on(c, min(limb(q, vec2(-0.1, -0.16), vec2(-0.36, 0.2), 0.075), limb(q, vec2(-0.36, 0.2), vec2(-0.32 + sway, 0.62), 0.055)), edge);
	flesh_on(c, min(limb(q, vec2(0.0, -0.16), vec2(0.42, 0.06), 0.075), limb(q, vec2(0.42, 0.06), vec2(0.5, 0.42 + sway), 0.055)), edge);
	horn_on(c, min(limb(q, vec2(-0.32 + sway, 0.56), vec2(-0.22 + sway, 0.8), 0.05), limb(q, vec2(0.5, 0.36 + sway), vec2(0.64, 0.6 + sway), 0.05)), edge);
	float down = clamp((q.y + 0.86) / 0.66, 0.0, 1.0);
	float wide = (0.075 + 0.02 * sin(beat * 10.0)) * sin(down * PI);
	float teeth = 0.045 * abs(fract(q.y * 11.0) - 0.5);
	float split = max(abs(q.x - 0.07 - 0.24 * down) - wide + teeth, max(-0.86 - q.y, q.y + 0.2));
	c.deep = solid_at(split, edge);
	c.glow = 0.85 * exp(-pow((split + 0.045) / 0.03, 2.0)) * step(split, 0.0);
	return c;
}

Creature wisp(vec2 p, float beat, float edge) {
	// A skull that burns with cold fire and is hungry for the flare.
	Creature c = Creature(1.0, 0.0, vec3(0.7, 1.0, 0.88), vec3(0.22, 0.44, 0.44), 0.0, vec3(0.74, 0.86, 0.8), 0.0);
	float up = clamp(0.3 - p.y, 0.0, 1.3) / 1.25;
	float x = p.x + 0.3 * up * up + 0.15 * sin(up * 6.0 - beat * 5.0) * up;
	// Three tongues of flame around it.
	float tongues = 0.1 * abs(sin(p.y * 7.0 - beat * 5.0)) * up;
	c.body = max(abs(x) - 0.42 * sqrt(max(1.0 - up, 0.0)) * (1.0 - 0.35 * up) + tongues, p.y - 0.3);
	c.body = min(c.body, circle(vec2(x, p.y), vec2(0.0, 0.24), 0.41));
	c.body = max(c.body, -0.92 - p.y) * 0.8;
	c.glow = (0.3 + 0.35 * up) * smoothstep(0.0, -0.2, c.body);
	vec2 q = vec2(x - 0.07, p.y - 0.16);
	float skull = smin(oval(q, vec2(0.0, 0.0), vec2(0.25, 0.24)), bar(q, vec2(0.04, 0.16), vec2(0.07, 0.36), 0.15, 0.1), 0.06);
	horn_on(c, skull, edge);
	c.glow *= 1.0 - 0.9 * solid_at(skull, edge);
	float sockets = min(bar(q, vec2(-0.13, -0.03), vec2(-0.05, 0.04), 0.045, 0.06), bar(q, vec2(0.19, -0.02), vec2(0.12, 0.05), 0.04, 0.055));
	sockets = min(sockets, limb(q, vec2(0.045, 0.1), vec2(0.045, 0.16), 0.035));
	float jag = 0.03 * abs(fract(q.x * 13.0) - 0.5);
	sockets = min(sockets, max(abs(q.y - 0.27) - 0.03 - jag, abs(q.x - 0.06) - 0.11));
	c.deep = solid_at(sockets, edge);
	c.glow = max(c.glow, 0.8 * max(eye(q, vec2(-0.08, 0.01), 0.045), eye(q, vec2(0.15, 0.02), 0.04)));
	return c;
}

Creature howler(vec2 p, float beat, float edge) {
	// A gaunt wolf with a mane of thorns, a cold fire in its open throat.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.3, 0.22), vec3(0.36, 0.2, 0.26), 0.0, vec3(0.8, 0.74, 0.7), 0.0);
	float t = beat * 5.6;
	vec2 q = p - vec2(0.0, 0.04 * sin(t * 2.0));
	for (int i = 0; i < 4; i++) {
		float back = i < 2 ? -0.46 : 0.2;
		float phase = t + float(i % 2) * 2.4 + (i < 2 ? 0.0 : 1.4);
		float swing = 0.17 * sin(phase);
		vec2 hip = vec2(back, 0.2);
		vec2 knee = vec2(back + (i < 2 ? -0.1 : 0.04) + swing * 0.6, 0.48);
		c.body = min(c.body, limb(q, hip, knee, 0.13));
		c.body = min(c.body, limb(p, knee, vec2(back + 0.06 + swing, 0.8 - 0.1 * max(cos(phase), 0.0)), 0.07));
	}
	c.body = min(c.body, smin(oval(q, vec2(-0.4, 0.1), vec2(0.28, 0.21)), oval(q, vec2(0.06, 0.04), vec2(0.36, 0.28)), 0.12));
	c.body = min(c.body, min(limb(q, vec2(-0.6, 0.02), vec2(-0.86, -0.12 + 0.08 * sin(t)), 0.09), limb(q, vec2(-0.84, -0.1 + 0.08 * sin(t)), vec2(-0.98, -0.34), 0.06)));
	for (int i = 0; i < 5; i++) {
		vec2 root = vec2(-0.3 + 0.15 * float(i), -0.1 - 0.055 * float(i));
		horn_on(c, limb(q, root, root + vec2(-0.18, -0.26 + 0.02 * float(i)), 0.075), edge);
	}
	float toss = 0.06 * sin(t);
	flesh_on(c, limb(q, vec2(0.14, -0.04), vec2(0.44, -0.4 + toss), 0.25), edge);
	flesh_on(c, circle(q, vec2(0.46, -0.44 + toss), 0.19), edge);
	flesh_on(c, limb(q, vec2(0.5, -0.5 + toss), vec2(0.92, -0.56 + toss), 0.115), edge);
	flesh_on(c, limb(q, vec2(0.48, -0.32 + toss), vec2(0.8, -0.2 + toss), 0.085), edge);
	flesh_on(c, limb(q, vec2(0.38, -0.56 + toss), vec2(0.26, -0.86 + toss), 0.1), edge);
	float jaw = max(abs(q.y + 0.4 - toss - 0.02 * sin(q.x * 40.0)) - 0.09 * (q.x - 0.5) / 0.4, abs(q.x - 0.7) - 0.18);
	c.glow = max(eye(q, vec2(0.52, -0.5 + toss), 0.075), 0.9 * solid_at(jaw, 0.05) * step(q.x, 0.8) * (0.7 + 0.3 * sin(beat * 5.6)));
	return c;
}

