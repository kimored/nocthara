shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// Guscio rovesciato: spessore in pixel, che cala con la distanza e segue la risoluzione
#include "smear.gdshaderinc"
global uniform sampler2D noise_tex : repeat_enable;
global uniform float ink_px; // spessore a 1080p
uniform vec4 col : source_color = vec4(.055, .025, .10, 1.0);
uniform float world_max = .0075; // mai più spesso di così sul modello (metri)
uniform float mul = 1.0;
uniform float back = .045;
uniform float brush = 0.0; // 0 linea uniforme, 1 pennello: lo spessore respira lungo il contorno
instance uniform vec4 flash : source_color, instance_index(0) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 aura : source_color, instance_index(1) = vec4(0.0);
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float ghost : instance_index(3) = 0.0;
instance uniform vec3 smear : instance_index(5) = vec3(0.0);
varying vec3 op;
void vertex() {
	op = VERTEX; VERTEX = smear_v(VERTEX, NORMAL, smear);
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec2 n = (PROJECTION_MATRIX * vec4(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), 0.0)).xy * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float l = length(n); float th = mix(1.0, .62 + .80 * smoothstep(-.6, 1.0, sin(op.x * 23.0 + op.z * 31.0) * .5 + sin(op.y * 37.0 - op.x * 11.0 + 1.7) * .5), brush) * COLOR.r; float px = ink_px * mul * th / 1080.0 * 2.0; float mx = world_max * mul * th * PROJECTION_MATRIX[1][1] / max(p.w, .01) * 1.0;
	p.xy += n / max(l, .0001) * min(px, mx) * p.w * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * step(.0001, l);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz += normalize(v.xyz) * mix(back, max(back, .030), smoothstep(6.5, 12.0, -v.z)); vec4 pb = PROJECTION_MATRIX * v; p.z = pb.z / pb.w * p.w; // arretrato: segna le sagome, non sporca le pieghe
	POSITION = p;
}
void fragment() {
	if (ghost > .3 || op.y < -ghost * 1.4) discard; // chi svanisce verso il basso perde li' anche il contorno
	if (dissolve > 0.001) { float n = texture(noise_tex, op.xy * .9 + op.z * .7).g * .7 + texture(noise_tex, op.zy * 2.3).b * .3; if (smoothstep(.25, .75, n) < dissolve + .03) discard; }
	ALBEDO = mix(col.rgb, aura.rgb * 1.6, step(.02, aura.a) * .75);
}
