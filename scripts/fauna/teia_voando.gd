class_name TeiaVoando
extends Node3D
## A teia que a aranha joga: um bolo de fios que voa reto (cai um pouco) até
## onde o alvo estava. Encostou em alguém (jogador ou bicho, menos a própria
## aranha): prende por Aranha.PRESO segundos. Bateu no chão ou passou do
## tempo: desmancha.

const CORES := [Color("e8e6e0"), Color("cfccc4"), Color("f4f2ec")]
const RAPIDEZ := 15.0
const VIDA := 1.6
const PEGA := 0.9  ## metros do centro do corpo (na altura do peito)

var dono: Node3D
var fauna: Fauna
var _velocidade := Vector3.ZERO
var _tempo := 0.0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ecebe5")
	material.roughness = 0.6
	var bolo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.22
	esfera.height = 0.36
	esfera.radial_segments = 7
	esfera.rings = 4
	esfera.material = material
	bolo.mesh = esfera
	add_child(bolo)
	# fios arrastando atrás
	for k in 5:
		var fio := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.025, 0.025, randf_range(0.5, 0.9))
		caixa.material = material
		fio.mesh = caixa
		fio.position = Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), caixa.size.z * 0.5)
		add_child(fio)


func lancar(de: Vector3, para: Vector3) -> void:
	global_position = de
	_velocidade = (para - de).normalized() * RAPIDEZ
	look_at(para, de.normalized())


func _physics_process(delta: float) -> void:
	_tempo += delta
	var cima := global_position.normalized()
	_velocidade -= cima * 4.0 * delta
	var novo := global_position + _velocidade * delta
	# encostou em alguém?
	var alvos: Array[Node3D] = []
	if fauna != null:
		alvos.append(fauna.jogador)
		for ser in fauna.seres:
			if ser != dono and ser.vivo:
				alvos.append(ser)
	for quem in alvos:
		var peito := quem.global_position + quem.global_position.normalized() * 0.9
		var perto := Geometry3D.get_closest_point_to_segment(peito, global_position, novo)
		if perto.distance_to(peito) < PEGA + float(quem.get("raio_do_corpo") if quem is Ser else 0.0) * 0.5:
			if quem is Jogador and not (quem as Jogador).vivo:
				continue
			quem.set("preso", Aranha.PRESO)
			Lascas.soltar(get_parent(), peito, -_velocidade.normalized(), CORES, 10, 2.0, 0.07)
			queue_free()
			return
	# bateu em algo do mundo?
	var pergunta := PhysicsRayQueryParameters3D.create(global_position, novo, Jogador.CAMADA_DO_MUNDO)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if not achou.is_empty() or _tempo > VIDA:
		Lascas.soltar(get_parent(), global_position, -_velocidade.normalized(), CORES, 8, 1.5, 0.06)
		queue_free()
		return
	global_position = novo
	if _velocidade.length_squared() > 0.01:
		look_at(global_position + _velocidade, cima)
