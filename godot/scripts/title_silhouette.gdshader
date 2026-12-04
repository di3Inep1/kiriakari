shader_type canvas_item;

uniform bool child_mio_grade = false;
uniform float right_edge_fade = 0.0;

void fragment() {
	if (child_mio_grade) {
		vec3 original = COLOR.rgb;
		float lightness = dot(original, vec3(0.2126, 0.7152, 0.0722));
		float highlight = smoothstep(0.32, 0.87, lightness);
		float lantern_red = smoothstep(0.20, 0.42, original.r - original.g);
		vec3 grade = mix(vec3(0.80, 0.89, 1.03), vec3(0.78, 0.82, 0.89), highlight);
		COLOR.rgb = original * mix(grade, vec3(0.92), 0.62 * lantern_red);
	}
	if (right_edge_fade > 0.0) {
		COLOR.a *= 1.0 - smoothstep(1.0 - right_edge_fade, 1.0, UV.x);
	}
	COLOR.a *= 1.0 - smoothstep(0.73, 0.90, SCREEN_UV.y);
}
