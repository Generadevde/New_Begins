class_name Ser
extends Node3D
## Base de todo ser vivo do mundo (bichos e monstros): vida, posição no
## planeta, andar rente ao chão, levar golpe e morrer. Cada espécie herda
## daqui e cuida só do próprio comportamento.
##
## Está no grupo "atingivel": o golpe do jogador acha o ser por aí.

signal morreu(ser: Ser)

var planeta: Planeta
var fauna: Fauna
var vida := 10.0
var vida_max := 10.0
var vivo := true
var agressivo := false  ## ataca o jogador (no minimapa: vermelho; os outros, verde)
var frente := Vector3.FORWARD  ## rumo do corpo, rente ao chão
var raio_do_corpo := 0.45  ## para empurrar e para ser acertado
var giro_maximo := 4.0  ## radianos por segundo que consegue virar
var visual: CorpoDoSer


func _ready() -> void:
	add_to_group("atingivel")


## Põe o ser de pé no chão, na direção dada (do centro do planeta para fora).
func colocar(direcao: Vector3, rumo := Vector3.ZERO) -> void:
	var cima_aqui := direcao.normalized()
	if rumo.length_squared() < 0.001:
		rumo = Planeta.base_local(cima_aqui).x
	frente = (rumo - cima_aqui * rumo.dot(cima_aqui)).normalized()
	_orientar(cima_aqui * (planeta.raio + planeta.gerador.altitude(cima_aqui)))


func cima() -> Vector3:
	return global_position.normalized()


## Anda em direção ao ponto. Devolve false se não deu para andar (água).
func andar_para(ponto: Vector3, velocidade: float, delta: float) -> bool:
	return andar_na_direcao(ponto - global_position, velocidade, delta)


## Anda para o lado dado (só a parte rente ao chão conta).
func andar_na_direcao(direcao: Vector3, velocidade: float, delta: float) -> bool:
	var cima_aqui := cima()
	direcao -= cima_aqui * direcao.dot(cima_aqui)
	if direcao.length_squared() < 0.0001:
		return true
	virar_para_direcao(direcao, delta)
	var destino := global_position + frente * velocidade * delta
	# árvore caída, bancada: tromba e escorrega pelo lado; se for baixa, sobe
	var resolvido := Obstaculos.resolver(get_tree(), destino, global_position.length(), raio_do_corpo, 0.5)
	destino = resolvido[0]
	var nova_cima := destino.normalized()
	var chao := planeta.gerador.altitude(nova_cima)
	if chao < 0.35:  # bicho de terra não entra na água
		return false
	chao = maxf(chao, float(resolvido[1]) - planeta.raio)
	_orientar(nova_cima * (planeta.raio + chao))
	return true


func virar_para_direcao(direcao: Vector3, delta: float) -> void:
	var cima_aqui := cima()
	direcao -= cima_aqui * direcao.dot(cima_aqui)
	if direcao.length_squared() < 0.0001:
		return
	var angulo := frente.signed_angle_to(direcao.normalized(), cima_aqui)
	frente = frente.rotated(cima_aqui, clampf(angulo, -giro_maximo * delta, giro_maximo * delta)).normalized()
	_orientar(global_position)


## Distância rente ao chão até um ponto.
func distancia_ate(ponto: Vector3) -> float:
	var fora := ponto - global_position
	return (fora - cima() * fora.dot(cima())).length()


## Um ponto do chão a `metros` daqui, na direção que faz `angulo` com o norte.
func ponto_ao_redor(angulo: float, metros: float) -> Vector3:
	var base := Planeta.base_local(cima())
	var direcao := (-base.z).rotated(base.y, angulo)
	return global_position + direcao * metros


## Chamado pelo golpe do jogador e pelos ataques dos monstros.
func receber_golpe(dano: float, de_onde: Vector3) -> void:
	if not vivo:
		return
	vida -= dano
	visual.clarao = 1.0
	if vida <= 0.0:
		vida = 0.0
		vivo = false
		remove_from_group("atingivel")
		_ao_morrer(de_onde)
		morreu.emit(self)
	else:
		_ao_levar_golpe(de_onde)


## Para as espécies: o que fazer ao levar golpe sem morrer.
func _ao_levar_golpe(_de_onde: Vector3) -> void:
	pass


## Para as espécies: o que fazer ao morrer.
func _ao_morrer(_de_onde: Vector3) -> void:
	pass


## Some aos poucos e sai do mundo.
func _sumir(espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	while visual.opacidade > 0.0:
		visual.opacidade -= get_process_delta_time() * 1.2
		await get_tree().process_frame
	queue_free()


func _orientar(ponto: Vector3) -> void:
	var cima_aqui := ponto.normalized()
	frente = (frente - cima_aqui * frente.dot(cima_aqui)).normalized()
	global_transform = Transform3D(Basis(frente.cross(cima_aqui), cima_aqui, -frente), ponto)
