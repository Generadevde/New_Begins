class_name Golpe
extends Node
## Golpes do jogador. Cada golpe é uma linha da tabela GOLPES: os quadros da
## animação e quanto dura cada um, em que quadro o golpe pega, dano, alcance e
## quanto fôlego gasta. Aqui fica só a lógica (quando pega e em quê); quem
## desenha a mão é o HUD, que lê `quadro` e `avanco()`.
##
## Para algo poder levar golpe (bicho, pessoa, objeto), basta ser um Node3D no
## grupo "atingivel", com `raio_do_corpo` e a função
## `receber_golpe(dano: float, de_onde: Vector3)`. As árvores em pé levam o
## golpe pelo planeta (vida, tombar) e, caídas, viram ArvoreCaida. O golpe acerta o que estiver
## à frente do jogador, num leque de ANGULO_DO_GOLPE graus, sem precisar mirar
## para baixo nos bichos baixos.

signal acertou(o_que: String, ponto: Vector3)

const GOLPES := {
	"soco": {
		"quadros": "res://arte/hud/soco_%02d.png",
		## ponto da imagem que fica preso no canto da tela: o canto de baixo da
		## manga original (ver ferramentas/tratar_golpes.py)
		"ancora": Vector2(70, 122),
		"duracoes": [0.04, 0.04, 0.05, 0.05, 0.05, 0.09, 0.06, 0.08],
		"impacto": 5,  ## quadro (contando do zero) em que o golpe pega
		"dano": 5.0,
		"alcance": 1.9,  ## metros a partir dos olhos
		"folego": 6.0,
		## quanto a mão anda para o meio da tela em cada quadro (0 a 1)
		"avanco": [0.0, 0.05, 0.15, 0.3, 0.7, 1.0, 0.55, 0.15],
	},
}
const ANGULO_DO_GOLPE := 50.0
const PARADA_NO_IMPACTO := 0.06  ## segundos que a mão "segura" quando acerta algo

var jogador: Jogador
var ativo := false
var nome := ""
var quadro := 0
var cansado := false  ## golpe dado sem fôlego: mais lento e mais fraco

var _tempo := 0.0
var _pegou := false
var _proximo := ""  ## golpe pedido enquanto o atual terminava
var _texturas := {}


## Começa o golpe. Se outro estiver no fim, guarda o pedido para logo depois.
func comecar(qual: String) -> void:
	if ativo:
		if quadro >= GOLPES[nome]["impacto"]:
			_proximo = qual
		return
	var dados: Dictionary = GOLPES[qual]
	cansado = jogador.folego < float(dados["folego"])
	jogador.folego = maxf(jogador.folego - float(dados["folego"]), 0.0)
	nome = qual
	ativo = true
	quadro = 0
	_tempo = 0.0
	_pegou = false


## Textura do quadro atual da animação.
func textura() -> Texture2D:
	var chave := "%s_%d" % [nome, quadro]
	if not _texturas.has(chave):
		_texturas[chave] = load(GOLPES[nome]["quadros"] % (quadro + 1))
	return _texturas[chave]


## Ponto da imagem do quadro que fica preso no canto da tela.
func ancora() -> Vector2:
	return GOLPES[nome]["ancora"]


## Quanto a mão está avançada para o meio da tela agora (0 a 1).
func avanco() -> float:
	return float(GOLPES[nome]["avanco"][quadro]) if ativo else 0.0


func _process(delta: float) -> void:
	if not ativo:
		return
	var dados: Dictionary = GOLPES[nome]
	_tempo += delta
	var duracao := float(dados["duracoes"][quadro]) * (1.5 if cansado else 1.0)
	if _tempo < duracao:
		return
	_tempo -= duracao
	quadro += 1
	if quadro == int(dados["impacto"]) and not _pegou:
		_pegou = true
		if _acertar(dados):
			_tempo -= PARADA_NO_IMPACTO
	if quadro >= dados["duracoes"].size():
		ativo = false
		quadro = 0
		if not _proximo.is_empty():
			var seguinte := _proximo
			_proximo = ""
			comecar(seguinte)


## Vê o que está na frente dos olhos, até o alcance do golpe.
func _acertar(dados: Dictionary) -> bool:
	var camera := jogador.get_viewport().get_camera_3d()
	var origem := camera.global_position
	var frente := -camera.global_basis.z
	var alcance := float(dados["alcance"])
	var dano := float(dados["dano"]) * (0.5 if cansado else 1.0)

	# primeiro os seres: o mais perto dentro do leque à frente do jogador
	var cima := jogador.cima()
	var rumo := frente - cima * frente.dot(cima)
	rumo = rumo.normalized() if rumo.length_squared() > 0.0001 else jogador.frente
	var melhor: Node3D = null
	var mais_perto := INF
	for ser: Node3D in jogador.get_tree().get_nodes_in_group("atingivel"):
		var fora := ser.global_position - jogador.global_position
		fora -= cima * fora.dot(cima)
		var d := fora.length() - float(ser.get("raio_do_corpo"))
		if d < alcance and d < mais_perto and rad_to_deg(rumo.angle_to(fora)) < ANGULO_DO_GOLPE:
			mais_perto = d
			melhor = ser
	if melhor != null:
		melhor.receber_golpe(dano, jogador.global_position)
		jogador.tremer(1.0)
		acertou.emit("ser", melhor.global_position)
		return true

	# depois o chão, pelo corpo de colisão do terreno
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem + frente * alcance)
	var achou := jogador.get_world_3d().direct_space_state.intersect_ray(pergunta)
	var distancia := alcance
	var o_que := ""
	var ponto := Vector3.ZERO
	var arvore: Array = []
	if not achou.is_empty():
		distancia = origem.distance_to(achou["position"])
		ponto = achou["position"]
		o_que = "chao"

	# as árvores não têm corpo de colisão: o tronco é conferido pela conta
	for tronco: Array in jogador.planeta.troncos_perto(origem):
		var base: Vector3 = tronco[0]
		var raio: float = tronco[1] + 0.15
		var passo := 0.0
		while passo < distancia:
			var p := origem + frente * passo
			var fora := p - base
			var altura := fora.dot(cima)
			if altura > 0.0 and altura < 6.0 and (fora - cima * altura).length() < raio:
				distancia = passo
				o_que = "arvore"
				ponto = p
				arvore = tronco
				break
			passo += 0.1

	if o_que.is_empty():
		return false
	if not arvore.is_empty():
		jogador.planeta.bater_na_arvore(arvore[2], arvore[0], dano, jogador.global_position)
	jogador.tremer(0.5 if o_que == "chao" else 1.0)
	acertou.emit(o_que, ponto)
	return true
