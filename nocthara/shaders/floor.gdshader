shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_h : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2D noise_tex : repeat_enable;
uniform float tile = 6.4;
uniform float wet = .5;
uniform vec3 water : source_color = vec3(.02, .025, .03);
uniform vec3 dirt : source_color = vec3(.05, .042, .034);
uniform float dirt_amt = .5;
uniform float bright = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
void fragment() {
	vec2 uv = wp.xz / tile; float h = texture(t_h, uv).r;
	float n1 = texture(noise_tex, wp.xz * .037).r; float n2 = texture(noise_tex, wp.xz * .16 + .3).g;
	vec3 c = texture(t_col, uv).rgb * bright * (.80 + .40 * n1); vec3 orm = texture(t_orm, uv).rgb; vec3 nm = texture(t_nrm, uv).rgb;
	float d = smoothstep(.42, .72, n2 * .6 + n1 * .4 + (1.0 - h) * .28 - .06) * dirt_amt;
	c = mix(c, c * .45 + dirt * .5, d); float r = mix(orm.g, .95, d); nm = mix(nm, vec3(.5, .5, 1.0), d * .7);
	float w = smoothstep(1.0 - wet, 1.0 - wet + .10, texture(noise_tex, wp.xz * .055 + .5).r * .62 + texture(noise_tex, wp.xz * .21).g * .22 + (1.0 - h) * .28);
	vec2 rp = vec2(texture(noise_tex, wp.xz * .5 + TIME * .012).r, texture(noise_tex, wp.xz * .5 - TIME * .010).g) - .5;
	c = mix(c, c * .55 + water, w); r = mix(r, .22, w); nm = mix(nm, vec3(.5 + rp * .05, 1.0), w);
	r = mix(r, r * .7, smoothstep(.5, .8, n1) * .6);
	ALBEDO = c; ROUGHNESS = min(r, .93); METALLIC = orm.b * (1.0 - w); SPECULAR = mix(.4, .5, w); AO = mix(mix(orm.r, 1.0, .45), 1.0, w); AO_LIGHT_AFFECT = .5; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = .55;
}
