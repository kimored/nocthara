shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Fiamma disegnata: tre campiture nette (bordo, corpo, cuore) che guizzano verso l'alto
global uniform sampler2D noise_tex : repeat_enable;
uniform vec4 col : source_color = vec4(1.0, .42, .10, 1.0);
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 f = normalize(CAMERA_POSITION_WORLD - o); f.y *= .45; f = normalize(f); vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), f)); vec3 y = cross(f, x);
	mat4 m = mat4(vec4(x * length(MODEL_MATRIX[0]) * 1.5, 0.0), vec4(y * length(MODEL_MATRIX[1]) * 1.25, 0.0), vec4(f, 0.0), vec4(o + f * .12, 1.0)); MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = o.x * 3.1 + o.z * 1.7; float y = 1.0 - UV.y; float x = UV.x * 2.0 - 1.0; float t = TIME + s;
	float n = texture(noise_tex, vec2(UV.x * .34 + s, y * .30 - t * .55)).g - .5; float n2 = texture(noise_tex, vec2(UV.x * .8 - s, y * .55 - t * .95)).b - .5;
	x += sin(t * 5.0 + y * 5.0) * .10 * y + n * .8 * y; float yy = y + n2 * .30 * y;
	float w = .62 * sqrt(clamp(yy * 5.0, 0.0, 1.0)) * pow(clamp(1.0 - yy, 0.0, 1.0), .85); float d = abs(x) - w; float aa = max(fwidth(d), .01);
	float a = smoothstep(aa, -aa, d); float b = smoothstep(aa, -aa, d + .13 + yy * .10); float c = smoothstep(aa, -aa, d + .27 + yy * .34);
	vec3 k = mix(col.rgb * vec3(1.0, .42, .35) * 1.5, col.rgb * 2.6, b); k = mix(k, mix(col.rgb, vec3(1.0, .93, .66), .8) * 3.4, c);
	ALBEDO = k; ALPHA = a * smoothstep(0.0, .06, y);
}
