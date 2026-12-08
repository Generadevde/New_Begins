class_name ModoConstrucao
extends Node3D
## Modo construção (tecla B): para obras grandes, como um plano. Com bloco,
## cerca ou porteira numa das mãos:
## - segura o botão esquerdo no lugar onde começa e arrasta a mira até onde
##   termina: aparece o plano (os blocos fantasmas). Arrastando pelo chão faz
##   um piso ou uma fileira; arrastando para cima faz parede;
## - R gira o plano 90 graus em volta do bloco de começo (e vira a porteira);
## - soltar o botão põe tudo de uma vez, gastando os itens (os que faltarem
##   ficam de fora, do fim para o começo);
## - botão direito cancela o plano; B de novo sai do modo.
## Fantasma azul: vai pôr; vermelho: ocupado (ou falta item).

const ALCANCE := 24.0  ## metros: até onde a mira alcança no modo construção
const MAXIMO := 512  ## blocos num plano só
const AZUL := Color(0.4, 0.75, 1.0, 0.32)
const VERMELHO := Color(1.0, 0.3, 0.25, 0.32)

var ligado := false
var mundo: Mundo
var giro := 0  ## 0 a 3: quantos quartos de volta o plano está girado

var _comeco := Subsolo.NENHUM
var _fim := Subsolo.NENHUM
var _distancia := 6.0  ## distância da mira ao começo (para mirar no ar)
var _celulas: Array = []  ## [Vector4i, livre: bool] do plano de agora
var _fantasmas: MultiMeshInstance3D
var _aviso: Label
var _material := StandardMaterial3D.new()


func _ready() -> void:
	top_level = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE
	caixa.material = _material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = caixa
	_fantasmas = MultiMeshInstance3D.new()
	_fantasmas.multimesh = mm
	_fantasmas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fantasmas)
	var tela := CanvasLayer.new()
	add_child(tela)
	_aviso = Label.new()
	_aviso.add_theme_font_size_override("font_size", 18)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.add_theme_constant_override("outline_size", 6)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.position.y = 18
	tela.add_child(_aviso)
	_aviso.visible = false


func alternar() -> void:
	ligado = not ligado
	cancelar()
	_aviso.visible = ligado


## O item da mão que dá para usar no plano e a mão dele ("" se nenhum).
func _item() -> Array:
	for mao in ["direita", "esquerda"]:
		var id: String = mundo.jogador.item_na_mao(mao)
		if id.is_empty():
			continue
		var dados := Itens.dados(id)
		if dados.get("bloco", false):
			return [id, mao]
		if dados.has("constroi") and Construcao.TIPOS[dados["constroi"]].get("encaixe", "") == "bloco":
			return [id, mao]
	return ["", ""]


func comecar_arrasto() -> void:
	if _item()[0].is_empty():
		return
	_comeco = _celula_mirada(true)
	_fim = _comeco
	if _comeco != Subsolo.NENHUM:
		var olho := get_viewport().get_camera_3d().global_position
		_distancia = olho.distance_to(mundo.planeta.subsolo.centro(_comeco))


func arrastando() -> bool:
	return _comeco != Subsolo.NENHUM


func cancelar() -> void:
	_comeco = Subsolo.NENHUM
	_celulas.clear()
	_fantasmas.multimesh.instance_count = 0


func girar() -> void:
	giro = (giro + 1) % 4


## Soltou o botão: põe o plano.
func soltar() -> void:
	if not arrastando():
		return
	var it := _item()
	var id: String = it[0]
	var livres: Array = []
	for c: Array in _celulas:
		if c[1]:
			livres.append(c[0])
	cancelar()
	if id.is_empty() or livres.is_empty():
		return
	var j := mundo.jogador
	var tem := j.inventario.contar(id)
	livres.resize(mini(livres.size(), tem))
	var dados := Itens.dados(id)
	var postos := 0
	if dados.get("bloco", false):
		postos = mundo.planeta.subsolo.por_blocos(livres, Subsolo.MAT_DO_ITEM[id])
	else:
		var tipo: String = dados["constroi"]
		var olhar := -get_viewport().get_camera_3d().global_basis.z
		for cel: Vector4i in livres:
			mundo._por_construcao(tipo, Construcao.lugar_no_bloco(cel, olhar, giro), Transform3D.IDENTITY,
				{"bloco": [cel.x, cel.y, cel.z, cel.w]})
			postos += 1
	j.inventario.tirar(id, postos, j.espaco_da(it[1]))
	j.tremer(0.3)


