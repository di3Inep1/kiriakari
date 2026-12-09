shader_type canvas_item;

uniform float approach : hint_range(0.0, 1.0) = 0.0;
// The delivered 1920 x 1080 CG's phone-screen quadrilateral center.
const vec2 PHONE_CENTER = vec2(0.421, 0.401);

void fragment() {
	vec2 center = mix(vec2(0.5), PHONE_CENTER, approach);
	vec2 sample_uv = center + (UV - vec2(0.5)) / mix(1.0, 3.0, approach);
	COLOR.rgb = texture(TEXTURE, sample_uv).rgb;
}
