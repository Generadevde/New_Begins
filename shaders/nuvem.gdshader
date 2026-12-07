// Nuvens 3D low poly: cada face toma a luz do sol (ou da lua) pelo seu lado,
// sem a luz do motor, e longe se apaga na cor do horizonte.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled;

uniform vec3 sol = vec3(0.0, 1.0, 0.0);  // de onde vem a luz, no mundo
uniform vec3 cor_luz : source_color = vec3(1.0);
uniform vec3 cor_sombra : source_color = vec3(0.6, 0.65, 0.75);
uniform vec3 horizonte : source_color = vec3(0.75, 0.85, 0.95);
uniform float longe_de = 1200.0;
uniform float longe_ate = 2600.0;

varying vec3 normal_mundo;
varying vec3 ponto_mundo;

void vertex() {
	normal_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ponto_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float l = dot(normalize(normal_mundo), sol) * 0.5 + 0.5;
	vec3 cor = mix(cor_sombra, cor_luz, smoothstep(0.2, 0.95, l));
	float d = length(ponto_mundo - CAMERA_POSITION_WORLD);
	cor = mix(cor, horizonte, smoothstep(longe_de, longe_ate, d) * 0.85);
	ALBEDO = cor;
}
