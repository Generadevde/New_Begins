// Sprite de um ser (bicho, monstro, item no chão). Fica em pé na direção do
// eixo Y do próprio nó (para fora do chão do planeta), gira em torno desse
// eixo para ficar de frente para a câmera e, olhando de cima, inclina para
// trás (preso pelo pé) para não ficar fino. Pode ser espelhado, piscar
// de vermelho ao levar golpe, tombar de lado e sumir aos poucos.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform bool espelhar = false;
uniform float clarao = 0.0;  // 0 a 1: quanto do vermelho de golpe
uniform float giro = 0.0;  // radianos: tomba o desenho em torno do pé
uniform float opacidade = 1.0;
uniform float inclina_max = 1.3;  // radianos
uniform float meio = 0.3;  // metros acima do pé de onde se mede o olhar

varying vec3 cima_na_camera;

void vertex() {
	vec3 cima = normalize(MODEL_MATRIX[1].xyz);
	float c = cos(giro);
	float s = sin(giro);
	VERTEX.xy = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c);
	vec3 lado = normalize(cross(cima, INV_VIEW_MATRIX[2].xyz));
	vec3 fundo = cross(lado, cima);
	vec3 ate_camera = INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX[3].xyz + cima * meio);
	float alto = dot(ate_camera, cima);
	float t = clamp(atan(alto, length(ate_camera - cima * alto)), 0.0, inclina_max);
	vec3 cima_t = cima * cos(t) - fundo * sin(t);
	vec3 fundo_t = cima * sin(t) + fundo * cos(t);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lado, 0.0), vec4(cima_t, 0.0), vec4(fundo_t, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	cima_na_camera = normalize((VIEW_MATRIX * vec4(cima, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV;
	if (espelhar) {
		uv.x = 1.0 - uv.x;
	}
	vec4 cor = texture(textura, uv);
	// o pixel some por inteiro ou fica: some salteado quando a opacidade cai
	float limiar = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
	if (cor.a < 0.5 || limiar > opacidade) {
		discard;
	}
	// a normal para cima recebe o sol em cheio; sem este desconto, cores claras
	// (pele de porco, osso) estouram para o branco
	ALBEDO = mix(cor.rgb * 0.8, vec3(1.0, 0.12, 0.08), clarao * 0.65);
	NORMAL = cima_na_camera;
}
