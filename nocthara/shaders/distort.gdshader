shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
// Distorsione dello spazio: anello che rifrange lo schermo (solo PC, effetti alti)
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
instance uniform float prog = 0.0;
instance uniform float amt = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float w = mix(.45, .18, prog); float R = mix(.12, 1.0 - w * .5, prog);
	float a = smoothstep(w, 0.0, abs(r - R)) * (1.0 - prog) * smoothstep(1.0, .9, r); if (a < .01) discard;
	vec2 o = p / max(r, .001) * a * .035 * amt; vec3 c = vec3(texture(scr, SCREEN_UV - o * 1.12).r, texture(scr, SCREEN_UV - o).g, texture(scr, SCREEN_UV - o * .88).b);
	ALBEDO = c; ALPHA = smoothstep(0.0, .55, a) * .8;
}
