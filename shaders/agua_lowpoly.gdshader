// Água low poly (lagos, rios, represas, riachos e o mar perto do jogador):
// a superfície é feita de triângulos e mexe de leve com ondinhas; a luz pega
// cada triângulo chapado (facetado), como o resto do jogo. A cor vem dos
// vértices (rasa clara, funda escura, nascente mais azul escura); o alfa da
// cor é a espuma (cortinas das cachoeiras).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;

uniform float onda = 0.07;  // metros que a água sobe e desce

varying float espuma;

void vertex() {
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cima = normalize(mundo);
	float t = TIME;
	float h = sin(t * 1.3 + mundo.x * 0.7 + mundo.z * 0.5) + sin(t * 1.9 + mundo.y * 0.6 - mundo.x * 0.4) * 0.6;
	espuma = COLOR.a;
	// a cortina da cachoeira desce tremendo; a superfície sobe e desce
	VERTEX += cima * h * onda * (1.0 - espuma);
	VERTEX += vec3(sin(t * 6.0 + mundo.y * 3.0), 0.0, cos(t * 5.0 + mundo.y * 2.7)) * 0.05 * espuma;
}

void fragment() {
	// normal de cada triângulo (facetado)
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float brilho = 0.5 + 0.5 * sin(TIME * 2.0 + VERTEX.x * 0.3);
	vec3 cor = mix(COLOR.rgb, vec3(0.8, 0.88, 0.95), espuma * (0.75 + 0.25 * brilho));
	ALBEDO = cor;
	ALPHA = mix(0.82, 0.92, espuma);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
