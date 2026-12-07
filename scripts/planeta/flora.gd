class_name Flora
extends RefCounted
## Tabela de plantas: quais existem, que tamanho têm e em que bioma nascem.
## Para um bioma ganhar vegetação nova, basta pôr a arte em arte/ e uma linha aqui.

const SHADER := preload("res://shaders/sprite_mundo.gdshader")

## altura em metros, balanço do vento, quanto afunda no chão e raio do tronco
## (0 = não bloqueia o jogador).
const TIPOS := {
	"carvalho": {"textura": "res://arte/arvores/carvalho_03.png", "altura": 11.0, "balanco": 0.0, "afunda": 0.25, "tronco": 0.9},
	"pinheiro": {"textura": "res://arte/arvores/pinheiro_02.png", "altura": 14.0, "balanco": 0.0, "afunda": 0.15, "tronco": 0.5},
	"arvore_outono": {"textura": "res://arte/arvores/arvore_outono_02.png", "altura": 12.0, "balanco": 0.0, "afunda": 0.15, "tronco": 0.4},
	"arbusto": {"textura": "res://arte/vegetacao/arbusto_01.png", "altura": 1.7, "balanco": 0.03, "afunda": 0.05, "tronco": 0.0},
	"capim": {"textura": "res://arte/vegetacao/capim_01.png", "altura": 0.8, "balanco": 0.06, "afunda": 0.03, "tronco": 0.0},
	"flores": {"textura": "res://arte/vegetacao/flores_01.png", "altura": 0.55, "balanco": 0.02, "afunda": 0.04, "tronco": 0.0},
	"pedra": {"textura": "res://arte/itens/pedra_chao.png", "altura": 0.45, "balanco": 0.0, "afunda": 0.03, "tronco": 0.0},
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

const PONTOS_POR_PEDACO := 110  ## quantos pontos são sorteados em cada pedaço

static var _malhas := {}


## Quadro com a textura da planta, pronto para um MultiMesh. Feito uma vez só
## por tipo e reaproveitado por todos os pedaços.
static func malha(tipo: String) -> QuadMesh:
	if not _malhas.has(tipo):
		var dados: Dictionary = TIPOS[tipo]
		var textura: Texture2D = load(dados["textura"])
		var altura: float = dados["altura"]
		var quadro := QuadMesh.new()
		quadro.size = Vector2(altura * textura.get_width() / float(textura.get_height()), altura)
		quadro.center_offset = Vector3(0.0, altura / 2.0 - float(dados["afunda"]), 0.0)
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("textura", textura)
		material.set_shader_parameter("balanco", float(dados["balanco"]) * altura)
		# árvores ficam sempre em pé (são altas, a gente olha de lado); o
		# resto inclina para trás quando se olha de cima
		material.set_shader_parameter("inclina_max", 0.0 if float(dados["tronco"]) > 0.0 else 1.3)
		material.set_shader_parameter("meio", altura * 0.5)
		quadro.material = material
		_malhas[tipo] = quadro
	return _malhas[tipo]
