class_name ItemNoChao
extends Node3D
## Item largado no chão. Cai, quica, fica balançando de leve, vai para a
## barra quando o jogador encosta e some sozinho depois de 5 minutos.

const TAMANHO := 0.7  ## maior tamanho (metros) de um item no chão; o maior que isso encolhe
const ALCANCE_DE_PEGAR := 1.4

var id := ""
var quantidade := 1
var jogador: Jogador
var planeta: Planeta

var restante := Itens.TEMPO_NO_CHAO  ## segundos até sumir
var _velocidade := Vector3.ZERO
var _no_chao := false
var _tempo := 0.0
var _visual: Node3D


func _ready() -> void:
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


## Põe o item já parado no chão (itens que voltam do salvamento).
func pousar() -> void:
	var cima := global_position.normalized()
	_por_em(cima * (planeta.raio + maxf(planeta.gerador.altitude(cima), 0.0)))
	_no_chao = true


func _physics_process(delta: float) -> void:
	_tempo += delta
	restante -= delta
	if restante <= 0.0:
		queue_free()
		return
	var cima := global_position.normalized()
	var chao := planeta.raio + maxf(planeta.gerador.altitude(cima), 0.0)
	if not _no_chao:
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
		quantidade = jogador.inventario.adicionar(id, quantidade)
		if quantidade <= 0:
			queue_free()


func _por_em(ponto: Vector3) -> void:
	var cima := ponto.normalized()
	global_transform = Transform3D(Planeta.base_local(cima), ponto)
