// The body the Night Itself has to take when it chokes on a backdraft: a pale mask with shut
// eyes and a sewn maw under a crown of horns, a torn mantle of mist behind it, the light it
// swallowed leaking out of every seam and burning around its edge like the sun around an
// eclipse. Shared by enemies.gdshader (the fight) and night_fall.gdshader (its end), so both
// draw the same thing. Needs shapes.gdshaderinc. p.x points down the screen, so the face looks
// at the player upright wherever it stands; scale p by NIGHT_FIT first, the body then leaves room for its corona inside the quad.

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

// A crown of horns that sweeps back and opens at every gasp.
float night_horns(vec2 p, float gasp) {
	vec2 c = vec2(p.x, abs(p.y) / (1.0 + 0.1 * gasp));
	float horns = night_horn(c, vec2(0.14, 0.22), vec2(0.12, 0.5), vec2(-0.04, 0.8), 0.085);
	horns = min(horns, night_horn(c, vec2(-0.04, 0.28), vec2(-0.2, 0.56), vec2(-0.48, 0.76), 0.09));
	return min(horns, night_horn(c, vec2(-0.24, 0.24), vec2(-0.46, 0.42), vec2(-0.78, 0.48), 0.08));
}

// The plate of the mask, a wide brow that narrows into the chin; negative on the bone.
float night_plate(vec2 p) {
	return smin(oval(p, vec2(0.05, 0.0), vec2(0.3, 0.35)), oval(p, vec2(0.3, 0.0), vec2(0.25, 0.2)), 0.12);
}

float night_body(vec2 p, float beat, float gasp) {
	vec2 h = vec2(p.x, abs(p.y));
	// A long skull that narrows into the jaw, cheekbones wide.
	float head = oval(p, vec2(0.0, 0.0), vec2(0.42, 0.42));
	head = smin(head, oval(p, vec2(0.32, 0.0), vec2(0.31, 0.27)), 0.1);
	head = smin(head, circle(h, vec2(0.14, 0.32), 0.1), 0.08);
	float horns = night_horns(p, gasp);
	// What is left of the mist: a torn mantle that will not hold still.
	float a = atan(p.y, p.x + 0.38);
	float rag = 0.07 * sin(a * 7.0 + beat * 1.3) + 0.04 * sin(a * 13.0 - beat * 2.1);
	float mantle = oval(p, vec2(-0.38, 0.0), vec2(0.36, 0.32)) - rag * smoothstep(-0.1, -0.5, p.x);
	return smin(min(head, horns), mantle, 0.08);
}

// A lens with two pointed ends along x; negative inside.
float lens(vec2 p, float half_long, float half_wide) {
	float r = (half_long * half_long + half_wide * half_wide) / (2.0 * half_wide);
	return length(vec2(p.x, abs(p.y) + r - half_wide)) - r;
}

// The eye sockets in the frame of one eye, mirrored. Slanted: the inner ends are the lower ones.
vec2 night_socket(vec2 h) {
	return turned(h - vec2(0.09, 0.165), 1.1);
}

// How far a point is above or below the line of the grin.
float night_grin(vec2 p) {
	return p.x - 0.41 + 1.7 * p.y * p.y;
}

// 1 on the pale bone of its mask, 0 on the ink, in the sockets and around the maw.
float night_mask(vec2 p) {
	vec2 h = vec2(p.x, abs(p.y));
	float mask = 1.0 - smoothstep(-0.012, 0.012, night_plate(p));
	mask *= smoothstep(-0.008, 0.01, lens(night_socket(h), 0.155, 0.07));
	mask *= smoothstep(-0.005, 0.01, oval(h, vec2(0.265, 0.035), vec2(0.045, 0.015)));
	float lips = max(abs(night_grin(p)) - 0.042, h.y - 0.17);
	return mask * smoothstep(-0.006, 0.01, lips);
}

// Cracks in the bone, dark so that they never compete with the eyes: one down the brow after the
// first lost third, one over a cheek in the last.
float night_split(vec2 p, float lost) {
	float brow = abs(p.y + 0.03 - 0.03 * sin(p.x * 34.0) - 0.015 * sin(p.x * 71.0));
	brow += step(0.06, p.x) + step(p.x, -0.4);
	float cheek = abs(p.x - 0.24 + 0.4 * (p.y - 0.2) - 0.02 * sin(p.y * 60.0)) + step(p.y, 0.09);
	float first = (1.0 - smoothstep(0.007, 0.016, brow)) * step(0.5, lost);
	return max(first, (1.0 - smoothstep(0.006, 0.014, cheek)) * step(1.5, lost));
}

