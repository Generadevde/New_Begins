// Chão do planeta, facetado: cada triângulo chega com a sua cor e a sua
// normal (feitas em Pedaco._facetar).
shader_type spatial;
render_mode specular_disabled, cull_disabled;


global uniform float molhado;  // 0 seco, 1 encharcado (chuva)
global uniform float neve_no_chao;  // 0 a 1: quanto nevou por perto
varying vec3 ponto_do_mundo;
varying vec3 normal_do_mundo;

// O frio do lugar, como o gerador faz (latitude e altitude): neve acumula onde é frio.
float frio_aqui(vec3 p) {
	vec3 d = normalize(p);
	float t = 1.0 - 0.95 * pow(abs(d.y), 1.5) - max(length(p) - 5000.0, 0.0) / 400.0 * 0.45;
	return t;
}

vec3 tempo_no_chao(vec3 base, vec3 p, vec3 n, float pontinho, float ceu_aberto) {
	vec3 cima = normalize(p);
	float de_cima = smoothstep(0.55, 0.85, dot(normalize(n), cima));
	// neve: cobre o que olha para cima onde é frio, cresce com a nevasca
	float limite = 0.24 + 0.16 * neve_no_chao;
	float cobre = de_cima * smoothstep(limite, limite - 0.03, frio_aqui(p)) * smoothstep(0.0, 0.25, neve_no_chao);
	cobre *= smoothstep(0.15, 0.6, neve_no_chao + pontinho * 0.3) * smoothstep(0.6, 0.95, ceu_aberto);
	base = mix(base, vec3(0.86, 0.89, 0.93) * (0.94 + 0.08 * pontinho), cobre);
	// molhado: mais escuro e um pouco frio
	base *= mix(vec3(1.0), vec3(0.7, 0.73, 0.78), molhado * (1.0 - cobre) * smoothstep(0.3, 0.9, ceu_aberto));
	return base;
}

void vertex() {
	ponto_do_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_do_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	ALBEDO = tempo_no_chao(pow(COLOR.rgb, vec3(1.0 / 2.2)), ponto_do_mundo, normal_do_mundo, 0.5, 1.0);
	ROUGHNESS = 1.0;
}
