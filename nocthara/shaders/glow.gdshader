shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Superfici magiche generiche: mode 0 anello d'urto, 1 fascio verticale, 2 vortice a terra, 3 sfera fresnel, 4 portale, 5 cicatrice a terra, 6 bagliore d'impatto, 7 runa
instance uniform vec4 col : source_color = vec4(.5, .2, 1.0, 1.0);
instance uniform float prog = 0.0;
instance uniform float mode = 0.0;
global uniform float fx_gain;
global uniform sampler2D noise_tex : repeat_enable;
varying float sz;
void vertex() { sz = length(MODEL_MATRIX[0].xyz); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float an = atan(p.y, p.x) / 6.2831; float a = 0.0;
	if (mode < .5) { float w = mix(.15, .04, prog) * clamp(2.6 / max(sz, .1), .3, 1.0); float R = 1.0 - w * .5; float q = abs(r - R * mix(.25, 1.0, sqrt(prog))); float nn = texture(noise_tex, vec2(an * 3.0, r * .3)).g; float ww = w * .55 * (1.0 - prog * .8) * (.35 + nn * 1.1); a = smoothstep(ww, ww * .75, q) * .75 + smoothstep(ww * .4, ww * .25, q) * .7; a *= step(prog * 1.1 - .25, nn) * (1.0 - prog * prog); }
	else if (mode < 1.5) { float x = abs(p.x); float s = texture(noise_tex, vec2(UV.x * .6, UV.y * .4 + TIME * .5)).g; a = (smoothstep(.62, .56, x + (s - .5) * .5) * .30 + smoothstep(.30, .25, x + (s - .5) * .3) * .55 + smoothstep(.10, .07, x) * .9) * smoothstep(0.0, .5, UV.y) * (.55 + s * .9) * (1.0 - prog); }
	else if (mode < 2.5) { float s = texture(noise_tex, vec2(an * 2.0 + TIME * .12 + r * .5, r * .7 - TIME * .15)).g; float s2 = texture(noise_tex, vec2(an * 4.0 - TIME * .2, r * 1.3)).r; a = smoothstep(1.0, .85, r) * (smoothstep(.42, .75, s) * .8 + smoothstep(.93, .97, r) * 1.5 + smoothstep(.55, .8, s2) * .4) * .42 * (1.0 - prog); }
	else if (mode < 3.5) { float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); a = (step(.35, f) * .35 + step(.62, f) * .6 + step(.55, texture(noise_tex, UV * 2.0 + TIME * .2).g) * .12) * (1.0 - prog); }
	else if (mode < 4.5) { float s = texture(noise_tex, vec2(an * 2.0 + r * 1.4 - TIME * .12, r * .8 + TIME * .25)).g; a = smoothstep(1.0, .8, r) * (.25 + smoothstep(.35, .8, s) * 1.3 + pow(r, 6.0)) * (1.0 - prog); }
	else if (mode < 5.5) { float s = texture(noise_tex, vec2(UV.x * .4, UV.y * 1.3 + col.r)).g; float x = abs(p.x + (s - .5) * .5); float w = (1.0 - abs(p.y)) * mix(.5, .12, prog); a = (smoothstep(w, 0.0, x) * .5 + smoothstep(w * .25, 0.0, x) * 1.3) * smoothstep(prog - .05, prog + .15, s * .9 + .1) * (1.0 - prog * .7); }
	else if (mode < 6.5) { vec2 q = abs(p); float s1 = pow(max(0.0, 1.0 - q.x), 3.0) * smoothstep(.09 * (1.0 - q.x), 0.0, q.y); float s2 = pow(max(0.0, 1.0 - q.y), 3.0) * smoothstep(.09 * (1.0 - q.y), 0.0, q.x); a = (s1 + s2 + pow(max(0.0, 1.0 - r), 5.0) * .8) * (1.0 - prog) * 1.1; }
	else { float d = 0.0; float g = an * 6.2831; float w = .018; d += smoothstep(w, 0.0, abs(r - .92)) + smoothstep(w, 0.0, abs(r - .72)) * .8 + smoothstep(w * .8, 0.0, abs(r - .34)); float k = fract((an + TIME * .03) * 24.0); d += step(.45, k) * step(k, .55) * step(.74, r) * step(r, .90) * .9; for (int i = 0; i < 3; i++) { float an2 = float(i) * 2.0944 + TIME * .25; vec2 nrm = vec2(cos(an2), sin(an2)); d += smoothstep(w, 0.0, abs(dot(p, nrm) - .36)) * step(r, .72) * .8; } a = clamp(d, 0.0, 1.3) * (1.0 - smoothstep(.55, 1.0, prog)) * smoothstep(0.0, .12, prog + .05) * .9; }
	ALBEDO = (col.rgb * 2.6 + vec3(1.0,.72,1.0) * smoothstep(.70,1.35,a) * 2.4) * max(.42,fx_gain); ALPHA = clamp(a, 0.0, 1.0) * col.a;
}
