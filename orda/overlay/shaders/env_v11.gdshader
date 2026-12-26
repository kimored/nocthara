shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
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
float bayer(vec2 p) { ivec2 i = ivec2(mod(p, 4.0)); int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}; return (float(m[i.x + i.y * 4]) + .5) / 16.0; }
void fragment() {
	float fade = 0.0;
	if (occlude * occl_on > .5) {
		vec3 pv = (VIEW_MATRIX * vec4(player_pos + vec3(0.0, 1.0, 0.0), 1.0)).xyz;
		float front = smoothstep(.5, 1.6, VERTEX.z - pv.z);
		vec2 d = VERTEX.xy / -VERTEX.z - pv.xy / -pv.z;
		fade = front * smoothstep(.155, .085, length(d * vec2(.85, 1.0))) * smoothstep(.15, .7, wp.y) * .92;
		if (bayer(FRAGCOORD.xy) < fade) discard;
	}
	vec3 orm = texture(t_orm, UV).rgb; vec3 c = texture(t_col, UV).rgb * bright;
	float n = texture(noise_tex, wp.xz * .13 + wp.y * .09).r;
	c *= .82 + .36 * n;
	float low = smoothstep(1.6, 0.0, abs(wp.y) + (n - .5) * 2.0);
	c = mix(c, c * vec3(.55, .55, .6), low * .55);
	float mm = moss * smoothstep(.52, .70, texture(noise_tex, wp.xz * .31 + wp.y * .27).g + low * .15);
	c = mix(c, moss_col * (.5 + n), mm);
	ALBEDO = c; AO = orm.r; AO_LIGHT_AFFECT = .5; ROUGHNESS = clamp(mix(orm.g, orm.g * .6, low * .5) + mm * .2, .1, .93); METALLIC = orm.b * (1.0 - mm);
	NORMAL_MAP = texture(t_nrm, UV).rgb; EMISSION = texture(t_emi, UV).rgb * emi_mul + c * vec3(.30, .26, .46) * .16 * orm.r;
	if (wp.y < -.2) { // strapiombo: si perde nel buio e in basso lo lambiscono fiamme disegnate
		float h = -wp.y; float k = smoothstep(.2, 3.2, h); ALBEDO *= 1.0 - k * .8; float q = wp.x + wp.z; float f = texture(noise_tex, vec2(q * .16, wp.y * .10 - TIME * .10)).r * .6 + texture(noise_tex, vec2(q * .42 + .3, wp.y * .2 - TIME * .22)).g * .4;
		float t = (h - 1.6) / 3.0 + (f - .5) * 1.5; EMISSION += deep.rgb * (smoothstep(.28, .32, t) * .07 + smoothstep(.56, .60, t) * .16 + smoothstep(.86, .90, t) * .34) + c * deep.rgb * k * .10;
	}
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
