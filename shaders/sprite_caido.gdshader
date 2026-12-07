// Sprite 2D preso na orientação do próprio objeto (sem girar sozinho para a
// câmera): usado na árvore que tomba, que o script gira à mão. A luz pega
// como nas plantas, com a normal "para cima" do lugar.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform vec3 cima = vec3(0.0, 1.0, 0.0);

varying vec3 cima_na_camera;

void vertex() {
	cima_na_camera = normalize((VIEW_MATRIX * vec4(cima, 0.0)).xyz);
}

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = cor.rgb;
	ALPHA = cor.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL = cima_na_camera;
}
