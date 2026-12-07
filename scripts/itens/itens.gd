class_name Itens
extends RefCounted
## Tabela dos itens do jogo. Um item novo é uma linha nova aqui e um ícone em
## arte/itens/.
##
##   nome     como aparece para o jogador
##   icone    imagem (também usada no chão)
##   pilha    quantos cabem num espaço da barra
##   cura     vida que devolve ao ser comido (0 = não se come)
##   equipa   onde se veste: "cabeca", "tronco", "pernas", "maos" ou
##            "acessorio" (anéis e brincos). Sem ele, não se equipa.
##   duas_maos  true se o item ocupa as duas mãos (a outra mão pega junto)
##   arma     golpe com o item: {"dano", "recarga" (segundos entre golpes),
##            "alcance" (metros a partir dos olhos; o soco alcança 1,9),
##            "golpe" (animação: "estocada" fura para a frente, "diagonal"
##            corta de cima para baixo), "bonus_madeira" (opcional: dano vezes
##            isso em árvores e coisas de madeira)}
##   constroi o que vira quando, segurando o item, se clica no chão
##            (ver Construcao)
##   na_mao   como a mão segura: {"imagem" (opcional: desenho maior para a
##            mão; sem ela usa o ícone), "escala", "angulo" (graus), "pega"
##            (ponto do desenho, de 0 a 1, que fica no meio do punho),
##            "frente" (opcional: true desenha na frente dos dedos, para
##            coisas pequenas como a pedra; sem ele, o item passa por trás),
##            "entre_maos" (itens de duas mãos: distância na tela, ao longo do
##            cabo, da mão direita até a esquerda)}.
##            Sem ele, NA_MAO.

const DADOS := {
	"linguica": {"nome": "Linguiça", "icone": "res://arte/itens/linguica.png", "pilha": 20, "cura": 10.0,
		"na_mao": {"imagem": "res://arte/itens/linguica_mao.png", "escala": 2.0, "angulo": -65.0, "pega": Vector2(0.5, 0.5)}},
	"madeira": {"nome": "Tora de madeira", "icone": "res://arte/itens/madeira.png", "pilha": 20,
		"na_mao": {"imagem": "res://arte/itens/madeira_mao.png", "escala": 2.0, "angulo": -10.0, "pega": Vector2(0.5, 0.85), "frente": true}},
	"pedra": {"nome": "Pedra", "icone": "res://arte/itens/pedra.png", "pilha": 20,
		"na_mao": {"imagem": "res://arte/itens/pedra_mao.png", "escala": 2.0, "angulo": 0.0, "pega": Vector2(0.5, 0.85), "frente": true}},
	"madeira_refinada": {"nome": "Madeira refinada", "icone": "res://arte/itens/madeira_refinada.png", "pilha": 20,
		"na_mao": {"imagem": "res://arte/itens/madeira_refinada_mao.png", "escala": 2.0, "angulo": 0.0, "pega": Vector2(0.5, 0.85), "frente": true}},
	"cabo": {"nome": "Cabo de madeira", "icone": "res://arte/itens/cabo.png", "pilha": 20,
		"na_mao": {"imagem": "res://arte/itens/cabo_mao.png", "escala": 2.0, "angulo": -20.0, "pega": Vector2(0.5, 0.55)}},
	"resina": {"nome": "Resina vegetal", "icone": "res://arte/itens/resina.png", "pilha": 20,
		"na_mao": {"imagem": "res://arte/itens/resina_mao.png", "escala": 2.0, "angulo": 0.0, "pega": Vector2(0.5, 0.8), "frente": true}},
	"faca": {"nome": "Faca simples", "icone": "res://arte/itens/faca.png", "pilha": 1,
		"arma": {"dano": 8.0, "recarga": 0.8, "alcance": 1.9, "golpe": "estocada"},
		"na_mao": {"imagem": "res://arte/itens/faca_mao.png", "escala": 2.0, "angulo": -20.0, "pega": Vector2(0.5, 0.8)}},
	"machado_de_pedra": {"nome": "Machado de pedra", "icone": "res://arte/itens/machado.png", "pilha": 1, "duas_maos": true,
		"arma": {"dano": 20.0, "recarga": 1.5, "alcance": 2.9, "golpe": "diagonal", "bonus_madeira": 1.3},
		"na_mao": {"imagem": "res://arte/itens/machado_mao.png", "escala": 2.0, "angulo": -25.0, "pega": Vector2(0.5, 0.9), "entre_maos": 170.0}},
	"lanca": {"nome": "Lança", "icone": "res://arte/itens/lanca.png", "pilha": 1, "duas_maos": true,
		"arma": {"dano": 15.0, "recarga": 1.2, "alcance": 3.9, "golpe": "estocada"},
		"na_mao": {"imagem": "res://arte/itens/lanca_mao.png", "escala": 2.0, "angulo": -52.0, "pega": Vector2(0.5, 0.86), "entre_maos": 200.0}},
	"bancada": {"nome": "Bancada de trabalho primitiva", "icone": "res://arte/itens/bancada.png", "pilha": 1,
		"constroi": "bancada",
		"na_mao": {"imagem": "res://arte/itens/bancada_mao.png", "escala": 2.0, "angulo": 0.0, "pega": Vector2(0.5, 0.9), "frente": true}},
}

## Jeito de segurar quando o item não diz o seu.
const NA_MAO := {"escala": 2.5, "angulo": -70.0, "pega": Vector2(0.5, 0.5)}

const TEMPO_NO_CHAO := 300.0  ## segundos até um item largado sumir (5 minutos)

static var _icones := {}


static func dados(id: String) -> Dictionary:
	return DADOS.get(id, {})


static func icone(id: String) -> Texture2D:
	if not _icones.has(id):
		_icones[id] = load(DADOS[id]["icone"])
	return _icones[id]


static func jeito_na_mao(id: String) -> Dictionary:
	return dados(id).get("na_mao", NA_MAO)


## Desenho do item na mão: o próprio, se houver, ou o ícone.
static func imagem_na_mao(id: String) -> Texture2D:
	var caminho: String = jeito_na_mao(id).get("imagem", "")
	if caminho.is_empty():
		return icone(id)
	if not _icones.has(caminho):
		_icones[caminho] = load(caminho)
	return _icones[caminho]
