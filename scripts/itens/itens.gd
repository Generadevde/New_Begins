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
##   luz      ilumina (na mão e posta no chão): {"raio" (metros), "forca" (1 =
##            claro como o dia bem do lado)}. Ver FonteDeLuz e Iluminacao.
##   constroi o que vira quando, segurando o item, se clica no chão
##            (ver Construcao)
##   de_onde  como se consegue na natureza (texto do catálogo; os que saem
##            de receita o catálogo acha sozinho)
##   modelo   modelo 3D (.glb em modelos/itens/): na mão e no chão
##   na_mao   como a mão segura: {"giro" (graus em x, y, z, a partir do
##            item em pé no punho), "desvio" (metros, nos eixos do punho),
##            "escala", "entre_maos" (itens de duas mãos: metros ao longo do
##            cabo, da mão direita até a esquerda)}. Sem ele, NA_MAO.

const DADOS := {
	"linguica": {"nome": "Linguiça", "icone": "res://arte/itens/linguica.png", "de_onde": "Cai do porco quando ele morre (2 a 5).", "pilha": 20, "cura": 10.0,
		"modelo": "res://modelos/itens/linguica.glb", "na_mao": {"giro": Vector3(-55, 0, 20)}},
	"madeira": {"nome": "Tora de madeira", "icone": "res://arte/itens/madeira.png", "de_onde": "Cai da árvore derrubada (3 a 8 por árvore): bate até ela cair e continua batendo no tronco.", "pilha": 20,
		"modelo": "res://modelos/itens/madeira.glb", "na_mao": {"giro": Vector3(-15, 0, 0)}},
	"pedra": {"nome": "Pedra", "icone": "res://arte/itens/pedra.png", "de_onde": "Espalhada pelo chão, mais nas planícies e montanhas: clique para pegar.", "pilha": 20,
		"modelo": "res://modelos/itens/pedra.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"madeira_refinada": {"nome": "Madeira refinada", "icone": "res://arte/itens/madeira_refinada.png", "pilha": 20,
		"modelo": "res://modelos/itens/madeira_refinada.glb", "na_mao": {"giro": Vector3(-20, 0, 0)}},
	"cabo": {"nome": "Cabo de madeira", "icone": "res://arte/itens/cabo.png", "pilha": 20,
		"modelo": "res://modelos/itens/cabo.glb", "na_mao": {"giro": Vector3(-30, 0, 0)}},
	"resina": {"nome": "Resina vegetal", "icone": "res://arte/itens/resina.png", "de_onde": "Quebrando os arbustos (2 a 4 por arbusto).", "pilha": 20,
		"modelo": "res://modelos/itens/resina.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.045, 0.01)}},
	"faca": {"nome": "Faca simples", "icone": "res://arte/itens/faca.png", "pilha": 1,
		"arma": {"dano": 8.0, "recarga": 0.8, "alcance": 1.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/faca.glb", "na_mao": {"giro": Vector3(-25, 0, 0)}},
	"machado_de_pedra": {"nome": "Machado de pedra", "icone": "res://arte/itens/machado_de_pedra.png", "pilha": 1, "duas_maos": true,
		"arma": {"dano": 20.0, "recarga": 1.5, "alcance": 2.9, "golpe": "diagonal", "bonus_madeira": 1.3},
		"modelo": "res://modelos/itens/machado_de_pedra.glb", "na_mao": {"entre_maos": 0.34}},
	"lanca": {"nome": "Lança", "icone": "res://arte/itens/lanca.png", "pilha": 1, "duas_maos": true,
		"arma": {"dano": 15.0, "recarga": 1.2, "alcance": 3.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/lanca.glb", "na_mao": {"entre_maos": 0.5}},
	"tocha": {"nome": "Tocha", "icone": "res://arte/itens/tocha.png", "pilha": 20, "constroi": "tocha", "luz": {"raio": 9.0, "forca": 1.0},
		"modelo": "res://modelos/itens/tocha.glb", "na_mao": {"giro": Vector3(-28, 0, 12), "escala": 0.75}},
	"bancada": {"nome": "Bancada de trabalho primitiva", "icone": "res://arte/itens/bancada.png", "pilha": 1,
		"constroi": "bancada",
		"modelo": "res://modelos/itens/bancada.glb", "na_mao": {"giro": Vector3(0, 0, 0), "escala": 0.25, "desvio": Vector3(0, 0.05, 0)}},
}

## Jeito de segurar quando o item não diz o seu.
const NA_MAO := {"giro": Vector3(-20, 0, 0)}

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


## Modelo 3D do item.
static func modelo(id: String) -> String:
	return dados(id).get("modelo", "res://modelos/itens/pedra.glb")
