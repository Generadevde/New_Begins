class_name Furacao
extends Node3D
## O furacão (tornado) da tempestade forte: um funil de nuvem que gira, desce
## do céu até o chão e anda pelo mundo. Em volta dele o vento é de arrancar:
## derruba árvores, arrebenta construções, puxa e joga o jogador para o alto,
## arrasta itens e bichos. Dura uns minutos e se desfaz.

const ALTURA := 260.0
const ANEIS := 16
const VELOCIDADE := 8.0  ## metros por segundo que anda
const DURACAO := 160.0
const RAIO_QUE_DERRUBA := 14.0  ## árvore e construção aqui dentro sofrem
const RAIO_QUE_PUXA := 32.0
const RAIO_DO_VENTO := 220.0  ## até onde o vento dele se sente

var planeta: Planeta
var jogador: Jogador
var clima: Clima
var rumo := Vector3.ZERO  ## para onde anda (rente ao chão)
var forca := 0.0  ## 0 a 1: nasce, fica, some
var _tempo := 0.0
var _aneis: Array[MeshInstance3D] = []
var _detritos: MultiMeshInstance3D
var _dados_detritos: Array = []  ## [ângulo, raio, altura, velocidade]
var _poeira: MeshInstance3D
var _bater := 0.0
var _som: AudioStreamPlayer3D
static var _material: StandardMaterial3D
static var _material_poeira: StandardMaterial3D


func preparar(o_planeta: Planeta, o_jogador: Jogador, o_clima: Clima, onde: Vector3, o_rumo: Vector3) -> void:
	planeta = o_planeta
	jogador = o_jogador
	clima = o_clima
	rumo = o_rumo
	_por_no_chao(onde)


func _ready() -> void:
	add_to_group("furacao")
	_som = Sons.laco_em(self, "amb_furacao", 10.0, 420.0)
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_color = Color(0.36, 0.38, 0.42)
		_material.roughness = 1.0
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material_poeira = StandardMaterial3D.new()
		_material_poeira.albedo_color = Color(0.42, 0.37, 0.3, 0.55)
		_material_poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_poeira.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material_poeira.cull_mode = BaseMaterial3D.CULL_DISABLED
	# o funil: anéis facetados, finos embaixo e largos em cima, cada um girando
	for i in ANEIS:
		var t := float(i) / (ANEIS - 1)
		var anel := MeshInstance3D.new()
		var forma := CylinderMesh.new()
		var r_baixo := lerpf(2.5, 70.0, pow(t, 2.2))
		var r_cima := lerpf(2.5, 70.0, pow(minf(t + 1.0 / ANEIS, 1.0), 2.2))
		forma.bottom_radius = r_baixo * 1.15
		forma.top_radius = r_cima * 1.15
		forma.height = ALTURA / ANEIS * 1.25
		forma.radial_segments = 9
		forma.rings = 1
		forma.cap_top = false
		forma.cap_bottom = false
		anel.mesh = forma
		anel.material_override = _material
		anel.position.y = (i + 0.5) * ALTURA / ANEIS
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anel.extra_cull_margin = 100.0
		add_child(anel)
		_aneis.append(anel)
	# poeira no pé: um anel achatado e largo, levantando terra
	_poeira = MeshInstance3D.new()
	var saia := CylinderMesh.new()
	saia.bottom_radius = 22.0
	saia.top_radius = 9.0
	saia.height = 14.0
	saia.radial_segments = 12
	saia.rings = 2
	saia.cap_top = false
	saia.cap_bottom = false
	_poeira.mesh = saia
	_poeira.material_override = _material_poeira
	_poeira.position.y = 6.0
	add_child(_poeira)
	# detritos girando em volta: terra, folhas, galhos
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.6, 0.4, 0.5)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	caixa.material = mat
	mm.mesh = caixa
	mm.instance_count = 260
	var cores := [Color(0.35, 0.27, 0.2), Color(0.3, 0.4, 0.22), Color(0.45, 0.36, 0.25), Color(0.25, 0.22, 0.2)]
	for i in mm.instance_count:
		_dados_detritos.append([randf() * TAU, randf_range(3.0, 22.0), pow(randf(), 1.6) * 70.0, randf_range(1.5, 3.5)])
		mm.set_instance_color(i, cores[i % cores.size()])
	_detritos = MultiMeshInstance3D.new()
	_detritos.multimesh = mm
	_detritos.extra_cull_margin = 80.0
	add_child(_detritos)
	scale = Vector3.ONE * 0.01


func _por_no_chao(ponto: Vector3) -> void:
	var cima := ponto.normalized()
	var alt := planeta.gerador.altitude(cima)
	var chao := cima * (planeta.raio + maxf(alt, 0.0))
	var frente := (rumo - cima * rumo.dot(cima)).normalized() if rumo.length() > 0.01 else Planeta.base_local(cima).z
	global_transform = Transform3D(Basis(frente.cross(cima).normalized(), cima, -frente), chao)


