class_name Tsunami
extends Node3D
## O tsunami: primeiro a terra treme (a tela balança), depois uma muralha de
## água vem do mar. Ela cresce chegando na costa, quebra com espuma na
## crista e entra pela terra até perder a força. Na frente dela: o jogador é
## arrastado e se machuca, construções baixas arrebentam, itens são levados.

const TREMOR := 7.0  ## segundos de terra tremendo antes
const ESPERA := 14.0  ## segundos entre o fim do tremor e a onda aparecer longe
const LARGURA := 700.0  ## metros de onda de um lado ao outro
const ALTURA := 11.0
const VELOCIDADE := 16.0
const COLUNAS := 70
const FUNDO := 45.0  ## metros de água atrás da crista

var planeta: Planeta
var jogador: Jogador
var rumo := Vector3.ZERO  ## para onde a onda anda (do mar para a terra)
var centro := Vector3.ZERO  ## o meio da frente da onda (no nível do mar)
var _tempo := 0.0
var _altura := 0.0
var _malha: MeshInstance3D
var _bater := 0.0
var _ja_machucou := false
var _andou := 0.0
static var _material: ShaderMaterial


## Procura o mar perto do jogador; sem mar a menos de 600 m, nada acontece.
static func comecar(pai: Node, o_planeta: Planeta, o_jogador: Jogador) -> Tsunami:
	var p := o_jogador.global_position
	var cima := p.normalized()
	var base := Planeta.base_local(cima)
	var melhor := Vector3.ZERO
	var conta := 0
	for k in 24:
		var lado := (base.x * cos(k * TAU / 24.0) + base.z * sin(k * TAU / 24.0))
		for d in [120.0, 250.0, 400.0, 600.0]:
			var r := o_planeta.gerador.relevo_e_agua((p + lado * d).normalized())
			if r.x < -0.2 and r.y == 0.0:  # mar (o nível do mar é 0; lago e rio ficam acima)
				melhor += lado
				conta += 1
				break
	if conta == 0:
		if OS.has_environment("NB_TSUNAMI"):
			var menor := INF
			for k in 24:
				var lado := (base.x * cos(k * TAU / 24.0) + base.z * sin(k * TAU / 24.0))
				for d in [120.0, 250.0, 400.0, 600.0]:
					menor = minf(menor, o_planeta.gerador.altitude((p + lado * d).normalized()))
			print("TSUNAMI sem mar; menor altitude ", menor, " aqui ", o_planeta.gerador.altitude(cima), " p ", p.length())
		return null
	var t := Tsunami.new()
	t.planeta = o_planeta
	t.jogador = o_jogador
	t.rumo = -melhor.normalized()  # do mar para cá
	t.centro = (p - t.rumo * 520.0).normalized() * o_planeta.raio
	t.name = "Tsunami"
	pai.add_child(t)
	return t


var _som_da_onda: Node3D


func _ready() -> void:
	add_to_group("tsunami")
	Sons.tocar("amb_tremor", null, 2.0, 0.0)
	# o rugido da onda vem de onde ela está
	_som_da_onda = Node3D.new()
	_som_da_onda.top_level = true
	add_child(_som_da_onda)
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/agua_lowpoly.gdshader")
	_malha = MeshInstance3D.new()
	_malha.material_override = _material
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malha.extra_cull_margin = 400.0
	_malha.top_level = true
	_malha.visible = false
	add_child(_malha)


func _process(delta: float) -> void:
	_tempo += delta
	var cam := get_viewport().get_camera_3d()
	# 1) a terra treme
	if _tempo < TREMOR and cam != null:
		var f := sin(_tempo / TREMOR * PI) * 0.09
		cam.h_offset = randf_range(-f, f)
		cam.v_offset = randf_range(-f, f)
		return
	if cam != null and _tempo < TREMOR + 0.2:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	if _tempo < TREMOR + ESPERA:
		return
	# 2) a onda anda; cresce chegando na costa e perde força na terra
	if not _malha.visible:
		Sons.laco_em(_som_da_onda, "amb_cachoeira", 14.0, 700.0)
		Sons.laco_em(_som_da_onda, "amb_mar", 12.0, 700.0)
	_malha.visible = true
	var cima := centro.normalized()
	centro = (centro + (rumo - cima * rumo.dot(cima)).normalized() * VELOCIDADE * delta).normalized() * planeta.raio
	_andou += VELOCIDADE * delta
	cima = centro.normalized()
	rumo = (rumo - cima * rumo.dot(cima)).normalized()
	var chao := planeta.gerador.altitude(cima)
	# na terra ela perde força com a subida e com o caminho (sobe uns 10 m de morro)
	var alvo := ALTURA if chao < 0.0 else ALTURA * clampf(1.0 - maxf(chao, 0.0) / 14.0, 0.0, 1.0) * clampf(1.0 - _terra / 320.0, 0.0, 1.0)
	if chao >= 0.0:
		_terra += VELOCIDADE * delta
	_altura = move_toward(_altura, alvo, delta * 2.5)
	_som_da_onda.global_position = centro + centro.normalized() * _altura * 0.5
	_desenhar()
	_varrer(delta)
	if (_terra > 60.0 and _altura < 0.3) or _andou > 1400.0:
		queue_free()


