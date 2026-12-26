shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float halo = pow(max(0.0, 1.0-d), 2.0);
	float core = 1.0-smoothstep(.12,.32,d);
	ALBEDO = vec3(.56,.018,1.0)*2.2 + vec3(.92,.30,1.0)*core*2.5;
	ALPHA = clamp(halo*.60+core*.88,0.0,1.0);
}
