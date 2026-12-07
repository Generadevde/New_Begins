class_name MiraDeBloco
extends MeshInstance3D
## Contorno do bloco que sai se bater agora (como no Minecraft), ou, segurando
## um bloco (terra, pedra...), de onde ele vai ficar. Para cavar, só
## aparece mirando no chão em voxel, ao alcance da mão ou da ferramenta, e com
## algo que dê conta do material (pedra só com picareta).

var _material := StandardMaterial3D.new()
var _ultimo := Subsolo.NENHUM


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = Color(0.05, 0.05, 0.06, 0.85)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = false
	mesh = ImmediateMesh.new()


func _process(_delta: float) -> void:
	var mundo := get_parent() as Mundo
	visible = false
	if mundo.carregando or mundo.previa.visible:
		return
	var jogador := mundo.jogador
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var id := jogador.item_na_mao("esquerda")
	# segurando um bloco: o contorno mostra onde ele vai ficar
	for mao in ["esquerda", "direita"]:
		var na_mao := jogador.item_na_mao(mao)
		if not na_mao.is_empty() and Itens.dados(na_mao).get("bloco", false):
			var onde := mundo.onde_por_bloco()
			if onde == Subsolo.NENHUM:
				return
			_mostrar(onde, jogador.planeta.subsolo)
			return
	var dados: Dictionary = Golpe.GOLPES["soco"]
	if not id.is_empty() and Itens.dados(id).has("arma"):
		dados = Golpe.dados_da_arma(id)
	var origem := camera.global_position
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem - camera.global_basis.z * float(dados["alcance"]), Jogador.CAMADA_DO_MUNDO)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if achou.is_empty() or not jogador.planeta.subsolo.is_ancestor_of(achou["collider"]):
		return
	var subsolo := jogador.planeta.subsolo
	var v := subsolo.bloco_na_mira(achou["position"], achou["normal"])
	if v == Subsolo.NENHUM:
		return
	var m := subsolo.material_do_bloco(v)
	var grupo := "pedra" if m in [Subsolo.Mat.PEDRA, Subsolo.Mat.CARVAO] else "solo"
	if float((dados.get("cava", {}) as Dictionary).get(grupo, 0.0)) <= 0.0:
		return
	_mostrar(v, subsolo)


func _mostrar(v: Vector4i, subsolo: Subsolo) -> void:
	visible = true
	global_transform = Transform3D.IDENTITY
	if v != _ultimo:
		_ultimo = v
		_desenhar(subsolo.cantos(v), subsolo.centro(v))


## As 12 arestas do bloco, um pouquinho para fora (para não sumir no chão).
func _desenhar(cantos: Array[Vector3], meio: Vector3) -> void:
	var m := mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	for a in 8:
		for bit in [1, 2, 4]:
			if not (a & bit):
				m.surface_add_vertex(meio + (cantos[a] - meio) * 1.03)
				m.surface_add_vertex(meio + (cantos[a | bit] - meio) * 1.03)
	m.surface_end()
