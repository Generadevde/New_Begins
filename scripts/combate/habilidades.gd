class_name Habilidades
extends RefCounted
## A árvore de habilidades (tecla T). Cada habilidade é um losango; o jogador
## começa na base ("raiz", já aprendida) e cada uma precisa da de baixo (pai).
## Custa pontos de habilidade, e cada nível dá 1 ponto.
##
## "onde" é a posição na árvore: x para os lados (0 = tronco do meio), y para
## cima (0 = base). "ativa": true é habilidade de usar (vai num dos atalhos,
## Q ou R, arrastando da árvore), com "recarga" em segundos.

const ARVORE := {
	"raiz": {"nome": "Despertar", "texto": "O começo de tudo.", "custo": 0, "pai": "", "onde": Vector2(0, 0)},
	"punho_firme": {"nome": "Punho firme", "texto": "+10% de dano no soco (mão livre).", "custo": 1, "pai": "raiz", "onde": Vector2(0, 1),
		"soco": 0.10},
	"investida_fatal": {"nome": "Investida fatal", "texto": "Ativa: avança uns 4,5 m; o primeiro que bater leva o dobro do dano da mão e é empurrado 2 a 3 blocos.",
		"custo": 1, "pai": "punho_firme", "onde": Vector2(0, 2), "ativa": true, "recarga": 45.0},
	"golpe_pesado": {"nome": "Golpe pesado", "texto": "Passiva: +5% de dano em tudo o que você bate (bichos e monstros).",
		"custo": 1, "pai": "punho_firme", "onde": Vector2(-1, 2), "dano": 0.05},
	# velocidade: o galho do lado da força
	"passo_ligeiro": {"nome": "Passo ligeiro", "texto": "+5% de velocidade (andando, correndo e nadando).",
		"custo": 1, "pai": "raiz", "onde": Vector2(1.5, 1), "velocidade": 0.05},
	"passo_veloz": {"nome": "Passo veloz", "texto": "+10% de velocidade (soma com o Passo ligeiro).",
		"custo": 1, "pai": "passo_ligeiro", "onde": Vector2(1.5, 2), "velocidade": 0.10},
	"pes_de_vento": {"nome": "Pés de vento", "texto": "+15% de velocidade (com as duas de antes: 30% ao todo).",
		"custo": 1, "pai": "passo_veloz", "onde": Vector2(1.5, 3), "velocidade": 0.15},
}


## O que a habilidade `id` soma no efeito `efeito` (0 se não mexe nele).
static func efeito(aprendidas: Array, nome_do_efeito: String) -> float:
	var total := 0.0
	for id: String in aprendidas:
		total += float(ARVORE.get(id, {}).get(nome_do_efeito, 0.0))
	return total


static func ativa(id: String) -> bool:
	return ARVORE.get(id, {}).get("ativa", false)


## O desenhinho de dentro do losango da habilidade.
static func desenhar_icone(c: CanvasItem, id: String, meio: Vector2, escala: float, cor: Color, fundo: Color) -> void:
	match id:
		"raiz":
			c.draw_circle(meio, 6.0 * escala, cor)
		"punho_firme":
			c.draw_rect(Rect2(meio + Vector2(-8, -6) * escala, Vector2(16, 12) * escala), cor)
			for k in 4:
				var x := (-8 + k * 4 + 2) * escala
				c.draw_line(meio + Vector2(x, -6 * escala), meio + Vector2(x, -1 * escala), fundo, maxf(escala, 1.0))
		"golpe_pesado":
			# punho com três riscos de impacto
			c.draw_rect(Rect2(meio + Vector2(-6, -3) * escala, Vector2(12, 10) * escala), cor)
			for k in 3:
				var a := -2.2 + k * 0.6
				var de := meio + Vector2(cos(a), sin(a)) * 10.0 * escala
				c.draw_line(de, de + Vector2(cos(a), sin(a)) * 5.0 * escala, cor, 2.0 * escala)
		"passo_ligeiro", "passo_veloz", "pes_de_vento":
			# pegada com riscos de vento (1, 2 ou 3 riscos)
			var riscos := {"passo_ligeiro": 1, "passo_veloz": 2, "pes_de_vento": 3}[id] as int
			var sola := PackedVector2Array([meio + Vector2(2, -9) * escala, meio + Vector2(7, -5) * escala, meio + Vector2(6, 8) * escala,
				meio + Vector2(1, 9) * escala, meio + Vector2(-1, 0) * escala])
			c.draw_colored_polygon(sola, cor)
			for k in riscos:
				var y := (-6 + k * 6) * escala
				c.draw_line(meio + Vector2(-12 * escala, y), meio + Vector2(-4 * escala, y), cor, 2.0 * escala)
		"investida_fatal":
			# seta com rastro: o avanço
			for k in 3:
				var y := (-6 + k * 6) * escala
				c.draw_line(meio + Vector2(-12 * escala, y), meio + Vector2(-2 * escala, y), Color(cor, 0.45 + k * 0.0), 2.0 * escala)
			var ponta := PackedVector2Array([meio + Vector2(-1, -9) * escala, meio + Vector2(12, 0) * escala, meio + Vector2(-1, 9) * escala])
			c.draw_colored_polygon(ponta, cor)
