// The bodies of the nightmares. Needs shapes.gdshaderinc and night_body.gdshaderinc. Most of them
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
	// A round imp, all eyes, that hops on two short legs.
	Creature c = Creature(1.0, 0.0, vec3(0.5, 0.96, 1.0), vec3(0.3, 0.34, 0.6), 0.0, vec3(0.8, 0.82, 0.9), 0.0);
	float hop = abs(sin(beat * 7.0));
	vec2 q = p - vec2(0.0, 0.12 - 0.2 * hop);
	q *= vec2(1.0 + 0.12 * hop, 1.0 - 0.12 * hop);
	c.body = circle(q, vec2(0.0, 0.0), 0.5);
	float kick = 0.16 * cos(beat * 7.0);
	c.body = min(c.body, limb(p, vec2(-0.2, 0.42 - 0.2 * hop), vec2(-0.26 - kick, 0.8 - 0.16 * hop), 0.12));
	c.body = min(c.body, limb(p, vec2(0.16, 0.42 - 0.2 * hop), vec2(0.24 + kick, 0.8 - 0.16 * hop), 0.12));
	horn_on(c, limb(q, vec2(-0.22, -0.4), vec2(-0.46, -0.8), 0.13), edge);
	horn_on(c, limb(q, vec2(0.12, -0.44), vec2(0.18, -0.88), 0.12), edge);
	c.glow = max(eye(q, vec2(0.02, -0.04), 0.2), eye(q, vec2(0.34, -0.02), 0.17));
	float jag = 0.05 * abs(fract(q.x * 7.0) - 0.5);
	c.deep = solid_at(max(abs(q.y - 0.24) - 0.05 - jag, abs(q.x - 0.18) - 0.22), edge);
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
	float snap = 0.08 * sin(beat * 9.0);
	c.body = min(c.body, limb(q, vec2(0.46, 0.4), vec2(0.72, 0.2), 0.08));
	horn_on(c, limb(q, vec2(0.7, 0.22), vec2(0.96, 0.08 - snap), 0.1), edge);
	horn_on(c, limb(q, vec2(0.7, 0.26), vec2(0.96, 0.26 + snap), 0.08), edge);
	for (int i = 0; i < 4; i++) {
		float l = float(i) - 1.5;
		float kick = 0.1 * sin(beat * 16.0 + l * 2.2);
		vec2 knee = vec2(l * 0.27 + kick, 0.34);
		c.body = min(c.body, limb(p, vec2(l * 0.18, 0.44), knee + vec2(l * 0.06, 0.0), 0.065));
		c.body = min(c.body, limb(p, knee + vec2(l * 0.06, 0.0), vec2(l * 0.38 + kick * 1.5, 0.78), 0.055));
	}
	c.glow = max(c.glow, eye(q, vec2(0.5, 0.3), 0.09));
	return c;
}

