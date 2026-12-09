// Gradação de cor do mundo, sobre a imagem inteira do mundo 3D (terreno,
// bichos, céu). O HUD não passa por aqui. As mãos do jogador usam o mesmo
// shader, com `luz` fazendo o papel da iluminação da cena.
//
// Por cima da gradação:
// - raios de sol: a luz do sol (e do céu claro perto dele) escorre em raios
//   a partir dele na tela, fortes de manhã cedo e no fim da tarde;
// - brilho: o que é muito claro (sol, céu, fogo) sangra um pouco em volta.
shader_type canvas_item;

uniform vec3 tinta : source_color = vec3(1.0);
uniform float saturacao = 1.0;
uniform float contraste = 1.0;
uniform float brilho = 1.0;
uniform vec3 luz : source_color = vec3(1.0);
// quanto as luzes quentes (fogo, tocha) escapam da gradação: de noite a tinta
// azulada e a falta de cor não apagam o laranja da chama
uniform float luzes_quentes = 0.0;
// raios de sol (0 = desligado)
uniform vec2 sol_na_tela = vec2(0.5, 0.2);
uniform float raios = 0.0;
uniform vec3 cor_dos_raios : source_color = vec3(1.0, 0.85, 0.6);
// brilho em volta do que é claro
uniform float brilho_em_volta = 0.0;

const int PASSOS = 36;

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 gradar(vec3 o) {
	vec3 cor = o * luz;
	float cinza = lum(cor);
	cor = mix(vec3(cinza), cor, saturacao);
	cor = (cor - 0.5) * contraste + 0.5;
	cor *= tinta * brilho;
	float quente = smoothstep(0.04, 0.25, o.r - o.b) * smoothstep(0.12, 0.45, o.r);
	cor = mix(cor, o * 1.1, quente * luzes_quentes);
	return cor;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec3 cor = gradar(original.rgb);

	if (raios > 0.001) {
		// anda do ponto até o sol juntando o que é claro no caminho
		vec2 passo = (sol_na_tela - UV) / float(PASSOS) * 0.85;
		vec2 p = UV;
		float peso = 1.0;
		float soma = 0.0;
		for (int i = 0; i < PASSOS; i++) {
			p += passo;
			vec3 a = texture(TEXTURE, clamp(p, vec2(0.0), vec2(1.0))).rgb;
			soma += smoothstep(0.72, 0.98, lum(a)) * peso;
			peso *= 0.955;
		}
		soma /= float(PASSOS);
		// mais forte perto do sol; some longe dele
		float perto = 1.0 - smoothstep(0.0, 0.9, distance(UV * vec2(1.6, 1.0), sol_na_tela * vec2(1.6, 1.0)));
		cor += cor_dos_raios * soma * raios * (0.35 + 0.65 * perto) * 1.5;
		// um véu quente em volta do sol
		cor += cor_dos_raios * pow(perto, 3.0) * raios * 0.1;
	}
	if (brilho_em_volta > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec3 claro = vec3(0.0);
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.7854;
			vec2 d = vec2(cos(a), sin(a));
			vec3 s1 = texture(TEXTURE, UV + d * px * 4.0).rgb;
			vec3 s2 = texture(TEXTURE, UV + d * px * 10.0).rgb;
			claro += max(s1 - 0.7, 0.0) * 0.6 + max(s2 - 0.7, 0.0) * 0.4;
		}
		cor += claro / 8.0 * brilho_em_volta * 2.0;
	}
	COLOR = vec4(clamp(cor, 0.0, 1.0), original.a);
}
