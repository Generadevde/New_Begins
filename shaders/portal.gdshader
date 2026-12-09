// O rasgo do portal da horda: redemoinho vermelho e preto que gira para dentro,
// com a beirada em brasa e faíscas correndo para o meio.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, fog_disabled;

uniform float abertura = 1.0;  // 0 fechado, 1 aberto
uniform vec3 cor_borda : source_color = vec3(1.0, 0.35, 0.08);
uniform vec3 cor_meio : source_color = vec3(0.55, 0.02, 0.05);

float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(127.1, 311.7))) * 43758.5453);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, 1.0) * 2.0;
	// o quad já é oval em pé
	float r = length(p);
	float ang = atan(p.y, p.x);
	// espiral: o ângulo gira mais perto do centro, e tudo anda para dentro
	float giro = ang + 2.5 / (r + 0.25) + TIME * 1.4;
	float faixas = ruido(vec2(giro * 2.2, r * 6.0 - TIME * 2.5)) * 0.7 + ruido(vec2(giro * 5.0, r * 14.0 - TIME * 4.0)) * 0.3;
	float borda_irregular = 0.92 + 0.08 * ruido(vec2(ang * 6.0, TIME * 0.8));
	float raio = abertura * borda_irregular;
	if (r > raio) discard;
	float t = r / max(raio, 0.001);
	vec3 cor = mix(vec3(0.02, 0.0, 0.02), cor_meio, smoothstep(0.0, 0.7, t) * faixas);
	// a beirada em brasa
	cor += cor_borda * smoothstep(0.72, 1.0, t) * (0.7 + 0.6 * faixas) * 1.6;
	// fios claros correndo para dentro
	cor += vec3(1.0, 0.6, 0.3) * pow(faixas, 6.0) * smoothstep(0.2, 0.9, t) * 1.5;
	ALBEDO = cor;
	ALPHA = smoothstep(1.0, 0.94, t) * 0.97;
}
