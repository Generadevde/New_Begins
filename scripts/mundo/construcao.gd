class_name Construcao
extends Node3D
## Coisa que o jogador constrói no mundo segurando o item e clicando no chão
## (campo "constroi" em Itens). Por enquanto só a bancada de trabalho
## primitiva: perto dela, a criação ganha o 4º espaço e as receitas de bancada.
## É um modelo 3D (o mesmo do item), de frente para quem construiu.

const TIPOS := {
	"bancada": {"modelo": "res://modelos/itens/bancada.glb", "grupo": "bancada"},
}
const ALCANCE_DA_BANCADA := 3.5  ## metros: perto assim, a criação usa a bancada

var tipo := ""
var _cima := Vector3.UP


func preparar(o_tipo: String, ponto: Vector3) -> void:
	tipo = o_tipo
	var dados: Dictionary = TIPOS[tipo]
	add_to_group(dados["grupo"])
	_cima = ponto.normalized()
	var visual := Modelo.cena(dados["modelo"])
	add_child(visual)
	# fica de frente para quem construiu
	var frente := Planeta.base_local(_cima).z
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var para_camera := camera.global_position - ponto
		para_camera -= _cima * para_camera.dot(_cima)
		if para_camera.length_squared() > 0.0001:
			frente = para_camera.normalized()
	global_transform = Transform3D(Basis(_cima.cross(frente).normalized(), _cima, frente), ponto)


func para_salvar() -> Dictionary:
	var p := global_position
	return {"tipo": tipo, "posicao": [p.x, p.y, p.z]}


## Tem uma bancada construída perto do ponto?
static func bancada_perto(arvore: SceneTree, ponto: Vector3) -> bool:
	for b: Node3D in arvore.get_nodes_in_group("bancada"):
		if b.global_position.distance_to(ponto) <= ALCANCE_DA_BANCADA:
			return true
	return false
