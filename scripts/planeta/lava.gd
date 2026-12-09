class_name Lava
extends Node3D
## A lava (Ex 0.28.0): como a água, mas grossa e lenta. Fica em lagos nas
## cavernas fundas, em crateras de vulcão nas montanhas e em poças raras na
## superfície (deserto e montanha). Os lugares vêm do gerador
## (GeradorDoPlaneta.lavas_perto); quando o jogador chega perto, a cova é
## cavada no chão de blocos e enchida (uma vez só, fica salvo).
##
## Escorre: cai para baixo como a água, mas só anda para os lados quando tem
## camada grossa (não se espalha fina) e bem mais devagar. Encostou em água,
## vira pedra. Quem entra nela perde muita vida, anda arrastado e sai pegando
## fogo; item que cai nela queima; o que queima em volta pega fogo.

const PASSO := 0.4  ## segundos entre um passo e outro (a água: 0,125)
const ESPALHA := 0.12  ## parte da diferença que passa para o lado a cada passo (a água: 0,22)
const GROSSA := 0.34  ## camada mínima para andar para o lado
const MINIMO := 0.02
const DANO := 24.0  ## por segundo, dentro da lava
const QUEIMA := 6.0  ## segundos pegando fogo depois de sair
const PERTO := 95.0  ## metros: daqui para perto o lugar de lava é feito
const DORMIR := 3.0

var planeta: Planeta
var subsolo: Subsolo
var gerador: GeradorDoPlaneta
var fauna: Fauna
var jogador: Jogador

var celulas := {}  ## Vector4i -> quantidade (0 a 1)
var feitos := {}  ## chave do lugar -> true (a cova já foi cavada e enchida)
var _acordada := false
var _parada := 0.0
var _tempo := 0.0
var _conferir := 0.0
var _ferir := 0.0
var _acender := 0.0
var _fazendo := false
var _malha: MeshInstance3D
var _material: ShaderMaterial
var _sitios := {}  ## chave do lugar -> {luz, faiscas, centro}
var _som: AudioStreamPlayer3D
var _redesenhar := true


func preparar(o_planeta: Planeta, a_fauna: Fauna, o_jogador: Jogador) -> void:
	planeta = o_planeta
	subsolo = o_planeta.subsolo
	gerador = o_planeta.gerador
	fauna = a_fauna
	jogador = o_jogador
	add_to_group("lava")
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/lava.gdshader")
	_malha = MeshInstance3D.new()
	_malha.name = "Malha"
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malha)
	_som = AudioStreamPlayer3D.new()
	_som.stream = load("res://sons/efeitos/amb_fogo.ogg")
	_som.pitch_scale = 0.55
	_som.unit_size = 5.0
	_som.max_distance = 35.0
	_som.volume_db = -2.0
	add_child(_som)
	subsolo.bloco_mudou.connect(_ao_mudar_bloco)


## Quanto de lava tem na célula (0 a 1).
func quantidade(id: Vector4i) -> float:
	return float(celulas.get(id, 0.0))


## Tem lava no ponto?
func em(ponto: Vector3) -> bool:
	return quantidade(subsolo.id_de(ponto)) > 0.1


# --- fazer os lugares -----------------------------------------------------------

func _chave(l: Array) -> String:
	var c: Vector3 = l[0]
	return "%d,%d,%d" % [roundi(c.x * 100000.0), roundi(c.y * 100000.0), roundi(c.z * 100000.0)]


func _conferir_lugares() -> void:
	var aqui := jogador.global_position.normalized()
	for l: Array in gerador.lavas_perto(aqui):
		var chave := _chave(l)
		var centro: Vector3 = l[0]
		var d := (aqui * gerador.raio).distance_to(centro * gerador.raio)
		if d > PERTO:
			if _sitios.has(chave) and d > PERTO + 40.0:
				_tirar_enfeites(chave)
			continue
		# só depois que o chão em blocos de lá estiver pronto
		if not subsolo.voxelado(Subsolo.chave_fina(centro)):
			continue
		if not feitos.has(chave):
			_fazer(l)
			feitos[chave] = true
		if not _sitios.has(chave):
			_por_enfeites(chave, l)


