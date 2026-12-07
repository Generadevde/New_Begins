// Sol, lua e nuvens: figuras chapadas no céu, sem luz nem neblina, que podem
// ser tingidas conforme a hora do dia. Saem quase sem cor, no estilo sombrio.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform vec4 tinta : source_color = vec4(1.0);
// tira parte da cor da arte em pixel; o resto vem da tinta da hora do dia
uniform float cinza = 0.35;

void fragment() {
	vec4 cor = texture(textura, UV);
	float luz = dot(cor.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(cor.rgb, vec3(luz), cinza) * tinta.rgb;
	ALPHA = cor.a * tinta.a;
}
