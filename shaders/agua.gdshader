// Mar no estilo sombrio: escuro, frio, com facetas que mudam de tom devagar.
shader_type spatial;
render_mode cull_back;

uniform vec3 cor : source_color = vec3(0.10, 0.15, 0.19);
uniform float tamanho_da_faceta = 2.5;  // metros

varying vec3 pos_mundo;

float acaso(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 celula = floor(pos_mundo / tamanho_da_faceta);
	float t = TIME * 0.4 + acaso(celula) * 6.0;
	float h = mix(acaso(celula + floor(t)), acaso(celula + floor(t) + 1.0), smoothstep(0.0, 1.0, fract(t)));
	ALBEDO = cor * (0.82 + 0.3 * h);
	ALPHA = 0.88;
	ROUGHNESS = 0.3;
	SPECULAR = 0.35;
}
