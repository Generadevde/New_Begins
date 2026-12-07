// Sprite 2D em pé no mundo 3D. "Em pé" quer dizer na direção do eixo Y do
// próprio objeto, que no planeta aponta para fora do chão. O sprite gira em
// torno desse eixo para ficar de frente para a câmera e, quando se olha de
// cima, inclina para trás (preso pelo pé) para não ficar fino; recorta o fundo
// transparente e balança de leve com o vento.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform float balanco = 0.0;
// inclinação para trás quando a câmera está acima do "meio" do desenho
uniform float inclina_max = 1.3;  // radianos (0 = sempre em pé, como as árvores)
uniform float meio = 0.3;  // metros acima do pé de onde se mede o olhar

varying vec3 cima_na_camera;

void vertex() {
	vec3 origem = MODEL_MATRIX[3].xyz;
	vec3 cima = normalize(MODEL_MATRIX[1].xyz);
	float topo = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 1.3 + origem.x * 0.35 + origem.z * 0.27) * balanco * topo * topo;
	vec3 lado = normalize(cross(cima, INV_VIEW_MATRIX[2].xyz));
	vec3 fundo = cross(lado, cima);
	float escala_x = length(MODEL_MATRIX[0].xyz);
	float escala_y = length(MODEL_MATRIX[1].xyz);
	// olhando de cima: deita para trás o tanto que a câmera está acima
	vec3 ate_camera = INV_VIEW_MATRIX[3].xyz - (origem + cima * meio * escala_y);
	float alto = dot(ate_camera, cima);
	float t = clamp(atan(alto, length(ate_camera - cima * alto)), 0.0, inclina_max);
	vec3 cima_t = cima * cos(t) - fundo * sin(t);
	vec3 fundo_t = cima * sin(t) + fundo * cos(t);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(lado * escala_x, 0.0),
		vec4(cima_t * escala_y, 0.0),
		vec4(fundo_t * escala_x, 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	cima_na_camera = normalize((VIEW_MATRIX * vec4(cima, 0.0)).xyz);
}

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = cor.rgb;
	ALPHA = cor.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// Normal sempre "para cima" do lugar: a luz pega igual em todo sprite e
	// não muda quando o jogador gira a câmera.
	NORMAL = cima_na_camera;
}