Creature brood(vec2 p, float beat, float edge) {
	// A mother that drags a clear sack with her young glowing in it.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.42, 0.8), vec3(0.5, 0.22, 0.42), 0.0, vec3(0.86, 0.68, 0.72), 0.0);
	float swell = 0.03 * sin(beat * 3.2);
	vec2 sack = vec2(-0.24, 0.04);
	float lumps = 0.035 * sin(atan(p.y - sack.y, p.x - sack.x) * 7.0 + beat * 0.6);
	c.body = circle(p, sack, 0.58 + swell) + lumps;
	for (int i = 0; i < 5; i++) {
		float turn = float(i) * 1.257 + 0.4 + 0.2 * sin(beat * 1.1);
		vec2 at = sack + vec2(cos(turn), sin(turn)) * 0.32;
		float throb = 0.72 + 0.28 * sin(beat * 4.0 + float(i) * 2.0);
		c.glow = max(c.glow, eye(p, at, 0.2) * throb);
	}
	c.glow = max(c.glow, eye(p, sack, 0.17) * 0.8);
	float pull = 0.1 * sin(beat * 3.2);
	flesh_on(c, smin(circle(p, vec2(0.42, 0.16), 0.24), limb(p, vec2(0.2, 0.1), vec2(0.5, 0.3), 0.2), 0.1), edge);
	flesh_on(c, limb(p, vec2(0.42, 0.3), vec2(0.62 + pull, 0.46), 0.1), edge);
	horn_on(c, limb(p, vec2(0.62 + pull, 0.44), vec2(0.8 + pull, 0.8), 0.1), edge);
	flesh_on(c, limb(p, vec2(0.28, 0.34), vec2(0.34 - pull, 0.5), 0.1), edge);
	horn_on(c, limb(p, vec2(0.34 - pull, 0.48), vec2(0.44 - pull, 0.8), 0.09), edge);
	c.glow *= 1.0 - solid_at(circle(p, vec2(0.42, 0.16), 0.22), edge);
	c.glow = max(c.glow, max(eye(p, vec2(0.44, 0.1), 0.09), eye(p, vec2(0.58, 0.14), 0.07)));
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
	float open = 0.06 * sin(beat * 2.1);
	vec2 q = p - vec2(0.0, 0.05 * sin(beat * 1.3) - 0.12);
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
	float bend = -0.12 * down - 0.1 * sin(beat * 1.7 + down * 3.0) * down;
	float wide = mix(0.2, 0.42, down) + 0.03 * sin(down * 9.0 - beat * 3.0);
	float rag = 0.14 * abs(fract(p.x * 3.1 + 0.2 * sin(beat)) - 0.5) + 0.06 * sin(p.x * 11.0 + beat * 2.0);
	c.body = max(abs(p.x - bend) - wide, max(-0.5 - p.y, p.y - 0.74 + rag));
	c.body = smin(c.body, circle(p, vec2(0.04, -0.52), 0.29), 0.1);
	c.body = smin(c.body, limb(p, vec2(-0.06, -0.72), vec2(-0.36, -0.86), 0.13), 0.08);
	float reach = 0.05 * sin(beat * 2.7);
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
	// A bent thief in a tall cap with the long hook of a candle snuffer.
	Creature c = Creature(1.0, 0.0, vec3(0.86, 1.0, 0.3), vec3(0.42, 0.38, 0.2), 0.0, vec3(0.72, 0.62, 0.42), 0.0);
	float t = beat * 9.0;
	vec2 q = p - vec2(0.0, -0.04 * abs(sin(t)));
	c.body = min(limb(p, vec2(-0.16, 0.46), vec2(-0.2 - 0.16 * sin(t), 0.82), 0.11), limb(p, vec2(0.0, 0.46), vec2(0.04 + 0.16 * sin(t), 0.82), 0.11));
	c.body = min(c.body, smin(circle(q, vec2(-0.12, 0.28), 0.3), circle(q, vec2(0.06, 0.02), 0.22), 0.1));
	float nod = 0.05 * sin(t);
	float cap = smin(limb(q, vec2(0.04, -0.1), vec2(-0.1, -0.52), 0.3), bar(q, vec2(-0.1, -0.52), vec2(-0.4, -0.7 + nod), 0.12, 0.05), 0.08);
	c.body = min(c.body, max(cap, q.y - 0.02));
	c.pale = solid_at(abs(q.y + 0.04) - 0.055, edge) * step(abs(q.x - 0.03), 0.34);
	c.body = min(c.body, limb(q, vec2(0.2, 0.06), vec2(0.42, 0.12), 0.09));
	float pole = bar(q, vec2(0.02, 0.5), vec2(0.74, -0.52), 0.035, 0.035);
	pole = min(pole, bar(q, vec2(0.74, -0.52), vec2(0.88, -0.44), 0.035, 0.03));
	vec2 b = q - vec2(0.88, -0.42);
	pole = min(pole, max(abs(b.x) - 0.05 - 0.42 * b.y, max(-b.y, b.y - 0.26)));
	horn_on(c, pole, edge);
	flesh_on(c, circle(q, vec2(0.36, 0.06), 0.085), edge);
	c.glow = max(eye(q, vec2(0.08, 0.04), 0.085), eye(q, vec2(0.22, 0.05), 0.07));
	return c;
}

