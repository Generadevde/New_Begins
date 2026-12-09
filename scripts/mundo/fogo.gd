class_name Fogo
extends Node3D
## O fogo que pega no mundo (Ex 0.28.0): o isqueiro, a lava e a pólvora
## acendem; o fogo queima árvores, capim e mato, construções de madeira e os
## itens largados no chão, e pula para o que estiver perto. A chuva apaga.
## Quem fica no fogo (jogador ou bicho) pega fogo e vai perdendo vida.
##
## Cada foco é um ponto com um alvo (árvore, planta, construção ou só o chão)
## e um tempo: quando o tempo acaba, o alvo some (a árvore vira carvão no
## chão). A pólvora junta (4 ou mais montes encostados) explode.

const GRUPO := "fogo_do_mundo"
const MAXIMO := 48  ## focos ao mesmo tempo (o resto não pega)
const TEMPO := {"arvore": 26.0, "planta": 5.0, "madeira": 22.0, "chao": 9.0, "polvora": 1.2, "muda": 4.0}
const PULA_A_CADA := 1.6  ## segundos entre uma tentativa de pular e outra
const CHANCE_DE_PULAR := 0.32
const ALCANCE_DO_PULO := 2.6  ## metros
const DANO_NO_FOGO := 6.0  ## por segundo, em quem está dentro do foco
const QUEIMANDO_DANO := 2.0  ## por segundo, em quem pegou fogo
const QUEIMANDO_TEMPO := 4.0  ## segundos queimando depois de sair do fogo
const LUZES := 6  ## só os focos mais perto do jogador clareiam
## pólvora
const POLVORA_JUNTA := 1.6  ## metros: montes mais perto que isso são do mesmo monte
const POLVORA_EXPLODE := 4  ## a partir de tantos montes juntos, explode
const POLVORA_ARREMESSA := 8  ## a partir de tantos, arremessa quem estiver perto

var planeta: Planeta
var fauna: Fauna
var jogador: Jogador

var focos: Array = []  ## {ponto, tipo, alvo, chave, tempo, total, no, raio}
var queimando := {}  ## corpo (Jogador ou Ser) -> segundos que ainda queima
var _pular := 0.0
var _dano := 0.0
var _som: AudioStreamPlayer3D
static var _material_chama: StandardMaterial3D
static var _material_fumaca: StandardMaterial3D


func preparar(o_planeta: Planeta, a_fauna: Fauna, o_jogador: Jogador) -> void:
	planeta = o_planeta
	fauna = a_fauna
	jogador = o_jogador
	add_to_group(GRUPO)
	_som = AudioStreamPlayer3D.new()
	_som.stream = load("res://sons/efeitos/amb_fogo.ogg")
	_som.unit_size = 6.0
	_som.max_distance = 40.0
	_som.volume_db = -4.0
	add_child(_som)


static func do_mundo(arvore: SceneTree) -> Fogo:
	return arvore.get_first_node_in_group(GRUPO) as Fogo


# --- acender -------------------------------------------------------------------

## Põe fogo no que estiver no ponto (a `raio` metros): árvore, planta,
## construção de madeira, pólvora, item no chão. Sem nada que queime, o chão
## queima um pouco (`no_chao`). Devolve true se pegou em alguma coisa.
func acender(ponto: Vector3, raio := 1.0, no_chao := true) -> bool:
	if _chovendo(ponto):
		return false
	var pegou := false
	# itens largados queimam na hora
	for no: Node in get_tree().get_nodes_in_group("item_no_chao"):
		var item := no as Node3D
		if item != null and item.global_position.distance_to(ponto) < raio + 0.3:
			Lascas.soltar(get_parent(), item.global_position, item.global_position.normalized(), [Color("2a2420"), Color("ff7a20"), Color("4a4440")], 6, 1.5, 0.05)
			item.queue_free()
			pegou = true
	# construções: madeira, pólvora, mudas e plantas da lavoura
	for no: Node in get_tree().get_nodes_in_group("construcao"):
		var c := no as Construcao
		if c == null or c.is_queued_for_deletion() or _queima(c):
			continue
		if c.global_position.distance_to(ponto) > raio + 1.2:
			continue
		var tipo := ""
		if c.tipo == "polvora":
			tipo = "polvora"
		elif c.de_madeira():
			tipo = "madeira"
		elif c.tipo == "muda" or Construcao.TIPOS[c.tipo].has("cultura") or Construcao.TIPOS[c.tipo].has("fruto"):
			tipo = "muda"
		if tipo.is_empty():
			continue
		_novo_foco(c.global_position + c.global_basis.y * (0.1 if tipo == "polvora" else 0.6), tipo, c, "")
		pegou = true
	# árvores em pé
	for tronco: Array in planeta.troncos_perto(ponto):
		var base: Vector3 = tronco[0]
		var chave: String = tronco[2]
		var plano := ponto - base
		plano -= base.normalized() * plano.dot(base.normalized())
		if plano.length() < float(tronco[1]) + raio + 0.4 and absf((ponto - base).dot(base.normalized())) < 9.0 and not _queima_chave(chave):
			_novo_foco(base + base.normalized() * 1.2, "arvore", null, chave)
			pegou = true
	# capim, mato, flores, tronco caído
	for planta: Array in planeta.plantas_que_queimam(ponto, raio + 0.5):
		if not _queima_chave(planta[0]):
			_novo_foco(planta[2], "planta", null, planta[0])
			pegou = true
	if not pegou and no_chao:
		var perto := false
		for f: Dictionary in focos:
			if (f["ponto"] as Vector3).distance_to(ponto) < 0.8:
				perto = true
				break
		if not perto:
			_novo_foco(ponto, "chao", null, "")
			pegou = true
	return pegou


