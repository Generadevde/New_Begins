class_name PedraAtirada
extends Node3D
## A pedra que o troll arranca e atira (Ex 0.28.0): voa caindo, machuca o
## jogador se acertar e quebra em lascas no chão.

const GRAVIDADE := 9.0
const VIDA_MAXIMA := 4.0

var velocidade := Vector3.ZERO
var dano := 0.0
var atirador: Node3D
var jogador: Jogador
var _tempo := 0.0
var _giro := Vector3.ZERO


static func atirar(pai: Node, de: Vector3, a_velocidade: Vector3, o_dano: float, o_atirador: Node3D, o_jogador: Jogador) -> PedraAtirada:
	var p := PedraAtirada.new()
	p.velocidade = a_velocidade
	p.dano = o_dano
	p.atirador = o_atirador
	p.jogador = o_jogador
	pai.add_child(p)
	p.global_position = de
	return p


func _ready() -> void:
	var m := Modelo.cena(Itens.modelo("pedra"))
	m.scale = Vector3.ONE * 2.2
	add_child(m)
	_giro = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))


func _physics_process(delta: float) -> void:
	_tempo += delta
	if _tempo > VIDA_MAXIMA:
		queue_free()
		return
	velocidade -= global_position.normalized() * GRAVIDADE * delta
	var de := global_position
	var ate := de + velocidade * delta
	if jogador != null and jogador.vivo:
		var pontos := Geometry3D.get_closest_points_between_segments(de, ate, jogador.global_position, jogador.global_position + jogador.cima() * 1.8)
		if pontos[0].distance_to(pontos[1]) < 0.5:
			Sons.tocar("acerto", jogador.global_position + jogador.cima(), -1.0)
			jogador.receber_dano(dano, atirador.global_position if is_instance_valid(atirador) else de)
			_quebrar(ate)
			return
	var pergunta := PhysicsRayQueryParameters3D.create(de, ate, Jogador.CAMADA_DO_MUNDO)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if not achou.is_empty():
		_quebrar(achou["position"])
		return
	global_position = ate
	rotation += _giro * delta


func _quebrar(onde: Vector3) -> void:
	Sons.tocar("bater_pedra", onde, -2.0, 0.15)
	Lascas.soltar(get_parent(), onde, onde.normalized(), [Color("6c6d71"), Color("55565a"), Color("807f7a")], 8, 2.5, 0.07)
	queue_free()
