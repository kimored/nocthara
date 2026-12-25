// Deformazione da velocità: la parte posteriore del corpo si allunga in lingue, come un fotogramma "smear" disegnato
vec3 smear_v(vec3 v, vec3 n, vec3 s) {
	float l = length(s); if (l < .01) return v;
	vec3 d = s / l; float b = smoothstep(.0, .9, -dot(n, d)); vec3 p = v - d * dot(v, d); float k = .5 + .25 * sin(p.y * 31.0 + p.x * 13.0) + .25 * sin(p.y * 57.0 - p.z * 29.0 + 1.3);
	return v - s * b * k * k;
}
