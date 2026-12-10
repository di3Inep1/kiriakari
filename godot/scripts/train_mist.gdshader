shader_type canvas_item;
render_mode unshaded;
uniform float arrival = 0.0;
uniform float approach = 0.0;
uniform bool still = false;
uniform bool city_segment = false;
uniform float city_scroll = 0.0;
uniform sampler2D skyline : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 p = UV * vec2(576.0,288.0);
	float t = still ? 0.0 : TIME;
	float edge = smoothstep(0.0,12.0,min(p.x-31.0,545.0-p.x))
		* smoothstep(0.0,9.0,min(p.y-10.0,259.0-p.y));
	float pane = min(abs(abs(p.x-288.0)-96.0), abs(abs(p.x-288.0)-192.0));
	float glass = smoothstep(0.0,4.0,min(32.0-pane,19.0-abs(p.y-60.0)));
	float streak = pow(0.5+0.5*cos(p.x*0.018+t*3.0),32.0);
	float passing = glass * streak * 0.16 * (1.0-smoothstep(0.0,0.2,arrival)) * (1.0-0.96*approach);
	float dim = 0.58 * smoothstep(0.0,0.30,arrival) * (1.0-smoothstep(0.42,0.86,arrival));
	float floor_fog = smoothstep(92.0,188.0,p.y);
	float bend = sin(p.x*0.021+t*0.33)*1.4 + sin(p.x*0.048-t*0.21)*0.62;
	float wisps = 0.5+0.5*sin(p.y*0.125+bend+t*0.31+sin(p.y*0.072+p.x*0.016));
	wisps *= 0.65+0.35*sin(p.x*0.043-p.y*0.076+t*0.23);
	float veil = (0.03 + glass*0.09 + floor_fog*(0.042+0.085*wisps*wisps))
		* smoothstep(0.37,0.99,arrival) + glass*0.16*approach*(1.0-arrival);
	float station_light = 0.35 * exp(-length((p-vec2(307.0,55.0))*vec2(0.19,0.11)))
		* smoothstep(0.76,1.0,arrival);
	// Leave the overhead straps and the vertical window bars in the carriage art.
	float city_glass = city_segment ? 0.96 * glass * smoothstep(44.0, 50.0, p.y) * smoothstep(0.8, 2.3, pane) : 0.0;
	vec3 buildings = vec3(0.0);
	if (city_glass > 0.0) {
		vec2 outside = vec2(fract((p.x + city_scroll) / 675.0), clamp((p.y - 40.0) / 57.0 + 0.23, 0.0, 0.92));
		buildings = texture(skyline, outside).rgb;
	}
	float a = passing + station_light + dim + veil + city_glass;
	vec3 col = (passing+station_light)*vec3(1.0,0.76,0.43) + dim*vec3(0.035,0.052,0.14) + veil*vec3(0.78,0.85,0.93) + buildings*city_glass;
	COLOR = vec4(col/max(0.001,a),edge*a);
}
