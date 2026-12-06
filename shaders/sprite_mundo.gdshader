// Sprite 2D em pé no mundo 3D: gira só no eixo vertical para ficar de frente
// para a câmera, recorta o fundo transparente e balança de leve com o vento.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform float balanco = 0.0;

void vertex() {
	vec3 origem = MODEL_MATRIX[3].xyz;
	float topo = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 1.3 + origem.x * 0.35 + origem.z * 0.27) * balanco * topo * topo;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = cor.rgb;
	ALPHA = cor.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// Normal sempre para cima: a luz do sol pega igual em todo sprite e não
	// muda quando o jogador gira a câmera.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
