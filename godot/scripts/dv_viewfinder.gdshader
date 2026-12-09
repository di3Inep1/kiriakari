shader_type canvas_item;

// Handheld grain and drift for the dry-well viewfinder.
uniform float frame_time = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = frame_time;
	vec2 drift = vec2(sin(t * 1.7), sin(t * 2.1 + 0.3)) * 0.0025;
	vec2 p = (UV - 0.5) * 0.986 + 0.5 + drift;
	vec3 rgb = texture(TEXTURE, p).rgb;
	float noise = hash(floor(UV * vec2(380.0, 220.0)) + floor(t * 23.0));
	float scan = sin(UV.y * 480.0) * 0.004;
	rgb += (noise - 0.5) * 0.028 + scan;
	float vignette = smoothstep(0.28, 0.76, length(UV - 0.5));
	COLOR = vec4(rgb * (1.0 - vignette * 0.12), COLOR.a);
}