## Cava a cova (cratera, poça ou salão na caverna) e enche de lava.
func _fazer(l: Array) -> void:
	_fazendo = true
	var centro: Vector3 = l[0]
	var tipo: String = l[1]
	var r: float = l[2]
	var R := gerador.raio
	var topo_c := Subsolo.topo_em_blocos(gerador.altitude(centro))
	var meio := subsolo.id_de(centro * (R + topo_c - 0.5))
	var cavar: Array = []
	var pedra: Array = []
	var cheias: Array = []
	var n := ceili(r) + 3
	if tipo == "caverna":
		var nivel := meio.w - roundi(float(l[3]))
		for di in range(-n, n + 1):
			for dj in range(-n, n + 1):
				var d := Vector2(di, dj).length()
				if d > r + 2.5:
					continue
				var col := subsolo.vizinho(meio, Vector4i(0, di, dj, 0))
				# o salão: cúpula de ar em cima da lava
				for k in range(-1, 6):
					if d < r + 2.5 - maxf(k - 1, 0) * 0.55:
						cavar.append(Vector4i(col.x, col.y, col.z, nivel + k))
				if d <= r:
					cheias.append(Vector4i(col.x, col.y, col.z, nivel - 1))
					cheias.append(Vector4i(col.x, col.y, col.z, nivel))
					if d <= r - 1.5:
						cheias.append(Vector4i(col.x, col.y, col.z, nivel - 2))
						cavar.append(Vector4i(col.x, col.y, col.z, nivel - 2))
	else:
		# nível da lava: o chão mais baixo da beira (para não transbordar)
		var nivel := 1 << 30
		var tops := {}
		for di in range(-n, n + 1):
			for dj in range(-n, n + 1):
				var d := Vector2(di, dj).length()
				if d > r + 1.5:
					continue
				var col := subsolo.vizinho(meio, Vector4i(0, di, dj, 0))
				var dc := subsolo.centro(Vector4i(col.x, col.y, col.z, 0)).normalized()
				var t := subsolo.id_de(dc * (R + Subsolo.topo_em_blocos(gerador.altitude(dc)) - 0.5)).w
				tops[Vector2i(di, dj)] = [col, t]
				if d > r and d <= r + 1.5:
					nivel = mini(nivel, t)
		if tipo == "vulcao":
			nivel -= 1
		for k: Vector2i in tops:
			var d := Vector2(k).length()
			var col: Vector4i = tops[k][0]
			var t: int = tops[k][1]
			if d <= r:
				var fundura := 1 if tipo == "poca" else 1 + roundi(1.5 * (1.0 - d / r))
				for w in range(nivel - fundura + 1, t + 1):
					cavar.append(Vector4i(col.x, col.y, col.z, w))
				for w in range(nivel - fundura + 1, nivel + 1):
					cheias.append(Vector4i(col.x, col.y, col.z, w))
				# chão de pedra embaixo (a lava não fica em cima de terra)
				pedra.append(Vector4i(col.x, col.y, col.z, nivel - fundura))
			elif tipo == "vulcao" and d <= r + 1.5:
				# a borda da cratera: pedra até um pouco acima da lava
				for w in range(t + 1, nivel + 2):
					pedra.append(Vector4i(col.x, col.y, col.z, w))
	# cava (direto: aqui o fundo é mais fundo que o jogador cava)
	var de_verdade: Array = []
	for id: Vector4i in cavar:
		if subsolo.macico(id):
			de_verdade.append(id)
	if not de_verdade.is_empty():
		subsolo.call("_mexer_varios", de_verdade, 0)
	var pedras: Array = []
	for id: Vector4i in pedra:
		if not cheias.has(id):
			pedras.append(id)
	if not pedras.is_empty():
		subsolo.call("_mexer_varios", pedras, 2 + Subsolo.Mat.PEDRA)
	for id: Vector4i in cheias:
		celulas[id] = 1.0
	# as plantas e árvores em cima somem
	for id: Vector4i in cheias:
		planeta.call("_tirar_plantas_em", subsolo.centro(id), 0.9)
	_fazendo = false
	_redesenhar = true


