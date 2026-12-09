// Seres low poly: igual ao lowpoly.gdshader, mais o clarão vermelho do golpe
// e o sumiço aos poucos (some em pontinhos, sem transparência).
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform bool brilha = false;
uniform float clarao = 0.0;
uniform float opacidade = 1.0;
uniform vec3 tinta = vec3(0.0);  // variante: a cor do atributo
uniform float tinta_forca = 0.0;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	if (opacidade < 1.0 && acaso(floor(FRAGCOORD.xy)) > opacidade) {
		discard;
	}
	vec3 cor = pow(COLOR.rgb, vec3(1.0 / 2.2));
	// variante: a cor do atributo tinge o corpo (mantendo o claro e o escuro)
	float luz = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(cor, tinta * (0.35 + 1.1 * luz), tinta_forca);
	ALBEDO = mix(cor, vec3(0.9, 0.12, 0.08), clarao * 0.7);
	ROUGHNESS = 0.9;
	if (brilha) {
		EMISSION = mix(COLOR.rgb, tinta, tinta_forca) * COLOR.a * 16.0;
	}
	EMISSION += vec3(0.5, 0.05, 0.0) * clarao;
}
