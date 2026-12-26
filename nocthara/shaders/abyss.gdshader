shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Abisso: nebbia a fasce dipinte con lingue di luce che salgono
global uniform sampler2D noise_tex : repeat_enable;
uniform vec4 col : source_color = vec4(.42, .10, .95, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = wp.xz * .045; vec2 w = vec2(texture(noise_tex, u + TIME * .008).r, texture(noise_tex, u * 1.3 - TIME * .010).g) - .5;
	float n = texture(noise_tex, u * 1.6 + w * .55 + vec2(0.0, TIME * .012)).r * .62 + texture(noise_tex, u * 4.0 + w * .9 - TIME * .02).g * .38;
	float a = smoothstep(.36, .40, n) * .16 + smoothstep(.47, .50, n) * .30 + smoothstep(.57, .595, n) * .65 + smoothstep(.66, .68, n) * 1.3;
	ALBEDO = vec3(.010, .006, .022) + col.rgb * a * .22 + vec3(.9, .55, 1.0) * smoothstep(.70, .715, n) * .22;
}
