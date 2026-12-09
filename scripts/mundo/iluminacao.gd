class_name Iluminacao
extends Node3D
## A luz que o jogo "sente" em cada ponto (de 0 escuro a 1 claro). É ela que
## decide onde os bichos nascem e quando o esqueleto desmonta. Usa as mesmas
## coisas que iluminam a tela, então o que se vê bate com o que o jogo sente:
##
##   sol (e um fiozinho de lua): só conta se o caminho até ele estiver livre.
##     A copa de cada árvore no caminho tira uma parte; o chão (morro) e as
##     coisas sólidas (construções, quando vierem) tapam tudo. Mais a luz do
##     céu aberto logo acima do ponto.
##   fontes de luz (FonteDeLuz: tochas e o que vier): fortes de perto, fracas
##     de longe, tapadas se houver algo sólido no meio.
##
## Também cuida da sombra das tochas: só as mais perto da câmera projetam
## sombra, porque sombra de luz assim pesa.

const COPA_TAPA := 0.45  ## quanto da luz cada copa de árvore no caminho segura
const ALCANCE_DO_SOL := 40.0  ## metros de raio olhados no caminho do sol
const LUA := 0.06  ## luz da lua no céu aberto (continua escuro)
const SOMBRAS := 2  ## quantas fontes de luz, as mais perto, projetam sombra

var ceu: Ceu
var planeta: Planeta

var _conta := 0.0
var _medir_coberto := 0.0
var _coberto_alvo := 0.0


func preparar(o_ceu: Ceu, o_planeta: Planeta) -> void:
	ceu = o_ceu
	planeta = o_planeta


## Quanta luz tem no ponto, de 0 a 1. Com `com_fontes` falso, só a do céu
## (sol, céu aberto e lua), sem tochas nem fogueiras.
func luz_em(ponto: Vector3, com_fontes := true) -> float:
	var cima := ponto.normalized()
	var olho := ponto + cima * 0.6
	var dia := ceu.luz_do_dia()
	var natural := 0.0
	var aberto := 1.0 - _tapado(olho, cima, 30.0)
	if dia > 0.0:
		var direto := 1.0 - _tapado(olho, ceu.direcao_do_sol(), ALCANCE_DO_SOL)
		natural = dia * (0.65 * direto + 0.35 * aberto)
	natural += LUA * (1.0 - dia) * aberto
	if not com_fontes:
		return clampf(natural, 0.0, 1.0)
	var fontes := 0.0
	for fonte: FonteDeLuz in get_tree().get_nodes_in_group(FonteDeLuz.GRUPO):
		if not fonte.is_visible_in_tree():
			continue
		var d := fonte.global_position.distance_to(ponto)
		if d >= fonte.raio:
			continue
		var perto := pow(1.0 - d / fonte.raio, 1.5) * fonte.forca
		if _solido_entre(olho, fonte.global_position):
			continue
		fontes += perto
	return clampf(natural + fontes, 0.0, 1.0)


## Quanto o ponto está coberto pelo chão (0 a 1): raios para cima e em volta,
## só contra coisa sólida (copa de árvore não conta: embaixo dela é dia).
func _cobertura(ponto: Vector3) -> float:
	var cima := ponto.normalized()
	# só debaixo da terra de verdade (caverna, túnel): debaixo de um teto que
	# o jogador construiu continua sendo dia lá fora
	if planeta.gerador.altitude(cima) - (ponto.length() - planeta.raio) < 3.0:
		return 0.0
	var base := Planeta.base_local(cima)
	var tapados := 0
	var raios := [cima, (cima + base.x * 0.7).normalized(), (cima - base.x * 0.7).normalized(),
		(cima + base.z * 0.7).normalized(), (cima - base.z * 0.7).normalized()]
	var espaco := get_world_3d().direct_space_state
	var subsolo: Node = planeta.subsolo
	for r: Vector3 in raios:
		# só o próprio chão conta: dentro de uma casa ainda é dia
		var pergunta := PhysicsRayQueryParameters3D.create(ponto, ponto + r * 40.0, Jogador.CAMADA_DO_MUNDO)
		var achou := espaco.intersect_ray(pergunta)
		if not achou.is_empty() and subsolo != null and subsolo.is_ancestor_of(achou["collider"]):
			tapados += 1
	return smoothstep(1.0, 5.0, float(tapados))


## Quanto o caminho do ponto, na direção dada, está tapado (0 livre, 1 tapado).
func _tapado(de: Vector3, direcao: Vector3, comprimento: float) -> float:
	var ate := de + direcao * comprimento
	if _solido_entre(de, ate):
		return 1.0
	var tapa := 0.0
	for copa: Array in planeta.copas_perto(de, comprimento):
		if _cruza_esfera(de, direcao, comprimento, copa[0], copa[1]):
			tapa += COPA_TAPA
			if tapa >= 1.0:
				return 1.0
	return tapa


## Tem chão ou coisa sólida entre os dois pontos?
func _solido_entre(a: Vector3, b: Vector3) -> bool:
	var espaco := get_world_3d().direct_space_state
	var pergunta := PhysicsRayQueryParameters3D.create(a, b, Jogador.CAMADA_DO_MUNDO)
	return not espaco.intersect_ray(pergunta).is_empty()


static func _cruza_esfera(de: Vector3, direcao: Vector3, comprimento: float, centro: Vector3, raio: float) -> bool:
	var ate_centro := centro - de
	var t := clampf(ate_centro.dot(direcao), 0.0, comprimento)
	return (de + direcao * t).distance_squared_to(centro) < raio * raio


func _process(delta: float) -> void:
	# o céu escurece quando a câmera entra debaixo da terra (caverna, buraco fundo)
	var camera_agora := get_viewport().get_camera_3d()
	if camera_agora != null:
		_medir_coberto -= delta
		if _medir_coberto <= 0.0:
			_medir_coberto = 0.25
			_coberto_alvo = _cobertura(camera_agora.global_position)
		ceu.coberto = move_toward(ceu.coberto, _coberto_alvo, delta * 0.8)
	_conta -= delta
	if _conta > 0.0:
		return
	_conta = 0.5
	# sombra só nas fontes mais perto da câmera
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var fontes := get_tree().get_nodes_in_group(FonteDeLuz.GRUPO)
	fontes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(camera.global_position) < b.global_position.distance_squared_to(camera.global_position))
	for i in fontes.size():
		(fontes[i] as FonteDeLuz).shadow_enabled = i < SOMBRAS
