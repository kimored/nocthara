shader_type canvas_item;
render_mode unshaded;
uniform float hurt = 0.0;
uniform float stealth = 0.0;
uniform int cb = 0;
uniform float contrast = 1.0;
uniform float bright = 1.0;
uniform vec2 blur = vec2(0.0);
uniform float low = 0.0;
void fragment() {
	float v = length((UV - .5) * vec2(1.15,1.0));
	float vg = smoothstep(.40,.95,v);
	float red = clamp(hurt*vg*1.1 + low*vg*(.55+.25*sin(TIME*5.0)),0.0,.85);
	float shade = vg*.42;
	float shadow = stealth*(.25+vg*.18);
	vec3 col = mix(vec3(0.0),vec3(.18,.10,.34),shadow);
	col = mix(col,vec3(.55,0.0,.02),red);
	COLOR = vec4(col,clamp(shade+red+shadow,0.0,.9));
}
