class_name ItemNoChao
extends Node3D
## Item largado no chão. Cai, quica, fica balançando de leve, vai para a
## barra quando o jogador encosta e some sozinho depois de 5 minutos.

const TAMANHO := 0.42  ## metros de largura do desenho
const ALCANCE_DE_PEGAR := 1.4

var id := ""
var quantidade := 1
var jogador: Jogador
var planeta: Planeta

var restante := Itens.TEMPO_NO_CHAO  ## segundos até sumir
var _velocidade := Vector3.ZERO
var _no_chao := false
var _tempo := 0.0
var _visual: MeshInstance3D
var _material := ShaderMaterial.new()


func _ready() -> void:
	var textura := Itens.icone(id)
	var quadro := QuadMesh.new()
	quadro.size = Vector2(TAMANHO, TAMANHO * textura.get_height() / float(textura.get_width()))
	quadro.center_offset = Vector3(0.0, quadro.size.y / 2.0, 0.0)
	_material.shader = preload("res://shaders/sprite_ser.gdshader")
	_material.set_shader_parameter("textura", textura)
	_material.set_shader_parameter("meio", quadro.size.y * 0.5)
	quadro.material = _material
	_visual = MeshInstance3D.new()
	_visual.mesh = quadro
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_tempo = randf() * TAU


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
	_visual.position.y = 0.06 + sin(_tempo * 2.5) * 0.04 if _no_chao else 0.0
	# nos últimos 20 segundos pisca, avisando que vai sumir
	_visual.visible = restante > 20.0 or fmod(restante, 0.5) > 0.2

	if _no_chao and jogador.vivo and jogador.global_position.distance_to(global_position) < ALCANCE_DE_PEGAR:
		quantidade = jogador.inventario.adicionar(id, quantidade)
		if quantidade <= 0:
			queue_free()


func _por_em(ponto: Vector3) -> void:
	var cima := ponto.normalized()
	global_transform = Transform3D(Planeta.base_local(cima), ponto)
