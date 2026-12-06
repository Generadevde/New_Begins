// Céu: degradê do horizonte ao topo e estrelas em pixel que aparecem à noite.
shader_type sky;

uniform vec3 topo : source_color = vec3(0.24, 0.47, 0.82);
uniform vec3 horizonte : source_color = vec3(0.74, 0.86, 0.96);
uniform vec3 chao : source_color = vec3(0.48, 0.6, 0.4);
uniform float estrelas = 0.0;
uniform vec3 cima = vec3(0.0, 1.0, 0.0);  // para onde é "para cima" onde o jogador está

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	float h = dot(EYEDIR, cima);
	vec3 cor = mix(horizonte, topo, pow(clamp(h, 0.0, 1.0), 0.45));
	if (h < 0.0) {
		cor = mix(horizonte, chao, clamp(-h * 6.0, 0.0, 1.0));
	} else if (estrelas > 0.01) {
		vec2 grade = vec2(atan(EYEDIR.x, EYEDIR.z), asin(clamp(EYEDIR.y, -1.0, 1.0))) * 70.0;
		vec2 casa = floor(grade);
		if (acaso(casa) > 0.988) {
			vec2 dentro = abs(fract(grade) - 0.5);
			float brilho = 0.5 + 0.5 * acaso(casa + 7.0);
			if (max(dentro.x, dentro.y) < 0.12 + 0.1 * brilho) {
				cor += vec3(0.8, 0.86, 1.0) * estrelas * brilho * smoothstep(0.02, 0.2, h);
			}
		}
	}
	COLOR = cor;
}
