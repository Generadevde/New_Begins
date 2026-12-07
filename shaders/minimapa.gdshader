// Minimapa: mostra um círculo do mapa do mundo em volta do jogador, com o relevo
// sombreado (as cores já vêm do jeito do chão do jogo).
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
	cor *= 0.9;
	// borda de dentro mais escura
	cor *= 1.0 - smoothstep(0.38, 0.5, length(p)) * 0.5;
	COLOR = vec4(cor, 1.0);
}