func _por_enfeites(chave: String, l: Array) -> void:
	var centro: Vector3 = l[0]
	var r: float = l[2]
	# o ponto do meio da lava (a célula mais alta perto do centro)
	var meio := Vector3.ZERO
	var melhor := INF
	for id: Vector4i in celulas:
		var c := subsolo.centro(id)
		var d := c.normalized().distance_to(centro) * gerador.raio
		if d < r + 1.0:
			var alto := -c.length()
			if d * 0.1 + alto < melhor:
				melhor = d * 0.1 + alto
				meio = c
	if meio == Vector3.ZERO:
		return
	var cima := meio.normalized()
	var base := Planeta.base_local(cima)
	var no := Node3D.new()
	no.name = "LugarDeLava"
	add_child(no)
	no.global_transform = Transform3D(base, meio + cima * 0.6)
	var luz := FonteDeLuz.new()
	luz.name = "Luz"
	no.add_child(luz)
	luz.preparar(r * 2.2 + 8.0, 1.0, Color("ff6a20"))
	luz.position = Vector3(0, 1.5, 0)
	if String(l[1]) == "caverna":
		luz.gravar_no_chao()
	var faiscas := CPUParticles3D.new()
	faiscas.name = "Faiscas"
	faiscas.amount = int(10 + r * 5)
	faiscas.lifetime = 2.4
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	q.material = Fogo._mat_chama()
	faiscas.mesh = q
	faiscas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	faiscas.emission_box_extents = Vector3(r * 0.8, 0.1, r * 0.8)
	faiscas.direction = Vector3.UP
	faiscas.spread = 25.0
	faiscas.gravity = Vector3(0, 0.4, 0)
	faiscas.initial_velocity_min = 0.6
	faiscas.initial_velocity_max = 2.0
	var cores := Gradient.new()
	cores.set_color(0, Color(1.0, 0.8, 0.3, 1.0))
	cores.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	faiscas.color_ramp = cores
	no.add_child(faiscas)
	# bolhas de fumaça que sobem devagar
	var fumaca := CPUParticles3D.new()
	fumaca.name = "Fumaca"
	fumaca.amount = int(4 + r)
	fumaca.lifetime = 5.0
	var qf := QuadMesh.new()
	qf.size = Vector2(1.4, 1.4)
	qf.material = Fogo._mat_fumaca()
	fumaca.mesh = qf
	fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fumaca.emission_box_extents = Vector3(r * 0.7, 0.1, r * 0.7)
	fumaca.direction = Vector3.UP
	fumaca.gravity = Vector3(0, 0.3, 0)
	fumaca.initial_velocity_min = 0.4
	fumaca.initial_velocity_max = 0.9
	fumaca.scale_amount_min = 1.0
	fumaca.scale_amount_max = 2.5
	var cf := Gradient.new()
	cf.set_color(0, Color(0.3, 0.22, 0.18, 0.0))
	cf.set_color(1, Color(0.25, 0.24, 0.23, 0.0))
	cf.add_point(0.25, Color(0.3, 0.22, 0.18, 0.35))
	fumaca.color_ramp = cf
	no.add_child(fumaca)
	_sitios[chave] = {"no": no, "centro": meio}


func _tirar_enfeites(chave: String) -> void:
	var s: Dictionary = _sitios[chave]
	if is_instance_valid(s["no"]):
		(s["no"] as Node).queue_free()
	_sitios.erase(chave)


# --- o passo da lava ----------------------------------------------------------

func _ao_mudar_bloco(id: Vector4i) -> void:
	if _fazendo or celulas.is_empty():
		return
	# bloco posto onde tinha lava: a lava sobe
	if celulas.has(id) and subsolo.macico(id):
		var cima := subsolo.vizinho(id, Subsolo.LADOS[4])
		if not subsolo.macico(cima):
			celulas[cima] = minf(quantidade(cima) + float(celulas[id]), 1.5)
		celulas.erase(id)
		_redesenhar = true
	for lado: Vector4i in Subsolo.LADOS:
		if celulas.has(subsolo.vizinho(id, lado)) or celulas.has(id):
			_acordada = true
			_parada = 0.0
			return


func _process(delta: float) -> void:
	_conferir -= delta
	if _conferir <= 0.0:
		_conferir = 2.0
		_conferir_lugares()
	if celulas.is_empty():
		return
	if _acordada:
		_tempo += delta
		var andou := 0.0
		while _tempo >= PASSO:
			_tempo -= PASSO
			andou += _passo()
		if andou < 0.005:
			_parada += delta
			if _parada > DORMIR:
				_acordada = false
		else:
			_parada = 0.0
			_redesenhar = true
	if _redesenhar:
		_redesenhar = false
		_desenhar()
	_ferir -= delta
	if _ferir <= 0.0:
		_ferir = 0.2
		_queimar_quem_esta_dentro(0.2)
	_acender -= delta
	if _acender <= 0.0:
		_acender = 3.0
		_acender_em_volta()
	_cuidar_do_som()


