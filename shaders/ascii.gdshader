shader_type canvas_item;
// Modo ASCII (teste): lê a imagem do mundo já desenhada e troca cada célula
// da tela por um caractere. O caractere depende do que tem ali, não só do
// brilho: grama vira / \ | ' , ; ; água vira ~ - = _ ; pedra, madeira e
// bichos viram letras cheias (Q O 0 8 &) ou a rampa de brilho; o céu fica
// quase vazio, com um ou outro ponto. Os índices batem com
// ferramentas/gerar_glifos_ascii.py.

uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform sampler2D glifos : filter_linear;
uniform float total_de_glifos = 26.0;
uniform vec2 celula = vec2(10.0, 18.0); // em pixels numa tela de 720 de altura
uniform float fundo = 0.07;            // quanto da cor fica atrás da letra
uniform float forca = 1.6;            // brilho da letra
uniform float tempo_da_agua = 0.0;     // o jogo avança para a água correr

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float brilho(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 cor_em(vec2 uv) {
	return textureLod(tela, uv, 0.0).rgb;
}

void fragment() {
	vec2 tamanho = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cel = celula * (tamanho.y / 720.0);
	vec2 pos = SCREEN_UV * tamanho / cel;
	vec2 id = floor(pos);
	vec2 dentro = fract(pos);
	vec2 passo = cel / tamanho;
	vec2 centro = (id + 0.5) * passo;

	// cor média da célula
	vec3 c = (cor_em(centro + passo * vec2(-0.25, -0.25)) + cor_em(centro + passo * vec2(0.25, -0.25))
		+ cor_em(centro + passo * vec2(-0.25, 0.25)) + cor_em(centro + passo * vec2(0.25, 0.25))) * 0.25;
	float l = brilho(c);
	// para onde o brilho muda (bordas viram / \ | -)
	float gx = brilho(cor_em(centro + vec2(passo.x, 0.0))) - brilho(cor_em(centro - vec2(passo.x, 0.0)));
	float gy = brilho(cor_em(centro + vec2(0.0, passo.y))) - brilho(cor_em(centro - vec2(0.0, passo.y)));
	float borda = length(vec2(gx, gy));

	float h = sorte(id);
	float verde = c.g - max(c.r, c.b);
	float azul = c.b - max(c.r, c.g);
	float g = 0.0;

	if (l < 0.05) {
		g = 0.0;
	} else if (azul > 0.02 && l > 0.45) {
		// céu: quase vazio
		g = h < 0.06 ? 1.0 : (h < 0.08 ? 16.0 : 0.0);
	} else if (azul > 0.03) {
		// água: ondas que correm devagar
		float onda = sorte(vec2(floor(id.x / 3.0 + tempo_da_agua), id.y));
		g = onda < 0.45 ? 17.0 : (onda < 0.7 ? 3.0 : (onda < 0.85 ? 4.0 : 18.0));
	} else if (verde > 0.035) {
		// grama e folhas: fiapos
		float k = floor(h * 7.0);
		g = k < 2.0 ? 10.0 : (k < 3.0 ? 11.0 : (k < 4.0 ? 12.0 : (k < 5.0 ? 13.0 : (k < 6.0 ? 14.0 : 15.0))));
		if (l > 0.55 && h > 0.93) g = 6.0;
		// grama escura fica rala, como no escuro
		if (h > l * 2.2 + 0.25) g = h > 0.97 ? 1.0 : 0.0;
	} else if (borda > 0.12) {
		// contorno: segue a direção da borda
		float a = abs(atan(gy, gx));
		g = (a < 0.4 || a > 2.75) ? 12.0 : ((a > 1.17 && a < 1.97) ? 3.0 : (gx * gy > 0.0 ? 11.0 : 10.0));
	} else if (c.r > c.b + 0.08) {
		// madeira, terra, pedra quente: letras cheias
		float k = floor(h * 6.0);
		g = 19.0 + k;
	} else {
		// o resto: rampa de brilho
		g = clamp(floor(l * 9.99), 1.0, 9.0);
	}

	vec2 uv_g = vec2((g + dentro.x) / total_de_glifos, dentro.y);
	float marca = texture(glifos, uv_g).a;
	vec3 atras = c * fundo;
	vec3 letra = c * forca;
	COLOR = vec4(mix(atras, letra, marca), 1.0);
}
