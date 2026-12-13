shader_type canvas_item;
// The world under the lantern: lit stone inside the light, cold mist outside, dawn on top.

uniform vec2 rect_size = vec2(1920.0, 1080.0);
uniform vec2 center = vec2(960.0, 540.0);
uniform float zoom = 1.4;
uniform float light = 165.0;
// Reach of the light per direction as a share of light, 32 directions from east.
uniform float shape[32];
// Where the flare points, and the wind as a direction times its strength.
uniform vec2 aim = vec2(0.0, -1.0);
uniform vec2 wind = vec2(0.0);
// Side the horde masses on now and the side it turns to next: direction, strength.
uniform vec2 front = vec2(1.0, 0.0);
uniform float front_amount = 0.0;
uniform vec2 next_front = vec2(1.0, 0.0);
uniform float next_amount = 0.0;
// Radius where the glare blinds posts, shown while a post is carried.
uniform float glare = 0.0;
uniform float glare_amount = 0.0;
uniform float flare = 0.0;
uniform float danger = 0.0;
uniform float dawn = 0.0;
uniform float pulse_age = 2.0;
uniform float pulse_reach = 200.0;
uniform float time = 0.0;
uniform float out_amount = 0.0;
uniform int tower_count = 0;
uniform vec3 towers[12];
uniform vec3 flame_color : source_color = vec3(1.0, 0.66, 0.32);
uniform vec3 night_color : source_color = vec3(0.027, 0.022, 0.05);
uniform vec3 mist_color : source_color = vec3(0.16, 0.14, 0.36);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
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

float light_towards(float angle) {
	float at = fract(angle / 6.2831853 + 1.0) * 32.0;
	int first = int(at) % 32;
	return light * mix(shape[first], shape[(first + 1) % 32], smoothstep(0.0, 1.0, fract(at)));
}

// Cold light that gathers behind the edge on the side of the horde.
float massing(vec2 way, vec2 side, float behind) {
	float spread = smoothstep(0.72, 1.0, dot(way, side));
	return spread * smoothstep(-8.0, 40.0, behind) * exp(-max(behind - 40.0, 0.0) / 150.0);
}

