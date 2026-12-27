shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float prog = 0.0;
instance uniform vec4 col : source_color = vec4(.72,.28,1.,1.);
global uniform float fx_gain;
void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float halo = (1.0-d)*(1.0-d);
	float core = 1.0 - smoothstep(.10,.34,d);
	float flicker = .89 + .11*sin(UV.x*31.0 + floor(prog*9.0)*3.1);
	ALBEDO = (col.rgb*1.85 + vec3(.90,.84,1.)*core*1.45)*max(.42,fx_gain);
	ALPHA = clamp((halo*.68+core*.8)*flicker*(1.0-prog*prog),0.,1.);
}
