shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// China sull'ambiente: bordi da profondità e normali della scena (solo PC), disegnata prima degli effetti
uniform sampler2D dep : hint_depth_texture, filter_nearest;
uniform sampler2D nor : hint_normal_roughness_texture, filter_nearest;
uniform vec3 col : source_color = vec3(.10, .06, .16);
uniform float px = 1.15;
uniform float str = .85;
global uniform vec3 player_pos;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float lz(vec2 u, mat4 ip) { vec4 v = ip * vec4(u * 2.0 - 1.0, texture(dep, u).r, 1.0); return -v.z / v.w; }
void fragment() {
	vec2 t = px * max(VIEWPORT_SIZE.y / 1080.0, .7) / VIEWPORT_SIZE; vec2 u = SCREEN_UV;
	float z = lz(u, INV_PROJECTION_MATRIX); float a = lz(u + vec2(t.x, 0.0), INV_PROJECTION_MATRIX), b = lz(u - vec2(t.x, 0.0), INV_PROJECTION_MATRIX), c = lz(u + vec2(0.0, t.y), INV_PROJECTION_MATRIX), d = lz(u - vec2(0.0, t.y), INV_PROJECTION_MATRIX);
	float lap = max(abs(a + b - 2.0 * z), abs(c + d - 2.0 * z)) / z; float e = smoothstep(.004, .012, lap);
	vec3 n0 = texture(nor, u).xyz * 2.0 - 1.0; vec3 n1 = texture(nor, u + t).xyz * 2.0 - 1.0; vec3 n2 = texture(nor, u - t).xyz * 2.0 - 1.0; vec3 n3 = texture(nor, u + vec2(t.x, -t.y)).xyz * 2.0 - 1.0; vec3 n4 = texture(nor, u + vec2(-t.x, t.y)).xyz * 2.0 - 1.0;
	float ne = max(1.0 - dot(normalize(n1), normalize(n2)), 1.0 - dot(normalize(n3), normalize(n4))); e = max(e, smoothstep(.45, .95, ne) * .6);
	vec4 pv = VIEW_MATRIX * vec4(player_pos + vec3(0.0, 1.0, 0.0), 1.0); vec4 pc = PROJECTION_MATRIX * pv; vec2 q = (u * 2.0 - 1.0) - pc.xy / pc.w; q.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float mn = min(min(a, b), min(c, min(d, z))); e *= 1.0 - smoothstep(.95, .70, length(q)) * smoothstep(.6, 1.4, -pv.z - mn);
	float w = texture(nor, u).w; w = w > .5 ? (1.0 - w) / (127.0 / 255.0) : w / (127.0 / 255.0); e *= step(w, .975); // i personaggi (ruvidità 1) hanno già il loro contorno
	ALBEDO = mix(vec3(1.0), col, e * str * smoothstep(60.0, 30.0, z));
}
