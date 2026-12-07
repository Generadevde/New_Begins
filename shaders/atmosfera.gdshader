// Gradação de cor do mundo: uma passada só, sem desfoque, sobre a imagem
// inteira do mundo 3D (terreno, sprites, céu). O HUD não passa por aqui.
// As mãos do jogador usam o mesmo shader, com `luz` fazendo o papel da
// iluminação da cena, já que elas são desenhadas fora do mundo.
shader_type canvas_item;

uniform vec3 tinta : source_color = vec3(1.0);
uniform float saturacao = 1.0;
uniform float contraste = 1.0;
uniform float brilho = 1.0;
uniform vec3 luz : source_color = vec3(1.0);
// quanto as luzes quentes (fogo, tocha) escapam da gradação: de noite a tinta
// azulada e a falta de cor não apagam o laranja da chama
uniform float luzes_quentes = 0.0;

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec3 cor = original.rgb * luz;
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(cinza), cor, saturacao);
	cor = (cor - 0.5) * contraste + 0.5;
	cor *= tinta * brilho;
	vec3 o = original.rgb;
	float quente = smoothstep(0.04, 0.25, o.r - o.b) * smoothstep(0.12, 0.45, o.r);
	cor = mix(cor, o * 1.1, quente * luzes_quentes);
	COLOR = vec4(clamp(cor, 0.0, 1.0), original.a);
}
