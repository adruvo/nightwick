// The bodies of the Fifth Stone and the Last Ship. Needs shapes.gdshaderinc, horde_shapes.gdshaderinc
// and boss_shapes.gdshaderinc. p.x points ahead, p.y down the screen.

// Distance to a cut through stone: everything on the far side of the line is gone.
float cut_at(vec2 p, vec2 at, float angle) {
	return dot(p - at, vec2(cos(angle), sin(angle)));
}

// The whole Fifth Stone: hewn with a few flat blows, taller than the others, its head cut askew like
// a hood that bows. A lower stone leans against its back like a shoulder.
float hewn_stone(vec2 p) {
	float body = max(cut_at(p, vec2(0.34, 0.5), 0.1), cut_at(p, vec2(0.27, -0.1), -0.06));
	body = max(body, cut_at(p, vec2(0.2, -0.6), -0.52));
	body = max(body, cut_at(p, vec2(0.02, -0.86), -1.86));
	body = max(body, cut_at(p, vec2(-0.2, -0.66), -2.62));
	body = max(body, max(cut_at(p, vec2(-0.25, -0.1), 3.2), cut_at(p, vec2(-0.3, 0.5), 3.0)));
	float back = max(cut_at(p, vec2(-0.45, 0.2), 3.02), cut_at(p, vec2(-0.36, -0.2), -2.3));
	back = max(back, max(cut_at(p, vec2(-0.2, -0.1), -1.2), p.x + 0.1));
	body = min(body, back);
	// Flakes that were struck off it.
	body = max(body, -circle(p, vec2(0.37, 0.16), 0.075));
	body = max(body, -circle(p, vec2(-0.29, -0.42), 0.045));
	body += 0.007 * abs(fract(p.y * 7.3 + p.x * 3.0) - 0.5) + 0.006 * abs(fract(p.y * 17.0 - p.x * 5.0) - 0.5);
	return max(body, p.y - 0.84);
}

// How much of the light a flat side of it gets: the blows left three.
float hewn_side(vec2 p) {
	float ridge = p.x - 0.06 + 0.07 * p.y + 0.02 * sin(p.y * 7.0);
	float side = mix(0.0, 0.42, smoothstep(0.012, -0.012, ridge));
	side = mix(side, 0.2, smoothstep(0.01, -0.01, cut_at(p, vec2(0.0, -0.52), 1.25)));
	return mix(side, 0.6, smoothstep(0.01, -0.01, p.x + 0.255 + 0.1 * p.y) * step(-0.32, p.y));
}

