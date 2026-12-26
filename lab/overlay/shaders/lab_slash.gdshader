shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform vec4 col : source_color = vec4(.55,.25,1.0,1.0);
instance uniform float prog = 0.0;
instance uniform float lab_kind = 0.0;
global uniform float fx_gain;
void fragment() {
	float u=UV.x;
	float v=UV.y;
	float head=min(1.06,prog*3.4+.12);
	float tail=max(0.0,(prog-.28)*.99);
	float window=smoothstep(tail-.05,tail+.10,u)*(1.0-smoothstep(head-.065,head,u));
	float shape=sin(3.14159*clamp(u,.02,.98));
	float kat=step(.5,lab_kind)*(1.0-step(1.5,lab_kind));
	float fal=step(1.5,lab_kind);
	float pos=.79-.10*shape;
	float d=abs(v-pos);
	float halo=exp(-d*d/(.045+.023*shape-.024*kat));
	float core=1.0-smoothstep(.024,.088-.029*kat,d);
	float crackle=fal*(1.0-smoothstep(.018,.06,abs(v-pos+.16+sin(u*78.0+floor(prog*9.0)*2.1)*.075)));
	crackle*=smoothstep(.2,.8,sin(u*33.0+prog*12.0)*.5+.5);
	float fade=window*(1.0-smoothstep(.58,1.0,prog));
	vec3 hue=col.rgb/max(.12,max(col.r,max(col.g,col.b)));
	ALBEDO=(hue*2.35+mix(hue,vec3(1.0,.62,1.0),.55)*core*2.55+vec3(.82,.25,1.0)*crackle*1.6)*max(.42,fx_gain);
	ALPHA=clamp((halo*.39+core*.70+crackle*.42)*fade*col.a,0.0,1.0);
}
