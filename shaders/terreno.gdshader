// Chão do planeta, facetado: cada triângulo chega com a sua cor e a sua
// normal (feitas em Pedaco._facetar).
shader_type spatial;
render_mode specular_disabled, cull_disabled;

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(1.0 / 2.2));
	ROUGHNESS = 1.0;
}
