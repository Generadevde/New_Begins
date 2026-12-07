class_name Construcao
extends Node3D
## Coisa que o jogador constrói no mundo segurando o item e clicando no chão
## (campo "constroi" em Itens). Por enquanto só a bancada de trabalho
## primitiva: perto dela, a criação ganha o 4º espaço e as receitas de bancada.
##
## Como as árvores, é um desenho que fica de frente para a câmera.

const TIPOS := {
	"bancada": {"textura": "res://arte/itens/bancada.png", "altura": 1.1, "grupo": "bancada"},
}
const ALCANCE_DA_BANCADA := 3.5  ## metros: perto assim, a criação usa a bancada

var tipo := ""
var _cima := Vector3.UP


func preparar(o_tipo: String, ponto: Vector3) -> void:
	tipo = o_tipo
	var dados: Dictionary = TIPOS[tipo]
	add_to_group(dados["grupo"])
	_cima = ponto.normalized()
	var textura: Texture2D = load(dados["textura"])
	var altura: float = dados["altura"]
	var quadro := QuadMesh.new()
	quadro.size = Vector2(altura * textura.get_width() / float(textura.get_height()), altura)
	quadro.center_offset = Vector3(0.0, altura / 2.0 - 0.05, 0.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/sprite_caido.gdshader")
	material.set_shader_parameter("textura", textura)
	material.set_shader_parameter("cima", _cima)
	var visual := MeshInstance3D.new()
	visual.mesh = quadro
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	global_position = ponto
	_orientar()


func _process(_delta: float) -> void:
	_orientar()


func _orientar() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var para_camera := camera.global_position - global_position
	para_camera -= _cima * para_camera.dot(_cima)
	if para_camera.length_squared() < 0.0001:
		return
	var frente := para_camera.normalized()
	global_basis = Basis(_cima.cross(frente).normalized(), _cima, frente)


func para_salvar() -> Dictionary:
	var p := global_position
	return {"tipo": tipo, "posicao": [p.x, p.y, p.z]}


## Tem uma bancada construída perto do ponto?
static func bancada_perto(arvore: SceneTree, ponto: Vector3) -> bool:
	for b: Node3D in arvore.get_nodes_in_group("bancada"):
		if b.global_position.distance_to(ponto) <= ALCANCE_DA_BANCADA:
			return true
	return false
