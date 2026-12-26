shader_type spatial;
render_mode cull_back;
// Cel shading: ogni luce della scena è riletta a gradini, con bordo di controluce del suo stesso colore
#include "smear.gdshaderinc"
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D t_emi : source_color, hint_default_black, filter_linear_mipmap;
global uniform sampler2D noise_tex : repeat_enable;
uniform float bright = 1.0;
uniform float emi_mul = 2.4;
uniform vec4 emi_col : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float bands : hint_range(2, 4, 1) = 3.0;
uniform float edge = .10; // morbidezza del gradino
uniform float detail = .45; // quanto pesa il rilievo sui gradini
uniform vec4 shade : source_color = vec4(.30, .22, .52, 1.0); // tinta delle ombre
uniform float fill = .42;
uniform float rim_str = .9;
uniform float spec_str = .8;
uniform vec4 blade : source_color = vec4(0.0);
uniform float ink = 0.0; // contorno economico quando il guscio è spento
instance uniform vec4 flash : source_color, instance_index(0) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 aura : source_color, instance_index(1) = vec4(0.0);
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float ghost : instance_index(3) = 0.0;
instance uniform vec4 tint : source_color, instance_index(4) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec3 smear : instance_index(5) = vec3(0.0);
varying vec3 op;
varying vec4 mt; // ruvidità, metallo, ao, fresnel
void vertex() { op = VERTEX; VERTEX = smear_v(VERTEX, NORMAL, smear); }
float bayer(vec2 p) { ivec2 i = ivec2(mod(p, 4.0)); int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}; return (float(m[i.x + i.y * 4]) + .5) / 16.0; }
float ramp(float x) { float q = clamp(x, 0.0, .999) * bands; float f = fract(q); return (floor(q) + smoothstep(.5 - edge, .5 + edge, f)) / bands; }
void fragment() {
	vec3 orm = texture(t_orm, UV).rgb;
	vec3 c = texture(t_col, UV).rgb * bright;
	c = mix(c, (c * 1.6 + .04) * tint.rgb, tint.a);
	vec3 nm = texture(t_nrm, UV).rgb; vec2 nx = (nm.xy * 2.0 - 1.0) * detail;
	NORMAL = normalize(TANGENT * nx.x + BINORMAL * nx.y + NORMAL * sqrt(max(.05, 1.0 - dot(nx, nx))));
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); mt = vec4(orm.g, orm.b, orm.r, f);
	ALBEDO = c * mix(1.0, smoothstep(.78, .60, f), ink); AO = mix(1.0, orm.r, .6); ROUGHNESS = 1.0; SPECULAR = 0.0; METALLIC = 0.0;
	vec3 em = texture(t_emi, UV).rgb; em = mix(em, emi_col.rgb * max(em.r, max(em.g, em.b)), emi_col.a); vec3 e = em * emi_mul;
	// luce di lettura solidale alla camera: tiene leggibili i volumi anche nel buio
	float k = ramp(dot(NORMAL, normalize(vec3(-.5, .75, .5))) * .6 + .45); e += c * mix(shade.rgb, vec3(1.0, .97, .92), k) * fill * mix(.55, 1.0, orm.r);
	if (blade.a > 0.0) { float z = smoothstep(.06, .16, op.z); float n = texture(noise_tex, vec2(op.x * 3.0, op.z * 1.5 - TIME * .9)).g; e += blade.rgb * blade.a * z * (smoothstep(.35, .8, f) * 1.6 + smoothstep(.52, .70, n) * .9 + .12); }
	e += aura.rgb * aura.a * (smoothstep(.55, .75, f) * 1.6 + .05);
	e = mix(e, flash.rgb * (.55 + .7 * smoothstep(.3, .6, f) + .5 * c), flash.a * .85);
	if (dissolve > 0.001) {
		float n = texture(noise_tex, op.xy * .9 + op.z * .7).g * .7 + texture(noise_tex, op.zy * 2.3).b * .3; n = smoothstep(.25, .75, n);
		if (n < dissolve) discard;
		float q = n - dissolve; e += vec3(.50, .14, 1.0) * 3.0 * step(q, .08) + vec3(1.0, .85, 1.0) * 2.0 * step(q, .028);
	}
	if (ghost > 0.0) { if (bayer(FRAGCOORD.xy) < ghost - step(.6, f) * .5) discard; e += vec3(.45, .35, .9) * step(.62, f) * ghost; }
	EMISSION = e;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float a = ATTENUATION; float d; float r;
	if (LIGHT_IS_DIRECTIONAL) { float s = smoothstep(.38, .62, a); d = ramp(nl * .55 + .45) * mix(.35, 1.0, s); r = s; }
	else { d = ramp(nl * .6 + .42) * a; r = a; }
	vec3 lc = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += mix(shade.rgb * .5, vec3(1.0), d / max(a, .001) > .34 ? 1.0 : .55) * d * lc;
	float h = pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), mix(120.0, 10.0, mt.x)); float sp = smoothstep(.42, .52, h) * (1.0 - mt.x * .8) * (.25 + mt.y * 1.1);
	float rm = smoothstep(.60, .70, mt.w) * smoothstep(-.25, .15, nl) * mt.z;
	SPECULAR_LIGHT += (sp * spec_str + rm * rim_str * .55) * r * lc;
}
