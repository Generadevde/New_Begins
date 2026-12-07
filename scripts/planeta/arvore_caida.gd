class_name ArvoreCaida
extends Node3D
## Árvore que tombou com os socos. Cai de lado e fica deitada no chão. Continua
## levando golpe: com a vida em Flora.ARVORE_SOLTA ou menos, vai soltando
## madeira, e quando a vida acaba já soltou tudo (de 3 a 8 troncos) e some.
##
## Como as árvores do mundo, ela é um desenho que fica de frente para a
## câmera; deitada, aparece deitada de qualquer lado que se olhe.

const TEMPO_DE_QUEDA := 1.3

var vida := 0.0
var raio_do_corpo := 3.0  ## para o golpe achar a árvore deitada
var planeta: Planeta

var _base := Vector3.ZERO
var _cima := Vector3.UP
var _lado := 1.0  ## para que lado da tela ela cai
var _tempo := 0.0
var _altura := 10.0
var _largura := 8.0
var _madeira_total := 3
var _madeira_solta := 0
var _visual: MeshInstance3D


func _ready() -> void:
	add_to_group("atingivel")


func preparar(o_planeta: Planeta, tipo: String, base: Vector3, a_vida: float, de_onde: Vector3) -> void:
	planeta = o_planeta
	vida = a_vida
	_base = base
	_cima = base.normalized()
	_lado = -1.0 if randf() < 0.5 else 1.0
	_madeira_total = randi_range(Flora.ARVORE_MADEIRA.x, Flora.ARVORE_MADEIRA.y)
	var dados: Dictionary = Flora.TIPOS[tipo]
	var textura: Texture2D = load(dados["textura"])
	_altura = dados["altura"]
	_largura = _altura * textura.get_width() / float(textura.get_height())
	raio_do_corpo = _altura * 0.45
	var quadro := QuadMesh.new()
	quadro.size = Vector2(_largura, _altura)
	quadro.center_offset = Vector3(0.0, _altura / 2.0 - float(dados["afunda"]), 0.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/sprite_caido.gdshader")
	material.set_shader_parameter("textura", textura)
	material.set_shader_parameter("cima", _cima)
	_visual = MeshInstance3D.new()
	_visual.mesh = quadro
	_visual.material_override = material
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	global_position = _base
	_orientar()


func _process(delta: float) -> void:
	_tempo += delta
	_orientar()


func caiu() -> bool:
	return _tempo >= TEMPO_DE_QUEDA


func _angulo() -> float:
	var t := clampf(_tempo / TEMPO_DE_QUEDA, 0.0, 1.0)
	var a := 90.0 * t * t  # começa devagar e acelera
	if _tempo > TEMPO_DE_QUEDA:  # quica um pouco ao bater no chão
		a -= 5.0 * sin(minf((_tempo - TEMPO_DE_QUEDA) * 9.0, PI))
	return a


## De frente para a câmera e girada no plano do desenho, em volta do pé.
func _orientar() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var para_camera := camera.global_position - _base
	para_camera -= _cima * para_camera.dot(_cima)
	if para_camera.length_squared() < 0.0001:
		return
	var frente := para_camera.normalized()
	var direita := _cima.cross(frente).normalized()
	var a := deg_to_rad(_angulo()) * _lado
	# deitada, sobe um pouco para a copa não afundar no chão
	var sobe := sin(absf(a)) * _largura * 0.22
	# olhando de cima, o desenho inclina para trás para não ficar fino; quanto
	# mais deitada, mais baixo fica o ponto de onde se mede
	var meio := lerpf(_altura * 0.5, sobe + _largura * 0.2, sin(absf(a)))
	var t := Construcao.inclinacao(camera.global_position, _base + _cima * meio, _cima)
	var cima_t := _cima * cos(t) - frente * sin(t)
	var frente_t := _cima * sin(t) + frente * cos(t)
	var base := Basis(direita, cima_t, frente_t).rotated(frente_t, -a)
	global_transform = Transform3D(base, _base + _cima * sobe)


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
		while _madeira_solta < _madeira_total:
			_soltar_madeira()
		queue_free()


func _soltar_madeira() -> void:
	_madeira_solta += 1
	if planeta.fauna == null:
		return
	# ao longo do tronco deitado
	var direita := _cima.cross(Vector3.FORWARD).normalized()
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var para_camera := camera.global_position - _base
		para_camera -= _cima * para_camera.dot(_cima)
		direita = _cima.cross(para_camera.normalized()).normalized()
	var longe := randf_range(0.25, 0.7) * _altura
	var ponto := _base + direita * _lado * longe + _cima * 1.0
	planeta.fauna.soltar_item("madeira", ponto, 1)
