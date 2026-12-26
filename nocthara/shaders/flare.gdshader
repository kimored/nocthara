shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
instance uniform vec4 col : source_color = vec4(.7, .5, 1.0, 1.0);
instance uniform float prog = 0.0;
global uniform float fx_gain;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; vec2 q = abs(p); float r = length(p);
	float s1 = pow(max(0.0, 1.0 - q.x), 3.0) * smoothstep(.07 * (1.0 - q.x), 0.0, q.y); float s2 = pow(max(0.0, 1.0 - q.y), 3.0) * smoothstep(.07 * (1.0 - q.y), 0.0, q.x) * .7;
	float a = (s1 + s2 + pow(max(0.0, 1.0 - r), 6.0) * .55) * pow(1.0 - prog, 1.5);
	ALBEDO = (col.rgb * 2.7 + vec3(1.0,.75,1.0) * smoothstep(.35,1.05,a)*2.8) * max(.42,fx_gain); ALPHA = clamp(a, 0.0, 1.0) * col.a;
}
