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
##   na_mao   como a mão segura: {"imagem" (opcional: desenho maior para a
##            mão; sem ela usa o ícone), "escala", "angulo" (graus), "pega"
##            (ponto do desenho, de 0 a 1, que fica no meio do punho),
##            "frente" (opcional: true desenha na frente dos dedos, para
##            coisas pequenas como a pedra; sem ele, o item passa por trás)}.
##            Sem ele, NA_MAO.

const DADOS := {
	"linguica": {"nome": "Linguiça", "icone": "res://arte/itens/linguica.png", "pilha": 20, "cura": 10.0,
		"na_mao": {"imagem": "res://arte/itens/linguica_mao.png", "escala": 2.0, "angulo": -65.0, "pega": Vector2(0.5, 0.5)}},
	"madeira": {"nome": "Madeira", "icone": "res://arte/itens/madeira.png", "pilha": 20,
		"na_mao": {"escala": 1.8, "angulo": -10.0, "pega": Vector2(0.55, 0.6), "frente": true}},
	"pedra": {"nome": "Pedra", "icone": "res://arte/itens/pedra.png", "pilha": 20,
		"na_mao": {"escala": 1.6, "angulo": 0.0, "pega": Vector2(0.5, 0.6), "frente": true}},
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
