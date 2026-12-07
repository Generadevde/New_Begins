class_name Construcao
extends Node3D
## Coisa que o jogador constrói no mundo segurando o item e clicando no chão
## (campo "constroi" em Itens). Por enquanto só a bancada de trabalho
## primitiva: perto dela, a criação ganha o 4º espaço e as receitas de bancada.
## É um modelo 3D (o mesmo do item), de frente para quem construiu. É sólida
## (Obstaculos): trombam nela, e quem pular sobe em cima.

const TIPOS := {
	"bancada": {"modelo": "res://modelos/itens/bancada.glb", "grupo": "bancada", "meia_largura": Vector2(0.62, 0.32), "altura": 0.95},
}
const ALCANCE_DA_BANCADA := 3.5  ## metros: perto assim, a criação usa a bancada
const ALCANCE_DE_USAR := 4.6  ## metros do olho até a bancada para clicar nela

var tipo := ""
var alcance := 1.0  ## do meio até a quina (para Obstaculos)
var _cima := Vector3.UP
var _meia := Vector2(0.5, 0.5)
var _altura := 1.0


func preparar(o_tipo: String, ponto: Vector3) -> void:
	tipo = o_tipo
	var dados: Dictionary = TIPOS[tipo]
	add_to_group(dados["grupo"])
	add_to_group(Obstaculos.GRUPO)
	_meia = dados["meia_largura"]
	_altura = dados["altura"]
	alcance = _meia.length()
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


func topo_em(ponto: Vector3, folga: float) -> float:
	var local := global_transform.affine_inverse() * ponto
	if absf(local.x) > _meia.x + folga or absf(local.z) > _meia.y + folga:
		return -INF
	return global_position.length() + _altura


func para_fora(ponto: Vector3, folga: float) -> Vector3:
	var local := global_transform.affine_inverse() * ponto
	var sobra_x := _meia.x + folga - absf(local.x)
	var sobra_z := _meia.y + folga - absf(local.z)
	if sobra_x < sobra_z:
		local.x += sobra_x * signf(local.x if local.x != 0.0 else 1.0)
	else:
		local.z += sobra_z * signf(local.z if local.z != 0.0 else 1.0)
	return global_transform * local


func para_salvar() -> Dictionary:
	var p := global_position
	return {"tipo": tipo, "posicao": [p.x, p.y, p.z]}


## Tem uma bancada construída perto do ponto?
static func bancada_perto(arvore: SceneTree, ponto: Vector3) -> bool:
	for b: Node3D in arvore.get_nodes_in_group("bancada"):
		if b.global_position.distance_to(ponto) <= ALCANCE_DA_BANCADA:
			return true
	return false
