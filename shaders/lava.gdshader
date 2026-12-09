shader_type spatial;
// Lava (Ex 0.28.0): crosta escura que racha e deixa ver o miolo brilhando,
// mexendo devagar. Não leva luz de fora: ela mesma é a luz. As cores andam
// numa escala de calor (crosta → vermelho → laranja → amarelo).
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 crosta : source_color = vec3(0.09, 0.03, 0.02);
uniform vec3 brasa : source_color = vec3(0.55, 0.06, 0.02);
uniform vec3 quente : source_color = vec3(1.0, 0.35, 0.04);
uniform vec3 branco : source_color = vec3(1.0, 0.82, 0.3);
uniform float velocidade = 0.06;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// células: distância até a borda (as rachaduras da crosta)
float celulas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h(i + g), h(i + g + 17.0));
			o = 0.5 + 0.4 * sin(TIME * 0.35 + 6.28 * o);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void fragment() {
	// UV: metros no plano do lugar (ver Lava._desenhar)
	vec2 p = UV * 0.55;
	vec2 corre = vec2(TIME * velocidade, TIME * velocidade * 0.6);
	float torce = fbm(p * 0.7 + corre);
	vec2 q = p + vec2(torce, fbm(p * 0.7 - corre + 4.0)) * 1.4;
	float racha = celulas(q * 0.9);
	float fundo = fbm(q * 1.6 - corre * 2.0);
	// calor: alto nas rachaduras e nas manchas que borbulham
	float calor = smoothstep(0.22, 0.0, racha) * 0.9 + fundo * 0.55;
	calor += 0.25 * sin(TIME * 1.3 + fundo * 9.0) * smoothstep(0.55, 0.8, fundo);
	calor = clamp(calor, 0.0, 1.2);
	vec3 cor = mix(crosta, brasa, smoothstep(0.15, 0.45, calor));
	cor = mix(cor, quente, smoothstep(0.45, 0.8, calor));
	cor = mix(cor, branco, smoothstep(0.85, 1.15, calor));
	// lados (cortina que cai): mais quente e riscado para baixo
	float lado = COLOR.r;  // 1 nas cortinas (ver Lava._desenhar)
	ALBEDO = cor * (1.0 + 0.6 * lado);
	EMISSION = cor * 0.6;
}
