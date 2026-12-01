shader_type canvas_item;
render_mode unshaded;

uniform float memory : hint_range(0.0, 1.0) = 0.0;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float arrival : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;

float grain(vec2 uv) {
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

float drizzle(vec2 uv, float t) {
	vec2 slanted = vec2(uv.x * 130.0 + uv.y * 18.0, uv.y * 16.0 - t * 2.6);
	float col = floor(slanted.x);
	float shift = grain(vec2(col, 3.17));
	float lane = fract(slanted.x);
	float drop = fract(slanted.y + shift * 7.0);
	float active = step(0.76, grain(vec2(col, floor(slanted.y + shift * 7.0))));
	float line = smoothstep(0.18, 0.0, abs(lane - 0.5)) * smoothstep(0.0, 0.22, drop) * smoothstep(0.78, 0.28, drop);
	return line * active;
}

void fragment() {
	vec2 uv = UV;
	float motion = 1.0 - calm;
	float edge = smoothstep(.28, .73, length((uv - vec2(.5, .49)) * vec2(1.05, .8)));
	float top = 1.0 - smoothstep(.0, .17, uv.y);
	float bottom = smoothstep(.68, .99, uv.y);
	float drift = (sin(uv.y * 23.0 + uv.x * 4.0 + TIME * .32) * .5 + .5) * motion;
	float dust = grain(floor(uv * vec2(242.0, 463.0)) + floor(TIME * 8.0)) * motion;
	float rain_amount = rain * motion * (1.0 - memory);
	float streaks = rain_amount > 0.01 ? drizzle(uv, TIME) * rain_amount : 0.0;
	// Synchronized expanding lantern phase-shift light ring (inspired by radial shockwave ring, 100% GLES-safe)
	vec2 aspect_uv = (uv - vec2(0.5, 0.5)) * vec2(1.7778, 1.0);
	float rad = length(aspect_uv);
	float wave_r = mix(0.04, 0.82, 1.0 - reveal);
	float wave_d = (rad - wave_r) / 0.042;
	float wave_ring = exp(-wave_d * wave_d) * smoothstep(0.0, 0.25, reveal) * motion;
	vec3 wave_tint = mix(vec3(.48, .82, .94), vec3(1.0, .80, .42), memory);
	vec3 color = mix(vec3(.025, .055, .072), vec3(.18, .123, .066), memory * .63);
	color = mix(color, vec3(.71, .57, .34), drift * memory * .24 + reveal * motion * .34);
	color = mix(color, wave_tint, wave_ring * .72);
	color = mix(color, vec3(.66, .77, .88), streaks * .55);
	float alpha = edge * mix(.22, .34, memory) + top * .44 + bottom * .49;
	alpha += memory * (dust * .023 + drift * .047) + reveal * motion * .10 + wave_ring * .28 + streaks * .17;
	COLOR = vec4(mix(color, vec3(.024, .046, .056), arrival), mix(clamp(alpha, 0.0, .76), .9, arrival));
}
