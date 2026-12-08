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

varying vec4 franja;
varying vec4 bordas;  // 1 = essa beira da face é quina (u=0, u=1, v=0, v=1)

void vertex() {
	franja = CUSTOM0;
	bordas = CUSTOM1;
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
	// cantinho escuro onde dois blocos se encontram
	base *= mix(0.72, 1.0, COLOR.a);
	float ceu = UV2.x;
	float tocha = UV2.y;
	ALBEDO = base * mix(0.03, 1.0, ceu);
	EMISSION = base * cor_da_tocha * tocha * 1.2;
	ROUGHNESS = 1.0;
}
