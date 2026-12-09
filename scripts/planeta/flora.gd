class_name Flora
extends RefCounted
## Tabela de plantas: quais existem, que tamanho têm e em que bioma nascem.
## Para um bioma ganhar vegetação nova, basta pôr a arte em arte/ e uma linha aqui.

## modelo (.glb), altura em metros (o modelo já vem nela), balanço do vento e
## raio do tronco (0 = não bloqueia o jogador).
const TIPOS := {
	"carvalho": {"modelo": "res://modelos/flora/carvalho.glb", "altura": 11.0, "balanco": 0.3, "tronco": 0.9},
	"pinheiro": {"modelo": "res://modelos/flora/pinheiro.glb", "altura": 14.0, "balanco": 0.45, "tronco": 0.5},
	"arvore_outono": {"modelo": "res://modelos/flora/arvore_outono.glb", "altura": 12.0, "balanco": 0.3, "tronco": 0.5},
	"arbusto": {"modelo": "res://modelos/flora/arbusto.glb", "altura": 1.3, "balanco": 0.05, "tronco": 0.0},
	"capim": {"modelo": "res://modelos/flora/capim.glb", "altura": 0.8, "balanco": 0.08, "tronco": 0.0},
	"flores": {"modelo": "res://modelos/flora/flores.glb", "altura": 0.55, "balanco": 0.04, "tronco": 0.0},
	"pedra": {"modelo": "res://modelos/flora/pedra.glb", "altura": 0.45, "balanco": 0.0, "tronco": 0.0},
	"samambaia": {"modelo": "res://modelos/flora/samambaia.glb", "altura": 0.75, "balanco": 0.06, "tronco": 0.0},
	"cogumelos": {"modelo": "res://modelos/flora/cogumelos.glb", "altura": 0.35, "balanco": 0.0, "tronco": 0.0},
	"tronco_caido": {"modelo": "res://modelos/flora/tronco_caido.glb", "altura": 1.0, "balanco": 0.0, "tronco": 0.0},
	"flores_campo": {"modelo": "res://modelos/flora/flores_campo.glb", "altura": 0.6, "balanco": 0.05, "tronco": 0.0},
	# lugares especiais: têm corpo de verdade (dá para subir) e não se derrubam
	"arvore_ancia": {"modelo": "res://modelos/flora/arvore_ancia.glb", "altura": 30.0, "balanco": 0.5, "tronco": 0.0},
	"arco_de_pedra": {"modelo": "res://modelos/flora/arco_de_pedra.glb", "altura": 11.0, "balanco": 0.0, "tronco": 0.0},
	"mirante": {"modelo": "res://modelos/flora/mirante.glb", "altura": 1.0, "balanco": 0.0, "tronco": 0.0},
	# Ex 0.28.0: árvores de fruta e as secas (e a muda, para as árvores novas do mundo)
	"macieira": {"modelo": "res://modelos/flora/macieira.glb", "altura": 7.5, "balanco": 0.25, "tronco": 0.45},
	"laranjeira": {"modelo": "res://modelos/flora/laranjeira.glb", "altura": 7.0, "balanco": 0.25, "tronco": 0.4},
	"arvore_seca": {"modelo": "res://modelos/flora/arvore_seca.glb", "altura": 9.0, "balanco": 0.05, "tronco": 0.6},
	"pinheiro_seco": {"modelo": "res://modelos/flora/pinheiro_seco.glb", "altura": 13.0, "balanco": 0.05, "tronco": 0.45},
	"muda_do_mundo": {"modelo": "res://modelos/flora/muda.glb", "altura": 0.6, "balanco": 0.1, "tronco": 0.0},
}

## Ciclo das árvores (Ex 0.28.0, pedido dele): muda 3 dias, jovem 6, adulta
## 21; depois seca e fica seca até ser cortada ou queimada. As do mundo
## começam com idades sorteadas (até IDADE_INICIAL dias), então a mata não
## seca toda junta. A adulta solta mudas em volta (Planeta), que fecham o ciclo.
const ARVORES := ["carvalho", "pinheiro", "arvore_outono", "macieira", "laranjeira"]
const CICLO := [3.0, 6.0, 21.0]  ## dias de muda, de jovem e de adulta
const IDADE_INICIAL := 30.0
const JOVEM := 0.5  ## tamanho da árvore jovem perto da adulta
enum Estagio { MUDA, JOVEM, ADULTA, SECA }
const SECA_DE := {"pinheiro": "pinheiro_seco", "carvalho": "arvore_seca", "arvore_outono": "arvore_seca", "macieira": "arvore_seca", "laranjeira": "arvore_seca"}
const FRUTA := {"macieira": "maca", "laranjeira": "laranja"}
## Árvores de fruta: nascem à parte (não mexem no sorteio das outras)
const PONTOS_DE_FRUTA := 14
const FRUTA_POR_BIOMA := {
	GeradorDoPlaneta.Bioma.FLORESTA: {"macieira": 0.18, "laranjeira": 0.14},
	GeradorDoPlaneta.Bioma.CAMPO: {"macieira": 0.05, "laranjeira": 0.04},
	GeradorDoPlaneta.Bioma.SAVANA: {"laranjeira": 0.05},
}


