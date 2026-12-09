shader_type canvas_item;

uniform sampler2D water_tex : source_color, filter_linear;
uniform vec2 channel_size;
uniform bool rainy = false;
uniform float calm : hint_range(0.0, 1.0) = 0.0;

float seed(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 mirror_repeat(vec2 p) {
	return 1.0 - abs(fract(p * 0.5) * 2.0 - 1.0);
}

void fragment() {
	vec2 p = UV * channel_size;
	float t = TIME * (1.0 - calm);
	// Lay silt and pebbles into the grass before the uneven waterline.
	float shore = 47.0 + 312.0 * (1.0 - smoothstep(800.0, 966.0, p.y)) + 3.8 * sin(p.y * 0.065) + 1.7 * sin(p.y * 0.164 + 1.4);
	float d = p.x - shore;
	float grain = seed(floor(p * 2.0));
	vec2 pebble_cell = floor(p / vec2(4.0, 3.0));
	float pebble_key = seed(pebble_cell);
	vec2 pebble = fract(p / vec2(4.0, 3.0)) - vec2(0.5, 0.5);
	pebble.x += (pebble_key - 0.5) * 0.37;
	float pebble_solid = (1.0 - smoothstep(0.18, 0.50, length(pebble * vec2(0.92, 1.27)))) * (0.31 + pebble_key * 0.69);
	vec3 silt = mix(vec3(0.185, 0.181, 0.139), vec3(0.302, 0.300, 0.258), pebble_solid * 0.84) + grain * 0.031;
	float waterline = smoothstep(-1.0, 2.2, d);
	float depth = smoothstep(3.0, 58.0, d);
	float fade_in = smoothstep(-19.0, -2.0, d + (grain - 0.5) * 4.5);

	// Keep the riverbed still and move a second, lighter sample downstream.
	vec2 bed_uv = mirror_repeat(p * vec2(0.013, 0.010));
	vec2 flow_uv = mirror_repeat((p + vec2(sin(p.y * 0.11 - t * 0.77) * 1.1, -t * 9.0)) * vec2(0.012, 0.010));
	vec3 bed = texture(water_tex, bed_uv).rgb;
	vec3 flow = texture(water_tex, flow_uv).rgb;
	vec3 water = mix(bed, flow, 0.48);
	water = mix(water * vec3(1.25, 1.30, 1.19) + vec3(0.033, 0.029, 0.021), water * vec3(0.71, 0.82, 0.91), depth);
	float lap = (1.0 - smoothstep(0.2, 1.0, abs(d - 2.6 - sin(p.y * 0.102 - t * 1.3) * 1.6)))
		* smoothstep(0.48, 0.94, sin(p.y * 0.171 - t * 1.0));
	water += lap * vec3(0.049, 0.078, 0.072);
	if (rainy) {
		vec2 surface = p / 12.0;
		float drop = seed(floor(surface));
		vec2 center = vec2(0.50) + vec2(drop - 0.5, seed(floor(surface) + 2.1) - 0.5) * 0.39;
		float phase = fract(t * 0.93 + drop * 14.0);
		float ripple = (1.0 - smoothstep(0.012, 0.051, abs(length(fract(surface) - center) - phase * 0.31)))
			* (1.0 - phase) * smoothstep(0.55, 0.87, drop);
		water = water * vec3(0.80, 0.90, 0.98) + ripple * vec3(0.082, 0.115, 0.134);
	}
	COLOR = vec4(mix(silt, water, waterline), fade_in);
}
