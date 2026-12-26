shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float prog = 0.0;
global uniform float fx_gain;

// Ghiaccio dipinto a mano in stile Hades (Demetra): cristalli affilati con contorno a china blu-notte e tagli bianchi.
float spike(vec2 p, float w, float h) {
	float y = clamp(p.y / h, 0.0, 1.0);
	float half_w = w * (y < 0.25 ? mix(0.65, 1.0, y / 0.25) : mix(1.0, 0.0, (y - 0.25) / 0.75));
	float inside_y = step(0.0, p.y) * step(p.y, h);
	return (1.0 - abs(p.x) / max(0.005, half_w)) * inside_y;
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float v = 1.0 - UV.y;
	// Crescita rapidissima all'impatto e rottura finale
	float grow = smoothstep(0.0, 0.14, prog);
	float fade = 1.0 - smoothstep(0.68, 1.0, prog);
	vec2 p = vec2(u, v / max(0.15, grow));
	// 3 schegge di cristallo sovrapposte (centrale alta + 2 laterali inclinate)
	float s0 = spike(p, 0.34, 0.96);
	vec2 p1 = vec2((p.x - 0.26) * 0.92 + p.y * 0.34, p.y * 0.92 - (p.x - 0.26) * 0.34);
	vec2 p2 = vec2((p.x + 0.26) * 0.92 - p.y * 0.34, p.y * 0.92 + (p.x + 0.26) * 0.34);
	float s1 = spike(p1, 0.24, 0.68);
	float s2 = spike(p2, 0.22, 0.62);
	float d = max(s0, max(s1, s2));
	// Crepe di frantumazione a fine vita
	float crack = smoothstep(0.65, 0.98, prog) * (0.5 + 0.5 * sin(u * 26.0 + v * 19.0));
	float val = d - crack * 0.55;
	if (val < 0.03 || fade < 0.02) discard;
	// Sfaccettatura netta a china (lato sinistro chiaro, lato destro blu ghiaccio, taglio bianco speculare)
	vec3 ink = vec3(0.04, 0.09, 0.24);
	vec3 deep = vec3(0.14, 0.62, 1.15);
	vec3 cyan = vec3(0.45, 1.35, 1.95);
	vec3 frost = vec3(2.20, 2.45, 2.65);
	float facet = step(0.0, u + sin(v * 6.0) * 0.06);
	float glint = 1.0 - smoothstep(0.03, 0.09, abs(u * 0.8 - (v - 0.45) * 0.55));
	vec3 base = mix(cyan, deep, facet);
	vec3 col = ink;
	col = mix(col, base, smoothstep(0.11, 0.16, val));
	col = mix(col, frost, clamp(smoothstep(0.62, 0.72, val) + glint * 0.85 * step(0.18, val), 0.0, 1.0));
	ALBEDO = col * max(0.55, fx_gain);
	ALPHA = smoothstep(0.03, 0.08, val) * fade;
}