Creature gleaner(vec2 p, float beat, float edge) {
	// A fat toad, the embers it swallowed glow through its belly.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.6, 0.2), vec3(0.4, 0.4, 0.24), 0.0, vec3(0.72, 0.7, 0.5), 0.0);
	float gulp = 0.03 * sin(beat * 5.2);
	c.body = oval(p, vec2(-0.12, 0.2), vec2(0.66 + gulp, 0.55 - gulp));
	c.body = smin(c.body, oval(p, vec2(0.28, -0.16), vec2(0.46, 0.34)), 0.12);
	c.body = min(c.body, circle(p, vec2(0.12, -0.48), 0.17));
	c.body = min(c.body, circle(p, vec2(0.44, -0.44), 0.15));
	float step_out = 0.07 * sin(beat * 2.6);
	c.body = min(c.body, smin(circle(p, vec2(-0.46, 0.42), 0.3), limb(p, vec2(-0.46, 0.6), vec2(-0.1 + step_out, 0.8), 0.15), 0.08));
	c.body = min(c.body, limb(p, vec2(0.34, 0.4), vec2(0.48 - step_out, 0.8), 0.14));
	for (int i = 0; i < 5; i++) {
		float turn = float(i) * 1.257 + beat * 0.22;
		vec2 at = vec2(-0.08, 0.26) + vec2(cos(turn) * 0.32, sin(turn) * 0.2);
		c.glow = max(c.glow, eye(p, at, 0.17) * (0.72 + 0.28 * sin(beat * 3.0 + float(i))));
	}
	float mouth = abs(p.y + 0.06 - 0.12 * pow(abs(p.x - 0.3), 1.5)) - 0.025;
	c.deep = solid_at(max(mouth, abs(p.x - 0.32) - 0.38), edge);
	c.glow = max(c.glow, max(eye(p, vec2(0.16, -0.5), 0.12), eye(p, vec2(0.48, -0.46), 0.1)));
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
	c.glow = max(c.glow, eye(p, vec2(-0.1, 0.12) - lamp * 0.24, 0.17) * (0.7 + 0.3 * sin(beat * 3.0)));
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
	// Thin and far too tall, its whole face a mouth.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.44, 0.72), vec3(0.52, 0.42, 0.5), 0.0, vec3(0.9, 0.8, 0.84), 0.0);
	float sway = 0.05 * sin(beat * 5.0);
	vec2 q = p - vec2(0.02 * sin(beat * 23.0), 0.0);
	c.body = min(limb(p, vec2(-0.06, 0.26), vec2(-0.16, 0.84), 0.08), limb(p, vec2(0.04, 0.26), vec2(0.14, 0.84), 0.08));
	c.body = min(c.body, smin(limb(q, vec2(0.0, 0.3), vec2(-0.04, -0.24), 0.16), limb(q, vec2(-0.04, -0.2), vec2(0.06, -0.5), 0.09), 0.06));
	float head = oval(q, vec2(0.1, -0.58), vec2(0.22, 0.34));
	c.body = min(c.body, head);
	c.body = min(c.body, min(limb(q, vec2(-0.06, -0.16), vec2(-0.34, 0.16), 0.07), limb(q, vec2(-0.34, 0.16), vec2(-0.3 + sway, 0.56), 0.05)));
	c.body = min(c.body, min(limb(q, vec2(0.0, -0.16), vec2(0.36, 0.08), 0.07), limb(q, vec2(0.36, 0.08), vec2(0.5, -0.2 + sway), 0.05)));
	float mouth = oval(q, vec2(0.15, -0.5), vec2(0.115, 0.19 + 0.03 * sin(beat * 12.0)));
	c.deep = solid_at(mouth, edge);
	c.glow = 0.9 * exp(-pow((mouth + 0.03) / 0.03, 2.0));
	c.glow = max(c.glow, max(eye(q, vec2(0.06, -0.76), 0.065), eye(q, vec2(0.2, -0.76), 0.06)));
	return c;
}

Creature wisp(vec2 p, float beat, float edge) {
	// A pale drop of cold fire that is hungry for the flare.
	Creature c = Creature(1.0, 0.0, vec3(0.75, 1.0, 0.9), vec3(0.56, 0.78, 0.74), 0.0, vec3(0.9), 0.0);
	float up = clamp(0.4 - p.y, 0.0, 1.4) / 1.3;
	float x = p.x + 0.26 * up * up + 0.16 * sin(up * 6.0 - beat * 5.0) * up;
	c.body = max(abs(x) - 0.4 * sqrt(max(1.0 - up, 0.0)) , p.y - 0.4);
	c.body = min(c.body, circle(vec2(x, p.y), vec2(0.0, 0.32), 0.4));
	c.body *= 0.8;
	c.glow = eye(vec2(x, p.y), vec2(0.06, 0.28), 0.36) * (0.62 + 0.14 * sin(beat * 6.0));
	float socket = min(circle(vec2(x, p.y), vec2(-0.02, 0.24), 0.075), circle(vec2(x, p.y), vec2(0.22, 0.25), 0.065));
	socket = min(socket, oval(vec2(x, p.y), vec2(0.11, 0.45), vec2(0.06, 0.09)));
	c.deep = solid_at(socket, edge);
	c.glow *= 1.0 - c.deep;
	return c;
}

