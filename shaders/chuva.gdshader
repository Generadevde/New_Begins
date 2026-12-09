// Chuva, neve e o que o vento carrega (folhas, poeira), feitos numa caixa em
// volta da câmera. Cada pingo é uma instância do MultiMesh; a posição vem do
// INSTANCE_CUSTOM (sorteada uma vez) e cai/anda com o tempo, dando a volta
// na caixa. O nó acompanha a câmera, de pé no chão do lugar (y = cima).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 caixa = vec3(26.0, 18.0, 26.0);  // largura, altura, fundo
uniform float velocidade = 13.0;  // metros por segundo que cai
uniform vec2 vento = vec2(0.0);  // metros por segundo de lado (x, z da caixa)
uniform float esticar = 1.0;  // pingo: estica no rumo em que anda (neve: 0)
uniform float rodopio = 0.0;  // neve e folhas rodopiam
uniform vec4 cor : source_color = vec4(0.7, 0.76, 0.85, 0.35);
uniform vec4 cor2 : source_color = vec4(0.7, 0.76, 0.85, 0.35);  // segunda cor (folhas: verde e marrom)
uniform float luz = 1.0;  // quanto a cena está clara (noite escurece)
uniform float clarao = 0.0;  // o relâmpago acende tudo
uniform vec3 andou = vec3(0.0);  // quanto a câmera andou (a chuva fica parada no mundo)

varying float alfa;
varying float qual;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float lento = 0.75 + 0.5 * c.w;
	vec3 vel = vec3(vento.x, -velocidade, vento.y) * lento;
	vec3 p = c.xyz * caixa + vel * TIME - andou;
	// a volta na caixa (centrada na câmera; um pouco mais de altura em cima)
	p = mod(p, caixa) - caixa * vec3(0.5, 0.4, 0.5);
	// o formato: o pingo estica no rumo em que anda; neve e folhas rodopiam
	vec3 v = VERTEX;
	float ang = TIME * rodopio * (1.0 + c.w) + c.x * 40.0;
	if (rodopio > 0.0) {
		v.xy = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * v.xy;
		v.yz = mat2(vec2(cos(ang * 0.7), sin(ang * 0.7)), vec2(-sin(ang * 0.7), cos(ang * 0.7))) * v.yz;
	}
	vec3 rumo = normalize(vel);
	v = vec3(v.x, 0.0, v.z) + (-rumo) * v.y * esticar + vec3(0.0, v.y * (1.0 - esticar), 0.0);
	VERTEX = p + v;
	// some perto das paredes da caixa e bem em cima da câmera
	vec3 q = abs(p) / (caixa * 0.5);
	alfa = (1.0 - smoothstep(0.65, 1.0, max(q.x, q.z))) * smoothstep(1.0, 3.5, length(p));
	qual = c.w;
}

void fragment() {
	vec4 k = mix(cor, cor2, step(0.5, qual));
	ALBEDO = k.rgb * (0.25 + 0.75 * luz) + vec3(0.6, 0.65, 0.8) * clarao;
	ALPHA = k.a * alfa;
}
