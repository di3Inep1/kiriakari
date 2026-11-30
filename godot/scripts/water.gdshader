shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 grid_size;
uniform float calm : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 tile = UV * grid_size;
	float mask = texture(TEXTURE, UV).r;
	float motion = 1.0 - calm;
	float crest = sin(tile.y * 16.0 + sin(tile.x * 7.0 + TIME * .65) * .85 - TIME * 1.4);
	float light = sin(tile.x * 9.0 - tile.y * 3.5 - TIME * 1.1) * .5 + .5;
	float glint = smoothstep(.78, .98, crest) * smoothstep(.35, .95, light) * motion;
	COLOR = vec4(.32, .58, .67, (glint * .12 + mix(.012, .028, calm)) * mask);
}
