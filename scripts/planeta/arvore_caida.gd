class_name ArvoreCaida
extends Node3D
## Árvore que tombou com os golpes. Cai para o lado de quem bateu, gira em
## volta do pé e fica deitada no chão. Continua levando golpe: com a vida em
## Flora.ARVORE_SOLTA ou menos, vai soltando madeira, e quando a vida acaba já
## soltou tudo (de 3 a 8 troncos) e some.
##
## O nó fica no meio do tronco deitado, para o golpe achar a árvore.
## Deitada, ela é sólida com a forma do modelo (tronco, galhos e copa).

const TEMPO_DE_QUEDA := 1.3

var vida := 0.0
var raio_do_corpo := 3.0  ## para o golpe achar a árvore deitada
var planeta: Planeta

var _base := Vector3.ZERO
var _cima := Vector3.UP
var _rumo := Vector3.FORWARD  ## para onde ela cai, deitado no chão
var _lugar := Transform3D.IDENTITY  ## a árvore em pé (giro e tamanho)
var _tempo := 0.0
var _tipo := ""
var _altura := 10.0
var _tronco := 0.5
var _madeira_total := 3
var _madeira_solta := 0
var _visual: MeshInstance3D
var _corpo: StaticBody3D


func _ready() -> void:
	add_to_group("atingivel")


func preparar(o_planeta: Planeta, tipo: String, base: Vector3, a_vida: float, de_onde: Vector3, lugar := Transform3D()) -> void:
	planeta = o_planeta
	_tipo = tipo
	vida = a_vida
	_base = base
	if lugar == Transform3D():
		Sons.tocar("arvore_cai", base + base.normalized() * 3.0, 2.0, 0.06, 90.0)  # tomba agora (não é a que já estava no chão do save)
	_cima = base.normalized()
	_madeira_total = randi_range(Flora.ARVORE_MADEIRA.x, Flora.ARVORE_MADEIRA.y)
	var dados: Dictionary = Flora.TIPOS[tipo]
	var escala := 1.0
	if lugar.basis.determinant() != 0.0:
		_lugar = lugar
		escala = lugar.basis.get_scale().y
	else:
		var lado := _cima.cross(Vector3.UP if absf(_cima.y) < 0.9 else Vector3.RIGHT).normalized()
		_lugar = Transform3D(Basis(lado, _cima, lado.cross(_cima)), base)
	_altura = float(dados["altura"]) * escala
	_tronco = float(dados["tronco"]) * escala
	raio_do_corpo = _altura * 0.4
	# cai para longe de quem bateu
	var longe := base - de_onde
	longe -= _cima * longe.dot(_cima)
	if longe.length_squared() < 0.0001:
		longe = _lugar.basis.x
	_rumo = longe.normalized()
	_visual = MeshInstance3D.new()
	_visual.mesh = Flora.malha(tipo)
	_visual.top_level = true
	add_child(_visual)
	global_position = _base + _rumo * _altura * 0.35 + _cima * 0.5
	_orientar()


func _process(delta: float) -> void:
	_tempo += delta
	_orientar()
	# o corpo sólido nasce depois do quique, já na posição final
	if _tempo > TEMPO_DE_QUEDA + 0.5:
		_orientar()
		if _corpo == null:
			_criar_corpo()
		set_process(false)


func caiu() -> bool:
	return _tempo >= TEMPO_DE_QUEDA


func _angulo() -> float:
	var t := clampf(_tempo / TEMPO_DE_QUEDA, 0.0, 1.0)
	var a := 86.0 * t * t  # começa devagar e acelera
	if _tempo > TEMPO_DE_QUEDA:  # quica um pouco ao bater no chão
		a -= 5.0 * sin(minf((_tempo - TEMPO_DE_QUEDA) * 9.0, PI))
	return a


## Gira em volta do pé, na direção do tombo.
func _orientar() -> void:
	var a := deg_to_rad(_angulo())
	var eixo := _cima.cross(_rumo).normalized()
	# deitada, sobe um pouco para o tronco não afundar no chão
	var sobe := sin(a) * _tronco * 0.8
	_visual.global_transform = Transform3D(Basis(eixo, a) * _lugar.basis, _base + _cima * sobe)



## Depois de cair, a árvore inteira vira um corpo sólido com a forma do
## modelo (tronco, galhos e copa): trombam em qualquer parte dela e dá para
## subir e andar por cima. A forma vem da versão de longe (menos faces) e é
## guardada por tipo.
static var _formas := {}

func _criar_corpo() -> void:
	_corpo = StaticBody3D.new()
	_corpo.name = "Corpo"
	_corpo.collision_layer = Jogador.CAMADA_DO_MUNDO
	var forma := CollisionShape3D.new()
	var escala := _visual.global_transform.basis.get_scale().x
	forma.shape = _forma(escala)
	_corpo.add_child(forma)
	_corpo.top_level = true
	add_child(_corpo)
	_corpo.global_transform = _visual.global_transform.orthonormalized()


func _forma(escala: float) -> ConcavePolygonShape3D:
	var chave := "%s/%.2f" % [_tipo, escala]
	if _formas.has(chave):
		return _formas[chave]
	var malha := Flora.malha_de_longe(_tipo)
	if malha == null:
		malha = _visual.mesh
	var faces := malha.get_faces()
	for i in faces.size():
		faces[i] *= escala
	var f := ConcavePolygonShape3D.new()
	f.set_faces(faces)
	f.backface_collision = false  # se cair em cima de alguém, ele consegue sair
	_formas[chave] = f
	return f


func receber_golpe(dano: float, _de_onde: Vector3) -> void:
	if not caiu():
		return
	vida -= dano
	if vida <= Flora.ARVORE_SOLTA:
		var parte := clampf((Flora.ARVORE_SOLTA - vida) / Flora.ARVORE_SOLTA, 0.0, 1.0)
		var devido := roundi(_madeira_total * parte)
		while _madeira_solta < devido:
			_soltar_madeira()
	if vida <= 0.0:
		Sons.tocar("quebrar_madeira", _base, 0.0)
		while _madeira_solta < _madeira_total:
			_soltar_madeira()
		# às vezes sai uma muda para plantar
		if randf() < 0.4 and planeta.fauna != null:
			planeta.fauna.soltar_item("muda", _base + _cima * 1.0, 1)
		queue_free()


## A madeira sai ao longo do tronco deitado.
func _soltar_madeira() -> void:
	_madeira_solta += 1
	if planeta.fauna == null:
		return
	var longe := randf_range(0.15, 0.6) * _altura
	var ponto := _base + _rumo * longe + _cima * 1.0
	planeta.fauna.soltar_item("madeira", ponto, 1)
