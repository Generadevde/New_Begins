shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
// Rachaduras de um bloco sendo quebrado (desenho próprio do New Begins):
// veios que nascem do meio de cada face e correm, tortos, para as beiradas,
// crescendo com o golpe; nas quinas a pedra vai lascando. Tudo em pixels de
// 1/16 do bloco, como o resto do chão. UV2.x = número da face.

uniform float progresso : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// distância do ponto ao segmento a-b
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 px = floor(UV * 16.0) + 0.5;
	vec2 q = px / 16.0;
	float face = UV2.x;
	float risco = 1e3;
	// 4 veios por face, cada um em três pernas tortas; crescem com o progresso
	for (int k = 0; k < 4; k++) {
		float s = face * 7.0 + float(k) * 3.1;
		float ang = (float(k) + hash(vec2(s, 1.0)) * 0.8) * 1.5708;
		vec2 a = vec2(0.5) + (vec2(hash(vec2(s, 2.0)), hash(vec2(s, 3.0))) - 0.5) * 0.2;
		float comprido = clamp(progresso * 1.5 - float(k) * 0.12, 0.0, 1.0) * 0.62;
		for (int j = 0; j < 3; j++) {
			ang += (hash(vec2(s, 4.0 + float(j))) - 0.5) * 1.3;
			vec2 b = a + vec2(cos(ang), sin(ang)) * comprido / 3.0;
			risco = min(risco, seg(q, a, b));
			a = b;
		}
	}
	float grosso = 0.5 / 16.0 + progresso * 0.35 / 16.0;
	float veio = step(risco, grosso) * step(0.01, progresso);
	// lascado nas quinas: pixels perto das beiradas somem aos poucos
	vec2 d = min(q, 1.0 - q);
	float perto = 1.0 - min(d.x, d.y) * 9.0;
	float lasca = step(hash(px + face * 31.0), perto * progresso * progresso * 0.8) * step(0.0, perto);
	float escuro = max(veio, lasca);
	// preto puro: não brilha no escuro (unshaded)
	ALBEDO = vec3(0.02, 0.02, 0.025);
	ALPHA = escuro * 0.75;
}
