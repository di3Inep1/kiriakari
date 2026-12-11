shader_type canvas_item;
render_mode unshaded;

uniform vec2 patch_size;
uniform float wind_phase = 0.0;
uniform float calm = 0.0;
uniform bool uphill = false;
// Woodland patches are thin on both ends and drift at different speeds.
uniform vec2 woodland = vec2(0.0, 1.0); // peak opacity, wind

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031,0.11369,0.13787));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(cell),grain(cell+vec2(1.0,0.0)),f.x),
		mix(grain(cell+vec2(0.0,1.0)),grain(cell+1.0),f.x),f.y);
}

void fragment() {
	vec2 pixel = floor(UV * patch_size);
	float t = TIME * (1.0 - calm) * 0.14 * woodland.y + wind_phase;
	vec2 flow = pixel / vec2(47.0,19.0) + vec2(-t,0.0);
	float bank = 0.58 * noise2(flow) + 0.29 * noise2(flow * 2.1) + 0.13 * noise2(flow * 4.3);
	float wisp = smoothstep(0.31,0.79,noise2(flow*vec2(0.66,1.9)+vec2(0.0,t*0.45)));
	if (woodland.x > 0.0) {
		float meander = 0.49 + (noise2(vec2(UV.x * 4.3 + t * 0.22, wind_phase)) - 0.5) * 0.42;
		float ribbon = 1.0 - smoothstep(0.03, 0.36, abs(UV.y - meander));
		float ends = smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.84, 1.0, UV.x));
		float gaps = smoothstep(0.30, 0.72, bank * 0.68 + wisp * 0.32);
		COLOR = vec4(mix(vec3(0.41,0.54,0.55), vec3(0.68,0.76,0.73), bank), woodland.x * ribbon * ends * gaps);
	} else {
		vec2 along = uphill ? vec2(1.0 - UV.y, UV.x) : UV;
		float rim = abs(2.0 * along.y - 1.0);
		float front = 0.04 + 0.28 * rim * rim + (0.51 - bank) * 0.33;
		float density = smoothstep(front, front + 0.29, along.x) * (1.0 - smoothstep(0.43,1.0,rim + (0.48-bank)*0.25));
		vec3 mist = mix(vec3(0.40,0.47,0.51), vec3(0.81,0.84,0.82), bank*0.72+wisp*0.28);
		float opacity = uphill ? 0.83 + 0.11 * wisp : 0.95 + 0.15 * bank;
		COLOR = vec4(mist, clamp(density * opacity, 0.0, 0.985));
	}
}