func _passo() -> float:
	var movido := 0.0
	var novo := celulas.duplicate()
	var ordem := celulas.keys()
	ordem.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.w < b.w)
	var virar_pedra: Array = []
	var agua := subsolo.agua_viva
	for id: Vector4i in ordem:
		var a := float(novo.get(id, 0.0))
		if a <= MINIMO:
			novo.erase(id)
			continue
		# encostou em água: esfria e vira pedra
		var molhou := false
		for lado: Vector4i in Subsolo.LADOS:
			var v := subsolo.vizinho(id, lado)
			if lado.w >= 0 and agua != null and agua.quantidade(v) > 0.2:
				molhou = true
				break
		if molhou:
			virar_pedra.append(id)
			novo.erase(id)
			continue
		# 1) para baixo
		var baixo := subsolo.vizinho(id, Subsolo.LADOS[5])
		if not subsolo.macico(baixo):
			var ab := float(novo.get(baixo, 0.0))
			var m := minf(a, 1.0 - ab)
			if m > 0.0:
				novo[baixo] = ab + m
				a -= m
				movido += m
		# 2) para os lados: só a camada grossa, e devagar
		if a > GROSSA:
			var segura := subsolo.macico(baixo) or float(novo.get(baixo, 0.0)) > 0.95
			if segura:
				for k in 4:
					var v := subsolo.vizinho(id, Subsolo.LADOS[k])
					if subsolo.macico(v):
						continue
					var av := float(novo.get(v, 0.0))
					if av < a - 0.05:
						var m := (a - av) * ESPALHA
						novo[v] = av + m
						a -= m
						movido += m
		if a > 1.0:
			var cima := subsolo.vizinho(id, Subsolo.LADOS[4])
			if not subsolo.macico(cima):
				novo[cima] = float(novo.get(cima, 0.0)) + (a - 1.0)
				a = 1.0
		if a <= MINIMO:
			novo.erase(id)
		else:
			novo[id] = a
	celulas = novo
	if not virar_pedra.is_empty():
		_fazendo = true
		subsolo.call("_mexer_varios", virar_pedra, 2 + Subsolo.Mat.PEDRA)
		_fazendo = false
		for id: Vector4i in virar_pedra:
			Sons.tocar("respingo", subsolo.centro(id), -2.0)
			Lascas.soltar(get_parent(), subsolo.centro(id), subsolo.centro(id).normalized(), [Color("d8d8d8"), Color("9a9a9a")], 8, 2.0, 0.08)
		movido += 0.1
	return movido


## Quem está na lava perde muita vida e sai pegando fogo; item queima.
func _queimar_quem_esta_dentro(passo: float) -> void:
	var fogo := Fogo.do_mundo(get_tree())
	var j := jogador
	var dentro := _no_corpo(j.global_position)
	j.na_lava = dentro
	if dentro and j.vivo:
		var antes := j.protegido
		j.receber_dano(DANO * passo, j.global_position + j.cima() * -0.5)
		j.protegido = antes
		if fogo != null:
			fogo.queimar(j, QUEIMA)
	for ser in fauna.seres:
		if is_instance_valid(ser) and ser.vivo and _no_corpo(ser.global_position):
			ser.receber_golpe(DANO * passo, ser.global_position - ser.cima() * 0.5)
			if fogo != null:
				fogo.queimar(ser, QUEIMA)
	for no: Node in get_tree().get_nodes_in_group("item_no_chao"):
		var item := no as Node3D
		if item != null and item.global_position.distance_to(j.global_position) < 80.0 and em(item.global_position):
			Lascas.soltar(get_parent(), item.global_position, item.global_position.normalized(), [Color("ff7a20"), Color("2a2420")], 5, 1.5, 0.05)
			item.queue_free()


func _no_corpo(pes: Vector3) -> bool:
	var c := pes.normalized()
	return quantidade(subsolo.id_de(pes + c * 0.15)) > 0.15 or quantidade(subsolo.id_de(pes + c * 0.8)) > 0.3


## A lava acende o que queima em volta dela (árvore, capim, madeira).
func _acender_em_volta() -> void:
	var fogo := Fogo.do_mundo(get_tree())
	if fogo == null:
		return
	var tops: Array = []
	for id: Vector4i in celulas:
		if celulas.has(subsolo.vizinho(id, Subsolo.LADOS[4])):
			continue
		var c := subsolo.centro(id)
		if c.distance_to(jogador.global_position) < 70.0:
			tops.append(c)
	if tops.is_empty():
		return
	for k in mini(8, tops.size()):
		var c: Vector3 = tops[randi() % tops.size()]
		fogo.acender(c + c.normalized() * 0.6, 1.4, false)


