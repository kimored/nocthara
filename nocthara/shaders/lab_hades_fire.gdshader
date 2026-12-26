shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float prog = 0.0;
global uniform float fx_gain;

// Fuoco dark fantasy pittorico e luminoso (additivo, nessuna linea nera cartoon).
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * noise(p);
	v += 0.30 * noise(p * 2.1 + vec2(1.7, 9.2));
	v += 0.15 * noise(p * 4.3 - vec2(4.1, 2.8));
	return v;
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float v = 1.0 - UV.y; // 0 = base, 1 = punta
	float t = prog;
	float turb = fbm(vec2(u * 2.6, v * 3.8 - t * 6.5));
	float turb2 = fbm(vec2(u * 5.2 + turb * 1.1, v * 6.2 - t * 10.5));
	// Sagoma organica a fiamma ardente che si assottiglia verso l'alto
	float taper = mix(0.86, 0.05, pow(clamp(v, 0.0, 1.0), 0.72));
	float x = u + (turb - 0.5) * 0.42 * v;
	float mask = (1.0 - smoothstep(taper * 0.25, taper, abs(x))) * smoothstep(0.0, 0.14, v) * (1.0 - smoothstep(0.68, 1.0, v));
	float flame = mask * (0.55 + 0.85 * turb2);
	float life = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.55, 1.0, t));
	float e = clamp(flame * life * 1.45, 0.0, 1.6);
	if (e < 0.02) discard;
	// Gradiente dark fantasy: brace cremisi -> arancio vivo -> oro incandescente -> bianco caldo
	vec3 c_deep = vec3(0.95, 0.10, 0.02);
	vec3 c_mid = vec3(1.85, 0.48, 0.05);
	vec3 c_hot = vec3(2.40, 1.65, 0.45);
	vec3 c_core = vec3(2.80, 2.55, 2.00);
	vec3 col = mix(c_deep, c_mid, smoothstep(0.12, 0.48, e));
	col = mix(col, c_hot, smoothstep(0.48, 0.88, e));
	col = mix(col, c_core, smoothstep(0.88, 1.28, e));
	ALBEDO = col * max(0.48, fx_gain);
	ALPHA = clamp(e * 0.92, 0.0, 1.0);
}