var _terra := 0.0  ## metros que a onda já andou em terra


## A onda: uma faixa larga, crista alta com espuma na frente, água descendo atrás.
func _desenhar() -> void:
	var cima := centro.normalized()
	var lado := rumo.cross(cima).normalized()
	var R := planeta.raio
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# perfil (distância para trás da frente, altura relativa, espuma)
	# (o pé espirra espuma, a face é água funda e escura, a crista quebra branca)
	var perfil := [[-3.0, 0.0, 0.7], [0.0, 0.35, 0.25], [1.5, 0.75, 0.05], [3.0, 1.0, 1.0], [7.0, 0.92, 0.55], [18.0, 0.55, 0.08], [FUNDO, 0.05, 0.0]]
	var linhas := []
	for k in perfil.size():
		var pr: Array = perfil[k]
		var linha := []
		for c in COLUNAS + 1:
			var x := (float(c) / COLUNAS - 0.5) * LARGURA
			var ponta := 1.0 - pow(absf(x) / (LARGURA * 0.5), 3.0)  # as pontas baixam
			var ondula := 1.0 + 0.15 * sin(x * 0.03 + _tempo * 1.7)
			var plano := centro + lado * x - rumo * float(pr[0])
			var dir := plano.normalized()
			var h := _altura * float(pr[1]) * ponta * ondula
			# a crista avança curvando por cima (quebra)
			var adiante := rumo * ((2.2 * float(k == 3) + 0.8 * float(k == 2)) * _altura / ALTURA)
			linha.append([dir * (R + 0.2 + h) + adiante, float(pr[2]) * ponta])
		linhas.append(linha)
	var funda := Color("143550")
	var rasa := Color("1f5f73")
	for k in linhas.size() - 1:
		for c in COLUNAS:
			var q := [linhas[k][c], linhas[k][c + 1], linhas[k + 1][c + 1], linhas[k + 1][c]]
			for i: int in [0, 1, 2, 0, 2, 3]:
				var v: Array = q[i]
				var cor := funda.lerp(rasa, clampf(float(k) / 3.0, 0.0, 1.0)) if k < 3 else rasa.lerp(funda, float(k - 3) / 3.0)
				cor.a = float(v[1])
				st.set_color(cor)
				st.add_vertex(v[0])
	_malha.mesh = st.commit()


## O que está na frente da onda é levado.
func _varrer(delta: float) -> void:
	if _altura < 0.6:
		return
	var cima := centro.normalized()
	var lado := rumo.cross(cima).normalized()
	# o jogador
	if jogador.vivo:
		var rel := jogador.global_position - centro
		var adiante := rel.dot(rumo)
		var de_lado := absf(rel.dot(lado))
		var acima := jogador.global_position.length() - planeta.raio
		if adiante > -FUNDO * 0.5 and adiante < 4.0 and de_lado < LARGURA * 0.45 and acima < _altura + 1.5:
			jogador.velocity += (rumo * 22.0 + cima * 6.0) * delta * (_altura / ALTURA)
			if not _ja_machucou:
				_ja_machucou = true
				jogador.receber_dano(18.0 * _altura / ALTURA, centro)
	_bater -= delta
	if _bater > 0.0:
		return
	_bater = 0.5
	for c in get_tree().get_nodes_in_group("construcao"):
		var con := c as Construcao
		if con == null:
			continue
		var rel := con.global_position - centro
		var adiante := rel.dot(rumo)
		var acima := con.global_position.length() - planeta.raio
		if adiante > -6.0 and adiante < 3.0 and absf(rel.dot(lado)) < LARGURA * 0.45 and acima < _altura:
			con.receber_golpe(45.0 * _altura / ALTURA)
	for item in get_tree().get_nodes_in_group("item_no_chao"):
		var rel := (item as Node3D).global_position - centro
		if rel.dot(rumo) > -4.0 and rel.dot(rumo) < 3.0 and absf(rel.dot(lado)) < LARGURA * 0.45 and item.has_method("lancar"):
			item.call("lancar", rumo * 8.0)
			item.set("_no_chao", false)
