shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
instance uniform vec4 col : source_color = vec4(0.35, 0.8, 1.0, 1.0);
// Solido luminoso: nucleo, venature e bordo chiaro. Una sola superficie, nessuna luce dinamica.
void fragment() {
    float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);
    float flow = sin(UV.x * 32.0 + sin(UV.y * 19.0 - TIME * 3.2) * 2.0 + TIME * 4.0);
    float veins = smoothstep(0.62, 0.96, flow);
    vec3 core = mix(col.rgb * 0.58, mix(col.rgb, vec3(1.0), 0.65) * 1.8, max(rim, veins * 0.8));
    ALBEDO = core;
    EMISSION = core * 0.45;
}
