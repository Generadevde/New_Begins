class_name Degrau
extends RefCounted
## Auto-pulo: o chão é de blocos de 1 m. Depois do move_and_slide, se o corpo
## bateu numa parede andando no chão e um bloco acima o caminho está livre,
## quem chamou dá um pulo (como o auto-pulo do Minecraft).

const ALTURA := 1.15  ## o mais alto que se sobe pulando sozinho (um bloco + folga)


## true se dá para subir pulando na direção em que o corpo anda.
static func da_para_pular(corpo: CharacterBody3D, rente: Vector3, delta: float) -> bool:
	if rente.length_squared() < 0.01 or not corpo.is_on_floor() or not corpo.is_on_wall():
		return false
	var cima := corpo.global_position.normalized()
	var parede := corpo.get_wall_normal()
	if absf(parede.dot(cima)) > 0.3 or parede.dot(rente.normalized()) > -0.3:
		return false  # não é parede em pé, ou não é a que está na frente
	var passo := rente.normalized() * maxf(rente.length() * delta, 0.15)
	var t := corpo.global_transform
	if corpo.test_move(t, cima * ALTURA):
		return false  # teto: não cabe
	return not corpo.test_move(t.translated(cima * ALTURA), passo)
