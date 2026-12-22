// The bodies of the four bosses. Needs shapes.gdshaderinc, night_body.gdshaderinc and
// horde_shapes.gdshaderinc. A boss is computed in every frame: it changes with its phase, there is
// one of it, and it is the largest thing on the screen.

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
	// Far legs first, then the near ones. What is far from a part does not measure it.
	for (int i = 0; i < 4 && q.y > -0.1; i++) {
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
	for (int i = 0; i < 4 && cage < 0.1; i++) {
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
	if (length(a - vec2(-0.02, -0.4)) < 0.6) {
		horn_on(c, antler((a - vec2(-0.12, 0.03)) * vec2(-0.95, 0.88)), edge);
		horn_on(c, antler(a * 0.84) / 0.84 - 0.006, edge);
	}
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
