shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform vec4 col : source_color = vec4(1.0, 0.42, 0.10, 1.0);
global uniform float fx_gain;

// Aura morbida con dissolvenza radiale attorno alle mani nude del Mago (zero scintille o bordi netti).
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float ang = atan(p.y, p.x);
	float pulse = 0.86 + 0.14 * sin(TIME * 4.2 + ang * 2.0 - r * 5.0);
	float wisp = 0.82 + 0.18 * sin(ang * 3.0 + TIME * 3.2) * (1.0 - r);
	// Dissolvenza gaussiana morbidissima dal centro fino a zero sul bordo
	float halo = exp(-r * r * 4.2) * pulse * wisp;
	float core = exp(-r * r * 14.0) * 0.75;
	vec3 c = col.rgb * (1.55 * halo) + mix(col.rgb, vec3(1.0), 0.72) * (1.85 * core);
	ALBEDO = c * max(0.55, fx_gain);
	ALPHA = clamp((halo * 0.78 + core * 0.55) * col.a, 0.0, 1.0);
}
