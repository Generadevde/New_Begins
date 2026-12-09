// Céu: degradê do horizonte ao topo, o sol (disco com brilho em volta), a lua
// (com fases e crateras, iluminada pelo próprio sol), o clarão laranja do
// nascer e do pôr do sol perto do horizonte e as estrelas em pixel da noite.
shader_type sky;

uniform vec3 topo : source_color = vec3(0.24, 0.47, 0.82);
uniform vec3 horizonte : source_color = vec3(0.74, 0.86, 0.96);
uniform vec3 chao : source_color = vec3(0.48, 0.6, 0.4);
uniform float estrelas = 0.0;
uniform vec3 cima = vec3(0.0, 1.0, 0.0);  // para onde é "para cima" onde o jogador está
uniform vec3 sol = vec3(0.0, 1.0, 0.0);  // direção do sol, no mundo
uniform vec3 lua = vec3(0.0, -1.0, 0.0);  // direção da lua, no mundo
uniform vec3 cor_do_sol : source_color = vec3(1.0, 0.95, 0.85);
uniform float neblina = 0.0;  // céu esbranquiçado perto do chão (amanhecer)
uniform vec3 cor_da_neblina : source_color = vec3(0.8);
uniform float vermelha = 0.0;  // noite vermelha: a lua cor de sangue
uniform float fechado = 0.0;  // céu fechado de chuva: some o sol, a lua e as estrelas
uniform float relampago = 0.0;  // o clarão do raio
uniform float arco_iris = 0.0;  // depois da chuva, com o sol baixo atrás de quem olha
uniform vec3 meteoro_de = vec3(0.0, 1.0, 0.0);  // estrela cadente: de onde
uniform vec3 meteoro_ate = vec3(0.0, 1.0, 0.0);  // para onde
uniform float meteoro_t = -1.0;  // 0 a 1 enquanto cai; < 0 nenhuma

