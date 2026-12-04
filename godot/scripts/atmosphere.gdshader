shader_type canvas_item;
render_mode unshaded;

uniform float memory : hint_range(0.0, 1.0) = 0.0;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float arrival : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.5) = 0.72;
uniform float dread : hint_range(0.0, 1.0) = 0.0;
uniform float curtain : hint_range(0.0, 1.0) = 0.0;
uniform float fog_hunt : hint_range(0.0, 1.0) = 0.0;
uniform float fog_light : hint_range(0.0, 1.0) = 1.0;
uniform float blackout : hint_range(0.0, 1.0) = 0.0;
uniform vec2 hero_uv = vec2(0.5, 0.365);
uniform float aspect = 1.7778;
uniform float stage_bottom : hint_range(0.5, 1.0) = 0.7308;
uniform vec3 era_tint = vec3(0.18, 0.123, 0.066);
uniform vec3 wave_color = vec3(1.0, 0.80, 0.42);

float grain(vec2 uv) {
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

float drizzle(vec2 uv, float t, float intensity) {
	float slant = mix(18.0, 30.0, clamp(intensity - 0.5, 0.0, 1.0));
	float speed = mix(2.5, 4.1, clamp(intensity - 0.5, 0.0, 1.0));
	vec2 slanted = vec2(uv.x * 130.0 + uv.y * slant, uv.y * 16.0 - t * speed);
	float col = floor(slanted.x);
	float shift = grain(vec2(col, 3.17));
	float lane = fract(slanted.x);
	float drop = fract(slanted.y + shift * 7.0);
	float thresh = mix(0.78, 0.58, clamp(intensity - 0.5, 0.0, 1.0));
	float active = step(thresh, grain(vec2(col, floor(slanted.y + shift * 7.0))));
	float line = smoothstep(0.19, 0.0, abs(lane - 0.5)) * smoothstep(0.0, 0.22, drop) * smoothstep(0.80, 0.28, drop);
	return line * active;
}

void fragment() {
	vec2 uv = UV;
	vec2 stage_uv = vec2(uv.x, clamp(uv.y / stage_bottom, 0.0, 1.0));
	float motion = 1.0 - calm;
	float edge_in = mix(.28, .17, dread);
	float edge_out = mix(.73, .58, dread);
	float edge = smoothstep(edge_in, edge_out, length((stage_uv - vec2(.5, .49)) * vec2(1.05, .82)));
	float top = 1.0 - smoothstep(.0, .17, stage_uv.y);
	float bottom = smoothstep(.76, 1.0, stage_uv.y);
	float drift = (sin(uv.y * 23.0 + uv.x * 4.0 + TIME * .32) * .5 + .5) * motion;
	float dust = grain(floor(uv * vec2(242.0, 463.0)) + floor(TIME * 8.0)) * motion;
	float dread_pulse = (0.5 + 0.5 * sin(TIME * 2.1)) * dread * motion;
	float rain_amount = rain * storm * motion;
	float streaks = rain_amount > 0.02 ? drizzle(uv, TIME, storm) * clamp(rain_amount, 0.0, 1.35) : 0.0;
	// Synchronized expanding lantern era-shift light ring centered on the upper game stage
	vec2 aspect_uv = (stage_uv - vec2(0.5, 0.5)) * vec2(2.4, 1.0);
	float rad = length(aspect_uv);
	float wave_r = mix(0.04, 0.92, 1.0 - reveal);
	float wave_d = (rad - wave_r) / 0.048;
	float wave_ring = exp(-wave_d * wave_d) * smoothstep(0.0, 0.25, reveal) * motion;
	vec3 color = mix(vec3(.025, .055, .072), era_tint, memory * .66);
	color = mix(color, era_tint * 2.8 + vec3(.14, .10, .06), drift * memory * .22 + reveal * motion * .30);
	color = mix(color, wave_color, wave_ring * .74);
	color = mix(color, vec3(.018, .038, .064), dread * .72);
	vec3 rain_col = mix(vec3(.66, .77, .88), vec3(.78, .72, .62), memory * .55);
	color = mix(color, rain_col, clamp(streaks * .55, 0.0, 0.72));
	float alpha = edge * mix(.22, .33, memory) + top * .40 + bottom * .28;
	alpha += memory * (dust * .022 + drift * .044) + reveal * motion * .10 + wave_ring * .28 + streaks * .17;
	alpha += dread * (edge * .42 + dust * .045 + dread_pulse * .055);
	vec3 final_rgb = mix(color, vec3(.024, .046, .056), arrival);
	float final_a = mix(clamp(alpha, 0.0, .86), .9, arrival);
	if (fog_hunt > 0.001) {
		float in_stage = 1.0 - smoothstep(stage_bottom - 0.015, stage_bottom + 0.005, uv.y);
		vec2 d_hero = (uv - hero_uv) * vec2(aspect, 1.0);
		float h_dist = length(d_hero);
		float flicker = sin(TIME * 4.3) * 0.008 * motion;
		float w1 = sin(uv.x * 13.0 + uv.y * 7.0 + TIME * 0.55) * 0.5 + 0.5;
		float w2 = cos(uv.x * 21.0 - uv.y * 15.0 - TIME * 0.38) * 0.5 + 0.5;
		float swirl = (w1 * 0.6 + w2 * 0.4) * motion;
		float clear_r = mix(0.106, 0.145, fog_light) + flicker;
		float dense_r = mix(0.244, 0.305, fog_light) + swirl * 0.045;
		float fog_ring = smoothstep(clear_r, dense_r, h_dist);
		vec3 fog_rgb = mix(vec3(0.068, 0.102, 0.132), vec3(0.165, 0.215, 0.250), swirl * 0.72 + (1.0 - fog_ring) * 0.22);
		float fog_a = clamp(0.24 + fog_ring * 0.73 + dust * 0.03, 0.0, 0.965) * fog_hunt * in_stage;
		final_rgb = mix(final_rgb, fog_rgb, fog_a);
		final_a = max(final_a, fog_a);
	}
	final_rgb = mix(final_rgb, vec3(.015, .025, .042), curtain);
	final_a = mix(final_a, .96, curtain);
	if (blackout > 0.001) {
		final_rgb = mix(final_rgb, vec3(0.006, 0.010, 0.016), blackout);
		final_a = mix(final_a, 0.992, blackout);
	}
	COLOR = vec4(final_rgb, final_a);
}
