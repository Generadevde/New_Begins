class_name Empurrao
extends Node
## Empurrão num corpo (bicho): vai movendo o pai para o lado dado, freando,
## até andar a distância pedida. Funciona em qualquer estado do bicho.

const FREIO := 7.0

var _velocidade := Vector3.ZERO


## Empurra `corpo` `metros` metros na direção `para_onde` (rente ao chão).
static func em(corpo: CharacterBody3D, para_onde: Vector3, metros: float) -> void:
	var cima := corpo.global_position.normalized()
	var rente := para_onde - cima * para_onde.dot(cima)
	if rente.length_squared() < 0.0001:
		return
	var e := Empurrao.new()
	e._velocidade = rente.normalized() * metros * FREIO + cima * 3.0  # um pulinho
	corpo.add_child(e)


func _physics_process(delta: float) -> void:
	var corpo := get_parent() as CharacterBody3D
	if corpo == null or _velocidade.length() < 0.4:
		queue_free()
		return
	var cima := corpo.global_position.normalized()
	corpo.move_and_collide(_velocidade * delta)
	var rente := _velocidade - cima * _velocidade.dot(cima)
	var subida := _velocidade.dot(cima) - Jogador.GRAVIDADE * delta
	rente *= exp(-FREIO * delta)
	_velocidade = rente + cima * maxf(subida, 0.0)