func _queima(c: Construcao) -> bool:
	for f: Dictionary in focos:
		if is_same(f["alvo"], c):
			return true
	return false


func _queima_chave(chave: String) -> bool:
	for f: Dictionary in focos:
		if f["chave"] == chave:
			return true
	return false


func _novo_foco(ponto: Vector3, tipo: String, alvo: Construcao, chave: String) -> void:
	if focos.size() >= MAXIMO:
		return
	var total: float = TEMPO[tipo] * randf_range(0.8, 1.2)
	var raio := {"arvore": 1.4, "planta": 0.45, "madeira": 1.0, "chao": 0.4, "polvora": 0.4, "muda": 0.4}[tipo] as float
	var no := _visual(tipo, raio)
	no.global_transform = Transform3D(Planeta.base_local(ponto.normalized()), ponto)
	focos.append({"ponto": ponto, "tipo": tipo, "alvo": alvo, "chave": chave, "tempo": total, "total": total, "no": no, "raio": raio})
	if tipo == "polvora":
		Sons.tocar("fogo_acender", ponto, -2.0, 0.2)
		# pólvora: o monte todo vai junto; muito junto explode
		var monte := _monte_de_polvora(alvo)
		if monte.size() >= POLVORA_EXPLODE:
			_explodir(monte)
			return
		for outra: Construcao in monte:
			if outra != alvo and not _queima(outra):
				_novo_foco.call_deferred(outra.global_position + outra.global_basis.y * 0.1, "polvora", outra, "")
	elif focos.size() == 1 or randf() < 0.3:
		Sons.tocar("fogo_acender", ponto, -6.0, 0.15)


# --- o passo do fogo ------------------------------------------------------------

func _process(delta: float) -> void:
	if focos.is_empty() and queimando.is_empty():
		if _som.playing:
			_som.stop()
		return
	_pular -= delta
	var pula := _pular <= 0.0
	if pula:
		_pular = PULA_A_CADA
	var mais_perto := INF
	var onde_som := Vector3.ZERO
	for f: Dictionary in focos.duplicate():
		var ponto: Vector3 = f["ponto"]
		var alvo: Variant = f["alvo"]
		if alvo != null and not is_instance_valid(alvo):
			f["alvo"] = null
			f["tempo"] = 0.0  # quebraram o que queimava
		var chuva := _chovendo(ponto)
		f["tempo"] = float(f["tempo"]) - delta * (6.0 if chuva else 1.0)
		# perto do fim, a chama vai baixando
		var resta := clampf(float(f["tempo"]) / minf(float(f["total"]), 4.0), 0.0, 1.0)
		var no: Node3D = f["no"]
		no.scale = Vector3.ONE * (0.4 + 0.6 * resta)
		var d := ponto.distance_to(jogador.global_position)
		if d < mais_perto:
			mais_perto = d
			onde_som = ponto
		if float(f["tempo"]) <= 0.0:
			_acabar(f, chuva)
			continue
		if pula and not chuva and randf() < CHANCE_DE_PULAR * (1.6 if f["tipo"] == "arvore" else 1.0):
			var b := Planeta.base_local(ponto.normalized())
			var ang := randf() * TAU
			var salto := (b.x * cos(ang) + b.z * sin(ang)) * randf_range(0.8, ALCANCE_DO_PULO * (1.8 if f["tipo"] == "arvore" else 1.0))
			acender(ponto + salto, 0.8, false)
	_dano -= delta
	if _dano <= 0.0:
		_dano = 0.25
		_queimar_quem_esta_perto(0.25)
	# som do fogo no foco mais perto
	if mais_perto < 40.0:
		_som.global_position = onde_som
		if not _som.playing:
			_som.play()
	elif _som.playing:
		_som.stop()
	_luzes()


