class_name Modelo
extends RefCounted
## Modelos low poly (.glb feitos no Blender). Pega a malha do arquivo e troca
## os materiais pelos do estilo: "corpo" pinta com a cor dos vértices e
## "brilho" acende. Cada arquivo é lido uma vez só.

const SHADER := preload("res://shaders/lowpoly.gdshader")

static var _malhas := {}


## Malha do modelo pronta para usar. `balanco` (em metros) faz o topo mexer
## com o vento; malhas com balanço diferente ficam separadas.
static func malha(caminho: String, balanco := 0.0) -> Mesh:
	var chave := "%s|%s" % [caminho, balanco]
	if _malhas.has(chave):
		return _malhas[chave]
	var cena: Node = (load(caminho) as PackedScene).instantiate()
	var original := _achar_malha(cena)
	var copia: ArrayMesh = original.duplicate() as ArrayMesh
	cena.free()
	var altura := copia.get_aabb().end.y
	for i in copia.get_surface_count():
		var material := ShaderMaterial.new()
		material.shader = SHADER
		var nome := copia.surface_get_name(i)
		if nome.is_empty():
			var antigo := copia.surface_get_material(i)
			nome = antigo.resource_name if antigo != null else ""
		material.set_shader_parameter("brilha", nome.begins_with("brilho"))
		material.set_shader_parameter("balanco", balanco)
		material.set_shader_parameter("altura", maxf(altura, 0.01))
		copia.surface_set_material(i, material)
	_malhas[chave] = copia
	return copia


static func _achar_malha(no: Node) -> Mesh:
	if no is MeshInstance3D:
		return (no as MeshInstance3D).mesh
	for filho in no.get_children():
		var achou := _achar_malha(filho)
		if achou != null:
			return achou
	return null
