shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;
// Intarsio dell'arena: anelli, raggi e rune incise, consumati dal tempo. Vive un po' quando il custode combatte.
uniform vec4 metal : source_color = vec4(.55, .42, .22, 1.0);
uniform vec4 glow : source_color = vec4(.3, .5, 1.0, 1.0);
uniform float points = 8.0;
uniform float power = .5;
global uniform sampler2D noise_tex : repeat_enable;
float ring(float r, float a, float w) { float d = fwidth(r); return smoothstep(w + d, w - d, abs(r - a)); }
float hash(float n) { return fract(sin(n * 91.7) * 4371.3); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	if (r > 1.0) discard;
	float l = ring(r, .97, .007) + ring(r, .90, .004) + ring(r, .76, .004) + ring(r, .30, .006) + ring(r, .25, .004);
	float k = TAU / points; float b = mod(a + k * .5, k) - k * .5; vec2 q = vec2(cos(b), abs(sin(b))) * r;
	// stella intrecciata
	vec2 A = vec2(.76, 0.0); float h = k * 1.5; vec2 B = vec2(cos(h), sin(h)) * .76; vec2 d = normalize(B - A);
	for (int i = 0; i < 2; i++) { vec2 z = i == 0 ? q : vec2(cos(k - abs(b)), sin(k - abs(b))) * r; float s = abs(dot(z - A, vec2(-d.y, d.x))); l += smoothstep(.006, .002, s) * step(r, .762) * step(.30, r) * .8; }
	// rune fra gli anelli esterni
	float n = 84.0; float c = (a / TAU + .5) * n; float id = floor(c); vec2 g = vec2(fract(c), (r - .79) / .075); float ru = 0.0;
	if (g.y > 0.0 && g.y < 1.0) { float w = .07; float h1 = hash(id); float h2 = hash(id + 7.0); float h3 = hash(id + 17.0);
		ru += step(abs(g.x - .5), w) * step(.1, g.y) * step(g.y, .9);
		ru += step(abs(g.x - .5 - (g.y - .3 - h1 * .3) * (h2 > .5 ? 1.0 : -1.0)), w) * step(abs(g.x - .5), .28);
		ru += step(abs(g.y - .15 - h3 * .7), w * .9) * step(abs(g.x - .5), .26) * step(.4, h1); }
	float wear = texture(noise_tex, UV * 3.0).g; float cr = texture(noise_tex, UV * 11.0).b;
	float m = clamp(l, 0.0, 1.0) * smoothstep(.34, .62, wear * .7 + cr * .5); ru = clamp(ru, 0.0, 1.0) * smoothstep(.2, .45, wear);
	float pulse = .65 + .35 * sin(TIME * 1.3 - r * 9.0);
	ALBEDO = mix(vec3(.015), metal.rgb, m); METALLIC = m * .7; ROUGHNESS = mix(.8, .38, m);
	EMISSION = glow.rgb * (ru * .7 + m * .05) * power * pulse;
	float disc = smoothstep(.985, .97, r) * .22;
	ALPHA = clamp(disc + m * .42 + ru * .4, 0.0, 1.0);
}
