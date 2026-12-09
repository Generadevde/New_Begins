class_name ItemNoChao
extends Node3D
## Item largado no chão. Cai, quica, fica balançando de leve, vai para a
## barra quando o jogador encosta e some sozinho depois de 5 minutos.

const TAMANHO := 0.7  ## maior tamanho (metros) de um item no chão; o maior que isso encolhe
const ALCANCE_DE_PEGAR := 1.4

var id := ""
var quantidade := 1
var uso := 0  ## desgaste de ferramenta (ver Inventario)
var jogador: Jogador
var planeta: Planeta

var restante := Itens.TEMPO_NO_CHAO  ## segundos até sumir
var _velocidade := Vector3.ZERO
var _no_chao := false
var _tempo := 0.0
var _visual: Node3D
var _conferir := 0.0


func _ready() -> void:
	add_to_group("item_no_chao")
	# o item deitado no chão, girando devagar; coisas grandes ficam menores
	var modelo := Modelo.cena(Itens.modelo(id))
	modelo.rotation.x = PI / 2.0 if not Itens.dados(id).has("constroi") else 0.0
	var caixa := _tamanho(modelo)
	modelo.scale = Vector3.ONE * minf(1.0, TAMANHO / maxf(caixa, 0.01))
	_visual = Node3D.new()
	_visual.add_child(modelo)
	add_child(_visual)
	_tempo = randf() * TAU


## Maior lado do modelo, em metros.
func _tamanho(no: Node) -> float:
	var maior := 0.0
	if no is MeshInstance3D:
		var c := (no as MeshInstance3D).get_aabb()
		maior = maxf(c.size.x, maxf(c.size.y, c.size.z))
	for filho in no.get_children():
		maior = maxf(maior, _tamanho(filho))
	return maior


## Joga o item para cima e para um lado, como se tivesse caído do bicho.
func lancar(lado: Vector3) -> void:
	_velocidade = lado + global_position.normalized() * randf_range(2.5, 4.0)


## O vento forte arrasta o item pelo chão.
func empurrar(quanto: Vector3) -> void:
	if not _no_chao:
		return
	var cima := global_position.normalized()
	var p := global_position + (quanto - cima * quanto.dot(cima))
	var chao := _chao(p)
	if absf(chao - p.length()) < 1.2:  # não sobe parede
		_por_em(p.normalized() * chao)


## Põe o item já parado no chão (itens que voltam do salvamento).
func pousar() -> void:
	_por_em(global_position.normalized() * _chao(global_position))
	_no_chao = true


## Raio (distância ao centro) do chão embaixo do ponto: o que a física
## encontrar (voxel, caverna, construção); sem colisão ali, a superfície.
func _chao(ponto: Vector3) -> float:
	var cima := ponto.normalized()
	var pergunta := PhysicsRayQueryParameters3D.create(ponto + cima * 0.8, ponto - cima * 60.0, Jogador.CAMADA_DO_MUNDO)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if not achou.is_empty():
		return (achou["position"] as Vector3).length()
	return planeta.raio + maxf(planeta.gerador.altitude(cima), 0.0)


func _physics_process(delta: float) -> void:
	_tempo += delta
	restante -= delta
	if restante <= 0.0:
		queue_free()
		return
	var cima := global_position.normalized()
	# parado: de vez em quando confere se o chão ainda está ali (cavaram embaixo)
	_conferir -= delta
	if _no_chao and _conferir <= 0.0:
		_conferir = 1.0
		if _chao(global_position) < global_position.length() - 0.15:
			_no_chao = false
			_velocidade = Vector3.ZERO
	if not _no_chao:
		var chao := _chao(global_position)
		_velocidade -= cima * 14.0 * delta
		var ponto := global_position + _velocidade * delta
		if ponto.length() <= chao:
			ponto = ponto.normalized() * chao
			_no_chao = true
		_por_em(ponto)
	_visual.position.y = 0.12 + sin(_tempo * 2.5) * 0.04 if _no_chao else 0.0
	_visual.rotation.y = _tempo * 0.8
	# nos últimos 20 segundos pisca, avisando que vai sumir
	_visual.visible = restante > 20.0 or fmod(restante, 0.5) > 0.2

	if _no_chao and jogador.vivo and jogador.global_position.distance_to(global_position) < ALCANCE_DE_PEGAR:
		var antes := quantidade
		quantidade = jogador.inventario.adicionar(id, quantidade, uso)
		if quantidade < antes:
			Sons.tocar("pegar_item", global_position, -6.0, 0.15)
		if quantidade <= 0:
			queue_free()


## Pega com a tecla E (de mais longe que encostando). Devolve true se coube algo.
func pegar_agora() -> bool:
	var antes := quantidade
	quantidade = jogador.inventario.adicionar(id, quantidade, uso)
	if quantidade < antes:
		Sons.tocar("pegar_item", global_position, -6.0, 0.15)
	if quantidade <= 0:
		queue_free()
	return quantidade < antes


func _por_em(ponto: Vector3) -> void:
	var cima := ponto.normalized()
	global_transform = Transform3D(Planeta.base_local(cima), ponto)
