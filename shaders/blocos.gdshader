// Chão em blocos de 1 m (Subsolo). Cada face chega com:
//   COLOR.rgb  cor do material (linear)   COLOR.a  cantinho escuro (oclusão)
//   UV         posição na face (0..1; v = 1 em cima nas faces de lado)
//   UV2        x = quanto do céu vê (caverna = 0), y = luz das tochas
//   CUSTOM0    franja de grama (cor) e se tem (a = 1)
// A beira do bloco escurece um pouco nas quinas (CUSTOM1), para ler como bloco "macio", e
// um pontilhado de pixels dá textura sem imagem.
shader_type spatial;
render_mode specular_disabled, cull_back;

uniform vec3 cor_da_tocha = vec3(1.0, 0.6, 0.28);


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

varying vec4 franja;
varying vec4 bordas;  // 1 = essa beira da face é quina (u=0, u=1, v=0, v=1)

void vertex() {
	franja = CUSTOM0;
	bordas = CUSTOM1;
	ponto_do_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_do_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 base = COLOR.rgb;
	// franja de grama nas faces de lado do bloco de grama (borda irregular)
	if (franja.a > 0.5) {
		float corte = 0.78 + 0.1 * acaso(vec2(floor(UV.x * 16.0), 3.0));
		if (UV.y > corte) {
			base = franja.rgb;
		}
	}
	base = pow(base, vec3(1.0 / 2.2));
	// pontilhado de pixels (16 por face)
	vec2 pixel = floor(UV * 16.0);
	base *= 0.92 + 0.14 * acaso(pixel + floor(COLOR.rgb * 97.0).xy);
	// borda macia só nas quinas (no chão plano os blocos emendam lisos)
	float borda = 1.0;
	if (bordas.x > 0.5) borda = min(borda, UV.x);
	if (bordas.y > 0.5) borda = min(borda, 1.0 - UV.x);
	if (bordas.z > 0.5) borda = min(borda, UV.y);
	if (bordas.w > 0.5) borda = min(borda, 1.0 - UV.y);
	base *= mix(0.9, 1.0, smoothstep(0.0, 0.12, borda));  // suave (pedido dele: sem o risco escuro)
	// emenda leve em toda beira, para dar para contar os blocos
	float beira = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	base *= mix(0.97, 1.0, smoothstep(0.0, 0.03, beira));
	base = tempo_no_chao(base, ponto_do_mundo, normal_do_mundo, acaso(pixel + 3.1), UV2.x);
	// cantinho escuro onde dois blocos se encontram
	base *= mix(0.72, 1.0, COLOR.a);
	float ceu = UV2.x;
	float tocha = UV2.y;
	ALBEDO = base * mix(0.03, 1.0, ceu);
	EMISSION = base * cor_da_tocha * tocha * 1.2;
	ROUGHNESS = 1.0;
}
