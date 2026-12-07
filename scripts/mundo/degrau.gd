class_name Degrau
extends RefCounted
## Subir degrau andando: o chão é de blocos de 50 cm, e ninguém precisa pular
## para subir um. Depois do move_and_slide, se o corpo bateu numa parede
## andando no chão, confere se dá para estar um degrau acima e um tiquinho à
## frente; se dá, sobe.

const ALTURA := 0.6  ## o mais alto que se sobe andando (um bloco + folga)


static func tentar(corpo: CharacterBody3D, rente: Vector3, delta: float) -> void:
	if rente.length_squared() < 0.01 or not corpo.is_on_floor() or not corpo.is_on_wall():
		return
	var cima := corpo.global_position.normalized()
	var parede := corpo.get_wall_normal()
	if absf(parede.dot(cima)) > 0.3 or parede.dot(rente.normalized()) > -0.3:
		return  # não é parede em pé, ou não é a que está na frente
	var passo := rente.normalized() * maxf(rente.length() * delta, 0.1)
	var t := corpo.global_transform
	if corpo.test_move(t, cima * ALTURA):
		return  # teto: não cabe
	var subido := t.translated(cima * ALTURA)
	if corpo.test_move(subido, passo):
		return  # mais alto que um degrau
	corpo.global_position += cima * ALTURA + passo
	corpo.apply_floor_snap()
