shader_type canvas_item;

uniform sampler2D vestibule : source_color, filter_linear, repeat_disable;
uniform float opening : hint_range(0.0, 1.0) = 0.0;
uniform vec4 door_px;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// The near platform occludes the coach below the door sill.
	if (UV.y > (door_px.y + door_px.w + 2.0) * TEXTURE_PIXEL_SIZE.y) {
		discard;
	}
	vec2 at = (UV / TEXTURE_PIXEL_SIZE - door_px.xy) / door_px.zw;
	vec4 pixel = texture(TEXTURE, UV);
	if (opening > 0.0 && all(greaterThanEqual(at, vec2(0.0))) && all(lessThan(at, vec2(1.0)))) {
		float offset = opening * 0.49;
		if (abs(at.x - 0.5) <= offset) {
			pixel = texture(vestibule, at);
		} else {
			float shift = at.x < 0.5 ? offset : -offset;
			pixel = texture(TEXTURE, UV + vec2(shift * door_px.z * TEXTURE_PIXEL_SIZE.x, 0.0));
		}
	}
	COLOR = pixel * tint;
}
