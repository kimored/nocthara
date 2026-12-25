shader_type canvas_item;
// Vignetta, danno, daltonismo, contrasto, motion blur radiale leggero.
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float hurt = 0.0; uniform float stealth = 0.0; uniform int cb = 0; uniform float contrast = 1.0; uniform float bright = 1.0; uniform vec2 blur = vec2(0.0); uniform float low = 0.0;
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	if (dot(blur, blur) > 1e-7) { for (int i = 1; i < 6; i++) c += texture(scr, SCREEN_UV + blur * (float(i) / 6.0 - .5)).rgb; c /= 6.0; }
	float v = length((SCREEN_UV - .5) * vec2(1.15, 1.0)); float vg = smoothstep(.40, .95, v);
	c *= 1.0 - vg * .55;
	c = mix(c, vec3(dot(c, vec3(.3, .59, .11))) * vec3(.62, .55, .95), stealth * (.45 + vg * .4));
	c = mix(c, vec3(.55, .0, .02), clamp(hurt * vg * 1.1 + low * vg * (.55 + .25 * sin(TIME * 5.0)), 0.0, .85));
	if (cb == 1) c = mat3(vec3(.567, .558, 0.0), vec3(.433, .442, .242), vec3(0.0, 0.0, .758)) * c * .6 + c * .4 + vec3(0.0, 0.0, max(c.r - c.g, 0.0) * .45);
	else if (cb == 2) c += vec3(max(c.g - c.r, 0.0) * -.1, 0.0, max(c.g - c.r, 0.0) * .5 + max(c.r - c.g, 0.0) * .3);
	else if (cb == 3) c += vec3(max(c.b - c.g, 0.0) * .4, max(c.b - c.r, 0.0) * .15, 0.0);
	c = (c - .5) * contrast + .5; COLOR = vec4(max(c * bright, vec3(0.0)), 1.0);
}
