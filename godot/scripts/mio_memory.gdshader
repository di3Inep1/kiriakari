shader_type canvas_item;
render_mode unshaded;

// Coordinates in the cord illustration, independent of viewport size or letterboxing.
uniform vec2 face_center = vec2(0.730, 0.269);
const vec2 FACE_RADIUS = vec2(0.092, 0.164);
uniform bool still = false;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 face_uv = (UV - face_center) / FACE_RADIUS;
	float face = 1.0 - smoothstep(0.68, 1.08, length(face_uv));
	vec3 art = texture(TEXTURE, UV).rgb;
	float t = still ? 0.8 : TIME;

	// Neighbouring bands drift out of register, with independently sized blocks.
	float row_height = 0.018;
	float row = floor((UV.y - face_center.y) / row_height);
	float cell_width = mix(0.011, 0.023, fract(row * 0.618 + 0.42));
	float band_y = (row + 0.5) * row_height / FACE_RADIUS.y;
	float bend = 0.013 * sin(band_y * 5.0 + t * 1.7);
	float shift = 0.011 * sin(row * 1.63 - t * 1.9);
	float col = floor((UV.x - face_center.x + bend + shift) / cell_width);
	vec2 tap = face_center + vec2((col + 0.5) * cell_width, (row + 0.5) * row_height);
	vec3 block = texture(TEXTURE, tap).rgb;
	block.r = mix(block.r, texture(TEXTURE, tap + vec2(0.006, 0.0)).r, 0.65);
	block.b = mix(block.b, texture(TEXTURE, tap - vec2(0.005, 0.0)).b, 0.65);
	block *= 1.0 + 0.10 * sin(col * 5.31 + row * 2.97);
	art = mix(art, block, face);

	// The room comes through around the apparition. The fingers and cord stay legible.
	float edge = smoothstep(0.32, 1.04, length((UV - vec2(0.55, 0.46)) / vec2(0.70, 0.76)));
	float gesture = 1.0 - smoothstep(0.38, 1.0, length((UV - vec2(0.35, 0.55)) / vec2(0.24, 0.32)));
	float opacity = max(mix(0.91, 0.35, edge), max(gesture * 0.97, face));
	COLOR = vec4(art, opacity) * tint;
}
