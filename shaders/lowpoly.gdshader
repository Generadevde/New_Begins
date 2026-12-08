// Modelos low poly do estilo sombrio. A cor de cada face vem gravada nos
// vértices (feita no Blender). Face que brilha (material de brilho no
// Blender) tem a força no alfa da cor (vezes 10); as outras, alfa 1. (O
// exportador junta os dois materiais num só, então quem decide é o alfa.) Plantas baixas balançam com o vento pela altura.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform bool brilha = false;
uniform float balanco = 0.0;  // metros que o topo anda com o vento
global uniform float forca_do_vento;  // 1 normal, 0 sem vento (noite vermelha)
uniform float altura = 1.0;  // altura do modelo, para o balanço crescer até o topo
// Fogo (tocha, fogueira, fornalha): as faces que brilham são chamas. Acima de
// `base_da_chama` elas dançam (balançam, esticam e encolhem, cada língua num
// ritmo pelo lugar dela) e a luz delas pisca.
uniform bool chama = false;
uniform float base_da_chama = 0.0;
varying float pisca;

void vertex() {
	pisca = 1.0;
	if (chama && COLOR.a < 0.995) {
		vec3 p = VERTEX;
		float h = max(p.y - base_da_chama, 0.0);
		float semente = dot(p.xz, vec2(13.1, 7.7));
		float estica = 1.0 + 0.28 * sin(TIME * 11.0 + semente) + 0.14 * sin(TIME * 23.0 + semente * 1.7);
		VERTEX.y = base_da_chama + h * estica + min(p.y - base_da_chama, 0.0);
		VERTEX.x += (sin(TIME * 7.3 + p.y * 9.0 + p.z * 5.0) * 0.22 + sin(TIME * 15.0 + semente) * 0.08) * h;
		VERTEX.z += (cos(TIME * 6.1 + p.y * 8.0 + p.x * 6.0) * 0.22 + cos(TIME * 13.0 + semente) * 0.08) * h;
		pisca = 0.8 + 0.2 * sin(TIME * 17.0 + semente) * sin(TIME * 5.3 + semente * 0.5);
	}
	if (balanco > 0.0 && forca_do_vento > 0.001) {
		vec3 origem = MODEL_MATRIX[3].xyz;
		float t = clamp(VERTEX.y / altura, 0.0, 1.0);
		float vento = sin(TIME * 1.3 + origem.x * 0.35 + origem.z * 0.27);
		VERTEX.x += vento * balanco * forca_do_vento * t * t;
		VERTEX.z += cos(TIME * 1.1 + origem.y * 0.3) * balanco * forca_do_vento * 0.5 * t * t;
	}
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(1.0 / 2.2));
	ROUGHNESS = 0.95;
	if (brilha || COLOR.a < 0.995) {
		EMISSION = COLOR.rgb * COLOR.a * 16.0 * pisca;
	}
}
