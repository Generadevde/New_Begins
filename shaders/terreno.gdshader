// Chão do planeta. Cada vértice traz o "peso" de cada material (grama, chão de
// floresta, areia, neve, rocha, grama seca, terra). Em cada pixel ganha o
// material de maior peso, com um pouco de acaso em blocos, para a fronteira
// entre dois materiais sair serrilhada em vez de borrada: o pixel é preservado.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform sampler2DArray texturas : source_color, filter_nearest_mipmap, repeat_enable;
uniform float metros_por_textura = 5.0;
uniform float pixels_da_textura = 157.0;

varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying vec4 pesos_a;  // grama, chão de floresta, areia, neve
varying vec2 pesos_b;  // rocha, grama seca
varying vec2 pesos_c;  // terra, (livre)

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float acaso3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(acaso3(i), acaso3(i + vec3(1, 0, 0)), f.x), mix(acaso3(i + vec3(0, 1, 0)), acaso3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(acaso3(i + vec3(0, 0, 1)), acaso3(i + vec3(1, 0, 1)), f.x), mix(acaso3(i + vec3(0, 1, 1)), acaso3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pesos_a = COLOR;
	pesos_b = UV;
	pesos_c = UV2;
}

void fragment() {
	// A textura é projetada pelo eixo do mundo para o qual o chão está mais
	// virado. Assim ela cobre a esfera inteira e as ladeiras sem esticar muito,
	// e não depende das faces do cubo.
	vec3 d = abs(normalize(normal_mundo));
	vec2 uv;
	if (d.x > d.y && d.x > d.z) {
		uv = pos_mundo.zy;
	} else if (d.y > d.z) {
		uv = pos_mundo.xz;
	} else {
		uv = pos_mundo.xy;
	}
	uv /= metros_por_textura;

	vec2 bloco = floor(uv * pixels_da_textura / 3.0);
	float pesos[7] = float[7](pesos_a.r, pesos_a.g, pesos_a.b, pesos_a.a, pesos_b.x, pesos_b.y, pesos_c.x);
	float melhor = -10.0;
	float camada = 0.0;
	for (int i = 0; i < 7; i++) {
		float valor = pesos[i] + (acaso(bloco + float(i) * 17.0) - 0.5) * 0.3;
		if (valor > melhor) {
			melhor = valor;
			camada = float(i);
		}
	}
	vec3 cor = texture(texturas, vec3(uv, camada)).rgb;
	// variação larga de tom para a repetição da textura não aparecer
	cor *= 0.72 + 0.22 * ruido3(pos_mundo * 0.045);
	ALBEDO = cor;
	ROUGHNESS = 1.0;
}
