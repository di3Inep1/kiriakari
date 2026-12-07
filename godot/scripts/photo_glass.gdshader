shader_type canvas_item;

uniform float cleared = 0.0;

void fragment() {
	// Reveal the roof before the small date at the far right of the pane.
	float edge = 1.16 - 1.32 * cleared - 0.11 * sin(3.14159 * UV.y);
	float wet = 1.0 - smoothstep(edge - 0.04, edge + 0.04, 1.0-UV.x);
	vec2 p = UV + vec2(sin(UV.x * 330.0 + sin(UV.y * 12.0)) * 0.004, 0.0);
	vec3 haze = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			haze += texture(TEXTURE, p + vec2(float(i)*0.006,float(j)*0.012)).rgb / 9.0;
		}
	}
	haze = mix(haze,vec3(0.47,0.52,0.59),0.42);
	COLOR.rgb = mix(COLOR.rgb,haze,wet);
}
