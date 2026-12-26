shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 c;
global uniform float fx_gain;
void vertex() { c = COLOR; }
void fragment() {
	float x = abs(UV.x - .5) * 2.0; float y = UV.y;
	float w = y > .74 ? (1.0 - y) / .26 * .75 : mix(.12, .32, y / .74); // lama e scia
	float blade = smoothstep(w, w * .55, x) * step(.74, y); float tail = smoothstep(w, 0.0, x) * smoothstep(0.0, .8, y) * step(y, .76);
	float edge = smoothstep(w * .3, w * .8, x) * blade;
	ALBEDO = (c.rgb * 3.0 * (tail * .8 + edge) + vec3(1.0, .95, 1.0) * 2.2 * edge * edge + c.rgb * .25 * blade) * mix(.6, 1.0, fx_gain); ALPHA = clamp(blade + tail * .35, 0.0, 1.0);
}
