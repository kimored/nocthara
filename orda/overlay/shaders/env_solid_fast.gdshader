shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_emi : source_color, hint_default_black, filter_linear_mipmap;
global uniform sampler2D noise_tex : repeat_enable;
global uniform vec3 player_pos;
global uniform float occl_on;
uniform float bright = 1.0;
uniform vec4 deep : source_color = vec4(.42, .10, .95, 1.0);
uniform float emi_mul = 1.7;
uniform float occlude = 1.0;
uniform float moss = 0.0;
uniform vec3 moss_col : source_color = vec3(.10, .16, .07);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 orm = texture(t_orm, UV).rgb; vec3 c = texture(t_col, UV).rgb * bright;
	vec3 grain = texture(noise_tex, wp.xz * .13 + wp.y * .09).rgb; float n = grain.r;
	c *= .82 + .36 * n;
	float low = smoothstep(1.6, 0.0, abs(wp.y) + (n - .5) * 2.0);
	c = mix(c, c * vec3(.55, .55, .6), low * .55);
	float mm = moss * smoothstep(.52, .70, grain.g + low * .15);
	c = mix(c, moss_col * (.5 + n), mm);
	ALBEDO = c; AO = orm.r; AO_LIGHT_AFFECT = .5; ROUGHNESS = clamp(mix(orm.g, orm.g * .6, low * .5) + mm * .2, .1, .93); METALLIC = orm.b * (1.0 - mm);
	NORMAL_MAP = texture(t_nrm, UV).rgb; EMISSION = texture(t_emi, UV).rgb * emi_mul + c * vec3(.30, .26, .46) * .16 * orm.r;
}