Creature howler(vec2 p, float beat, float edge) {
	// A gaunt wolf with a mane of thorns, a cold fire in its open throat.
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.3, 0.22), vec3(0.36, 0.2, 0.26), 0.0, vec3(0.8, 0.74, 0.7), 0.0);
	float t = beat * 4.0;
	vec2 q = p - vec2(0.0, 0.04 * sin(t * 2.0));
	for (int i = 0; i < 4; i++) {
		float back = i < 2 ? -0.46 : 0.2;
		float phase = t * 1.4 + float(i % 2) * 2.4 + (i < 2 ? 0.0 : 1.4);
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
	float toss = 0.06 * sin(t * 0.5);
	flesh_on(c, limb(q, vec2(0.14, -0.04), vec2(0.44, -0.4 + toss), 0.25), edge);
	flesh_on(c, circle(q, vec2(0.46, -0.44 + toss), 0.19), edge);
	flesh_on(c, limb(q, vec2(0.5, -0.5 + toss), vec2(0.92, -0.56 + toss), 0.115), edge);
	flesh_on(c, limb(q, vec2(0.48, -0.32 + toss), vec2(0.8, -0.2 + toss), 0.085), edge);
	flesh_on(c, limb(q, vec2(0.38, -0.56 + toss), vec2(0.26, -0.86 + toss), 0.1), edge);
	float jaw = max(abs(q.y + 0.4 - toss - 0.02 * sin(q.x * 40.0)) - 0.09 * (q.x - 0.5) / 0.4, abs(q.x - 0.7) - 0.18);
	c.glow = max(eye(q, vec2(0.52, -0.5 + toss), 0.075), 0.9 * solid_at(jaw, 0.05) * step(q.x, 0.8) * (0.7 + 0.3 * sin(beat * 6.0)));
	return c;
}

// Glowing cracks inside a body, one per lost third of a boss.
float cracks(vec2 p, float body, float lost) {
	float glow = 0.0;
	for (int i = 0; i < 2; i++) {
		float on = step(float(i) + 0.5, lost);
		vec2 way = turned(vec2(0.0, 1.0), 0.6 + float(i) * 1.9);
		vec2 off = p - vec2(-0.1 + 0.18 * float(i), 0.05 - 0.12 * float(i));
		float jag = 0.035 * sin(dot(off, way) * 23.0 + float(i) * 3.0) + 0.02 * sin(dot(off, way) * 51.0);
		float gap = abs(dot(off, vec2(-way.y, way.x)) + jag);
		float reach = 1.0 - smoothstep(0.35, 0.6, abs(dot(off, way)));
		glow = max(glow, on * (1.0 - smoothstep(0.008, 0.03, gap)) * reach);
	}
	return glow * (1.0 - smoothstep(-0.05, -0.015, body));
}

// Two crowns of antlers from one root, mirrored a little so both are seen from the side.
float antler(vec2 a) {
	float horn = bar(a, vec2(0.0), vec2(-0.08, -0.22), 0.05, 0.044);
	horn = min(horn, bar(a, vec2(-0.08, -0.22), vec2(-0.02, -0.48), 0.044, 0.034));
	horn = min(horn, bar(a, vec2(-0.02, -0.48), vec2(0.13, -0.68), 0.034, 0.012));
	horn = min(horn, bar(a, vec2(-0.03, -0.08), vec2(0.2, -0.2), 0.036, 0.022));
	horn = min(horn, bar(a, vec2(0.2, -0.2), vec2(0.25, -0.36), 0.022, 0.008));
	horn = min(horn, bar(a, vec2(-0.08, -0.24), vec2(0.13, -0.4), 0.032, 0.01));
	horn = min(horn, bar(a, vec2(-0.05, -0.4), vec2(-0.2, -0.6), 0.032, 0.012));
	return min(horn, bar(a, vec2(-0.14, -0.52), vec2(-0.13, -0.7), 0.022, 0.008));
}

