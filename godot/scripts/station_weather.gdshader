shader_type canvas_item;
render_mode unshaded;
uniform int surface = 0;
uniform bool still = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453);
}

void fragment() {
	float t = still ? 1.6 : TIME;
	vec4 ink;
	if (surface == 0) {
		vec2 p = UV*vec2(896.,221.);
		vec2 id = floor(p/vec2(67.,30.));
		float seed = hash(id);
		vec2 local = fract(p/vec2(67.,30.))-.5+(vec2(seed, hash(id+.8))-.5)*.45;
		float pool = 1.-smoothstep(.11,.34,length(local*vec2(1.,1.55)));
		float phase = fract(t*.7+seed*21.);
		float ring = 1.-smoothstep(.016,.055,abs(length(local*vec2(1.,1.55))-.24*phase));
		float edge = smoothstep(0.,8.,min(min(p.x,896.-p.x),min(p.y,221.-p.y)));
		ink = vec4(.55,.65,.77,edge*pool*(.07+.19*ring*(1.-phase)));
	} else if (surface == 1) {
		float col = floor(UV.x*9.);
		float streak = (1.-smoothstep(.05,.25,abs(fract(UV.x*9.)-.5)))
			* pow(fract(UV.y*.6-t*.38+hash(vec2(col,3.))),9.);
		ink = vec4(.72,.80,.89,streak*.48);
	} else if (surface == 2) {
		float dust = hash(floor(UV*vec2(32.,29.)));
		ink = vec4(vec3(.11,.15,.18)+.029*dust,.85);
	} else {
		float drip = (1.-smoothstep(.01,.035,abs(UV.x-.52))) *
			(1.-smoothstep(.006,.065,abs(UV.y-fract(t*.8)*1.75+.4)));
		float wet = smoothstep(.57,.86,UV.y)*(1.-smoothstep(.14,.48,abs(UV.x-.52)));
		ink = vec4(.18,.23,.26,wet*.24+drip*.45);
	}
	COLOR = ink;
}
