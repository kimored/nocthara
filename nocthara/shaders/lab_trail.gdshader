shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(.59,.12,1.,1.);
uniform float power=1.;
void fragment() {
	float f=pow(1.0-UV.x,1.6);
	float d=abs(UV.y-.82);
	float halo=exp(-d*d/.075);
	float core=1.0-smoothstep(.04,.13,d);
	vec3 hue=col.rgb/max(.12,max(col.r,max(col.g,col.b)));
	ALBEDO=(hue*2.5+mix(hue,vec3(1.,.8,1.),.8)*core*3.0)*power;
	ALPHA=clamp((halo*.42+core*.75)*f,0.,.9);
}
