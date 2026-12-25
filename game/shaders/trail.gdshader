shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(.5, .22, 1.0, 1.0);
uniform float power = 1.0;
global uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 1.4 - TIME * 1.5, UV.y * .6)).g; float f = pow(1.0 - UV.x, 1.3);
	float a = f * (pow(UV.y, 2.2) * 1.0 + .10 + smoothstep(.5, .8, n) * .35 * UV.y); float core = pow(UV.y, 10.0) * f * f;
	float inner = mix(.12, 1.0, pow(UV.x, .55)) + (n - .5) * .16; float b = smoothstep(inner - .02, inner + .02, UV.y); float w = smoothstep(inner + .02, inner + .06, UV.y - .42 * (1.0 - UV.x)); // mezzaluna che si assottiglia
	float al = b * (.55 + .4 * w) * (1.0 - UV.x * UV.x); ALBEDO = (mix(col.rgb * .75, mix(col.rgb, vec3(1.0), .72) * 1.35, w)) * al * power; ALPHA = al * .85;
}
