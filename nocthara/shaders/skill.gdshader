shader_type canvas_item;
// Icona abilità: maschera tonda o smussata, recupero circolare, grigio se non utilizzabile.
uniform float cd = 0.0; uniform float round_ = 0.0; uniform float dim = 0.0; uniform float flash = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; vec4 c = texture(TEXTURE, UV);
	float d = round_ > .5 ? length(p) - 1.0 : max(max(abs(p.x), abs(p.y)) - 1.0, (abs(p.x) + abs(p.y) - 1.86) * .7071);
	c.a *= smoothstep(.02, -.02, d);
	float a = atan(p.x, -p.y) / 6.28318; a = a < 0.0 ? a + 1.0 : a;
	float k = step(a, cd) * step(.001, cd); float g = dot(c.rgb, vec3(.33));
	c.rgb = mix(c.rgb, vec3(g) * .28, k * .9); c.rgb = mix(c.rgb, vec3(g) * vec3(.42, .38, .55), dim);
	c.rgb += vec3(.7, .5, 1.0) * smoothstep(.012, .0, abs(a - cd)) * step(.001, cd) * step(length(p), 1.3) * .8;
	c.rgb += vec3(.8, .6, 1.0) * flash; COLOR = c;
}
