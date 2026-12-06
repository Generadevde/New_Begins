// Chão: grama com caminho e manchas de terra. A cor do vértice (canal vermelho)
// diz quanto de terra há em cada ponto; o corte é seco para manter o pixel.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D grama : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D terra : source_color, filter_nearest_mipmap, repeat_enable;
uniform float metros_por_textura = 5.0;

varying vec3 pos_mundo;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x),
			mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = pos_mundo.xz / metros_por_textura;
	vec3 g = texture(grama, uv).rgb;
	vec3 t = texture(terra, uv).rgb;
	float mistura = COLOR.r + (g.g - 0.45) * 0.5;
	vec3 cor = mix(g, t, step(0.5, mistura));
	// variação larga de tom para a repetição da textura não aparecer
	cor *= 0.74 + 0.26 * ruido(pos_mundo.xz * 0.06);
	ALBEDO = cor;
	ROUGHNESS = 1.0;
}
