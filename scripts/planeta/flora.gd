class_name Flora
extends RefCounted
## Tabela de plantas: quais existem, que tamanho têm e em que bioma nascem.
## Para um bioma ganhar vegetação nova, basta pôr a arte em arte/ e uma linha aqui.

## modelo (.glb), altura em metros (o modelo já vem nela), balanço do vento e
## raio do tronco (0 = não bloqueia o jogador).
const TIPOS := {
	"carvalho": {"modelo": "res://modelos/flora/carvalho.glb", "altura": 11.0, "balanco": 0.0, "tronco": 0.9},
	"pinheiro": {"modelo": "res://modelos/flora/pinheiro.glb", "altura": 14.0, "balanco": 0.0, "tronco": 0.5},
	"arvore_outono": {"modelo": "res://modelos/flora/arvore_outono.glb", "altura": 12.0, "balanco": 0.0, "tronco": 0.5},
	"arbusto": {"modelo": "res://modelos/flora/arbusto.glb", "altura": 1.3, "balanco": 0.05, "tronco": 0.0},
	"capim": {"modelo": "res://modelos/flora/capim.glb", "altura": 0.8, "balanco": 0.08, "tronco": 0.0},
	"flores": {"modelo": "res://modelos/flora/flores.glb", "altura": 0.55, "balanco": 0.04, "tronco": 0.0},
	"pedra": {"modelo": "res://modelos/flora/pedra.glb", "altura": 0.45, "balanco": 0.0, "tronco": 0.0},
}

## Plantas que os bichos comem.
const COMESTIVEIS := ["capim", "flores"]

## O que o jogador pega do chão com um clique, e o item que vira.
const PEGAVEIS := {"pedra": "pedra"}

## Plantas que quebram com golpe: vida e o que soltam (de x a y itens).
const QUEBRAVEIS := {
	"arbusto": {"vida": 10.0, "solta": "resina", "quantidade": Vector2i(2, 4)},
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
	GeradorDoPlaneta.Bioma.FLORESTA: {"carvalho": 0.22, "arbusto": 0.12, "capim": 0.15, "arvore_outono": 0.03, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.PINHEIRAL: {"pinheiro": 0.25, "arbusto": 0.04, "capim": 0.08, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.SAVANA: {"capim": 0.35, "arvore_outono": 0.03, "arbusto": 0.03, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.NEVE: {"pinheiro": 0.03, "pedra": 0.005},
	GeradorDoPlaneta.Bioma.MONTANHA: {"pedra": 0.05},
}

## Daqui para longe (metros até o pedaço) as árvores usam a versão simples.
const DISTANCIA_DE_LONGE := 90.0

const PONTOS_POR_PEDACO := 110  ## quantos pontos são sorteados em cada pedaço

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