// As cores do arco-íris, de fora (vermelho) para dentro (violeta).
vec3 espectro(float t) {
	vec3 c = clamp(abs(mod(t * 0.8 * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return c;
}

const float RAIO_SOL = 0.055;
const float RAIO_LUA = 0.07;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// ruído suave de valor (para as manchas da lua)
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x), mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	vec3 olhar = EYEDIR;
	float h = dot(olhar, cima);
	float alt_sol = dot(sol, cima);
	vec3 cor = mix(horizonte, topo, pow(clamp(h, 0.0, 1.0), 0.45));

	// clarão do nascer e do pôr do sol: laranja no horizonte, mais forte do
	// lado do sol, enquanto ele está perto da linha do horizonte
	vec3 olhar_rente = normalize(olhar - cima * h + 0.0001);
	vec3 sol_rente = normalize(sol - cima * alt_sol + 0.0001);
	float lado_do_sol = max(dot(olhar_rente, sol_rente), 0.0);
	float na_hora = smoothstep(-0.32, -0.02, alt_sol) * (1.0 - smoothstep(0.08, 0.38, alt_sol));
	float faixa = exp(-max(h, 0.0) * 5.0) * (h > -0.05 ? 1.0 : 0.0);
	vec3 clarao = mix(vec3(0.95, 0.45, 0.25), vec3(1.0, 0.72, 0.4), lado_do_sol);
	cor = mix(cor, clarao, faixa * na_hora * (0.25 + 0.6 * pow(lado_do_sol, 2.5)));
	// neblina do amanhecer: o céu baixo fica leitoso (o sol aparece pálido através dela)
	float nevoa = neblina * exp(-max(h, 0.0) * 4.0) * 0.8;
	cor = mix(cor, cor_da_neblina, nevoa);

	if (h < 0.0) {
		cor = mix(cor, chao, clamp(-h * 6.0, 0.0, 1.0));
	} else {
		// estrelas
		if (estrelas > 0.01) {
			vec2 grade = vec2(atan(olhar.x, olhar.z), asin(clamp(olhar.y, -1.0, 1.0))) * 70.0;
			vec2 casa = floor(grade);
			if (acaso(casa) > 0.988) {
				vec2 dentro = abs(fract(grade) - 0.5);
				float brilho = 0.5 + 0.5 * acaso(casa + 7.0);
				if (max(dentro.x, dentro.y) < 0.12 + 0.1 * brilho) {
					cor += vec3(0.8, 0.86, 1.0) * estrelas * brilho * smoothstep(0.02, 0.2, h) * (1.0 - fechado);
				}
			}
		}
		// sol: disco quente e um brilho largo em volta
		float a_sol = acos(clamp(dot(olhar, sol), -1.0, 1.0));
		float acima = smoothstep(-0.01, 0.01, h);
		float disco = 1.0 - smoothstep(RAIO_SOL * 0.92, RAIO_SOL, a_sol);
		float aura = exp(-a_sol * 7.0) * 0.55 + exp(-a_sol * 22.0) * 0.6;
		vec3 quente = mix(cor_do_sol, vec3(1.0, 0.98, 0.92), 0.5);
		float atraves = (1.0 - nevoa * 0.55) * (1.0 - 0.92 * fechado);
		cor += cor_do_sol * aura * acima * smoothstep(-0.2, 0.0, alt_sol) * atraves;
		cor = mix(cor, quente * 1.6, disco * acima * atraves);
		// lua: uma bola iluminada pelo sol (as fases saem sozinhas) com crateras
		vec3 direita = normalize(cross(lua, cima) + 0.0001);
		vec3 em_cima = cross(direita, lua);
		vec2 p = vec2(dot(olhar, direita), dot(olhar, em_cima)) / RAIO_LUA;
		float r2 = dot(p, p);
		if (r2 < 1.0 && dot(olhar, lua) > 0.0) {
			vec3 n = p.x * direita + p.y * em_cima - sqrt(1.0 - r2) * lua;
			float iluminada = smoothstep(-0.08, 0.12, dot(n, sol));
			float mancha = ruido(p * 3.0 + 4.0) * 0.6 + ruido(p * 7.0) * 0.4;
			float cratera = smoothstep(0.55, 0.7, ruido(p * 5.0 + 11.0));
			vec3 chao_da_lua = vec3(0.93, 0.93, 0.96) * (0.78 + 0.3 * mancha) * (1.0 - 0.28 * cratera);
			chao_da_lua = mix(chao_da_lua, vec3(0.85, 0.12, 0.08) * (0.7 + 0.45 * mancha) * (1.0 - 0.35 * cratera), vermelha);
			vec3 lado_escuro = cor * 0.55 + vec3(0.025, 0.028, 0.04);
			float borda = smoothstep(1.0, 0.9, r2);
			cor = mix(cor, mix(lado_escuro, chao_da_lua, iluminada), borda * acima * (1.0 - 0.85 * fechado * (1.0 - vermelha)));
		}
		float a_lua = acos(clamp(dot(olhar, lua), -1.0, 1.0));
		cor += mix(vec3(0.6, 0.65, 0.8), vec3(1.0, 0.15, 0.08) * 2.2, vermelha) * exp(-a_lua * 8.0) * 0.16 * acima * (1.0 - smoothstep(-0.1, 0.1, alt_sol));
	}
	cor += vec3(0.55, 0.6, 0.75) * relampago * (0.5 + 0.5 * max(h, 0.0));
	if (h > 0.0) {
		// arco-íris: um anel de 42 graus em volta do ponto oposto ao sol (e o
		// segundo, mais fraco e com as cores trocadas, a 51 graus)
		if (arco_iris > 0.001) {
			float a = acos(clamp(dot(olhar, -sol), -1.0, 1.0));
			float t1 = (0.733 + 0.03 - a) / 0.06;
			float t2 = (a - (0.89 - 0.04)) / 0.08;
			float pe = smoothstep(0.0, 0.12, h);
			if (t1 > 0.0 && t1 < 1.0) {
				cor += espectro(t1) * arco_iris * 0.22 * sin(t1 * 3.14159) * pe;
			}
			if (t2 > 0.0 && t2 < 1.0) {
				cor += espectro(t2) * arco_iris * 0.08 * sin(t2 * 3.14159) * pe;
			}
			// dentro do arco o céu é um pouco mais claro
			cor += vec3(0.04) * arco_iris * smoothstep(0.75, 0.55, a) * pe;
		}
		// estrela cadente: uma cabeça clara e um rastro que some
		if (meteoro_t >= 0.0) {
			vec3 d = meteoro_ate - meteoro_de;
			float s = clamp(dot(olhar - meteoro_de, d) / dot(d, d), 0.0, 1.0);
			float dist = length(olhar - (meteoro_de + d * s));
			float rastro = 1.0 - clamp((meteoro_t - s) / 0.35, 0.0, 1.0);
			float vale = step(s, meteoro_t) * rastro * rastro;
			float some = 1.0 - smoothstep(0.75, 1.0, meteoro_t);
			cor += vec3(0.85, 0.9, 1.0) * exp(-dist * dist / 0.00003) * vale * some * 1.6 * (1.0 - fechado);
		}
	}
	COLOR = cor;
}
