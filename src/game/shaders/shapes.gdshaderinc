// Distances to small shapes, shared by the shaders that draw bodies. Negative inside.

float circle(vec2 p, vec2 c, float r) {
	return length(p - c) - r;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float limb(vec2 p, vec2 a, vec2 b, float thick) {
	vec2 along = b - a;
	float at = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
	return length(p - a - along * at) - thick * (1.0 - 0.6 * at);
}

float eye(vec2 p, vec2 c, float r) {
	return 1.0 - smoothstep(r * 0.4, r, length(p - c));
}

// A narrow eye from a to b, half as thick as r.
float slit(vec2 p, vec2 a, vec2 b, float r) {
	vec2 along = b - a;
	float at = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
	return 1.0 - smoothstep(r * 0.35, r, length(p - a - along * at));
}

// Turns a point counter-clockwise by a.
vec2 turned(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

// An ellipse with radii r, close enough to a distance for the edge.
float oval(vec2 p, vec2 c, vec2 r) {
	return (length((p - c) / r) - 1.0) * min(r.x, r.y);
}

// A limb that is from wide at a and to wide at b.
float bar(vec2 p, vec2 a, vec2 b, float from, float to) {
	vec2 along = b - a;
	float at = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
	return length(p - a - along * at) - mix(from, to, at);
}
