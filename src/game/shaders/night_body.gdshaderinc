// The body the Night Itself has to take when it chokes on a backdraft: a pale mask with shut
// eyes and a sewn maw under a crown of horns, a torn mantle of mist behind it, the light it
// swallowed leaking out of every seam and burning around its edge like the sun around an
// eclipse. Shared by enemies.gdshader (the fight) and night_fall.gdshader (its end), so both
// draw the same thing. Needs shapes.gdshaderinc. p.x points at the lantern; scale p by
// NIGHT_FIT first, the body then leaves room for its corona inside the quad.

const float NIGHT_FIT = 1.08;

// How far a gasp has come, 0 to 1: a sharp heave and a slow fall.
float night_gasp(float beat) {
	return pow(max(sin(beat * 2.3), 0.0), 3.0);
}

// 0 until its last third, then 1.
float night_last(float lost) {
	return smoothstep(1.5, 2.0, lost);
}

float night_horn(vec2 h, vec2 root, vec2 bend, vec2 tip, float thick) {
	return min(limb(h, root, bend, thick), limb(h, bend, tip, thick * 0.4));
}

float night_body(vec2 p, float beat, float gasp) {
	vec2 h = vec2(p.x, abs(p.y));
	// A long skull that narrows into the jaw, cheekbones wide.
	float head = oval(p, vec2(-0.02, 0.0), vec2(0.44, 0.36));
	head = smin(head, oval(p, vec2(0.3, 0.0), vec2(0.21, 0.22)), 0.1);
	head = smin(head, circle(h, vec2(0.14, 0.28), 0.1), 0.08);
	// A crown of horns that sweeps back and opens at every gasp.
	vec2 c = vec2(h.x, h.y / (1.0 + 0.1 * gasp));
	float horns = night_horn(c, vec2(0.14, 0.22), vec2(0.12, 0.5), vec2(-0.04, 0.8), 0.085);
	horns = min(horns, night_horn(c, vec2(-0.04, 0.28), vec2(-0.2, 0.56), vec2(-0.48, 0.76), 0.09));
	horns = min(horns, night_horn(c, vec2(-0.24, 0.24), vec2(-0.46, 0.42), vec2(-0.78, 0.48), 0.08));
	// What is left of the mist: a torn mantle that will not hold still.
	float a = atan(p.y, p.x + 0.38);
	float rag = 0.07 * sin(a * 7.0 + beat * 1.3) + 0.04 * sin(a * 13.0 - beat * 2.1);
	float mantle = oval(p, vec2(-0.38, 0.0), vec2(0.36, 0.32)) - rag * smoothstep(-0.1, -0.5, p.x);
	return smin(min(head, horns), mantle, 0.08);
}

// The eye sockets in the frame of one eye, mirrored.
vec2 night_socket(vec2 h) {
	return turned(h - vec2(0.16, 0.13), 0.75);
}

// 1 on the pale bone of its mask, 0 on the ink and in the sockets.
float night_mask(vec2 p) {
	vec2 h = vec2(p.x, abs(p.y));
	float plate = oval(p, vec2(0.18, 0.0), vec2(0.33, 0.32));
	float socket = oval(night_socket(h), vec2(0.0), vec2(0.1, 0.05));
	float nose = oval(h, vec2(0.34, 0.045), vec2(0.035, 0.014));
	float mask = 1.0 - smoothstep(-0.012, 0.012, plate);
	return mask * smoothstep(-0.008, 0.012, socket) * smoothstep(-0.005, 0.01, nose);
}

// Light that leaks out of it: the shut eyes, the sewn maw and veins of the swallowed flame that
// crack the dark around the mask. More veins with every lost third; in the last one the eyes
// tear open and a crack splits the mask.
float night_light(vec2 p, float beat, float gasp, float lost) {
	vec2 h = vec2(p.x, abs(p.y));
	float last = night_last(lost);
	vec2 s = night_socket(h);
	float lid = 0.012 + 0.03 * last;
	float eyes = 1.0 - smoothstep(lid * 0.4, lid, length(vec2(max(abs(s.x) - 0.07, 0.0), s.y)));
	// The maw: a jagged seam across the jaw that gapes a little at every gasp.
	float seam = 0.42 - 1.1 * p.y * p.y + 0.03 * abs(fract(p.y * 9.0) - 0.5);
	float gap = abs(p.x - seam) - 0.004 - 0.02 * gasp - 0.01 * last;
	float maw = (1.0 - smoothstep(0.0, 0.018, gap)) * (1.0 - smoothstep(0.17, 0.2, abs(p.y)));
	float veins = 0.0;
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		// Three veins from the start, all six in the last third.
		float on = clamp(lost * 1.5 + 3.0 - fi, 0.0, 1.0);
		vec2 way = turned(vec2(-1.0, 0.0), (fi - 2.5) * 0.5 + 0.1 * sin(fi * 7.0));
		vec2 off = p - vec2(0.12, 0.0);
		float along = dot(off, way);
		float jag = 0.06 * sin(along * 19.0 + fi * 2.0) + 0.03 * sin(along * 47.0 + fi);
		float across = abs(dot(off, vec2(-way.y, way.x)) + jag * along);
		float reach = 0.65 + 0.25 * last;
		float vein = 1.0 - smoothstep(0.005 + 0.005 * last, 0.018 + 0.01 * last, across);
		vein *= smoothstep(0.26, 0.34, along) * (1.0 - smoothstep(reach * 0.7, reach, along));
		veins = max(veins, vein * on * (0.65 + 0.35 * sin(beat * 3.0 + fi * 1.7 - along * 8.0)));
	}
	// The crack across the mask, from the brow down to the maw.
	float split = abs(p.y - 0.05 - 0.04 * sin(p.x * 31.0) - 0.02 * sin(p.x * 67.0)) - 0.004;
	float crack = (1.0 - smoothstep(0.0, 0.014, split)) * step(0.0, p.x) * step(p.x, 0.4) * last;
	return max(max(eyes, maw), max(veins, crack));
}

// The light it choked on burns around its edge; in its last third rays break out of it.
float night_corona(vec2 p, float body, float beat, float lost) {
	float last = night_last(lost);
	float outside = max(body, 0.0);
	float lit = step(0.0, body);
	float rim = exp(-outside / (0.035 + 0.02 * last)) * lit;
	float a = atan(p.y, p.x);
	float rays = pow(abs(sin(a * 5.0 + beat * 0.3)), 16.0);
	rays += 0.7 * pow(abs(sin(a * 8.0 - beat * 0.2 + 1.0)), 24.0);
	rays *= exp(-outside / 0.12) * lit * last;
	return rim * (0.5 + 0.15 * sin(beat * 2.3)) + rays * 0.5;
}

// The colour of its body without the light: ink, and the mask of old bone.
vec3 night_ink(vec2 p, float body) {
	float volume = smoothstep(-0.3, 0.0, body);
	vec3 ink = mix(vec3(0.02, 0.012, 0.03), vec3(0.17, 0.1, 0.21), volume * volume);
	float brow = smoothstep(0.42, 0.05, length(p - vec2(0.1, 0.0)));
	vec3 bone = mix(vec3(0.3, 0.25, 0.29), vec3(0.74, 0.67, 0.6), brow);
	return mix(ink, bone, night_mask(p));
}

// Its light: warm while it fights, white hot in its last third.
vec3 night_glow_color(float lost) {
	return mix(vec3(1.0, 0.6, 0.24), vec3(1.0, 0.78, 0.44), night_last(lost));
}
