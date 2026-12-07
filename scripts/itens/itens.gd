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

const DADOS := {
	"linguica": {"nome": "Linguiça", "icone": "res://arte/itens/linguica.png", "pilha": 20, "cura": 10.0},
}

const TEMPO_NO_CHAO := 300.0  ## segundos até um item largado sumir (5 minutos)

static var _icones := {}


static func dados(id: String) -> Dictionary:
	return DADOS.get(id, {})


static func icone(id: String) -> Texture2D:
	if not _icones.has(id):
		_icones[id] = load(DADOS[id]["icone"])
	return _icones[id]