// The Hollow Stag from the side: long legs, a proud neck, a bare skull under a great crown and a
// cage of ribs with nothing in it, until the light gets in. lower 1 puts the crown to the charge.
Creature stag(vec2 p, float beat, float empty, float stolen, float lower, float run, float lost, float edge) {
	Creature c = Creature(1.0, 0.0, vec3(0.62, 0.9, 1.0), vec3(0.27, 0.32, 0.4), 0.0, vec3(0.95, 0.94, 0.88), 0.0);
	float full = max(1.0 - empty, stolen);
	float pace = beat * mix(2.4, 7.0, run);
	vec2 q = p - vec2(0.0, 0.02 * sin(pace * 2.0) + 0.03 * lower);
	// Far legs first, then the near ones.
	for (int i = 0; i < 4; i++) {
		bool hind = i % 2 == 0;
		float near = i < 2 ? 0.0 : 1.0;
		float phase = pace + (hind ? 0.0 : 1.9) + near * 3.14;
		float swing = mix(0.09, 0.22, run) * sin(phase);
		float lift = mix(0.05, 0.12, run) * max(cos(phase), 0.0);
		vec2 hip = vec2(hind ? -0.5 : 0.05, 0.16);
		vec2 knee = vec2(hip.x + (hind ? -0.1 : 0.03) + swing * 0.5, 0.48);
		vec2 heel = vec2(hip.x + (hind ? -0.02 : 0.0) + swing, 0.86 - lift);
		float leg = min(bar(q, hip, knee, hind ? 0.13 : 0.1, 0.05), bar(q, knee, heel, 0.044, 0.028));
		c.body = min(c.body, leg);
		horn_on(c, max(leg, 0.8 - lift - p.y), edge);
	}
	// Haunch and chest with the open cage between them.
	float trunk = smin(circle(q, vec2(-0.48, 0.02), 0.24), circle(q, vec2(0.04, 0.0), 0.25), 0.1);
	trunk = min(trunk, bar(q, vec2(-0.48, -0.12), vec2(0.08, -0.14), 0.12, 0.13));
	flesh_on(c, trunk, edge);
	float hang = 0.03 * sin(q.x * 31.0 + beat);
	flesh_on(c, oval(q, vec2(-0.22, 0.06), vec2(0.42, 0.26)) + hang, edge);
	float cage = oval(q, vec2(-0.21, 0.08), vec2(0.22, 0.2));
	c.deep = solid_at(cage, 0.03);
	float flick = 0.8 + 0.2 * sin(beat * 8.0 + q.x * 12.0);
	float heart = length((q - vec2(-0.21, 0.09)) * vec2(1.0, 1.15));
	c.glow = (1.0 - smoothstep(0.02, 0.26 + 0.05 * stolen, heart)) * full * flick;
	c.glow = max(c.glow, exp(-pow(cage / 0.03, 2.0)) * 0.35 * empty);
	for (int i = 0; i < 4; i++) {
		float x = -0.38 + 0.115 * float(i);
		float rib = abs(q.x - x - 0.22 * (q.y - 0.08) * (q.y - 0.08) * 6.0 + 0.05) - 0.021;
		rib = max(rib, abs(q.y - 0.08) - 0.2);
		c.pale = max(c.pale, solid_at(rib, edge));
		c.glow *= 1.0 - 0.92 * solid_at(rib, edge);
		c.deep *= 1.0 - solid_at(rib, edge);
	}
	// A short tail and the shaggy mane under the neck.
	flesh_on(c, limb(q, vec2(-0.68, -0.08), vec2(-0.84, 0.06), 0.08), edge);
	vec2 poll = mix(vec2(0.44, -0.44), vec2(0.56, 0.0), lower);
	float neck = bar(q, vec2(0.08, -0.08), poll, 0.19, 0.1);
	neck += 0.022 * sin(q.x * 38.0 - q.y * 22.0) * smoothstep(0.0, 0.12, q.y + 0.02 + (q.x - 0.1) * 0.6);
	flesh_on(c, neck, edge);
	// The crown: the far one a little behind.
	vec2 a = turned(q - poll - vec2(-0.02, -0.06), -1.05 * lower);
	horn_on(c, antler((a - vec2(-0.12, 0.03)) * vec2(-0.95, 0.88)) , edge);
	horn_on(c, antler(a * 0.84) / 0.84 - 0.006, edge);
	// The skull: long, bare, with a deep socket.
	vec2 s = turned(q - poll, -0.42 + 0.55 * lower);
	float skull = smin(oval(s, vec2(0.03, 0.0), vec2(0.15, 0.115)), bar(s, vec2(0.08, 0.02), vec2(0.36, 0.05), 0.08, 0.045), 0.05);
	flesh_on(c, limb(s, vec2(-0.06, -0.05), vec2(-0.22, -0.1), 0.055), edge);
	horn_on(c, skull, edge);
	float socket = oval(s, vec2(0.07, -0.02), vec2(0.045, 0.04));
	float nostril = min(oval(s, vec2(0.33, 0.035), vec2(0.03, 0.016)), max(abs(s.y - 0.075) - 0.008, abs(s.x - 0.24) - 0.12));
	c.deep = max(c.deep, solid_at(min(socket, nostril), edge));
	c.glow = max(c.glow * (1.0 - solid_at(skull, edge)), eye(s, vec2(0.07, -0.02), 0.075));
	c.glow = max(c.glow, cracks(q, c.body, lost));
	c.glow_color = mix(vec3(0.55, 0.88, 1.0), vec3(1.0, 0.6, 0.18), full);
	c.glow_color = mix(c.glow_color, vec3(1.0, 0.3, 0.22), lower * empty * 0.85);
	c.skin = mix(c.skin, vec3(0.56, 0.4, 0.32), full);
	return c;
}

