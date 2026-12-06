// Minimapa: mostra um círculo do mapa do mundo em volta do jogador.
shader_type canvas_item;

uniform sampler2D mapa : filter_nearest, repeat_disable;
uniform vec2 centro = vec2(0.5);  // onde o jogador está, de 0 a 1 no mapa
uniform float alcance = 0.33;  // fração do mapa que cabe no círculo

void fragment() {
	vec2 p = UV - 0.5;
	if (length(p) > 0.5) {
		discard;
	}
	COLOR = texture(mapa, centro + p * alcance);
}