func _acabar(f: Dictionary, apagou: bool) -> void:
	focos.erase(f)
	var no: Node3D = f["no"]
	if is_instance_valid(no):
		no.queue_free()
	if apagou:
		return  # a chuva apagou antes de queimar tudo
	var ponto: Vector3 = f["ponto"]
	match String(f["tipo"]):
		"arvore":
			var chave: String = f["chave"]
			if not planeta.tirados.has(chave):
				planeta.tirar(chave)
				Sons.tocar("arvore_cai", ponto, -6.0)
				Lascas.soltar(get_parent(), ponto + ponto.normalized() * 1.0, ponto.normalized(), [Color("1e1a18"), Color("3a3430"), Color("ff6a1a")], 22, 3.0, 0.12)
				if fauna != null:
					fauna.soltar_item("carvao", ponto + ponto.normalized() * 0.3, randi_range(1, 3))
		"planta":
			planeta.tirar(String(f["chave"]))
			planeta.comidas[String(f["chave"])] = true
		"madeira", "muda", "polvora":
			var alvo: Variant = f["alvo"]
			if alvo != null and is_instance_valid(alvo):
				(alvo as Construcao).receber_golpe(9999.0, false)


func _chovendo(ponto: Vector3) -> bool:
	var clima := get_tree().get_first_node_in_group("clima") as Clima
	return clima != null and clima.chovendo_em(ponto) > 0.2


## Quem está dentro de um foco pega fogo; quem está pegando fogo perde vida.
func _queimar_quem_esta_perto(passo: float) -> void:
	var corpos: Array = [jogador]
	for ser in fauna.seres:
		if is_instance_valid(ser) and ser.vivo:
			corpos.append(ser)
	for f: Dictionary in focos:
		var ponto: Vector3 = f["ponto"]
		var alcance: float = float(f["raio"]) + 0.5
		for corpo: Node3D in corpos:
			var fora := corpo.global_position - ponto
			var alto := fora.dot(ponto.normalized())
			fora -= ponto.normalized() * alto
			if fora.length() < alcance and alto > -1.5 and alto < (6.0 if f["tipo"] == "arvore" else 1.6):
				queimar(corpo, QUEIMANDO_TEMPO)
				_ferir(corpo, DANO_NO_FOGO * passo, ponto)
	for chave: Variant in queimando.keys():
		if not is_instance_valid(chave):
			queimando.erase(chave)
			continue
		var corpo := chave as Node3D
		var t := float(queimando[corpo]) - passo
		var na_agua := corpo is Jogador and (corpo as Jogador).nadando
		if t <= 0.0 or na_agua or _chovendo(corpo.global_position):
			queimando.erase(corpo)
			continue
		queimando[corpo] = t
		_ferir(corpo, QUEIMANDO_DANO * passo, corpo.global_position + corpo.global_position.normalized() * 0.1)
		if randf() < 0.5:
			Lascas.soltar(get_parent(), corpo.global_position + corpo.global_position.normalized() * randf_range(0.4, 1.4), corpo.global_position.normalized(), [Color("ff7a20"), Color("ffc040")], 2, 1.2, 0.04)


## Faz o corpo pegar fogo por tanto tempo (o maior que já tinha).
func queimar(corpo: Node3D, segundos: float) -> void:
	queimando[corpo] = maxf(float(queimando.get(corpo, 0.0)), segundos)


func esta_queimando(corpo: Node3D) -> bool:
	return queimando.has(corpo)


func _ferir(corpo: Node3D, dano: float, de_onde: Vector3) -> void:
	if corpo is Jogador:
		var j := corpo as Jogador
		if j.vivo:
			var antes := j.protegido
			j.receber_dano(dano, de_onde)
			j.protegido = antes
	elif corpo is Ser:
		var s := corpo as Ser
		if s.vivo:
			s.receber_golpe(dano, de_onde)


# --- pólvora -----------------------------------------------------------------

## Os montes de pólvora encostados neste (de um em um, até onde vão).
func _monte_de_polvora(primeiro: Construcao) -> Array:
	var todos := get_tree().get_nodes_in_group("polvora")
	var monte: Array = [primeiro]
	var i := 0
	while i < monte.size():
		var a: Construcao = monte[i]
		for no: Node in todos:
			var b := no as Construcao
			if b != null and not b.is_queued_for_deletion() and not b in monte and b.global_position.distance_to(a.global_position) < POLVORA_JUNTA:
				monte.append(b)
		i += 1
	return monte


