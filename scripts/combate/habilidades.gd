class_name Habilidades
extends RefCounted
## A árvore de habilidades (tecla T). Cada habilidade é um losango; o jogador
## começa na base ("raiz", já aprendida) e cada uma precisa da de baixo (pai).
## Custa pontos de habilidade, e cada nível dá 1 ponto.
##
## "onde" é a posição na árvore: x para os lados (0 = tronco do meio), y para
## cima (0 = base).

const ARVORE := {
	"raiz": {"nome": "Despertar", "texto": "O começo de tudo.", "custo": 0, "pai": "", "onde": Vector2(0, 0)},
	"punho_firme": {"nome": "Punho firme", "texto": "+10% de dano no soco (mão livre).", "custo": 1, "pai": "raiz", "onde": Vector2(0, 1),
		"soco": 0.10},
}


## O que a habilidade `id` soma no efeito `efeito` (0 se não mexe nele).
static func efeito(aprendidas: Array, nome_do_efeito: String) -> float:
	var total := 0.0
	for id: String in aprendidas:
		total += float(ARVORE.get(id, {}).get(nome_do_efeito, 0.0))
	return total
