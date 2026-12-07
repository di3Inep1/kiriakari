shader_type canvas_item;

varying vec2 map_point;

void vertex() {
	map_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float patch_seed(vec2 position) {
	return fract(sin(dot(position, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 patch = map_point / vec2(51.0, 39.0);
	vec2 cell = floor(patch);
	float seed = patch_seed(cell);
	vec2 offset = vec2(seed, patch_seed(cell + vec2(3.0, 5.0))) - 0.5;
	vec2 here = (fract(patch) - 0.5 - offset * 0.33) * vec2(1.0, 1.6);
	float sheen = (1.0 - smoothstep(0.13, 0.34, length(here))) * smoothstep(0.64, 0.95, seed);
	COLOR.rgb = COLOR.rgb * vec3(0.84, 0.86, 0.91) + sheen * vec3(0.028, 0.040, 0.057);
}
