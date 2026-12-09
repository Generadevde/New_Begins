// Modelos low poly do estilo sombrio. A cor de cada face vem gravada nos
// vértices (feita no Blender). Face que brilha (material de brilho no
// Blender) tem a força no alfa da cor (vezes 10); as outras, alfa 1. (O
// exportador junta os dois materiais num só, então quem decide é o alfa.) Plantas baixas balançam com o vento pela altura.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform bool brilha = false;
uniform float balanco = 0.0;  // metros que o topo anda com o vento
global uniform float forca_do_vento;  // 0 parado, 1 brisa, 2+ ventania, 3 furacão
global uniform vec3 direcao_do_vento;  // para onde o vento sopra, no mundo
global uniform float molhado;  // 0 seco, 1 encharcado (chuva)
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
		t *= t;
		// brisa: balança de leve para lá e para cá
		float calmo = min(forca_do_vento, 1.0);
		float vai = sin(TIME * 1.3 + origem.x * 0.35 + origem.z * 0.27);
		VERTEX.x += vai * balanco * calmo * t;
		VERTEX.z += cos(TIME * 1.1 + origem.y * 0.3) * balanco * calmo * 0.5 * t;
		// vento forte: tudo deita para o lado do vento, em rajadas que passam
		// como ondas (dá para ver a rajada correndo pelo capim e pela mata)
		float forte = max(forca_do_vento - 1.0, 0.0);
		if (forte > 0.0) {
			vec3 para = (vec4(direcao_do_vento, 0.0) * MODEL_MATRIX).xyz;  // vento no espaço do modelo
			para.y = 0.0;
			para = normalize(para + vec3(0.0001));
			float onda_da_rajada = 0.55 + 0.45 * sin(TIME * 2.6 - dot(origem, direcao_do_vento) * 0.12);
			float tremor = sin(TIME * 9.0 + origem.x * 1.7 + VERTEX.y * 2.0) * 0.12;
			float deita = balanco * forte * (1.6 * onda_da_rajada + tremor);
			VERTEX.xz += para.xz * deita * t;
			VERTEX.y -= abs(deita) * 0.35 * t * t;  // dobra, não estica
		}
	}
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(1.0 / 2.2)) * (1.0 - 0.22 * molhado);
	ROUGHNESS = 0.95 - 0.35 * molhado;
	if (brilha || COLOR.a < 0.995) {
		EMISSION = COLOR.rgb * COLOR.a * 16.0 * pisca;
	}
}
