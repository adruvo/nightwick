// The world under the lantern: lit ground inside the light, cold mist outside, dawn on top.
// LITE is defined by the simple version: it leaves out what a weak chip should not pay for.

// The bare ground of the place and two kinds of noise, painted once by GroundLayer.
uniform sampler2D baked : filter_linear, repeat_disable;
uniform sampler2D noise_map : filter_linear, repeat_enable;
uniform vec2 cover = vec2(3600.0, 1400.0);

uniform vec2 rect_size = vec2(1920.0, 1080.0);
uniform vec2 center = vec2(960.0, 540.0);
uniform float zoom = 1.4;
uniform float light = 165.0;
// Reach of the light per direction as a share of light, 64 directions from east.
uniform float shape[64];
// Where the flare points, how much of it water throws back, and the wind as a direction
// times its strength.
uniform vec2 aim = vec2(0.0, -1.0);
uniform float mirror = 0.0;
uniform vec2 wind = vec2(0.0);
// Kindled stones: x, y, radius, strength.
uniform vec4 lamps[16];
uniform int lamp_count = 0;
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
// How far from the lantern the morning has burnt the night away, see HordeLayer.burn_at.
uniform float burn = -1.0;
uniform float pulse_age = 2.0;
uniform float pulse_reach = 200.0;
uniform float time = 0.0;
uniform float out_amount = 0.0;
// How far the lantern has walked over the ground, for the place where it does.
uniform float walked = 0.0;
// Smoke per direction, 0 to 1, and whether there is any.
uniform float smoke[64];
uniform float smoky = 0.0;
uniform int tower_count = 0;
uniform vec3 towers[12];
uniform vec3 flame_color : source_color = vec3(1.0, 0.66, 0.32);
uniform vec3 night_color : source_color = vec3(0.027, 0.022, 0.05);
uniform vec3 mist_color : source_color = vec3(0.16, 0.14, 0.36);
uniform vec3 horde_color : source_color = vec3(0.2, 0.2, 0.62);
uniform vec3 sun_low : source_color = vec3(1.0, 0.5, 0.3);
uniform vec3 sun_high : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 sun_tint = vec3(1.0);
uniform vec3 sun_shade : source_color = vec3(0.3, 0.36, 0.62);
// Screen direction the sun rises from.
uniform vec2 sun_from = vec2(0.0, -1.0);

float noise(vec2 p) {
	return texture(noise_map, p / 32.0).r;
}

float fbm(vec2 p) {
	return texture(noise_map, p / 12.0).g;
}

vec4 ground_at(vec2 world) {
	// The hill repeats along the road, every other place is wide enough.
	float along = walked > 0.0 ? fract(world.x / cover.x + 0.5) : world.x / cover.x + 0.5;
	return textureLod(baked, vec2(along, world.y / cover.y + 0.5), 0.0);
}

float light_towards(float angle) {
	float at = fract(angle / 6.2831853 + 1.0) * 64.0;
	int first = int(at) % 64;
	return light * mix(shape[first], shape[(first + 1) % 64], smoothstep(0.0, 1.0, fract(at)));
}