func _process(delta: float) -> void:
	_tempo += delta
	forca = clampf(_tempo / 12.0, 0.0, 1.0) * clampf((DURACAO - _tempo) / 15.0, 0.0, 1.0)
	if _tempo > DURACAO:
		queue_free()
		return
	scale = Vector3(1.0, forca, 1.0) * maxf(forca, 0.01)
	if _som != null:
		_som.volume_db = 10.0 + linear_to_db(maxf(forca, 0.001))
	# anda (e desvia de leve, sinuoso)
	var cima := global_position.normalized()
	rumo = rumo.rotated(cima, sin(_tempo * 0.13) * 0.15 * delta)
	_por_no_chao(global_position + rumo * VELOCIDADE * delta)
	# o funil gira e serpenteia
	for i in _aneis.size():
		var a := _aneis[i]
		var t := float(i) / _aneis.size()
		a.rotation.y = _tempo * (3.5 - 2.4 * t) + i * 0.7
		a.position.x = sin(_tempo * 0.6 + t * 3.0) * 10.0 * t * t
		a.position.z = cos(_tempo * 0.47 + t * 2.4) * 8.0 * t * t
	_poeira.rotation.y = _tempo * 2.2
	_poeira.scale = Vector3.ONE * (1.0 + 0.08 * sin(_tempo * 5.0))
	for i in _dados_detritos.size():
		var d: Array = _dados_detritos[i]
		var ang: float = d[0] + _tempo * float(d[3]) * (14.0 / (float(d[1]) + 4.0))
		var alto := fposmod(float(d[2]) + _tempo * 6.0 * float(d[3]), 70.0)
		var r: float = float(d[1]) * (1.0 + alto / 70.0 * 1.5)
		var t := Transform3D(Basis(Vector3(randf(), randf(), randf()).normalized(), _tempo * 4.0 + i), Vector3(cos(ang) * r, alto, sin(ang) * r))
		_detritos.multimesh.set_instance_transform(i, t)
	_estragar(delta)


## O estrago em volta do pé do funil.
func _estragar(delta: float) -> void:
	if forca < 0.4:
		return
	var pe := global_position
	var cima := pe.normalized()
	# o jogador: puxado para dentro, girando e subindo
	if jogador.vivo:
		var fora := jogador.global_position - pe
		fora -= cima * fora.dot(cima)
		var d := fora.length()
		if d < RAIO_QUE_PUXA:
			var perto := 1.0 - d / RAIO_QUE_PUXA
			var gira := cima.cross(fora.normalized())
			jogador.velocity += (gira * 26.0 * perto - fora.normalized() * 10.0 * perto + cima * 18.0 * perto * perto) * delta * forca
			if d < RAIO_QUE_DERRUBA:
				jogador.receber_dano(6.0 * delta, pe)
	_bater -= delta
	if _bater > 0.0:
		return
	_bater = 0.4
	# árvores arrancadas
	for k in 7:
		var lado := Planeta.base_local(cima).x.rotated(cima, k * TAU / 6.0) * (0.0 if k == 6 else 7.0)
		for a: Array in planeta.troncos_perto(pe + lado):
			if (a[0] as Vector3).distance_to(pe) < RAIO_QUE_DERRUBA and not planeta.tirados.has(str(a[2])):
				planeta.bater_na_arvore(str(a[2]), a[0], 99999.0, a[0] + cima.cross(a[0] - pe).normalized() * 3.0)
	# construções arrebentando
	for c in get_tree().get_nodes_in_group("construcao"):
		var con := c as Construcao
		if con != null and con.global_position.distance_to(pe) < RAIO_QUE_DERRUBA + 4.0:
			con.receber_golpe(22.0)
	# bichos e itens jogados longe
	for no in get_tree().get_nodes_in_group("atingivel"):
		var ser := no as Ser
		if ser != null and ser.vivo and ser.global_position.distance_to(pe) < RAIO_QUE_DERRUBA:
			ser.receber_golpe(8.0, pe)
	for item in get_tree().get_nodes_in_group("item_no_chao"):
		if (item as Node3D).global_position.distance_to(pe) < RAIO_QUE_PUXA and item.has_method("lancar"):
			item.call("lancar", cima.cross((item as Node3D).global_position - pe).normalized() * 6.0)
			item.set("_no_chao", false)


## Quanto do vento dele chega no ponto (0 a 1).
func vento_em(ponto: Vector3) -> float:
	return clampf(1.0 - ponto.distance_to(global_position) / RAIO_DO_VENTO, 0.0, 1.0) * forca