func _cuidar_do_som() -> void:
	var melhor := INF
	var onde := Vector3.ZERO
	for s: Dictionary in _sitios.values():
		var d := (s["centro"] as Vector3).distance_to(jogador.global_position)
		if d < melhor:
			melhor = d
			onde = s["centro"]
	if melhor < 35.0:
		_som.global_position = onde
		if not _som.playing:
			_som.play()
	elif _som.playing:
		_som.stop()


# --- desenho ---------------------------------------------------------------

## O topo de cada coluna com lava e as cortinas onde ela cai.
func _desenhar() -> void:
	var tops := {}  ## coluna -> [nível (m), célula de cima]
	for id: Vector4i in celulas:
		var a := float(celulas[id])
		if a < 0.03:
			continue
		var cima := subsolo.vizinho(id, Subsolo.LADOS[4])
		if float(celulas.get(cima, 0.0)) > 0.03:
			continue
		var col := Vector3i(id.x, id.y, id.z)
		var nivel := id.w * Subsolo.LADO + minf(a, 1.0)
		if not tops.has(col) or nivel > float(tops[col][0]):
			tops[col] = [nivel, id]
	if tops.is_empty():
		_malha.mesh = null
		return
	var origem := Vector3.ZERO
	for col: Vector3i in tops:
		origem = subsolo.centro(Vector4i(col.x, col.y, col.z, 0))
		break
	global_position = Vector3.ZERO
	_malha.global_transform = Transform3D(Basis(), origem)
	var base := Planeta.base_local(origem.normalized())
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var raio := gerador.raio
	for col: Vector3i in tops:
		var w: float = tops[col][0]
		var cantos: Array[Vector3] = []
		for c in 4:
			var dc := subsolo.direcao_do_canto(col.x, col.y + (c & 1), col.z + ((c >> 1) & 1))
			cantos.append(dc * (raio + w) - origem)
		for k: int in [0, 1, 3, 0, 3, 2]:
			pts.append(cantos[k])
			uvs.append(Vector2(cantos[k].dot(base.x), cantos[k].dot(base.z)))
			cores.append(Color(0, 0, 0))
		# cortinas: onde a vizinha está mais baixa (ou sem lava), desce até o chão dela
		var id0 := Vector4i(col.x, col.y, col.z, 0)
		var celula: Vector4i = tops[col][1]
		for lado in [[Vector2i(1, 0), 1, 3], [Vector2i(-1, 0), 0, 2], [Vector2i(0, 1), 2, 3], [Vector2i(0, -1), 0, 1]]:
			var v := subsolo.vizinho(id0, Vector4i(0, (lado[0] as Vector2i).x, (lado[0] as Vector2i).y, 0))
			var vc := Vector3i(v.x, v.y, v.z)
			var baixo := -INF
			if tops.has(vc):
				baixo = float(tops[vc][0])
			else:
				var k := celula.w
				if subsolo.macico(Vector4i(v.x, v.y, v.z, k)):
					continue  # parede: não aparece
				while k > celula.w - 20 and not subsolo.macico(Vector4i(v.x, v.y, v.z, k - 1)):
					k -= 1
				baixo = k * Subsolo.LADO
			if w - baixo < 0.15:
				continue
			var a: Vector3 = cantos[lado[1]]
			var b: Vector3 = cantos[lado[2]]
			var da := (a + origem).normalized()
			var db := (b + origem).normalized()
			var a2 := da * (raio + baixo) - origem
			var b2 := db * (raio + baixo) - origem
			for p: Vector3 in [a, b, a2, b, b2, a2]:
				pts.append(p)
				uvs.append(Vector2(p.dot(base.x) + p.dot(base.z), p.dot(base.y) * 2.0))
				cores.append(Color(1, 0, 0))
	var matriz := []
	matriz.resize(Mesh.ARRAY_MAX)
	matriz[Mesh.ARRAY_VERTEX] = pts
	matriz[Mesh.ARRAY_TEX_UV] = uvs
	matriz[Mesh.ARRAY_COLOR] = cores
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matriz)
	malha.surface_set_material(0, _material)
	_malha.mesh = malha


# --- salvamento ------------------------------------------------------------

func para_salvar() -> Dictionary:
	var cel := []
	for id: Vector4i in celulas:
		cel.append([id.x, id.y, id.z, id.w, snappedf(float(celulas[id]), 0.001)])
	return {"celulas": cel, "feitos": feitos.keys()}


func carregar(d: Dictionary) -> void:
	for c: Array in d.get("celulas", []):
		celulas[Vector4i(c[0], c[1], c[2], c[3])] = float(c[4])
	for k: String in d.get("feitos", []):
		feitos[k] = true
	_redesenhar = true
