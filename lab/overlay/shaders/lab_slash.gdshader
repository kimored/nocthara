shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform vec4 col : source_color = vec4(.55,.25,1.0,1.0);
instance uniform float prog = 0.0;
global uniform float fx_gain;
void fragment() {
	float u=UV.x;
	float v=UV.y;
	float head=min(1.06,prog*3.4+.12);
	float tail=max(0.0,(prog-.28)*.99);
	float window=smoothstep(tail-.05,tail+.10,u)*(1.0-smoothstep(head-.065,head,u));
	float shape=sin(3.14159*clamp(u,.02,.98));
	float d=abs(v-(.76-.12*shape));
	float halo=exp(-d*d/(.055+.027*shape));
	float core=1.0-smoothstep(.035,.12,d);
	float fade=window*(1.0-smoothstep(.64,1.0,prog));
	vec3 hue=col.rgb/max(.12,max(col.r,max(col.g,col.b)));
	ALBEDO=(hue*2.7+mix(hue,vec3(1.0,.82,1.0),.78)*core*2.8)*max(.42,fx_gain);
	ALPHA=clamp((halo*.42+core*.72)*fade*col.a,0.0,1.0);
}