// The Shroudmoth from above: a death's head moth. Wrapped it folds its wings into a dart, bare it
// throws them wide open and two great eyes stare from them.
Creature moth(vec2 p, float beat, float wrapped, float dive, float warn, float lost, float edge) {
	Creature c = Creature(1.0, 0.0, vec3(1.0), vec3(0.4, 0.34, 0.6), 0.0, vec3(0.9, 0.84, 0.72), 0.0);
	vec2 half_p = vec2(p.x, abs(p.y));
	float open = 1.0 - wrapped;
	float sweep = max(mix(1.05, 0.0, open), max(dive * 1.2, warn * 0.45));
	sweep += 0.05 * sin(beat * mix(3.0, 9.0, open)) * (1.0 - dive);
	vec2 w = turned(half_p - vec2(0.1, 0.07), -sweep);
	float scallop = 0.025 * sin(atan(w.y, w.x - 0.1) * 15.0);
	float fore = oval(w, vec2(0.07 + 0.12 * w.y, 0.42), vec2(0.27 - 0.1 * clamp(w.y, 0.0, 0.9), 0.46)) + scallop;
	vec2 h = turned(half_p - vec2(0.0, 0.05), -sweep * 0.7);
	float hind = oval(h, vec2(-0.22, 0.27), vec2(0.24, 0.27)) + scallop;
	fore = max(fore, -(circle(w, vec2(0.24, 0.62), 0.09) + 10.0 * step(lost, 0.5)));
	fore = max(fore, -(circle(w, vec2(-0.12, 0.74), 0.08) + 10.0 * step(lost, 1.5)));
	c.body = smin(fore, hind, 0.04);
	// Bands and veins, so the great wings are not flat.
	float vein = smoothstep(0.88, 1.0, abs(sin(atan(w.y, w.x + 0.05) * 9.0)));
	float band = smoothstep(0.03, 0.0, abs(length(w - vec2(0.05, 0.1)) - 0.62)) + smoothstep(0.025, 0.0, abs(length(w - vec2(0.05, 0.1)) - 0.2));
	c.deep = 0.4 * vein + 0.45 * band;
	c.skin = mix(vec3(0.6, 0.32, 0.18), c.skin, wrapped) * (0.8 + 0.4 * smoothstep(0.7, 0.2, length(w)));
	float fur = 0.02 * sin(p.x * 60.0) * sin(p.y * 47.0);
	c.body = min(c.body, circle(p, vec2(0.12, 0.0), 0.17) + fur);
	c.body = smin(c.body, oval(p, vec2(-0.32, 0.0), vec2(0.36, 0.13)) + 0.012 * sin(p.x * 38.0), 0.05);
	c.body = smin(c.body, circle(p, vec2(0.33, 0.0), 0.1), 0.04);
	vec2 horn_at = half_p - vec2(0.38, 0.05);
	float feather = abs(fract(dot(horn_at, vec2(0.66, 0.74)) * 16.0) - 0.5);
	horn_on(c, limb(half_p, vec2(0.38, 0.05), vec2(0.66, 0.3), 0.035), edge);
	horn_on(c, max(limb(half_p, vec2(0.4, 0.07), vec2(0.64, 0.28), 0.08), feather * 0.2 - 0.02), edge);
	c.glow = eye(half_p, vec2(0.37, 0.05), 0.05);
	float spot = length(w - vec2(0.06, 0.48));
	float stare = mix(0.45, 1.0, open);
	c.glow = max(c.glow, exp(-pow((spot - 0.12) / 0.03, 2.0)) * 0.9 * stare);
	c.glow = max(c.glow, (1.0 - smoothstep(0.03, 0.07, spot)) * stare);
	float spot_low = length(h - vec2(-0.26, 0.3));
	c.glow = max(c.glow, exp(-pow((spot_low - 0.08) / 0.025, 2.0)) * 0.6 * stare);
	c.glow = max(c.glow, cracks(p, c.body, lost));
	c.glow_color = mix(vec3(1.0, 0.62, 0.2), vec3(0.6, 0.5, 1.0), smoothstep(0.0, 0.35, wrapped));
	c.glow_color = mix(c.glow_color, vec3(1.0, 0.3, 0.22), max(dive, warn) * 0.7);
	// The death's head on its back.
	float skull = 1.0 - smoothstep(0.1, 0.12, length((p - vec2(0.12, 0.0)) * vec2(1.0, 1.15)));
	float socket = 1.0 - smoothstep(0.022, 0.034, length(half_p - vec2(0.15, 0.045)));
	c.pale = max(c.pale, skull);
	c.deep = max(c.deep * (1.0 - skull), socket);
	c.glow = max(c.glow * (1.0 - skull), socket * open);
	return c;
}