void fragment() {
	vec2 px = UV * rect_size;
	vec2 world = (px - center) / zoom;
	float dist = length(world);
	float angle = atan(world.y, world.x);

	float shake = 1.0 + danger * 2.5;
	float flick = 1.0 + (0.012 * sin(time * 11.0) + 0.01 * sin(time * 6.3 + 1.7)) * shake;
	flick += flare * 0.02 * sin(time * 27.0);
	float radius = light_towards(angle) * flick;
	vec2 way = world / max(dist, 0.001);
	float cone = flare * pow(max(dot(way, aim), 0.0), 3.0);
	float ragged = (noise(way * 2.5 + vec2(10.0, time * 0.7)) - 0.5) * 0.07 * radius;
	ragged += (noise(way * 9.0 + vec2(3.0, time * 1.6 + 4.0)) - 0.5) * 0.03 * radius;
	float edge = radius + ragged;

	// Stone floor.
	vec2 stone = cobbles(world / 34.0);
	float grain = fbm(world / 9.0);
	float crack = smoothstep(0.0, 0.11, stone.x);
	vec3 albedo = mix(vec3(0.42, 0.36, 0.33), vec3(0.6, 0.52, 0.44), stone.y);
	albedo *= 0.72 + 0.4 * grain;
	albedo *= mix(0.3, 1.0, crack);
	float moss = smoothstep(0.55, 0.8, fbm(world / 70.0 + 3.0));
	albedo = mix(albedo, albedo * vec3(0.62, 0.8, 0.7), moss * 0.5);

	// Lantern light.
	float inside = 1.0 - smoothstep(edge - 16.0, edge + 5.0, dist);
	float falloff = pow(clamp(1.0 - dist / (edge * 1.12), 0.0, 1.0), 0.85);
	float lit = inside * (0.2 + 0.95 * falloff);
	float core = exp(-dist * dist / (radius * radius * 0.07));
	float rim = exp(-pow((dist - edge) / 7.0, 2.0)) * (0.13 + 0.4 * cone);
	float spill = exp(-max(dist - edge, 0.0) / 70.0) * 0.075 * (1.0 - inside);
	vec3 warm = flame_color * (1.0 + 0.75 * cone);
	vec3 color = albedo * warm * (lit * 1.25 + spill) * (1.0 - out_amount);
	color += warm * core * 0.3 * (1.0 - out_amount);
	color += vec3(1.0, 0.62, 0.25) * rim * (1.0 - out_amount);
	// Rays in the flare cone, streaming away from the flame.
	// Angle is measured from the aim, so its seam lies behind the flame where the cone is 0.
	float off_aim = atan(aim.x * way.y - aim.y * way.x, dot(aim, way));
	float rays = noise(vec2(off_aim * 14.0, dist / 60.0 - time * 5.0));
	color += vec3(1.0, 0.6, 0.25) * cone * inside * rays * 0.16 * (1.0 - out_amount);

	// Where the glare of the lantern is too strong for a post.
	float blind = 1.0 - smoothstep(glare - 2.0, glare + 2.0, dist);
	float hatch = smoothstep(0.35, 0.65, abs(fract((world.x + world.y) / 13.0) - 0.5) * 2.0);
	color *= 1.0 - blind * glare_amount * (0.3 + 0.25 * hatch);
	color += vec3(1.0, 0.75, 0.4) * exp(-pow((dist - glare) / 1.8, 2.0)) * glare_amount * 0.5;

	// Towers carry a little light of their own.
	for (int i = 0; i < tower_count; i++) {
		vec2 to_tower = world - towers[i].xy;
		float glow = exp(-dot(to_tower, to_tower) / 1500.0) * towers[i].z;
		color += albedo * warm * glow * 0.4 * (1.0 - out_amount);
	}

	// Pulse ring.
	if (pulse_age < 1.0) {
		float ring_at = pulse_reach * (0.15 + 0.85 * sqrt(pulse_age));
		float ring = exp(-pow((dist - ring_at) / (9.0 + 14.0 * pulse_age), 2.0));
		color += vec3(1.0, 0.78, 0.42) * ring * (1.0 - pulse_age) * 0.9;
	}

	// The dark: never flat black, a cold mist drifts in it.
	vec2 drift = vec2(0.02, -0.012) + wind * 0.55;
	float mist = fbm(world / 150.0 - drift * time);
	float wisps = fbm(world / 55.0 - drift * time * 2.0 + mist * 2.0);
	float darkness = 1.0 - inside;
	vec3 dark = night_color + mist_color * (0.1 + 0.3 * mist * wisps) * darkness;
	dark += mist_color * 0.25 * exp(-pow((dist - edge - 26.0) / 30.0, 2.0)) * wisps;
	float behind = dist - edge;
	float now = massing(way, front, behind) * front_amount;
	float soon = massing(way, next_front, behind) * next_amount * (0.55 + 0.45 * sin(time * 9.0));
	dark += vec3(0.2, 0.2, 0.62) * (now + soon) * (0.25 + 1.5 * mist * wisps) * darkness;

	// Wind: thin streaks that run the way the light leans.
	float gale = length(wind);
	if (gale > 0.01) {
		vec2 blow = wind / gale;
		vec2 along = vec2(dot(world, blow), dot(world, vec2(-blow.y, blow.x)));
		float lane = noise(vec2(along.x / 190.0 - time * 1.5, along.y / 7.0));
		float gust = smoothstep(0.55, 0.8, noise(along / 160.0 - vec2(time * 0.9, 0.0)));
		float streak = smoothstep(0.8, 0.98, lane) * gust * min(gale * 4.0, 1.0);
		dark += mix(vec3(0.24, 0.23, 0.42), vec3(0.5, 0.36, 0.2), inside) * streak * 0.55;
	}
	color += dark * (1.0 - 0.6 * dawn);

	// Low flame: the dark presses in red.
	float vignette = smoothstep(0.35, 1.0, length(UV - 0.5) * 1.5);
	color += vec3(0.5, 0.05, 0.06) * danger * vignette * (0.5 + 0.5 * sin(time * 6.0)) * 0.5;

	// Dawn: the sun comes from the top of the screen and the stone shows everywhere.
	if (dawn > 0.0) {
		float sweep = smoothstep(0.0, 1.0, dawn * 1.6 - UV.y * 0.6);
		vec3 sun = mix(vec3(1.0, 0.5, 0.3), vec3(1.0, 0.86, 0.66), dawn);
		vec3 day = albedo * sun * (0.75 + 0.5 * (1.0 - UV.y)) + sun * 0.12 * (1.0 - UV.y);
		color = mix(color, day, sweep * dawn);
	}
	COLOR = vec4(color, 1.0);
}
