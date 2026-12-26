shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D t_col : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
global uniform sampler2D noise_tex : repeat_enable;
uniform float tile = 6.4;
uniform float wet = .4;
uniform float dirt_amt = .7;
uniform float bright = 1.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0,0.0,0.0);
	BINORMAL = vec3(0.0,0.0,-1.0);
}
void fragment() {
	vec2 uv = wp.xz / tile;
	vec3 c = texture(t_col, uv).rgb * bright;
	vec3 orm = texture(t_orm, uv).rgb;
	vec3 n = texture(noise_tex, wp.xz * .075).rgb;
	float dirt = smoothstep(.44,.77,n.r) * dirt_amt;
	float puddle = smoothstep(1.0-wet,1.08-wet,n.g);
	ALBEDO = mix(c*(.78+.38*n.b),c*.52+vec3(.025,.025,.032),dirt*.5+puddle*.35);
	ROUGHNESS = mix(clamp(orm.g,.28,.96),.3,puddle);
	METALLIC = orm.b*(1.0-puddle);
	AO = mix(orm.r,1.0,.4);
	NORMAL_MAP = texture(t_nrm,uv).rgb;
	NORMAL_MAP_DEPTH = .5;
}

// Mobile arena: keep normal maps, shadows, roughness, metallic and every light.
// Replace the costly microfacet distribution/visibility with a stepped exponent
// approximation using multiply-only powers and a roughness blend.
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 lc = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += nl * lc;
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float h2 = h * h;
	float h4 = h2 * h2;
	float h8 = h4 * h4;
	float h16 = h8 * h8;
	float h32 = h16 * h16;
	float r = clamp(ROUGHNESS, 0.1, 0.95);
	float lobe = mix(h32, h4, r * r);
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	SPECULAR_LIGHT += f0 * lobe * (1.0 - 0.65 * r) * nl * lc * SPECULAR_AMOUNT;
}