// The Weaver from above: a great pale spider with a web woven into its back.
Creature weaver(vec2 p, float flip, float beat, float wrapped, int mood, float warn, float lost, float edge) {
	Creature c = Creature(1.0, 0.0, vec3(1.0), vec3(0.56, 0.5, 0.62), 0.0, vec3(0.86, 0.8, 0.78), 0.0);
	vec2 half_p = vec2(p.x, abs(p.y));
	float fallen = mood == 3 ? 1.0 : 0.0;
	float grip = mood == 2 ? 1.0 : 0.0;
	for (int i = 0; i < 4; i++) {
		float l = float(i);
		float step_up = 0.05 * sin(beat * 3.0 + l * 1.9 + flip * 1.57) * (1.0 - fallen);
		vec2 hip = vec2(0.14 - 0.08 * l, 0.12);
		vec2 knee = vec2(0.46 - 0.33 * l + step_up, 0.56 + 0.08 * sin(l * 1.3));
		vec2 foot = vec2(0.9 - 0.56 * l + step_up * 1.6, 0.92 - 0.13 * abs(l - 1.5));
		float up = warn * step(l, 1.5) * (1.0 - 0.5 * l);
		knee += vec2(0.12, -0.08) * up;
		foot += vec2(0.2, -0.38) * up;
		foot = mix(foot, mix(hip, foot, 0.72), grip);
		// Torn down it lies with its legs flung out and their ends curled in, twitching.
		float fling = 0.42 + 0.72 * l + 0.05 * sin(beat * 7.0 + l * 2.3 + flip);
		knee = mix(knee, hip + vec2(cos(fling), sin(fling)) * vec2(0.4, 0.46), fallen);
		foot = mix(foot, hip + vec2(cos(fling + 0.5), sin(fling + 0.5)) * vec2(0.62, 0.62), fallen);
		c.body = min(c.body, limb(half_p, hip, knee, 0.075));
		horn_on(c, limb(half_p, knee, foot, 0.055), edge);
	}
	float fuzz = 0.005 * sin(p.x * 43.0 + p.y * 17.0) * sin(p.y * 47.0 - p.x * 21.0);
	flesh_on(c, oval(p, vec2(-0.4, 0.0), vec2(0.4, 0.34)) + fuzz, edge);
	flesh_on(c, smin(circle(p, vec2(0.06, 0.0), 0.19), circle(p, vec2(0.27, 0.0), 0.11), 0.03) + fuzz, edge);
	horn_on(c, limb(half_p, vec2(0.33, 0.05), vec2(0.47 + 0.06 * warn, 0.09), 0.045), edge);
	c.glow = eye(half_p, vec2(0.32, 0.035), 0.045);
	c.glow = max(c.glow, eye(half_p, vec2(0.26, 0.075), 0.036));
	c.glow = max(c.glow, eye(half_p, vec2(0.2, 0.05), 0.03));
	c.glow *= 1.0 - fallen * 0.8;
	vec2 back = (p - vec2(-0.4, 0.0)) / vec2(0.4, 0.34);
	float spokes = pow(abs(cos(atan(back.y, back.x) * 3.0)), 30.0);
	float web = max(exp(-pow((fract(length(back) * 3.5) - 0.5) / 0.1, 2.0)), spokes);
	web *= 1.0 - smoothstep(0.8, 0.92, length(back));
	float holds = mood == 2 ? wrapped : 0.0;
	c.glow = max(c.glow, web * mix(0.4, 1.0, holds) * (1.0 - 0.6 * fallen));
	c.glow = max(c.glow, cracks(p, c.body, lost));
	c.glow_color = mix(vec3(0.86, 0.82, 1.0), vec3(1.0, 0.48, 0.2), max(holds, warn));
	c.skin = mix(c.skin, vec3(0.8, 0.66, 0.6), fallen);
	return c;
}

