class_name Previa
extends Node3D
## Prévia transparente da construção: segurando um item que constrói, mostra
## onde ela vai ficar se clicar agora. Verde pode; vermelha não pode.

const VERDE := Color(0.35, 1.0, 0.45, 0.35)
const VERMELHO := Color(1.0, 0.3, 0.25, 0.35)

var _tipo := ""
var _modelo: Node3D
var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.no_depth_test = false
	top_level = true


func _process(_delta: float) -> void:
	var mundo := get_parent() as Mundo
	var tipo := _tipo_na_mao(mundo.jogador)
	if tipo.is_empty() or mundo.carregando or mundo.modo_construcao.ligado:
		visible = false
		return
	var onde := mundo.onde_construir(tipo)
	if onde.is_empty():
		visible = false
		return
	if tipo != _tipo:
		_trocar(tipo)
	visible = true
	global_transform = onde["lugar"]
	_material.albedo_color = VERDE if onde["valido"] else VERMELHO


## O que a mão segura e constrói (a esquerda primeiro).
func _tipo_na_mao(jogador: Jogador) -> String:
	for mao in ["esquerda", "direita"]:
		var id := jogador.item_na_mao(mao)
		if not id.is_empty() and Itens.dados(id).has("constroi"):
			return Itens.dados(id)["constroi"]
	return ""


func _trocar(tipo: String) -> void:
	_tipo = tipo
	if _modelo != null:
		_modelo.queue_free()
	var dados: Dictionary = Construcao.TIPOS[tipo]
	_modelo = Modelo.cena(dados.get("previa", dados["modelo"]))
	_modelo.position.y = float(dados.get("erguer", 0.0)) * float(dados.get("escala", 1.0))
	_modelo.scale = Vector3.ONE * float(dados.get("escala", 1.0))
	add_child(_modelo)
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		malha.material_override = _material
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
