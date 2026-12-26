shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Indicatore a terra: shape 0 cerchio, 1 cono, 2 linea, 3 anello. UV 0..1 sul quadrato.
instance uniform vec4 col : source_color = vec4(1.0, .12, .05, 1.0);
instance uniform float prog = 0.0;
instance uniform float shape = 0.0;
instance uniform float arc = 1.0;
instance uniform float inner = 0.0;
global uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = 0.0; float e; float q;
	if (shape > 1.5 && shape < 2.5) { e = min(1.0 - abs(p.x), 1.0 - abs(p.y)); q = (p.y + 1.0) * .5; a = step(0.0, e); e *= .5; }
	else { e = 1.0 - r; q = r; a = step(0.0, e);
		if (shape > .5 && shape < 1.5) { float an = abs(atan(p.x, p.y)); a *= step(an, arc); e = min(e, (arc - an) * r); }
		if (shape > 2.5) { a *= step(inner, r); e = min(e, r - inner); q = (r - inner) / (1.0 - inner); } }
	float n = texture(noise_tex, UV * 1.6 + TIME * .05).g; float sg = 1.0; // settori staccati, come piastre incise
	if (shape < 1.5) { float an = atan(p.x, p.y); float m = shape > .5 ? arc * 2.0 : 6.28318; float cnt = max(3.0, floor(m / .42)); float s = fract((an + m * .5) / m * cnt); float g = .035 * cnt / m / max(r, .12) * .35; sg = smoothstep(g * .5, g, s) * smoothstep(g * .5, g, 1.0 - s); }
	else if (shape > 2.5) { float s = fract(atan(p.x, p.y) / 6.28318 * 16.0); sg = smoothstep(.02, .04, s) * smoothstep(.02, .04, 1.0 - s); }
	else { float s = fract(q * 6.0); sg = smoothstep(.02, .04, s) * smoothstep(.02, .04, 1.0 - s); }
	float bandd = step(.5, fract(q * 3.0 - .1));
	float fill = smoothstep(prog + .01, prog - .03, q); float edge = smoothstep(.05, .0, e);
	float front = smoothstep(.05, 0.0, abs(q - prog));
	edge = step(e, .045); front = step(abs(q - prog), .022); fill = step(q, prog); float core = step(e, .022);
	ALBEDO = mix(col.rgb * vec3(.55, .35, .4), col.rgb * 1.5, clamp(fill * .55 + edge + front, 0.0, 1.0)) + vec3(1.0, .75, .6) * (core * .8 + front * .9); ALPHA = a * col.a * clamp(.16 + fill * (.20 + .10 * bandd + .10 * step(.5, n)) + edge * .75 + front * .7, 0.0, 1.0) * mix(.15, 1.0, max(sg, core));
}