// Light that leaks out of it: slit eyes, the sewn maw and veins of the swallowed flame that
// crack the dark around the mask. More veins with every lost third; in the last one the eyes
// narrow no more but blaze. The veins stay off the mask, inside the body and below the light of
// the eyes, so the face is what reads first however much of it is cracked.
float night_light(vec2 p, float body, float beat, float gasp, float lost) {
	vec2 h = vec2(p.x, abs(p.y));
	float last = night_last(lost);
	float slit = lens(night_socket(h), 0.125, 0.017 + 0.013 * last);
	float eyes = 1.0 - smoothstep(-0.004, 0.006, slit);
	eyes = max(eyes, (0.14 + 0.12 * last) * exp(-max(slit, 0.0) / 0.02));
	// The maw: a grin that gapes a little at every gasp, held shut by stitches.
	float gap = abs(night_grin(p)) - 0.008 - 0.012 * gasp - 0.006 * last;
	float maw = (1.0 - smoothstep(0.0, 0.01, gap)) * (1.0 - smoothstep(0.13, 0.16, h.y));
	maw *= smoothstep(0.1, 0.2, abs(fract(p.y * 16.0) - 0.5));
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
		float reach = 0.65 + 0.15 * last;
		float vein = 1.0 - smoothstep(0.004, 0.016, across);
		vein *= smoothstep(0.26, 0.34, along) * (1.0 - smoothstep(reach * 0.7, reach, along));
		veins = max(veins, vein * on * (0.65 + 0.35 * sin(beat * 3.0 + fi * 1.7 - along * 8.0)));
	}
	// A dark band of ink around the mask that no vein crosses.
	veins *= smoothstep(0.02, 0.07, night_plate(p)) * mix(0.62, 0.42, last);
	veins *= 1.0 - smoothstep(-0.04, -0.01, body);
	return max(max(eyes, maw), veins);
}

// The light it choked on burns around its edge; in its last third rays break out of it.
float night_corona(vec2 p, float body, float beat, float lost) {
	float last = night_last(lost);
	float outside = max(body, 0.0);
	float lit = step(0.0, body);
	float rim = exp(-outside / (0.035 + 0.008 * last)) * lit;
	float a = atan(p.y, p.x);
	float rays = pow(abs(sin(a * 5.0 + beat * 0.3)), 16.0);
	rays += 0.7 * pow(abs(sin(a * 8.0 - beat * 0.2 + 1.0)), 24.0);
	rays *= exp(-outside / 0.12) * lit * last;
	return rim * (0.5 + 0.15 * sin(beat * 2.3)) + rays * 0.32;
}

// The colour of its body without the light: ink, the mask of old bone with a dark edge and cracks
// where it was hurt, and horns that pale towards their tips.
vec3 night_ink(vec2 p, float body, float lost) {
	float volume = smoothstep(-0.3, 0.0, body);
	vec3 ink = mix(vec3(0.02, 0.012, 0.03), vec3(0.17, 0.1, 0.21), volume * volume);
	float horn = 1.0 - smoothstep(-0.006, 0.006, night_horns(p, 0.0));
	float tip = smoothstep(0.4, 0.8, length(p - vec2(0.05, 0.0)));
	ink = mix(ink, vec3(0.7, 0.62, 0.54), horn * tip * 0.85);
	float plate = night_plate(p);
	vec3 bone = mix(vec3(0.93, 0.86, 0.74), vec3(0.6, 0.51, 0.47), smoothstep(-0.2, -0.02, plate));
	// Hollow cheeks and a shaded chin under a light brow.
	bone *= 1.0 - 0.3 * smoothstep(0.12, 0.5, p.x);
	bone *= 1.0 - 0.85 * smoothstep(-0.03, -0.01, plate);
	bone *= 1.0 - 0.85 * night_split(p, lost);
	return mix(ink, bone, night_mask(p));
}

// Its light: warm while it fights, white hot in its last third.
vec3 night_glow_color(float lost) {
	return mix(vec3(1.0, 0.6, 0.24), vec3(1.0, 0.78, 0.44), night_last(lost));
}
