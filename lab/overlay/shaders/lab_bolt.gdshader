shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float prog=0.0;
global uniform float fx_gain;
void fragment() {
	float d=abs(UV.y*2.0-1.0);
	float halo=pow(max(0.0,1.0-d),2.0);
	float core=1.0-smoothstep(.09,.26,d);
	float flicker=.78+.22*sin(UV.x*25.0+floor(prog*8.0)*3.1);
	ALBEDO=(vec3(.52,.018,1.)*2.8+vec3(.89,.46,1.)*core*2.4)*max(.42,fx_gain);
	ALPHA=clamp((halo*.68+core*.8)*flicker*(1.0-prog*prog),0.,1.);
}