float smoke_towards(float angle) {
	float at = fract(angle / 6.2831853 + 1.0) * 64.0;
	int first = int(at) % 64;
	return mix(smoke[first], smoke[(first + 1) % 64], smoothstep(0.0, 1.0, fract(at)));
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

	// The flame breathes, it does not flicker: this moves the border of the whole light, and a border
	// that trembles makes the whole picture tremble.
	float flick = 1.0 + 0.005 * sin(time * 2.3) + 0.004 * sin(time * 3.7 + 1.7);
	float radius = light_towards(angle) * flick;
	vec2 way = world / max(dist, 0.001);
	float along = dot(way, aim);
	float cone = flare * max(along * along * along, -along * along * along * mirror);
	float ragged = (noise(way * 2.5 + vec2(10.0, time * 0.7)) - 0.5) * 0.07 * radius;
	ragged += (noise(way * 9.0 + vec2(3.0, time * 1.6 + 4.0)) - 0.5) * 0.03 * radius;
	float edge = radius + ragged;

	vec2 foot = world + vec2(walked, 0.0);
	vec4 ground = ground_at(foot);
	vec3 albedo = ground.rgb;
	float firm = smoothstep(0.0, 0.45, ground.a);
	float water = (1.0 - smoothstep(0.55, 0.95, ground.a)) * smoothstep(0.3, 0.45, ground.a);

	// Lantern light, and the light of kindled stones.
	float inside = 1.0 - smoothstep(edge - 16.0, edge + 5.0, dist);
	float falloff = pow(clamp(1.0 - dist / (edge * 1.12), 0.0, 1.0), 0.85);
	float lit = inside * (0.2 + 0.95 * falloff);
	for (int i = 0; i < lamp_count; i++) {
		float away = length(world - lamps[i].xy) / (lamps[i].z * (0.99 + 0.01 * sin(time * 2.6 + float(i))));
		float lamp = (1.0 - smoothstep(0.86, 1.0, away)) * lamps[i].w;
		inside = max(inside, lamp);
		lit = max(lit, lamp * (0.22 + 0.75 * (1.0 - away)));
	}
	float alive = 1.0 - out_amount;
	float core = exp(-dist * dist / (radius * radius * 0.07));
	// The edge of the light is a living seam: brighter just inside, crawling like a burning
	// paper edge, so the border the rules use is the border the eye sees.
	float crawl = 0.65 + 0.7 * noise(way * 16.0 + vec2(time * 1.3, -time * 0.9));
	float rim = exp(-pow((dist - edge + 3.0) / 6.0, 2.0)) * (0.24 * crawl + 0.4 * cone);
	float spill = exp(-max(dist - edge, 0.0) / 70.0) * 0.075 * (1.0 - inside);
	// Gold around the flame, deep red where its light ends.
	vec3 warm = mix(vec3(1.0, 0.43, 0.2), flame_color * 1.08, smoothstep(0.0, 0.5, falloff));
	warm *= 1.0 + 0.6 * cone;
	vec3 color = albedo * warm * (lit * 1.25 + spill) * alive;
	color += warm * core * 0.3 * firm * alive;
	color += vec3(1.0, 0.62, 0.25) * rim * alive * (0.04 + 0.96 * firm);
	// Water: flat and dark, the flame lies on it in thin level strokes, broken by slow swell.
	if (water > 0.01) {
		float swell = noise(world / vec2(46.0, 17.0) + vec2(time * 0.22, -time * 0.3));
		float level = (world.y + 7.0 * swell) / 5.2;
		float ripple = noise(vec2(world.x / 34.0 + sin(time * 0.4 + floor(level)) * 0.4, level));
		float stroke = smoothstep(0.6, 0.84, ripple) * smoothstep(0.25, 0.65, swell);
		float sheen = 0.07 + 0.3 * cone;
		color += water * warm * (stroke * (0.55 + 0.6 * cone) + sheen) * (lit + spill * 0.8) * alive;
		color += water * mist_color * 0.22 * stroke * (1.0 - inside);
	}
	// Rays in the flare cone, streaming away from the flame.
	// Angle is measured from the aim, so its seam lies behind the flame where the cone is 0.
	if (cone > 0.01) {
		float off_aim = atan(aim.x * way.y - aim.y * way.x, along);
		float rays = noise(vec2(off_aim * 14.0, dist / 60.0 - time * 5.0));
		color += vec3(1.0, 0.6, 0.25) * cone * inside * rays * 0.16 * alive;
	}

	// Where the glare of the lantern is too strong for a post.
	if (glare_amount > 0.0) {
		float blind = 1.0 - smoothstep(glare - 2.0, glare + 2.0, dist);
		float hatch = smoothstep(0.35, 0.65, abs(fract((world.x + world.y) / 13.0) - 0.5) * 2.0);
		color *= 1.0 - blind * glare_amount * (0.3 + 0.25 * hatch);
		color += vec3(1.0, 0.75, 0.4) * exp(-pow((dist - glare) / 1.8, 2.0)) * glare_amount * 0.5;
	}

#ifndef LITE
	// Towers carry a little light of their own.
	for (int i = 0; i < tower_count; i++) {
		vec2 to_tower = world - towers[i].xy;
		float glow = exp(-dot(to_tower, to_tower) / 1500.0) * towers[i].z;
		color += albedo * warm * glow * 0.4 * alive;
	}
#endif

	// Pulse ring.
	if (pulse_age < 1.0) {
		float ring_at = pulse_reach * (0.15 + 0.85 * sqrt(pulse_age));
		float ring = exp(-pow((dist - ring_at) / (9.0 + 14.0 * pulse_age), 2.0));
		color += vec3(1.0, 0.78, 0.42) * ring * (1.0 - pulse_age) * 0.9;
	}

	// The dark: never flat black, a cold mist drifts in it. Over the gorge it is far below.
	vec2 drift = vec2(0.02, -0.012) + wind * 0.55;
	float depth = 1.0 - firm;
	vec2 haze = world * (1.0 - 0.45 * depth);
	float mist = fbm(haze / 150.0 - drift * time);
	float wisps = fbm(haze / 55.0 - drift * time * 2.0 + mist * 2.0);
	float darkness = 1.0 - inside * firm;
	vec3 dark = night_color + mist_color * (0.1 + 0.3 * mist * wisps) * darkness;
	dark += mist_color * depth * 0.2 * smoothstep(0.35, 0.65, mist);
	// Firm ground keeps a faint shape in the dark, so water, stone and deck can be read.
	dark += albedo * mist_color * 0.3 * darkness * firm;
	// Moonlight picks out the pattern of the place: the paving, the furrows, the cracks in the
	// ice, the rock layers, the stumps, the road. Only the brighter parts of it, so each place
	// keeps its own drawing in the dark and the ground between stays deep for the horde.
	float bright = dot(albedo, vec3(0.3, 0.5, 0.2));
	float relief = smoothstep(0.14, 0.52, bright) - 0.6 * smoothstep(0.12, 0.0, bright);
	dark += mix(mist_color, albedo, 0.55) * relief * 0.3 * darkness * firm;
	// What lies far below a gorge (the river under the bridge) shows faintly through the mist.
	dark += albedo * depth * (0.9 + 0.8 * wisps) * (1.0 - 0.5 * mist);
	// Right behind the edge the night is deepest, a thin shadow that sets the light off.
	dark *= 1.0 - 0.45 * exp(-pow((dist - edge - 10.0) / 11.0, 2.0)) * firm;
	dark += mist_color * 0.25 * exp(-pow((dist - edge - 26.0) / 30.0, 2.0)) * wisps;
	// The moon comes through in places only, the rest of the night is deep.
	float moon = smoothstep(0.34, 0.66, fbm(foot / 430.0 + vec2(time * 0.006, 3.0)));
	dark *= mix(0.42, 0.98, moon) * mix(1.0, 0.72, smoothstep(120.0, 620.0, dist - edge));
	dark *= vec3(0.86, 0.92, 1.12);
	float behind = dist - edge;
	float now = massing(way, front, behind) * front_amount;
	float soon = massing(way, next_front, behind) * next_amount * (0.8 + 0.2 * sin(time * 3.0));
	dark += horde_color * (now + soon) * (0.25 + 1.5 * mist * wisps) * darkness;

	// Wind: thin streaks that run the way the light leans.
	float gale = length(wind);
	if (gale > 0.01) {
		vec2 blow = wind / gale;
		vec2 lane_at = vec2(dot(world, blow), dot(world, vec2(-blow.y, blow.x)));
		float lane = noise(vec2(lane_at.x / 190.0 - time * 1.5, lane_at.y / 7.0));
		float gust = smoothstep(0.55, 0.8, noise(lane_at / 160.0 - vec2(time * 0.9, 0.0)));
		float streak = smoothstep(0.8, 0.98, lane) * gust * min(gale * 4.0, 1.0);
		dark += mix(vec3(0.24, 0.23, 0.42), vec3(0.5, 0.36, 0.2), inside) * streak * 0.55;
	}
	color += dark * (1.0 - 0.6 * dawn);

	// Smoke of the dead: it rolls in from the edge on the sides where they fell.
	if (smoky > 0.0) {
		float thick = smoke_towards(angle) * (1.0 - dawn);
		vec2 roll = way * time * 9.0;
		float puff = fbm((world + roll) / 62.0 + vec2(0.0, time * 0.05));
		float fine = fbm((world - roll * 0.6) / 27.0 + puff * 1.6);
		float from = mix(1.15, 0.62, thick) * edge;
		float body = smoothstep(from - 34.0, from + 50.0, dist) * (1.0 - smoothstep(edge + 130.0, edge + 260.0, dist));
		float veil = clamp(thick * 1.5, 0.0, 1.0) * body * smoothstep(0.22, 0.62, puff * 0.6 + fine * 0.5);
		vec3 ashen = mix(vec3(0.19, 0.17, 0.2), vec3(0.52, 0.36, 0.25), inside * (1.0 - dist / max(edge * 1.3, 1.0)));
		color = mix(color, ashen * (0.55 + 0.75 * fine), veil * 0.82);
	}

	// Low flame: the dark presses in red.
	float vignette = smoothstep(0.35, 1.0, length(UV - 0.5) * 1.5);
	color += vec3(0.5, 0.05, 0.06) * danger * vignette * (0.62 + 0.12 * sin(time * 2.0)) * 0.5;

	// Dawn: the flame of the keeper runs out over the field and burns the night away, and behind it
	// low light rakes over the ground from one side. What stands far outside the picture throws its
	// shadows across it.
	if (burn >= 0.0) {
		vec2 from_sun = -normalize(sun_from);
		float towards = 0.5 + dot(UV - 0.5, sun_from);
		float torn = (fbm(world / 170.0 + time * 0.03) - 0.5) * (60.0 + 0.3 * burn);
		float gone_by = burn + torn - dist;
		float sweep = smoothstep(0.0, 150.0, gone_by);
		vec3 sun = mix(sun_low, sun_high, clamp(dawn * 0.9, 0.0, 1.0));
		float across = dot(foot, vec2(-from_sun.y, from_sun.x));
		float down = dot(foot, from_sun);
		float bars = noise(vec2(across / 74.0 + 20.0, down / 900.0)) * 0.65;
		bars += noise(vec2(across / 23.0 + 7.0, down / 420.0)) * 0.35;
		float open = smoothstep(0.36, 0.6, bars + 0.24 * (towards - 0.4) + 0.05 * dawn + 0.24 * smoothstep(0.55, 1.0, dawn));
		// The drawing of the ground gets its contrast back, and its own colour.
		float grey = dot(albedo, vec3(0.3, 0.55, 0.15));
		vec3 rich = max(mix(vec3(grey), albedo, 1.22), 0.0) * sun_tint;
		vec3 day = rich * mix(sun_shade * 1.15, sun * 1.8, open);
		day += sun_low * open * smoothstep(0.35, 0.95, towards) * 0.16;
		// Wet ground, frost and water throw the sun back.
		float glint = smoothstep(0.7, 0.92, noise(foot / vec2(9.0, 3.5) + time * 0.25));
		day += sun_high * glint * open * (0.05 + 0.5 * water) * firm;
		// The path of the sun over water and ice, broken into glitter.
		float aside = dot(UV - 0.5, vec2(-sun_from.y, sun_from.x)) / max(length(sun_from), 0.01);
		float path = exp(-aside * aside * 26.0) * smoothstep(0.0, 0.9, towards) * water;
		float broken = smoothstep(0.5, 0.8, noise(foot / vec2(15.0, 5.0) + vec2(time * 0.2, time * 0.35)));
		day += mix(sun_low, sun_high, 0.6) * path * (0.3 + 1.5 * broken) * open;
		day += water * mix(sun_shade * 0.5, sun_low * 0.75, smoothstep(0.1, 0.9, towards)) * 0.55;
		// Bright ground keeps its drawing instead of turning white.
		day = 1.0 - exp(-day * 1.25);
		vec3 sea = mix(sun_shade * 0.8, sun_low, smoothstep(0.1, 1.0, towards)) * (0.55 + 0.75 * mist);
		day = mix(day, sea, depth);
		// Morning mist lies in the hollows.
		float low = smoothstep(0.42, 0.7, mist * 0.6 + wisps * 0.5) * (1.0 - 0.5 * dawn);
		day = mix(day, mix(sun_shade, sun_low, 0.35 + 0.65 * towards) * 0.9, low * 0.42);
		// It is still early behind the flame: the sun comes up while the night burns.
		day *= mix(0.66, 1.0, smoothstep(0.1, 0.8, dawn));
		color = mix(color, day, sweep);
		// The night burns along a line of fire, and the ground before it glows.
		float dying = 1.0 - smoothstep(700.0, 1300.0, burn);
		float line = exp(-pow((gone_by - 14.0) / 11.0, 2.0)) * (0.5 + 0.7 * noise(world / 9.0 + time * 2.0));
		color += vec3(1.0, 0.56, 0.2) * line * 0.8 * dying;
		color += vec3(1.0, 0.36, 0.12) * exp(-pow((gone_by - 10.0) / 70.0, 2.0)) * 0.2 * dying;
	}
	COLOR = vec4(color, 1.0);
}