func _process(_delta: float) -> void:
	if not ligado or mundo == null:
		return
	var it := _item()
	if it[0].is_empty():
		cancelar()
		_aviso.text = "Modo construção (B)  ·  segure um bloco, uma cerca ou uma porteira"
		return
	if not arrastando():
		# sem arrastar: mostra só onde o plano começaria
		var c := _celula_mirada(true)
		_celulas = [] if c == Subsolo.NENHUM else [[c, mundo.livre_para_por(c)]]
		_desenhar(it[0])
		_aviso.text = "Modo construção (B)  ·  segure o botão esquerdo e arraste  ·  R gira"
		return
	var fim := _celula_mirada(false)
	if fim != Subsolo.NENHUM:
		_fim = fim
	_montar_plano()
	var tem: int = mundo.jogador.inventario.contar(it[0])
	var livres := 0
	for c: Array in _celulas:
		if c[1]:
			livres += 1
	_desenhar(it[0], tem)
	_aviso.text = "%d de %d  ·  você tem %d  ·  solte para pôr  ·  botão direito cancela  ·  R gira" % [mini(livres, tem), _celulas.size(), tem]


## A célula de ar para onde a mira aponta. Arrastando, se a mira não acha
## chão perto, vale o ponto no ar à mesma distância do começo.
func _celula_mirada(precisa_de_chao: bool) -> Vector4i:
	var camera := get_viewport().get_camera_3d()
	var origem := camera.global_position
	var frente := -camera.global_basis.z
	var subsolo := mundo.planeta.subsolo
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem + frente * ALCANCE, Jogador.CAMADA_DO_MUNDO)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if not achou.is_empty():
		var ponto: Vector3 = achou["position"]
		if precisa_de_chao or origem.distance_to(ponto) < _distancia * 1.6:
			var peca := Construcao.de(achou["collider"])
			if peca != null and peca.bloco != Subsolo.NENHUM:
				return subsolo.id_de(subsolo.centro(peca.bloco) + (achou["normal"] as Vector3) * Subsolo.LADO)
			return subsolo.bloco_para_por(ponto, achou["normal"])
	if precisa_de_chao:
		return Subsolo.NENHUM
	return subsolo.id_de(origem + frente * _distancia)


## As células entre o começo e o fim (uma caixa na grade: colunas i e j e
## camadas), girada em volta do começo. Só na mesma face do cubo.
func _montar_plano() -> void:
	_celulas.clear()
	if _fim.x != _comeco.x:
		_fim = _comeco
	var d := Vector3i(_fim.y - _comeco.y, _fim.z - _comeco.z, _fim.w - _comeco.w)
	for g in giro:
		d = Vector3i(-d.y, d.x, d.z)
	var passos := Vector3i(signi(d.x) if d.x != 0 else 1, signi(d.y) if d.y != 0 else 1, signi(d.z) if d.z != 0 else 1)
	for a in range(0, d.x + passos.x, passos.x):
		for b in range(0, d.y + passos.y, passos.y):
			for w in range(0, d.z + passos.z, passos.z):
				if _celulas.size() >= MAXIMO:
					return
				var i := _comeco.y + a
				var j := _comeco.z + b
				if i < 0 or j < 0 or i >= Subsolo.N or j >= Subsolo.N:
					continue
				var cel := Vector4i(_comeco.x, i, j, _comeco.w + w)
				_celulas.append([cel, mundo.livre_para_por(cel)])


func _desenhar(id: String, tem := 1 << 30) -> void:
	var mm := _fantasmas.multimesh
	mm.instance_count = _celulas.size()
	var subsolo := mundo.planeta.subsolo
	var dados := Itens.dados(id)
	var peca: bool = not dados.get("bloco", false)
	var olhar := -get_viewport().get_camera_3d().global_basis.z
	var usados := 0
	for k in _celulas.size():
		var cel: Vector4i = _celulas[k][0]
		var livre: bool = _celulas[k][1]
		var t: Transform3D
		if peca:
			# cerca/porteira: uma placa fina de pé, no rumo em que vai ficar
			t = Construcao.lugar_no_bloco(cel, olhar, giro)
			t = t * Transform3D(Basis.from_scale(Vector3(1.0, 1.5, 0.14)), Vector3(0, 0.75, 0))
		else:
			# o bloco, alinhado com a grade (a base vem do chão da célula)
			t = Construcao.lugar_no_bloco(cel, olhar, 0)
			t = Transform3D(t.basis.scaled(Vector3.ONE * 0.98), subsolo.centro(cel))
		mm.set_instance_transform(k, t)
		var pode := livre and usados < tem
		if pode:
			usados += 1
		mm.set_instance_color(k, AZUL if pode else VERMELHO)