// The Night before it chokes: a mountain of smoke with the crown and the mask already in it, dim,
// two cold slits that never leave the flame. breathe opens the maw and turns its light warm.
Creature night_shroud(vec2 q, float beat, float breathe, float warn, float lost, float edge) {
	Creature c = Creature(1.0, 0.0, vec3(0.74, 0.8, 1.0), vec3(0.17, 0.15, 0.32), 0.0, vec3(0.5, 0.47, 0.62), 0.0);
	vec2 h = vec2(q.x, abs(q.y));
	float a = atan(q.y, q.x);
	float swirl = a + breathe * (0.9 * length(q) - beat * 0.7);
	float torn = 0.07 * sin(swirl * 5.0 + beat * 0.7) + 0.05 * sin(swirl * 9.0 - beat * 0.9 + 1.0) + 0.03 * sin(swirl * 17.0 + beat * 1.5);
	float smoke = oval(q, vec2(0.14, 0.0), vec2(0.66, 0.68)) - torn;
	float horns = night_horns(q * 0.96, 0.5 + 0.5 * breathe);
	c.body = smin(smoke, horns, 0.06);
	c.pale = solid_at(horns, edge) * smoothstep(0.3, 0.75, length(q)) * step(0.0, smoke + 0.05);
	float plate = night_plate(q);
	c.pale = max(c.pale, solid_at(plate, 0.03) * mix(0.55, 0.9, max(warn, breathe)));
	// Slits that burn; they widen before it breathes.
	float slit = lens(night_socket(h), 0.15, 0.028 + 0.03 * warn + 0.02 * breathe);
	float eyes = 1.0 - smoothstep(-0.006, 0.01, slit);
	c.deep = solid_at(lens(night_socket(h), 0.175, 0.085), 0.012);
	eyes = max(eyes, 0.4 * exp(-max(slit, 0.0) / 0.05));
	// The maw: shut a jagged line, breathing a throat that glows with what it drinks.
	float gape = 0.018 + 0.03 * warn + 0.17 * breathe;
	vec2 m = q - vec2(0.42 + 0.1 * breathe, 0.0);
	float maw = oval(m, vec2(0.0), vec2(gape + 0.02, 0.17 + 0.05 * breathe));
	float teeth = 0.045 * abs(fract(q.y * 11.0) - 0.5) * (1.0 + 1.5 * breathe);
	maw += teeth;
	c.deep = max(c.deep, solid_at(maw, edge));
	float throat = solid_at(maw + 0.03, 0.05) * breathe * (0.75 + 0.25 * sin(a * 6.0 - beat * 5.0));
	// Small eyes that open and shut all over the smoke.
	for (int i = 0; i < 9; i++) {
		float l = float(i);
		float where = l * 2.399 + 0.1 * sin(beat * 0.5 + l) + 0.6;
		vec2 at = vec2(0.14, 0.0) + vec2(cos(where), sin(where)) * (0.5 + 0.1 * fract(l * 0.618));
		float open = mix(smoothstep(-0.1, 0.5, sin(beat * 0.9 + l * 2.1)), 1.0, max(warn, breathe));
		vec2 off = q - at;
		eyes = max(eyes, 0.8 * (1.0 - smoothstep(0.012, 0.036, length(vec2(off.x / max(open, 0.08), off.y * 0.6)))) * step(0.02, plate));
	}
	c.glow = max(max(eyes, throat), cracks(q, c.body, lost));
	c.glow_color = mix(vec3(0.7, 0.78, 1.0), vec3(1.0, 0.36, 0.26), warn * 0.8);
	c.glow_color = mix(c.glow_color, vec3(1.0, 0.62, 0.24), breathe);
	return c;
}