// The Fifth Stone. form 1 stands, below that it still sits in the earth. heat 0 is cold, 1 open: it
// splits from the head down and what is inside looks out. lean is how far it bows over the flame.
Creature fifth_stone(vec2 p, float beat, float heat, float open, float form, float lean, float lost, float edge) {
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.6, 0.2), vec3(0.34, 0.33, 0.4), 0.0, vec3(0.44, 0.5, 0.36), 0.0);
	float ground = p.y - 0.78 - 0.02 * sin(p.x * 17.0) - 0.012 * sin(p.x * 41.0);
	vec2 q = p + vec2(0.0, -(1.0 - form) * 1.62);
	q = turned(q - vec2(0.1, 0.78), -0.62 * lean) + vec2(0.1, 0.78);
	// The crack it opens along, wider at the head.
	float seam = 0.045 * (abs(fract(q.y * 1.7 + 0.2) - 0.5) * 4.0 - 1.0) + 0.018 * (abs(fract(q.y * 5.3) - 0.5) * 4.0 - 1.0) + 0.01;
	float gape = open * mix(0.015, 0.15, smoothstep(0.78, -0.75, q.y));
	float side = q.x < seam ? -1.0 : 1.0;
	vec2 part = q - vec2(side * gape, 0.0);
	c.body = max(hewn_stone(part), side * (seam - part.x));
	float whole = c.body;
	c.deep = 0.55 * hewn_side(part);
	// Moss on what looks up, and old scratches: somebody counted days on it.
	c.pale = smoothstep(0.5, 0.72, mottle(q * 3.1 + 4.0)) * smoothstep(0.3, -0.7, q.y) * 0.6;
	vec2 day = q - vec2(0.02, 0.3);
	float notch = max(abs(fract(day.x * 19.0) - 0.5) / 19.0 - 0.005, max(abs(day.x) - 0.15, abs(day.y + 0.02 * sin(day.x * 60.0)) - 0.05));
	c.deep = max(c.deep, 0.7 * solid_at(notch, edge));
	// The closed eye that is cut into it: with the heat it opens.
	vec2 e = q - vec2(0.03, -0.36);
	float lid = mix(0.004, 0.066, smoothstep(0.2, 0.95, heat));
	float curve = e.y - 0.045 * (1.0 - e.x * e.x * 36.0) * (1.0 - smoothstep(0.2, 0.95, heat));
	float cut = max(abs(e.x) - 0.165, abs(curve) - lid * (1.0 - e.x * e.x * 36.0) - 0.008);
	float ring = abs(length(e * vec2(1.0, 1.05)) - 0.205) - 0.011;
	float carved = min(cut, ring) + 4.0 * step(0.01, open);
	c.deep = max(c.deep, solid_at(carved, edge) * (1.0 - heat));
	c.glow = solid_at(carved, edge * 1.5) * heat * 0.8;
	float pupil = max(abs(e.x) - 0.014 * (1.0 - abs(e.y) * 9.0), abs(e.y) - 0.055);
	c.glow *= 1.0 - 0.95 * solid_at(pupil, edge) * step(cut, 0.0) * step(0.5, heat);
	// Heat runs out of the seam before it breaks, and out of every wound after.
	float vein = 1.0 - smoothstep(0.0, 0.012 + 0.02 * heat, abs(q.x - seam) - gape);
	c.glow = max(c.glow, vein * smoothstep(0.45, 1.0, heat) * (0.55 + 0.25 * sin(beat * 5.0 + q.y * 8.0)) * step(whole, 0.0));
	c.glow = max(c.glow, cracks(q, whole, lost));
	if (open > 0.0) {
		// Who stood in it: a keeper of ash with a hood and a dead lantern, before the fire of the inside.
		vec2 s = q - vec2(0.02, 0.0);
		float who = smin(circle(s, vec2(0.0, -0.3), 0.062), bar(s, vec2(0.0, -0.26), vec2(-0.03, -0.37), 0.05, 0.012), 0.03);
		who = min(who, bar(s, vec2(0.0, -0.18), vec2(0.0, 0.4), 0.05, 0.1));
		who = min(who, limb(s, vec2(0.02, -0.14), vec2(0.09, 0.02), 0.03));
		who = min(who, max(abs(s.x - 0.095) - 0.018, abs(s.y - 0.07) - 0.03));
		float inside = max(abs(q.x - seam) - gape - 0.02, max(-0.7 - q.y - 0.4 * abs(q.x), q.y - 0.72));
		float rise = q.y * 11.0 + beat * 5.0;
		float flame = 0.5 + 0.17 * sin(rise + 5.0 * sin(q.x * 13.0)) + 0.12 * sin(rise * 1.9 + q.x * 31.0);
		flame *= mix(0.75, 1.15, smoothstep(-0.7, 0.6, q.y));
		float core = flame * mix(1.0, 0.0, solid_at(who, edge * 2.0));
		core += exp(-pow(who / 0.02, 2.0)) * 0.3;
		core = max(core, max(eye(s, vec2(-0.02, -0.3), 0.018), eye(s, vec2(0.026, -0.3), 0.018)));
		if (inside < c.body) {
			c.skin = mix(c.skin, vec3(0.1, 0.035, 0.03), open);
			c.pale = 0.0;
			c.deep = 0.0;
		}
		float hot = solid_at(inside, 0.015);
		c.glow = mix(c.glow, clamp(core, 0.0, 1.0) * 0.72, hot * open);
		c.body = min(c.body, inside + 0.01);
	}
	c.glow_color = mix(vec3(1.0, 0.34, 0.09), vec3(1.0, 0.56, 0.2), max(open, heat * heat));
	// Nothing of it shows below the ground, and clods lie at its foot.
	c.body = max(c.body, ground);
	c.glow *= step(ground, 0.0);
	float heap = 1.0;
	for (int i = 0; i < 7; i++) {
		float x = -0.48 + 0.155 * float(i);
		float r = 0.055 + 0.03 * fract(sin(float(i) * 12.9) * 43.7);
		heap = min(heap, oval(p, vec2(x, 0.8 + 0.03 * fract(float(i) * 0.37)), vec2(r * 1.6, r)));
	}
	float earth = solid_at(heap, edge);
	c.skin = mix(c.skin, vec3(0.2, 0.16, 0.15), earth);
	c.pale *= 1.0 - earth;
	c.deep *= 1.0 - earth;
	c.glow *= 1.0 - earth;
	c.body = min(c.body, heap);
	return c;
}

