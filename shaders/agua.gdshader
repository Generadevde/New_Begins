// Mar: a textura de água anda devagar, sempre em passos de um pixel inteiro
// para não borrar. Meio transparente, para o fundo raso aparecer.
shader_type spatial;
render_mode specular_disabled, cull_back;

uniform sampler2D textura : source_color, filter_nearest, repeat_enable;
uniform float metros_por_textura = 7.0;
uniform float pixels_da_textura = 157.0;

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = abs(normalize(pos_mundo));
	vec2 uv;
	if (d.x > d.y && d.x > d.z) {
		uv = pos_mundo.zy;
	} else if (d.y > d.z) {
		uv = pos_mundo.xz;
	} else {
		uv = pos_mundo.xy;
	}
	uv /= metros_por_textura;
	uv += floor(TIME * vec2(5.0, 3.0)) / pixels_da_textura;
	ALBEDO = texture(textura, uv).rgb;
	ALPHA = 0.84;
	ROUGHNESS = 1.0;
}
