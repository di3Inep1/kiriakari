shader_type canvas_item;
render_mode unshaded;

uniform float memory : hint_range(0.0, 1.0) = 0.0;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float arrival : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;

float grain(vec2 uv) {
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float motion = 1.0 - calm;
	float edge = smoothstep(.28, .73, length((uv - vec2(.5, .49)) * vec2(1.05, .8)));
	float top = 1.0 - smoothstep(.0, .17, uv.y);
	float bottom = smoothstep(.68, .99, uv.y);
	float drift = (sin(uv.y * 23.0 + uv.x * 4.0 + TIME * .32) * .5 + .5) * motion;
	float dust = grain(floor(uv * vec2(242.0, 463.0)) + floor(TIME * 8.0)) * motion;
	vec3 color = mix(vec3(.025, .055, .072), vec3(.18, .123, .066), memory * .63);
	color = mix(color, vec3(.71, .57, .34), drift * memory * .24 + reveal * motion * .34);
	float alpha = edge * mix(.22, .34, memory) + top * .44 + bottom * .49;
	alpha += memory * (dust * .023 + drift * .047) + reveal * motion * .10;
	COLOR = vec4(mix(color, vec3(.024, .046, .056), arrival), mix(clamp(alpha, 0.0, .76), .9, arrival));
}