// A torn sail between two yards: top and bottom, how far it bellies ahead.
float sail(vec2 p, vec2 at, float wide, float high, float belly, float whole) {
	vec2 q = p - at;
	float v = q.y / high;
	float bow = belly * (1.0 - v * v);
	float d = max(abs(q.x - bow) - wide * (0.86 + 0.14 * v), abs(q.y) - high);
	// Rags and holes, healed when it is whole.
	float tear = 0.055 * sin(q.x * 33.0 + at.x * 40.0) + 0.04 * sin(q.x * 71.0 + at.y * 17.0);
	d = max(d, q.y - high * 0.72 - tear * 1.6 - 4.0 * whole);
	float hole = circle(q, vec2(0.05 + 0.1 * sin(at.x * 31.0), high * 0.1), 0.05) + 0.03 * sin(q.x * 47.0 + q.y * 39.0);
	return max(d, -(hole + 4.0 * whole));
}

// The Last Ship from the side: a broken hull, three masts, sails in rags. burning is how many of its
// five lanterns are lit, aground 1 lies on the rocks with fire in the hold. whole heals it.
Creature last_ship(vec2 p, float beat, float burning, float aground, float whole, float lost, float edge) {
	Creature c = Creature(1.0, 0.0, vec3(1.0, 0.68, 0.3), vec3(0.24, 0.22, 0.26), 0.0, mix(vec3(0.44, 0.5, 0.58), vec3(1.0, 0.86, 0.62), whole), 0.0);
	float sway = mix(0.035 * sin(beat * 0.9), 0.16, aground * (1.0 - whole));
	vec2 q = turned(p - vec2(0.0, 0.5), -sway) + vec2(0.0, 0.5);
	q.y -= 0.012 * sin(beat * 1.3) * (1.0 - aground);
	// Masts and yards first, the sails hang before them.
	float wood = 1.0;
	for (int i = 0; i < 3; i++) {
		float x = -0.43 + 0.39 * float(i);
		float top = i == 1 ? -0.9 : (i == 0 ? -0.62 : -0.72);
		// The one in front is broken off.
		float stump = i == 2 ? mix(-0.38, top, whole) : top;
		wood = min(wood, bar(q, vec2(x, 0.3), vec2(x - 0.03, stump), 0.022, 0.012));
		wood = min(wood, bar(q, vec2(x - 0.17, top + 0.14), vec2(x + 0.15, top + 0.12), 0.011, 0.011) + (i == 2 ? 4.0 * (1.0 - whole) : 0.0));
		wood = min(wood, bar(q, vec2(x - 0.2, top + 0.52), vec2(x + 0.18, top + 0.49), 0.013, 0.013));
	}
	wood = min(wood, bar(q, vec2(0.6, 0.12), vec2(0.96, -0.12), 0.026, 0.01));
	// Ropes from the bow and the stern to the tops.
	wood = min(wood, bar(q, vec2(0.93, -0.1), vec2(-0.06, -0.86), 0.004, 0.004));
	wood = min(wood, bar(q, vec2(-0.72, -0.02), vec2(-0.45, -0.58), 0.004, 0.004));
	c.body = wood;
	for (int i = 0; i < 3; i++) {
		float x = -0.43 + 0.39 * float(i);
		float top = i == 1 ? -0.9 : (i == 0 ? -0.62 : -0.72);
		float belly = (0.05 + 0.012 * sin(beat * 1.1 + float(i))) * (1.0 - 0.6 * aground);
		float cloth = sail(q, vec2(x, top + 0.32), 0.17, 0.185, belly, whole);
		if (i == 2) {
			cloth += 4.0 * (1.0 - whole);
		}
		if (i == 1) {
			cloth = min(cloth, sail(q, vec2(x, top + 0.64), 0.2, 0.13, belly, whole));
		}
		horn_on(c, cloth, edge);
		c.deep = max(c.deep, 0.35 * solid_at(cloth, edge) * smoothstep(0.03, 0.0, abs(fract((q.x - x) * 9.0) - 0.5) * 0.11));
	}
	if (whole < 1.0) {
		horn_on(c, sail(turned(q - vec2(0.52, -0.08), -0.5), vec2(0.0), 0.08, 0.16, 0.02, 0.0) + 4.0 * step(0.5, whole), edge);
	}
	// The hull: a long belly under a deck that rises to both ends, a castle at the stern.
	float deck = 0.2 - 0.3 * q.x * q.x - 0.06 * q.x;
	float keel = 0.52 - 0.5 * pow(max(q.x - 0.3, 0.0), 1.35) - 0.9 * pow(max(-q.x - 0.62, 0.0), 1.2);
	float hull = max(max(q.y - keel, deck - q.y), max(q.x - 0.84 + 0.62 * max(q.y - 0.02, 0.0), -q.x - 0.79 + 0.12 * q.y));
	hull = min(hull, max(abs(q.x + 0.6) - 0.15 - 0.05 * (0.2 - q.y), max(-0.09 - q.y, q.y - 0.3)));
	float rail = max(abs(q.y - deck + 0.045) - 0.012, abs(q.x) - 0.66);
	hull = min(hull, rail);
	flesh_on(c, hull, edge);
	float inside_hull = solid_at(hull, edge);
	c.deep *= 1.0 - inside_hull;
	// Planks.
	float plank = abs(fract((q.y + 0.22 * q.x * q.x) * 15.0) - 0.5);
	c.deep = max(c.deep, inside_hull * 0.4 * smoothstep(0.12, 0.0, plank));
	// The wound in its side: ribs with the dark, or the fire, between them.
	float wound = oval(q, vec2(0.17, 0.38), vec2(0.2, 0.13)) + 0.03 * sin(q.x * 37.0) + 0.02 * sin(q.x * 71.0 + q.y * 30.0) + 4.0 * whole;
	float ribs = abs(fract(q.x * 12.0 + 0.8 * q.y) - 0.5) - 0.14;
	float open_wound = solid_at(wound, edge);
	c.deep = max(c.deep, open_wound * step(0.0, ribs));
	c.pale = max(c.pale, open_wound * step(ribs, 0.0) * 0.8);
	float fire = 0.7 + 0.3 * sin(beat * 7.0 + q.x * 20.0) * sin(beat * 4.3 + q.y * 17.0);
	c.glow = open_wound * step(0.0, ribs) * aground * fire;
	// Windows of the castle and ports along the side.
	for (int i = 0; i < 3; i++) {
		vec2 w = q - vec2(-0.69 + 0.085 * float(i), 0.03);
		float pane = max(abs(w.x) - 0.022, abs(w.y) - 0.034);
		c.glow = max(c.glow, solid_at(pane, edge) * mix(0.28, 0.95, max(aground, whole)));
	}
	c.glow = max(c.glow, cracks(q * 1.1, hull, lost) * aground);
	// The lanterns: one at the stern, three along the rail, one at the bow.
	for (int i = 0; i < 5; i++) {
		float x = -0.76 + 0.375 * float(i);
		vec2 at = vec2(x, 0.03 - 0.3 * x * x - 0.06 * x);
		at = i == 0 ? vec2(-0.8, -0.16) : (i == 4 ? vec2(0.79, -0.12) : at);
		float lit = clamp(burning - float(i), 0.0, 1.0);
		float hang = min(bar(q, at + vec2(0.0, 0.05), at + vec2(0.0, 0.16), 0.008, 0.008), max(abs(q.x - at.x) - 0.028, abs(q.y - at.y) - 0.042));
		flesh_on(c, hang, edge);
		float shine = eye(q, at, 0.034) + 0.55 * exp(-dot(q - at, q - at) * 260.0);
		c.glow = max(c.glow, shine * lit);
	}
	// Cold light sits in it as long as it is lost.
	float ember = clamp(burning, 0.0, 1.0);
	c.glow_color = mix(vec3(0.46, 0.86, 0.9), vec3(1.0, 0.7, 0.32), max(max(ember, aground), whole));
	// The water, or the rocks, take what is below.
	float sea = 0.5 + 0.014 * sin(p.x * 13.0 + beat * 1.4) + 0.008 * sin(p.x * 31.0 - beat * 2.0);
	c.body = max(c.body, p.y - sea);
	c.glow *= step(p.y, sea);
	c.skin = mix(c.skin, vec3(0.42, 0.28, 0.2), max(whole, 0.5 * aground));
	c.skin = mix(c.skin, vec3(0.12, 0.2, 0.2), 0.6 * smoothstep(0.34, 0.5, p.y) * (1.0 - whole));
	return c;
}
