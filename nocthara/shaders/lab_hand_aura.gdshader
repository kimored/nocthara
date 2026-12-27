shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform vec4 col : source_color = vec4(1.0, 0.42, 0.10, 1.0);
global uniform float fx_gain;
global uniform sampler2D noise_tex : repeat_enable;

// L'origine del bagliore coincide con il centro calcolato sopra le nocche.
// Più spazio nella parte alta per i filamenti, senza coprire il polso.
void vertex() {
	float scala = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(scala,0.,0.,0.),vec4(0.,scala,0.,0.),
		vec4(0.,0.,scala,0.),VIEW_MATRIX*MODEL_MATRIX[3]);
	VERTEX.y = VERTEX.y*1.52+.105;
}

void fragment() {
	vec2 p = vec2(UV.x*2.-1.,(UV.y*2.-1.)*1.52+.51852);
	float t = TIME*1.8+MODEL_MATRIX[3].x*.19;
	float h = max(0.,p.y);
	float r = length(p);
	float n = texture(noise_tex,vec2(p.x*.51+t*.028,h*.82-t*.46)).g-.5;
	float fuoco = float(col.r>col.b);
	float gelo = float(col.g>col.r);
	float arco = 1.-max(fuoco,gelo);
	float battito = .94+.06*sin(3.*t);
	float nucleo = exp(-75.*r*r)*battito;
	float luce = exp(-11.*r*r);
	float base = exp(-4.3*r*r);
	float moto = sin(6.7*h-2.25*t);
	float filo = .0;
	for(int i=0;i<2;i++) {
		float verso = i==0 ? 1. : -1.;
		float centro = verso*h*(.13*moto+.105*sin(h*5.+t+verso)) + n*(.075+.12*arco);
		float d = abs(p.x-centro);
		float spessore = .028+.047*fuoco+.014*sin(h*10.-t*3.+verso);
		filo += (1.-smoothstep(.0,spessore+.052*(1.-min(h,1.)),d))*(.60+.40*sin(7.*h-t*3.1+verso));
	}
	filo *= smoothstep(-.03,.22,p.y)*(1.-smoothstep(.25,1.58,h));
	float bruma = exp(-33.*pow(abs(p.x-.15*moto*h-.14*n),2.))*smoothstep(-.04,.17,p.y)
		*(1.-smoothstep(.1,1.36,h))*(.28+fuoco*.43+gelo*.16);
	vec3 colore = mix(col.rgb,vec3(.39,.84,1.),.19*gelo);
	vec3 tinta = colore*(.25*base+.85*luce+bruma+.76*filo);
	tinta += mix(colore,vec3(1.),.82)*(1.95*nucleo+.41*filo);
	ALBEDO = tinta*clamp(fx_gain,.68,1.32);
	ALPHA = col.a*(1.-smoothstep(.74,1.,abs(p.x)))*smoothstep(-.77,-.29,p.y);
}
