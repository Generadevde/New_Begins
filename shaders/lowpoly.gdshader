// Modelos low poly do estilo sombrio. A cor de cada face vem gravada nos
// vértices (feita no Blender). No material "brilho" a face acende: a força vai
// no alfa da cor (vezes 10). Plantas baixas balançam com o vento pela altura.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform bool brilha = false;
uniform float balanco = 0.0;  // metros que o topo anda com o vento
uniform float altura = 1.0;  // altura do modelo, para o balanço crescer até o topo

void vertex() {
	if (balanco > 0.0) {
		vec3 origem = MODEL_MATRIX[3].xyz;
		float t = clamp(VERTEX.y / altura, 0.0, 1.0);
		float vento = sin(TIME * 1.3 + origem.x * 0.35 + origem.z * 0.27);
		VERTEX.x += vento * balanco * t * t;
		VERTEX.z += cos(TIME * 1.1 + origem.y * 0.3) * balanco * 0.5 * t * t;
	}
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(1.0 / 2.2));
	ROUGHNESS = 0.95;
	if (brilha) {
		EMISSION = COLOR.rgb * COLOR.a * 16.0;
	}
}
