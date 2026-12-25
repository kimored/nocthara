shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Globo di vita: goccia luminosa che pulsa, sempre rivolta alla camera
uniform vec4 col : source_color = vec4(1.0, .12, .2, 1.0);
global uniform sampler2D noise_tex : repeat_enable;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float b = .46 + .03 * sin(TIME * 5.0);
	float s = texture(noise_tex, p * .35 + vec2(0.0, TIME * .25)).g; float z = sqrt(max(0.0, 1.0 - r * r / (b * b)));
	float in_ = smoothstep(b, b - .06, r); float halo = pow(max(0.0, 1.0 - r), 3.0) * .7;
	vec3 c = mix(col.rgb * .25, col.rgb * 1.8, clamp(s * 1.3 - z * .35, 0.0, 1.0)); c += pow(max(0.0, 1.0 - length(p - vec2(-.15, -.18)) * 4.0), 2.0) * 1.2; c += col.rgb * smoothstep(.55, 1.0, r / b) * in_;
	ALBEDO = mix(col.rgb * 1.6, c, in_); ALPHA = clamp(in_ + halo, 0.0, 1.0);
}
