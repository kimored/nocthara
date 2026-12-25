shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Mezzaluna disegnata: filo bianco, corpo pieno, coda che si sfrangia in lingue; campiture nette, contorno d'ombra
instance uniform vec4 col : source_color = vec4(.55, .25, 1.0, 1.0);
instance uniform float prog = 0.0;
global uniform float fx_gain;
global uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	float u = UV.x; float v = UV.y; float head = min(1.0, prog * 2.6 + .12); float tail = smoothstep(.30, 1.0, prog);
	float n = texture(noise_tex, vec2(u * .9 - prog * .5, v * .10)).g; float n2 = texture(noise_tex, vec2(u * .5 - prog * .3 + .4, v * .34)).r; float aa = max(fwidth(v), .004) * 1.4;
	float along = clamp(u / head, 0.0, 1.0); float th = pow(along, .75) * smoothstep(1.0, .90, along) * 1.05 * (1.0 - tail * tail);
	float inner = 1.0 - th * (.80 + .35 * n) - (n2 - .5) * .22 * (1.0 - along); // bordo interno
	float a = smoothstep(inner - aa, inner + aa, v) * step(u, head) * step(tail * .9, along + (n - .5) * .5);
	float b = smoothstep(inner - aa, inner + aa, v - .10 - .10 * n); float c = smoothstep(inner - aa, inner + aa, v - .50 * th - .05); float w = smoothstep(inner - aa, inner + aa, v - .78 * th - .03) * smoothstep(1.0, 1.0 - aa * 2.0, v);
	float cut = smoothstep(.56, .58, texture(noise_tex, vec2(u * .55 - prog * .8, v * 1.1)).b) * step(v, 1.0 - th * .35) * smoothstep(.12, .6, prog + (1.0 - along) * .6); a *= 1.0 - cut;
	vec3 dk = col.rgb * col.rgb * .10; vec3 k = mix(dk, col.rgb * 1.15, b); k = mix(k, mix(col.rgb, vec3(1.0), .30) * 1.35, c); k = mix(k, vec3(1.0, .97, 1.0) * 1.25, w);
	float al = a * mix(.72, .94, b) * col.a; ALBEDO = k * al * mix(1.0, fx_gain, .5); ALPHA = al * mix(1.0, .8, w);
}
