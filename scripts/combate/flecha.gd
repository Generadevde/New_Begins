class_name Flecha
extends Node3D
## Flecha voando: anda com a velocidade que saiu do arco e cai com a
## gravidade (puxa para o centro do planeta). A cada quadro confere o trecho
## que andou: se cruzou um bicho, acerta; se cruzou o chão, uma construção ou
## um tronco, finca. Fincada, metade das vezes vira item no chão (dá para
## pegar de volta); a outra metade quebrou e some depois de um tempo.
##
## Flecha do jogador acerta os seres; flecha de esqueleto acerta o jogador.

const GRAVIDADE := 7.0  ## um pouco menos que a do corpo: o arco alcança de 25 a 35 m sem mirar muito alto
const VIDA_MAXIMA := 6.0  ## segundos no ar antes de sumir
const TEMPO_FINCADA := 4.0
const CHANCE_DE_FICAR := 0.5

var velocidade := Vector3.ZERO
var dano := 0.0
var do_jogador := true
var atirador: Node3D  ## quem atirou (não acerta ele mesmo)
var jogador: Jogador
var fauna: Fauna

var _tempo := 0.0
var _fincada := -1.0  ## segundos desde que fincou (-1 = voando)


## Cria e solta uma flecha.
static func atirar(pai: Node, de: Vector3, a_velocidade: Vector3, o_dano: float, a_do_jogador: bool, o_atirador: Node3D, o_jogador: Jogador, a_fauna: Fauna) -> Flecha:
	var f := Flecha.new()
	f.velocidade = a_velocidade
	f.dano = o_dano
	f.do_jogador = a_do_jogador
	f.atirador = o_atirador
	f.jogador = o_jogador
	f.fauna = a_fauna
	pai.add_child(f)
	f.global_position = de
	f._virar()
	return f


var _modelo: Node3D
var _de := Vector3.ZERO


func _ready() -> void:
	add_to_group("flecha")
	_modelo = Modelo.cena(Itens.modelo("flecha"))
	add_child(_modelo)
	# saindo do arco, colada na câmera, ficaria enorme na tela: aparece logo depois
	_modelo.visible = false
	_de = global_position


## A ponta (o +Y do modelo) aponta para onde a flecha vai.
func _virar() -> void:
	if velocidade.length_squared() < 0.0001:
		return
	var y := velocidade.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	global_basis = Basis(x, y, x.cross(y).normalized())


func _physics_process(delta: float) -> void:
	if _fincada >= 0.0:
		_fincada += delta
		if _fincada > TEMPO_FINCADA:
			queue_free()
		return
	_tempo += delta
	if _tempo > VIDA_MAXIMA:
		queue_free()
		return
	var cima := global_position.normalized()
	velocidade -= cima * GRAVIDADE * delta
	var de := global_position
	var ate := de + velocidade * delta
	# os corpos primeiro
	if do_jogador:
		for no: Node in get_tree().get_nodes_in_group("atingivel"):
			var ser := no as Ser
			if ser == null or not ser.vivo or ser == atirador:
				continue
			if _cruza(de, ate, ser.global_position, ser.cima(), ser.raio_do_corpo + 0.05, ser.altura_do_corpo * ser.tamanho):
				_acertar_ser(ser)
				return
	elif jogador != null and jogador.vivo:
		if _cruza(de, ate, jogador.global_position, jogador.cima(), 0.4, 1.8):
			Sons.tocar("flecha_acerta", jogador.global_position + jogador.cima(), -2.0)
			jogador.receber_dano(dano, atirador.global_position if is_instance_valid(atirador) else de)
			queue_free()
			return
	# depois o mundo
	var pergunta := PhysicsRayQueryParameters3D.create(de, ate, Jogador.CAMADA_DO_MUNDO | Construcao.CAMADA_FINA)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if not achou.is_empty():
		_fincar(achou["position"])
		return
	global_position = ate
	_virar()
	if not _modelo.visible and global_position.distance_to(_de) > 1.6:
		_modelo.visible = true


## O trecho de..ate passa a menos de `raio` do eixo do corpo (dos pés até a altura)?
static func _cruza(de: Vector3, ate: Vector3, pes: Vector3, cima: Vector3, raio: float, altura: float) -> bool:
	var pontos := Geometry3D.get_closest_points_between_segments(de, ate, pes, pes + cima * altura)
	return pontos[0].distance_to(pontos[1]) < raio


func _acertar_ser(ser: Ser) -> void:
	Sons.tocar("flecha_acerta", ser.global_position + ser.cima() * 0.8, -1.0)
	Sons.musica.luta()
	if jogador != null:
		jogador.bater_em(ser, dano)
	else:
		ser.receber_golpe(dano, global_position)
	queue_free()


func _fincar(ponto: Vector3) -> void:
	Sons.tocar("flecha_crava", ponto, -3.0, 0.15)
	# entra um pouco no que acertou
	global_position = ponto + velocidade.normalized() * 0.12
	if randf() < CHANCE_DE_FICAR and fauna != null:
		fauna.repor_item("flecha", ponto + ponto.normalized() * 0.05, 1, Itens.TEMPO_NO_CHAO)
		queue_free()
		return
	_fincada = 0.0
	_modelo.visible = true
