// Sol, lua e nuvens: figuras chapadas no céu, sem luz nem neblina, que podem
// ser tingidas conforme a hora do dia.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform vec4 tinta : source_color = vec4(1.0);

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = cor.rgb * tinta.rgb;
	ALPHA = cor.a * tinta.a;
}
