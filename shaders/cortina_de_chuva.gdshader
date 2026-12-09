// A chuva vista de longe: uma cortina cinza que desce da nuvem até o chão,
// com riscos que escorrem e a base que se desfaz. Fica embaixo de cada
// nuvem carregada.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float forca = 0.0;  // 0 nada, 1 tempestade
uniform vec3 cor : source_color = vec3(0.35, 0.39, 0.46);
uniform float luz = 1.0;
uniform float clarao = 0.0;
uniform float longe_de = 120.0;  // perto disso some (a chuva de perto é a de pingos)

varying vec3 ponto;
varying float altura;

void vertex() {
	ponto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	altura = UV.y;  // 0 em cima (nuvem), 1 embaixo (chão)
}

float acaso(float x) {
	return fract(sin(x * 91.17) * 43758.5);
}

void fragment() {
	float coluna = floor(UV.x * 90.0);
	float risco = 0.55 + 0.45 * acaso(coluna);
	float desce = fract(UV.y * 3.0 - TIME * (0.9 + 0.6 * acaso(coluna + 7.0)) + acaso(coluna + 3.0));
	risco *= 0.7 + 0.3 * smoothstep(0.0, 0.5, desce);
	float d = length(ponto - CAMERA_POSITION_WORLD);
	float a = forca * risco * 0.8;
	a *= smoothstep(0.0, 0.12, altura) * (1.0 - smoothstep(0.78, 1.0, altura) * 0.6);
	a *= smoothstep(longe_de, longe_de * 2.0, d);
	// as beiras da cortina se desfazem
	a *= smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = cor * (0.3 + 0.7 * luz) + vec3(0.7, 0.75, 0.9) * clarao * 0.6;
	ALPHA = clamp(a, 0.0, 0.85);
}
