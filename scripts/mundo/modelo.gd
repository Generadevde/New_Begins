class_name Modelo
extends RefCounted
## Modelos low poly (.glb feitos no Blender). Pega a malha do arquivo e troca
## os materiais pelos do estilo: "corpo" pinta com a cor dos vértices e
## "brilho" acende. Cada arquivo é lido uma vez só.

const SHADER := preload("res://shaders/lowpoly.gdshader")

static var _malhas := {}

## Modelos com fogo: as faces que brilham dançam como chama (lowpoly.gdshader),
## da altura dada (no modelo, em metros) para cima.
const CHAMAS := {
	"res://modelos/itens/tocha.glb": 0.37,
	"res://modelos/pecas/fogueira_chama.glb": 0.1,
	"res://modelos/pecas/fornalha_fogo.glb": 0.16,
}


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


## O modelo inteiro (com as partes, se tiver), já com os materiais do estilo.
## Cada chamada devolve uma cópia nova, para pôr na cena.
static func cena(caminho: String) -> Node3D:
	var raiz: Node3D = (load(caminho) as PackedScene).instantiate()
	_trocar_materiais(raiz, float(CHAMAS.get(caminho, -1.0)))
	return raiz


static func _trocar_materiais(no: Node, base_da_chama := -1.0) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var antigo := malha.mesh.surface_get_material(i)
			var nome := antigo.resource_name if antigo != null else ""
			var brilha := nome.begins_with("brilho")
			if brilha and base_da_chama >= 0.0:
				malha.set_surface_override_material(i, _material_de_chama(base_da_chama))
			else:
				malha.set_surface_override_material(i, _material(brilha))
	for filho in no.get_children():
		_trocar_materiais(filho, base_da_chama)


static var _chamas := {}


static func _material_de_chama(base: float) -> ShaderMaterial:
	if not _chamas.has(base):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("brilha", true)
		material.set_shader_parameter("chama", true)
		material.set_shader_parameter("base_da_chama", base)
		_chamas[base] = material
	return _chamas[base]


static var _comuns := {}


static func _material(brilha: bool) -> ShaderMaterial:
	if not _comuns.has(brilha):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("brilha", brilha)
		_comuns[brilha] = material
	return _comuns[brilha]


static func _achar_malha(no: Node) -> Mesh:
	if no is MeshInstance3D:
		return (no as MeshInstance3D).mesh
	for filho in no.get_children():
		var achou := _achar_malha(filho)
		if achou != null:
			return achou
	return null
