shader_type canvas_item;
render_mode blend_premul_alpha;
// The end of the Night Itself. Its choked body cracks open with the light it swallowed and
// swells, then bursts into pieces that fly apart and burn away while rays of light run out
// over the hill. One quad REACH times the size of the body, drawn by NightFall over the boss.

#include "res://src/game/shaders/shapes.gdshaderinc"
#include "res://src/game/shaders/night_body.gdshaderinc"

// Seconds since it fell, and a clock for its flicker.
uniform float age = 0.0;
uniform float time = 0.0;
// Lower while flashes are off.
uniform float brightness = 1.0;

const float REACH = 2.4;
// Seconds it cracks before it bursts, and seconds until all of it is gone.
const float BURST = 0.55;
const float GONE = 2.2;
const int PIECES = 9;

float hash(float n) {
	return fract(sin(n * 12.9898 + 4.1) * 43758.5453);
}

void fragment() {
	// Flipped like the quads of the MultiMesh, so the cracks stay on their side of the face.
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * REACH * NIGHT_FIT;
	float crack = smoothstep(0.0, BURST, age);
	float fly = max(age - BURST, 0.0);
	float beat = time;
	vec3 hot = night_glow_color(2.0);
	vec3 ink = vec3(0.0);
	vec3 light = vec3(0.0);
	float alpha = 0.0;
	if (fly <= 0.0) {
		// It swells and shudders, the veins of light spread over all of it.
		vec2 q = p / (1.0 + 0.12 * crack) + vec2(0.015 * crack * sin(time * 53.0), 0.0);
		float body = night_body(q, beat, crack);
		float solid = 1.0 - smoothstep(-0.02, 0.03, body);
		float glow = night_light(q, body, beat, crack, 2.0 + crack);
		ink = night_ink(q, body, 2.0);
		alpha = solid;
		light += hot * glow * solid * (1.0 + 1.5 * crack);
		light += hot * night_corona(q, body, beat, 2.0) * (1.0 + 2.0 * crack);
	} else {
		for (int i = 0; i < PIECES; i++) {
			float fi = float(i);
			float middle = (fi + 0.5) / float(PIECES) * 6.2831853 + 0.3;
			vec2 way = vec2(cos(middle), sin(middle));
			float travel = (0.55 + 0.35 * hash(fi)) * (1.0 - exp(-fly * 3.2)) * 1.2;
			float spin = (hash(fi + 9.0) - 0.5) * 2.4 * fly;
			vec2 q = turned(p - way * travel, -spin);
			float angle = atan(q.y, q.x);
			float apart = abs(mod(angle - middle + 3.14159265, 6.2831853) - 3.14159265);
			float edge = 3.14159265 / float(PIECES) + 0.07 * sin(length(q) * 23.0 + fi * 3.0);
			if (apart > edge + 0.05) {
				continue;
			}
			// The pieces burn down from their edges and dim as they fly.
			float body = night_body(q, beat, 1.0) + fly * 0.22;
			float inside = (1.0 - smoothstep(-0.02, 0.02, body)) * step(apart, edge);
			float left = 1.0 - smoothstep(0.4, 1.4, fly);
			float cut = (1.0 - smoothstep(0.0, 0.06, (edge - apart) * length(q))) * inside;
			float rim = exp(-pow(body / 0.035, 2.0)) * step(apart, edge);
			ink = mix(ink, night_ink(q, body, 2.0), inside);
			alpha = max(alpha, inside * left);
			light += hot * max(cut, rim) * left * 1.4;
		}
	}
	float d = length(p) / NIGHT_FIT;
	float angle = atan(p.y, p.x);
	// Rays that run out over the hill and fade with the morning.
	float rays = pow(abs(sin(angle * 6.0 + 1.3)), 24.0) + 0.6 * pow(abs(sin(angle * 11.0 + 0.4)), 40.0);
	float reach = crack * (0.9 + 1.2 * (1.0 - exp(-fly * 2.5)));
	rays *= (1.0 - smoothstep(reach * 0.5, reach, d)) * smoothstep(0.3, 0.7, d);
	light += hot * rays * (1.0 - smoothstep(0.7, 1.7, age)) * (0.3 + 0.5 * crack);
	// The light it swallowed, set free at once.
	float core = step(0.0001, fly) * exp(-fly * 4.0) * (1.0 - smoothstep(0.0, 0.5 + fly * 1.6, d));
	light += vec3(1.0, 0.95, 0.85) * core * 1.6;
	// Nothing reaches the edge of the quad.
	light *= 1.0 - smoothstep(REACH * 0.75, REACH, d);
	COLOR = vec4(ink * alpha + light * brightness, alpha);
}