static func estagio(idade: float) -> Estagio:
	if idade < CICLO[0]:
		return Estagio.MUDA
	if idade < CICLO[0] + CICLO[1]:
		return Estagio.JOVEM
	if idade < CICLO[0] + CICLO[1] + CICLO[2]:
		return Estagio.ADULTA
	return Estagio.SECA


## Idade (dias) de uma árvore do mundo no dia dado: sorteada pela chave.
static func idade_natural(chave: String, dia: float) -> float:
	return dia + fposmod(float(hash(chave)) * 0.000137, 1.0) * IDADE_INICIAL

## Plantas com corpo de colisão de verdade (a malha inteira).
const SOLIDOS := ["arvore_ancia", "arco_de_pedra", "mirante", "tronco_caido"]

## Muda quando a vegetação muda de lugar (o salvamento esquece o que foi tirado).
const VERSAO := 2

## Plantas que os bichos comem.
const COMESTIVEIS := ["capim", "flores", "flores_campo"]

## O que o jogador pega do chão com um clique, e o item que vira.
const PEGAVEIS := {"pedra": "pedra"}

## Plantas que quebram com golpe: vida e o que soltam (de x a y itens).
const QUEBRAVEIS := {
	"arbusto": {"vida": 10.0, "solta": "resina", "quantidade": Vector2i(2, 4)},
	# a graminha quebra com um golpe e às vezes solta uma semente (Co 0.26.0)
	"capim": {"vida": 1.0, "solta": "", "quantidade": Vector2i(0, 0),
		"sementes": {"semente_milho": 0.05, "semente_trigo": 0.06, "semente_melancia": 0.04, "semente_abobora": 0.06}},
}

## Árvores: vida, quando tombam, quando começam a soltar madeira e quanta.
const ARVORE_VIDA := 100.0
const ARVORE_TOMBA := 70.0  ## com a vida neste ponto ou abaixo, a árvore cai
const ARVORE_SOLTA := 20.0  ## daqui para baixo o tronco caído vai soltando madeira
const ARVORE_MADEIRA := Vector2i(3, 8)

## Para cada bioma, a chance de cada planta nascer num ponto sorteado.
## Biomas que não aparecem aqui ainda não têm vegetação.
const POR_BIOMA := {
	# pedras: mais no campo e na montanha, poucas no resto
	GeradorDoPlaneta.Bioma.CAMPO: {"capim": 0.45, "flores": 0.12, "arbusto": 0.05, "carvalho": 0.025, "pedra": 0.03},
	# a mata é fechada: árvore, mato baixo, cogumelo e tronco caído
	GeradorDoPlaneta.Bioma.FLORESTA: {"carvalho": 0.3, "samambaia": 0.2, "arbusto": 0.12, "capim": 0.08, "arvore_outono": 0.03, "cogumelos": 0.04, "tronco_caido": 0.012, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.PINHEIRAL: {"pinheiro": 0.32, "samambaia": 0.1, "arbusto": 0.04, "capim": 0.05, "cogumelos": 0.025, "tronco_caido": 0.01, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.SAVANA: {"capim": 0.35, "arvore_outono": 0.03, "arbusto": 0.03, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.NEVE: {"pinheiro": 0.03, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.MONTANHA: {"pedra": 0.05},
}

## Daqui para longe (metros até o pedaço) as árvores usam a versão simples.
const DISTANCIA_DE_LONGE := 90.0

const PONTOS_POR_PEDACO := 260  ## quantos pontos são sorteados em cada pedaço
const PONTOS_DE_FLOR := 260  ## pontos extras, só valem nos campos floridos
const FORA_DA_MATA := 0.42  ## fora da floresta e do pinheiral só esta parte dos pontos vale
const BIOMAS_DE_MATA := [GeradorDoPlaneta.Bioma.FLORESTA, GeradorDoPlaneta.Bioma.PINHEIRAL]
const VAO_NA_MATA := 3.2  ## metros entre troncos na mata (fora dela, 5)

## Campo florido e clareira: o que nasce lá.
const NA_FLORADA := {"flores_campo": 0.62, "flores": 0.18, "capim": 0.18}
const NA_CLAREIRA := {"flores_campo": 0.25, "flores": 0.2, "capim": 0.4, "cogumelos": 0.02}

static var _formas := {}

## Forma de colisão (a malha inteira) dos lugares especiais. Feita uma vez por tipo.
static func forma(tipo: String) -> Shape3D:
	if not _formas.has(tipo):
		_formas[tipo] = malha(tipo).create_trimesh_shape()
	return _formas[tipo]


## Malha da planta, pronta para um MultiMesh. Lida uma vez só por tipo.
static func malha(tipo: String) -> Mesh:
	var dados: Dictionary = TIPOS[tipo]
	return Modelo.malha(dados["modelo"], float(dados["balanco"]))


## Versão com menos faces para ver de longe (só as árvores têm). Nula se não houver.
static func malha_de_longe(tipo: String) -> Mesh:
	var caminho := (TIPOS[tipo]["modelo"] as String).replace(".glb", "_longe.glb")
	if not ResourceLoader.exists(caminho):
		return null
	return Modelo.malha(caminho, float(TIPOS[tipo]["balanco"]))
