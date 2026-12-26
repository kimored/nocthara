shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
// Immagine residua disegnata: corpo d'inchiostro trasparente, tratto luminoso sul contorno e sulle pieghe
instance uniform vec4 col : source_color = vec4(.45, .18, 1.0, 1.0);
instance uniform float prog = 0.0;
instance uniform float body = .6;
global uniform sampler2D noise_tex : repeat_enable;
global uniform vec3 player_pos;
varying vec3 op;
varying float near;
void vertex() { op = VERTEX; near = smoothstep(.45, 1.3, distance(NODE_POSITION_WORLD.xz, player_pos.xz)); VERTEX += NORMAL * .010; }
void fragment() {
	float n = smoothstep(.2, .8, texture(noise_tex, op.xy * .9 + vec2(op.z, -TIME * .25)).g * .7 + texture(noise_tex, op.zy * 2.3 + vec2(TIME * .08, -TIME * .4)).b * .3);
	float cutp = prog * 1.35 - .55; if (n < cutp) discard;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float line = smoothstep(.60, .68, f); float line2 = smoothstep(.76, .84, f); float e = step(n - cutp, .02) * step(.01, cutp);
	float lum = COLOR.r; float fold = smoothstep(.15, .55, lum); float k = (1.0 - prog) * (1.0 + prog * .6);
	vec3 c = col.rgb * (.10 + fold * .62) + mix(col.rgb, vec3(1.0), .25) * .95 * line + vec3(.9, .85, 1.0) * line2 * .45 + mix(col.rgb, vec3(1.0), .4) * e * .35;
	float q = k * col.a * mix(.25, 1.0, near); ALBEDO = c * q; ALPHA = clamp((body * .95 + line * .35) * q, 0.0, 1.0);
}