## A explosão: quebra os blocos em volta (soltando o que eles dão), machuca
## e, se for muita pólvora, arremessa quem estiver perto; acende o que queima.
func _explodir(monte: Array) -> void:
	var n := monte.size()
	var centro := Vector3.ZERO
	for c: Construcao in monte:
		centro += c.global_position
	centro /= float(n)
	for c: Construcao in monte:
		for f: Dictionary in focos.duplicate():
			if is_same(f["alvo"], c):
				focos.erase(f)
				(f["no"] as Node3D).queue_free()
		c.queue_free()
	var raio := clampf(1.3 + 0.32 * n, 2.0, 7.0)
	Explosao.estourar(get_parent(), centro, raio, n)
	# os blocos em volta
	var sub := planeta.subsolo
	var saiu := {}
	var base := sub.id_de(centro)
	var r := ceili(raio)
	for dw in range(-r, r + 1):
		for di in range(-r, r + 1):
			for dj in range(-r, r + 1):
				var id := sub.vizinho(base, Vector4i(0, di, dj, dw))
				var dist := sub.centro(id).distance_to(centro)
				if dist > raio or (dist > raio * 0.75 and randf() < 0.5):
					continue
				var m := planeta.cavar_bloco(id)
				if m >= 0:
					var item: String = Subsolo.ITEM_DO_MAT[m]
					saiu[item] = int(saiu.get(item, 0)) + 1
	for item: String in saiu:
		# um pouco se perde na explosão
		var q := maxi(1, roundi(int(saiu[item]) * 0.6))
		fauna.soltar_item(item, centro + centro.normalized() * 0.8, q)
	# dano e empurrão em quem está perto
	var corpos: Array = [jogador]
	for ser in fauna.seres:
		if is_instance_valid(ser) and ser.vivo:
			corpos.append(ser)
	var alcance := raio * 1.7
	for corpo: Node3D in corpos:
		var d := corpo.global_position.distance_to(centro)
		if d > alcance:
			continue
		var perto := 1.0 - d / alcance
		var dano := 7.0 * n * perto
		var fora := (corpo.global_position - centro).normalized()
		if corpo is Jogador:
			(corpo as Jogador).receber_dano(dano, centro)
			(corpo as Jogador).tremer(3.0)
		elif corpo is Ser:
			(corpo as Ser).receber_golpe(dano, centro)
		if n >= POLVORA_ARREMESSA:
			var forca := (6.0 + 1.2 * n) * perto
			var rumo := (fora + centro.normalized() * 0.9).normalized() * forca
			if corpo is Jogador:
				(corpo as Jogador).arremessar(rumo)
			elif corpo is Ser:
				Empurrao.em(corpo as Ser, rumo * 0.25, 1.2)
	# o jogador longe sente o tranco
	if jogador.global_position.distance_to(centro) < alcance * 3.0:
		jogador.tremer(1.5)
	# construções no raio levam o golpe
	for no: Node in get_tree().get_nodes_in_group("construcao"):
		var c := no as Construcao
		if c != null and not c.is_queued_for_deletion() and c.global_position.distance_to(centro) < raio + 0.5:
			c.receber_golpe(6.0 * n * (1.0 - c.global_position.distance_to(centro) / (raio + 0.5)), true)
	# e o fogo pega em volta
	for k in mini(6, 2 + n / 3):
		var b := Planeta.base_local(centro.normalized())
		var ang := randf() * TAU
		acender.call_deferred(centro + (b.x * cos(ang) + b.z * sin(ang)) * randf_range(0.5, raio), 1.0, false)


# --- visual ------------------------------------------------------------------

