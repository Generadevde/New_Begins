// Minimapa: mostra um círculo do mapa do mundo em volta do jogador, com as
// cores apagadas e escuras do estilo sombrio.
shader_type canvas_item;

uniform sampler2D mapa : filter_nearest, repeat_disable;
uniform vec2 centro = vec2(0.5);  // onde o jogador está, de 0 a 1 no mapa
uniform float alcance = 0.33;  // fração do mapa que cabe no círculo

void fragment() {
	vec2 p = UV - 0.5;
	if (length(p) > 0.5) {
		discard;
	}
	vec3 cor = texture(mapa, centro + p * alcance).rgb;
	float luz = dot(cor, vec3(0.3, 0.59, 0.11));
	cor = mix(cor, vec3(luz), 0.55) * 0.62;
	// borda de dentro mais escura
	cor *= 1.0 - smoothstep(0.38, 0.5, length(p)) * 0.5;
	COLOR = vec4(cor, 1.0);
}
