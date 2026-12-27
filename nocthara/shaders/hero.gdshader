shader_type spatial;
render_mode cull_back;
// Stile "inchiostro e luna": la texture contiene già masse a pennello e china; la luce aggiunge un'ombra netta, e un taglio di luna fisso rispetto alla camera stacca la figura dal buio
#include "smear.gdshaderinc"
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_emi : hint_default_black, filter_linear_mipmap; // R luce fissa (occhi, tatuaggio), G stelle che palpitano, B palpebre (dal bordo alto a quello basso)
global uniform sampler2D noise_tex : repeat_enable;
uniform bool ritratto = false;
uniform vec3 finitura = vec3(0.0); // tessuto, metallo, incarnato e capelli
uniform float emi_mul = 2.6;
uniform vec4 shade : source_color = vec4(.42, .36, .78, 1.0);
uniform vec4 moon : source_color = vec4(.70, .76, 1.0, 1.0);
uniform float moon_str = .62;
uniform float fill = .55; // quanto il disegno resta leggibile al buio
uniform float rim_str = .45;
uniform float ink = 0.0;
uniform float cap = 9.0; // tetto della luce ricevuta: le stoffe chiare non si bruciano sotto le fiaccole
instance uniform vec4 flash : source_color, instance_index(0) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 aura : source_color, instance_index(1) = vec4(0.0);
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float ghost : instance_index(3) = 0.0;
instance uniform vec4 tint : source_color, instance_index(4) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec3 smear : instance_index(5) = vec3(0.0);
instance uniform float blink : instance_index(6) = 0.0;
varying vec3 op;
varying float fr;
varying float lum;
varying vec3 hue;
void vertex() { op = VERTEX; VERTEX = smear_v(VERTEX, NORMAL, smear); }
float bayer(vec2 p) { ivec2 i = ivec2(mod(p, 4.0)); int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}; return (float(m[i.x + i.y * 4]) + .5) / 16.0; }
void fragment() {
	vec3 c = texture(t_col, UV).rgb;
	if (ritratto) {
		// Incisioni della tavola a china: recupero locale senza aloni chiari.
		vec3 low = texture(t_col, UV, 1.15).rgb;
		c = clamp(c + clamp((c-low)*.32, -c*.18, c*.20), vec3(0.0), vec3(1.0));
	}
	vec3 em = texture(t_emi, UV).rgb;
	if (blink > 0.0 && em.r > .16 && em.b > .06) { float v = (em.b - .15) / .85, b = blink * 1.15 - .05; if (v < b) { c = mix(vec3(.40, .185, .135), vec3(.012, .006, .02), step(b - .30, v)); em.r = 0.0; } }
	float far = smoothstep(6.5, 12.0, -VERTEX.z); // da lontano il disegno si semplifica: toni scuri sollevati, luce di luna piu' larga
	c = pow(c, vec3(mix(1.0, .80, far)));
	c = mix(c, (c * 1.5 + .02) * tint.rgb, tint.a);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); fr = f; lum = smoothstep(.012, .07, max(c.r, max(c.g, c.b)));
	ALBEDO = c * mix(1.0, smoothstep(.80, .64, f), ink); ROUGHNESS = 1.0; SPECULAR = 0.0; METALLIC = 0.0;
	float k = smoothstep(-.03, .03, dot(NORMAL, normalize(vec3(-.45, .70, .55))) + .12);
	vec3 e = ALBEDO * mix(shade.rgb, vec3(1.0, .98, .96), k) * fill * mix(1.0, 1.40, far);
	float mr = smoothstep(.60 - .16 * far, .64 - .14 * far, f) * smoothstep(.30 - .16 * far, .38 - .16 * far, dot(NORMAL.xy, normalize(vec2(-.62, .78)))); hue = c / max(max(c.r, max(c.g, c.b)), .04); e += mix(moon.rgb, hue * vec3(.80, .85, 1.1), .45) * (.24 + 1.5 * c) * mr * moon_str * mix(1.0, 1.35, far) * lum;
	e += (em.r + em.g * (.55 + .45 * sin(TIME * 2.6 + op.x * 61.0 + op.z * 47.0))) * c * emi_mul;
	if (ritratto) {
		// Due direzioni di trama ancorate all'UV, attenuate sotto il pixel.
		vec2 filo = vec2(UV.x + .46*UV.y, UV.y - .46*UV.x) * 295.0;
		vec2 fit = vec2(1.0) - smoothstep(vec2(.20), vec2(.50), fwidth(filo));
		vec2 trama = cos(filo*6.28318)*fit;
		float seta = (trama.x*.058 + trama.y*.026) * finitura.x;
		ALBEDO *= 1.0 + seta;
		e *= 1.0 + seta;
		float pelle = smoothstep(.015,.16,c.r-c.b)*finitura.z;
		float lama = smoothstep(.76,.97,dot(NORMAL,normalize(vec3(.58,.65,.49))));
		float riflesso = smoothstep(.46,.93,f)*smoothstep(.0,.68,NORMAL.x);
		float freddo = smoothstep(.07,.38,c.b)*finitura.y;
		e += vec3(.54,.65,1.0)*(lama*.24+riflesso*.19)*freddo;
		e += vec3(1.0,.38,.16)*pelle*(.045 + .13*riflesso);
		// Risposta satinata sui capelli, bordino freddo sul tessuto in ombra.
		float seta_luce = smoothstep(.25,.55,NORMAL.y)*(1.0-smoothstep(.57,.74,NORMAL.y));
		e += vec3(.25,.18,.51)*lum*(seta_luce*(finitura.z-pelle)*.095 + riflesso*.20);
	}
	e += aura.rgb * aura.a * (smoothstep(.55, .75, f) * 1.6 + .05);
	e = mix(e, flash.rgb * (.55 + .7 * smoothstep(.3, .6, f) + .5 * c), flash.a * .85);
	if (dissolve > 0.001) {
		float n = texture(noise_tex, op.xy * .9 + op.z * .7).g * .7 + texture(noise_tex, op.zy * 2.3).b * .3; n = smoothstep(.25, .75, n);
		if (n < dissolve) discard;
		float q = n - dissolve; e += vec3(.50, .14, 1.0) * 3.0 * step(q, .08) + vec3(1.0, .85, 1.0) * 2.0 * step(q, .028);
	}
	if (ghost < 0.0) { float g = -ghost * 2.1 * smoothstep(1.25, .15, op.y); if (bayer(FRAGCOORD.xy) < g) discard; e += c * .22 + vec3(.30, .55, .95) * step(.62, f) * -ghost; }
	if (ghost > 0.0) { if (bayer(FRAGCOORD.xy) < ghost - step(.6, f) * .5) discard; e += vec3(.45, .35, .9) * step(.62, f) * ghost; }
	EMISSION = e;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float a = ATTENUATION; float s = LIGHT_IS_DIRECTIONAL ? smoothstep(.38, .62, a) : a;
	float pen = ritratto ? .165 : .03;
	float d = mix(.30, 1.0, smoothstep(-pen, pen, nl)) * (LIGHT_IS_DIRECTIONAL ? mix(.45, 1.0, s) : a);
	vec3 lc = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += mix(shade.rgb, vec3(1.0), ritratto ? smoothstep(-pen,pen,nl) : step(.0,nl)) * d * lc * .85;
	DIFFUSE_LIGHT *= min(1.0, cap / max(max(DIFFUSE_LIGHT.r, max(DIFFUSE_LIGHT.g, DIFFUSE_LIGHT.b)), .001));
	SPECULAR_LIGHT += smoothstep(.70, .74, fr) * smoothstep(.0, .12, nl) * lum * rim_str * .42 * s * lc * mix(vec3(1.0), hue, .75);
}