func _visual(tipo: String, raio: float) -> Node3D:
	var no := Node3D.new()
	no.name = "Foco"
	add_child(no)
	var alto := {"arvore": 4.5, "planta": 0.9, "madeira": 1.6, "chao": 0.7, "polvora": 0.6, "muda": 0.7}[tipo] as float
	var chamas := CPUParticles3D.new()
	chamas.name = "Chamas"
	chamas.amount = 90 if tipo == "arvore" else 28
	chamas.lifetime = 0.8
	chamas.mesh = _quad(0.6 if tipo == "arvore" else 0.34, _mat_chama())
	chamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	chamas.emission_box_extents = Vector3(raio, alto * 0.35, raio)
	chamas.position = Vector3(0, alto * 0.25, 0)
	chamas.direction = Vector3.UP
	chamas.spread = 12.0
	chamas.gravity = Vector3(0, 2.5, 0)
	chamas.initial_velocity_min = 0.4
	chamas.initial_velocity_max = 1.4
	chamas.scale_amount_min = 0.6
	chamas.scale_amount_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.6))
	curva.add_point(Vector2(0.3, 1.0))
	curva.add_point(Vector2(1, 0.0))
	chamas.scale_amount_curve = curva
	var cores := Gradient.new()
	cores.set_color(0, Color(1.0, 0.85, 0.35, 1.0))
	cores.set_color(1, Color(0.8, 0.12, 0.02, 0.0))
	cores.add_point(0.45, Color(1.0, 0.45, 0.08, 0.9))
	chamas.color_ramp = cores
	chamas.local_coords = false
	no.add_child(chamas)
	var fumaca := CPUParticles3D.new()
	fumaca.name = "Fumaca"
	fumaca.amount = 14 if tipo == "arvore" else 6
	fumaca.lifetime = 3.0
	fumaca.mesh = _quad(0.7 if tipo == "arvore" else 0.4, _mat_fumaca())
	fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fumaca.emission_sphere_radius = raio * 0.6
	fumaca.position = Vector3(0, alto * 0.7, 0)
	fumaca.direction = Vector3.UP
	fumaca.gravity = Vector3(0, 0.6, 0)
	fumaca.initial_velocity_min = 0.6
	fumaca.initial_velocity_max = 1.2
	fumaca.scale_amount_min = 0.8
	fumaca.scale_amount_max = 2.2
	var cf := Gradient.new()
	cf.set_color(0, Color(0.2, 0.18, 0.17, 0.0))
	cf.set_color(1, Color(0.25, 0.24, 0.23, 0.0))
	cf.add_point(0.2, Color(0.18, 0.16, 0.15, 0.55))
	fumaca.color_ramp = cf
	fumaca.local_coords = false
	no.add_child(fumaca)
	no.set_meta("alto", alto)
	return no


static func _quad(tam: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam * 1.4)
	q.material = mat
	return q


static func _mat_chama() -> StandardMaterial3D:
	if _material_chama == null:
		_material_chama = StandardMaterial3D.new()
		_material_chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material_chama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_material_chama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_chama.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_material_chama.vertex_color_use_as_albedo = true
		_material_chama.albedo_texture = _textura_redonda()
		_material_chama.disable_fog = true
	return _material_chama


static func _mat_fumaca() -> StandardMaterial3D:
	if _material_fumaca == null:
		_material_fumaca = StandardMaterial3D.new()
		_material_fumaca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material_fumaca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_fumaca.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_material_fumaca.vertex_color_use_as_albedo = true
		_material_fumaca.albedo_texture = _textura_redonda()
	return _material_fumaca


static var _redonda: Texture2D

static func _textura_redonda() -> Texture2D:
	if _redonda == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 32
		t.height = 32
		_redonda = t
	return _redonda


## Só os focos mais perto do jogador têm luz de verdade (luz pesa).
var _luzes_em := 0.0
var _luzes_feitas := {}  ## nó do foco -> OmniLight3D

func _luzes() -> void:
	_luzes_em -= get_process_delta_time()
	if _luzes_em > 0.0:
		return
	_luzes_em = 0.5
	var ordem := focos.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["ponto"] as Vector3).distance_squared_to(jogador.global_position) < (b["ponto"] as Vector3).distance_squared_to(jogador.global_position))
	var querem := {}
	for k in mini(LUZES, ordem.size()):
		querem[ordem[k]["no"]] = ordem[k]
	for no: Variant in _luzes_feitas.keys():
		if not is_instance_valid(no) or not querem.has(no):
			var l: Variant = _luzes_feitas[no]
			if is_instance_valid(l):
				(l as Node).queue_free()
			_luzes_feitas.erase(no)
	for no: Node3D in querem:
		if _luzes_feitas.has(no):
			continue
		var f: Dictionary = querem[no]
		var luz := OmniLight3D.new()
		luz.light_color = Color("ff8a3a")
		luz.light_energy = 2.4 if f["tipo"] == "arvore" else 1.4
		luz.omni_range = 9.0 if f["tipo"] == "arvore" else 5.0
		luz.position = Vector3(0, float(no.get_meta("alto", 1.0)) * 0.5, 0)
		no.add_child(luz)
		_luzes_feitas[no] = luz


# --- salvamento: o fogo não é salvo (apaga ao sair) ----------------------------
