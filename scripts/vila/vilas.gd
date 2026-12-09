class_name Vilas
extends Node
## As vilas dos coelhanos (Ex 0.28.0). Onde elas ficam vem do gerador
## (GeradorDoPlaneta.vilas_perto: 70% das matas). Quando o jogador chega
## perto pela primeira vez, a vila é feita no chão de blocos: o chão das
## casas é aplainado, as casas de madeira (2 x 2 peças, piso e teto retos,
## uma porta virada para a praça; algumas com bancada dentro), o laguinho
## cavado no meio com a roça em volta (terra arada com milho e trigo).
##
## Os moradores existem como Coelhano só perto do jogador; longe, ficam
## guardados aqui (do jeito que estavam) e voltam quando ele chega. O parto
## que venceu longe acontece quando a vila volta.

const PERTO := 110.0  ## metros: daqui para perto os moradores aparecem
const LONGE := 150.0  ## daqui para longe eles voltam a ficar guardados
const FAZER := 125.0  ## a vila é feita quando o jogador chega a tanto
const RAIO_DAS_CASAS := 11.0
const VAGAS := 6  ## lugares de casa em volta da praça
const MORADORES_POR_CASA := 2
const RAIVA := 0.15  ## dias que a vila fica brava depois que o jogador bate num morador
const CHANCE_DE_BANCADA := 0.4
const L := Construcao.L
const H := Construcao.H

var mundo: Mundo
var planeta: Planeta
var fauna: Fauna
var jogador: Jogador

var dados := {}  ## chave -> vila (ver _nova)
var vivos := {}  ## chave -> Array de Coelhano (os que estão no mundo agora)
var _conferir := 0.0


func preparar(o_mundo: Mundo) -> void:
	mundo = o_mundo
	planeta = o_mundo.planeta
	fauna = o_mundo.fauna
	jogador = o_mundo.jogador
	add_to_group("vilas")


func dia() -> float:
	return mundo.ceu.dias + mundo.ceu.hora / 24.0


func hora() -> float:
	return mundo.ceu.hora


func vila(chave: String) -> Dictionary:
	return dados.get(chave, {})


static func _chave(l: Array) -> String:
	var c: Vector3 = l[0]
	return "%d,%d,%d" % [roundi(c.x * 100000.0), roundi(c.y * 100000.0), roundi(c.z * 100000.0)]


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func _a3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


func centro_da_vila(v: Dictionary) -> Vector3:
	return _v3(v["meio"])


func praca(v: Dictionary) -> Vector3:
	return _v3(v["praca"])


func centro_da_roca(v: Dictionary) -> Vector3:
	return _v3(v["meio"])


## Um ponto no chão a até `raio` metros do ponto dado.
func ponto_perto(ponto: Vector3, raio: float) -> Vector3:
	var cima := ponto.normalized()
	var b := Planeta.base_local(cima)
	var ang := randf() * TAU
	var d := (ponto + (b.x * cos(ang) + b.z * sin(ang)) * randf_range(raio * 0.4, raio)).normalized()
	return d * (planeta.raio + Subsolo.topo_em_blocos(planeta.gerador.altitude(d)) + 0.1)


func dentro_da_casa(v: Dictionary, i: int) -> Vector3:
	var casas: Array = v["casas"]
	var casa: Dictionary = casas[clampi(i, 0, casas.size() - 1)]
	if not casa.get("pronta", false):
		return praca(v)
	return _v3(casa["origem"]) + _v3(casa["origem"]).normalized() * 0.1


func populacao(chave: String) -> int:
	var n := 0
	for c: Variant in vivos.get(chave, []):
		if is_instance_valid(c) and (c as Coelhano).vivo:
			n += 1
	return n if vivos.has(chave) else (vila(chave).get("moradores", []) as Array).size()


func com_raiva(chave: String) -> bool:
	return dia() < float(vila(chave).get("raiva_ate", -1.0))


func irritar(chave: String) -> void:
	var v := vila(chave)
	if not v.is_empty():
		v["raiva_ate"] = dia() + RAIVA


# --- cuidar das vilas perto ---------------------------------------------------------

func _process(delta: float) -> void:
	if mundo == null or mundo.carregando:
		return
	_conferir -= delta
	if _conferir > 0.0:
		return
	_conferir = 1.0
	var aqui := jogador.global_position
	for l: Array in planeta.gerador.vilas_perto(aqui.normalized()):
		var chave := _chave(l)
		var centro: Vector3 = (l[0] as Vector3) * planeta.raio
		var d := centro.distance_to(aqui)
		if not dados.has(chave):
			if d > FAZER:
				continue
			dados[chave] = _nova(l)
		var v: Dictionary = dados[chave]
		if not v["feita"]:
			if d < FAZER and planeta.subsolo.voxelado(Subsolo.chave_fina(l[0])) and _tudo_voxelado(v):
				_fazer(v)
			continue
		if not vivos.has(chave) and d < PERTO:
			_trazer(chave)
		elif vivos.has(chave) and d > LONGE:
			_guardar(chave)
		if vivos.has(chave):
			_cuidar_da_obra(chave)
	# vilas guardadas que ficaram longe de tudo (não aparecem mais na lista)
	for chave: String in vivos.keys():
		var v: Dictionary = dados[chave]
		if _v3(v["meio"]).distance_to(aqui) > LONGE:
			_guardar(chave)


func _tudo_voxelado(v: Dictionary) -> bool:
	for casa: Dictionary in v["casas"]:
		if not planeta.subsolo.voxelado(Subsolo.chave_fina(_v3(casa["origem"]).normalized())):
			return false
	return true


## Os dados de uma vila nova (ainda não feita no chão).
func _nova(l: Array) -> Dictionary:
	var c: Vector3 = l[0]
	var giro: float = l[1]
	var g := planeta.gerador
	var R := planeta.raio
	var meio := c * (R + Subsolo.topo_em_blocos(g.altitude(c)))
	var b := Planeta.base_local(c).rotated(c, giro)
	var casas := []
	for k in VAGAS:
		var ang := k * TAU / VAGAS + PI / VAGAS
		var dk := (meio + (b.x * cos(ang) + b.z * sin(ang)) * RAIO_DAS_CASAS).normalized()
		var origem := dk * (R + Subsolo.topo_em_blocos(g.altitude(dk)))
		casas.append({"origem": _a3(origem), "pronta": false, "bancada": randf() < CHANCE_DE_BANCADA})
	var praca_p := (meio + b.x * 5.5).normalized()
	var n: int = l[2]
	var moradores := []
	var oficios := ["fazendeiro", "construtor", "protetor"]
	var ordem := oficios.duplicate()
	for i in n:
		# os três ofícios em rodízio (uma volta embaralhada por vez); macho e fêmea alternados
		if i % 3 == 0 and i > 0:
			ordem.shuffle()
		var oficio: String = ordem[i % 3]
		var sexo := "macho" if (i % 2 == 0) else "femea"
		var bolsa := {}
		if oficio == "fazendeiro":
			bolsa = {"semente_milho": 3, "semente_trigo": 3, "milho": 2}
		moradores.append({"coelhano": {"sexo": sexo, "oficio": oficio, "nascimento": dia() - randf_range(8.0, 60.0),
			"fome": randf_range(70.0, 95.0), "bolsa": bolsa, "casa": i / MORADORES_POR_CASA, "gravida_ate": -1.0, "pronta_em": dia() + randf_range(0.5, 4.0)}})
	return {"centro": _a3(c), "giro": giro, "meio": _a3(meio), "praca": _a3(praca_p * (R + Subsolo.topo_em_blocos(g.altitude(praca_p)))),
		"casas": casas, "roca": [], "feita": false, "moradores": moradores, "raiva_ate": -1.0, "obra": {}}


# --- fazer a vila no chão ------------------------------------------------------------

func _fazer(v: Dictionary) -> void:
	v["feita"] = true
	var meio := _v3(v["meio"])
	var cima := meio.normalized()
	var sub := planeta.subsolo
	# as plantas e árvores do lugar somem (sem cair)
	planeta.limpar_area(meio, RAIO_DAS_CASAS + 5.0)
	# o laguinho no meio e a roça em volta
	var centro_id := sub.id_de(meio - cima * 0.5)
	_aplainar(centro_id, 4, Subsolo.Mat.TERRA)
	var cavar: Array = []
	var agua: Array = []
	var roca: Array = []
	for di in range(-2, 3):
		for dj in range(-2, 3):
			var col := sub.vizinho(centro_id, Vector4i(0, di, dj, 0))
			if absi(di) <= 1 and absi(dj) <= 1:
				# raso (um bloco): quem cair dentro sai sozinho
				cavar.append(col)
				agua.append(col)
			else:
				roca.append(col)
	sub.call("_mexer_varios", cavar, 0)
	sub.call("_mexer_varios", roca, 2 + Subsolo.Mat.ARADO)
	var av := sub.agua_viva
	var cols: Array[Vector3i] = []
	for id: Vector4i in agua:
		av.celulas[id] = 1.0
		var col3 := Vector3i(id.x, id.y, id.z)
		if not av.colunas.has(col3):
			av.colunas[col3] = true
			cols.append(col3)
	sub.marcar_colunas_vivas(cols)
	av.call("_desenhar")
	v["roca"] = roca.map(func(id: Vector4i) -> Array: return [id.x, id.y, id.z, id.w])
	# plantas da roça, em várias idades
	for id: Vector4i in roca:
		if randf() < 0.85:
			var topo := sub.centro(id) + sub.centro(id).normalized() * Subsolo.LADO * 0.5
			var qual := "milho" if randf() < 0.6 else "trigo"
			mundo.call("_por_construcao", qual, Transform3D(Planeta.base_local(topo.normalized()).rotated(topo.normalized(), randf() * TAU), topo),
				Transform3D.IDENTITY, {"cultura": [randf(), 1.0, 0.0], "do_mundo": true})
	# as casas dos moradores do começo
	var precisa := ceili(float((v["moradores"] as Array).size()) / MORADORES_POR_CASA)
	for k in mini(precisa, VAGAS):
		for p: Array in _pecas_da_casa(v, k):
			mundo.call("_por_construcao", p[0], p[1], p[2], {"do_mundo": true})
		v["casas"][k]["pronta"] = true


## Aplaina o chão em volta da célula (quadrado de `meio` blocos para cada lado):
## tira o que está acima e enche o que falta embaixo.
func _aplainar(centro_id: Vector4i, meio: int, mat: Subsolo.Mat) -> void:
	var sub := planeta.subsolo
	var tirar: Array = []
	var por: Array = []
	for di in range(-meio, meio + 1):
		for dj in range(-meio, meio + 1):
			var col := sub.vizinho(centro_id, Vector4i(0, di, dj, 0))
			for k in range(1, 9):
				var id := Vector4i(col.x, col.y, col.z, centro_id.w + k)
				if sub.macico(id):
					tirar.append(id)
			for k in range(-3, 1):
				var id := Vector4i(col.x, col.y, col.z, centro_id.w + k)
				if not sub.macico(id):
					por.append(id)
	if not tirar.is_empty():
		sub.call("_mexer_varios", tirar, 0)
	if not por.is_empty():
		sub.call("_mexer_varios", por, 2 + mat)


## As peças de uma casa: [tipo, lugar, grade]. 2 x 2 peças de piso, as
## paredes em volta (uma com porta, virada para a praça) e o teto reto.
## Aplaina o chão dela antes.
func _pecas_da_casa(v: Dictionary, k: int) -> Array:
	var casa: Dictionary = v["casas"][k]
	var origem := _v3(casa["origem"])
	var cima := origem.normalized()
	var meio := _v3(v["meio"])
	var para_o_meio := meio - origem
	para_o_meio -= cima * para_o_meio.dot(cima)
	var z := para_o_meio.normalized()
	var x := cima.cross(z).normalized()
	var sub := planeta.subsolo
	var chao := sub.id_de(origem - cima * 0.5)
	_aplainar(chao, 3, Subsolo.Mat.TERRA)
	var topo := sub.centro(chao) + cima * Subsolo.LADO * 0.5
	var grade := Transform3D(Basis(x, cima, z), topo + cima * 0.2)
	casa["origem"] = _a3(topo + cima * 0.25)
	var pecas := []
	for i in [-0.5, 0.5]:
		for j in [-0.5, 0.5]:
			pecas.append(["piso_madeira", grade * Transform3D(Basis(), Vector3(i * L, 0, j * L)), grade])
	for i in [-0.5, 0.5]:
		for lado in [-1.0, 1.0]:
			var tipo := "porta_madeira" if lado > 0.0 and i < 0.0 else "parede_madeira"
			pecas.append([tipo, grade * Transform3D(Basis(), Vector3(i * L, 0, lado * L)), grade])
			pecas.append(["parede_madeira", grade * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(lado * L, 0, i * L)), grade])
	for i in [-0.5, 0.5]:
		for j in [-0.5, 0.5]:
			pecas.append(["teto_madeira", grade * Transform3D(Basis(), Vector3(i * L, H, j * L)), grade])
	if casa.get("bancada", false):
		pecas.append(["bancada", grade * Transform3D(Basis(), Vector3(L * 0.45, 0.0, -L * 0.6)), Transform3D.IDENTITY])
	return pecas


# --- moradores -----------------------------------------------------------------------

func _trazer(chave: String) -> void:
	var v: Dictionary = dados[chave]
	var lista: Array = []
	vivos[chave] = lista
	# partos que venceram enquanto o jogador estava longe
	var filhos := []
	for m: Dictionary in v["moradores"]:
		var c: Dictionary = m["coelhano"]
		if c["sexo"] == "femea" and float(c.get("gravida_ate", -1.0)) > 0.0 and dia() >= float(c["gravida_ate"]):
			var quando := float(c["gravida_ate"])
			c["gravida_ate"] = -1.0
			c["pronta_em"] = quando + Coelhano.ENTRE_FILHOTES
			if (v["moradores"] as Array).size() + filhos.size() < Coelhano.POPULACAO_MAXIMA:
				filhos.append({"coelhano": {"sexo": "macho" if randf() < 0.5 else "femea", "oficio": ["fazendeiro", "construtor", "protetor"][randi() % 3],
					"nascimento": quando, "fome": 70.0, "bolsa": {}, "casa": int(c.get("casa", 0)), "gravida_ate": -1.0, "pronta_em": 0.0}})
	(v["moradores"] as Array).append_array(filhos)
	for k in (v["moradores"] as Array).size():
		var m: Dictionary = v["moradores"][k]
		var onde: Vector3
		if m.has("pos"):
			onde = _v3(m["pos"])
		else:
			onde = ponto_perto(praca(v), 5.0)
		lista.append(_criar(chave, m, onde))
	v["moradores"] = []


func _criar(chave: String, m: Dictionary, onde: Vector3) -> Coelhano:
	var c: Dictionary = m["coelhano"]
	var co := Coelhano.new()
	co.vilas = self
	co.chave_da_vila = chave
	co.sexo = String(c["sexo"])
	co.oficio = String(c["oficio"])
	co.nascimento = float(c["nascimento"])
	co.planeta = planeta
	co.fauna = fauna
	fauna.add_child(co)
	co.colocar_em(onde + onde.normalized() * 0.2)
	co.restaurar_coelhano(c)
	co.vida = co.vida_max
	if m.has("vida"):
		co.vida = minf(float(m["vida"]), co.vida_max)
	fauna.seres.append(co)
	co.tree_exited.connect(func() -> void: fauna.seres.erase(co))
	return co


func _guardar(chave: String) -> void:
	var v: Dictionary = dados[chave]
	var guardados: Array = v["moradores"]
	for c: Variant in vivos.get(chave, []):
		if is_instance_valid(c) and (c as Coelhano).vivo:
			guardados.append((c as Coelhano).para_guardar())
			(c as Coelhano).queue_free()
	vivos.erase(chave)


func nascer_filhote(mae: Coelhano) -> void:
	if populacao(mae.chave_da_vila) >= Coelhano.POPULACAO_MAXIMA:
		return
	var m := {"coelhano": {"sexo": "macho" if randf() < 0.5 else "femea", "oficio": ["fazendeiro", "construtor", "protetor"][randi() % 3],
		"nascimento": dia(), "fome": 70.0, "bolsa": {}, "casa": mae.casa, "gravida_ate": -1.0, "pronta_em": 0.0}}
	var filho := _criar(mae.chave_da_vila, m, mae.global_position + mae.frente * 0.8)
	filho.mae = mae
	(vivos[mae.chave_da_vila] as Array).append(filho)
	Coracoes.soltar(filho, 1.0)


func morreu(c: Coelhano) -> void:
	var lista: Array = vivos.get(c.chave_da_vila, [])
	lista.erase(c)


# --- roça --------------------------------------------------------------------------

func planta_madura(v: Dictionary, perto_de: Vector3) -> Construcao:
	var meio := _v3(v["meio"])
	var melhor: Construcao = null
	var d := INF
	for no: Node in get_tree().get_nodes_in_group("cultura"):
		var c := no as Construcao
		if c == null or c.is_queued_for_deletion() or c.crescimento < 1.0:
			continue
		if c.global_position.distance_to(meio) > 5.0:
			continue
		var dd := c.global_position.distance_to(perto_de)
		if dd < d:
			d = dd
			melhor = c
	return melhor


## Um canteiro da roça sem planta (a terra ainda arada): o ponto de plantar.
func canteiro_vazio(v: Dictionary) -> Variant:
	var sub := planeta.subsolo
	var plantas := get_tree().get_nodes_in_group("cultura")
	for a: Array in v["roca"]:
		var id := Vector4i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))
		if not sub.macico(id) or sub.material_do_bloco(id) != Subsolo.Mat.ARADO or sub.macico(sub.vizinho(id, Subsolo.LADOS[4])):
			continue
		var topo := sub.centro(id) + sub.centro(id).normalized() * Subsolo.LADO * 0.5
		var ocupado := false
		for p: Node in plantas:
			if (p as Node3D).global_position.distance_to(topo) < 0.5:
				ocupado = true
				break
		if not ocupado:
			return topo
	return null


func plantar(ponto: Vector3, semente: String) -> bool:
	var tipo: String = Itens.dados(semente).get("constroi", "")
	if tipo.is_empty():
		return false
	var cima := ponto.normalized()
	mundo.call("_por_construcao", tipo, Transform3D(Planeta.base_local(cima).rotated(cima, randf() * TAU), ponto))
	return true


# --- obras (casa nova) ---------------------------------------------------------------

const MADEIRA_POR_PECA := 1

func obra(chave: String) -> Dictionary:
	return vila(chave).get("obra", {})


## Nasceu gente e falta casa: começa a obra da próxima casa.
func _cuidar_da_obra(chave: String) -> void:
	var v: Dictionary = dados[chave]
	if not (v["obra"] as Dictionary).is_empty():
		return
	var prontas := 0
	var livre := -1
	for k in (v["casas"] as Array).size():
		if v["casas"][k]["pronta"]:
			prontas += 1
		elif livre < 0:
			livre = k
	if livre < 0 or populacao(chave) <= prontas * MORADORES_POR_CASA:
		return
	var pecas := _pecas_da_casa(v, livre)
	var lista := []
	for p: Array in pecas:
		lista.append([p[0], Construcao._numeros(p[1]), Construcao._numeros(p[2])])
	v["obra"] = {"casa": livre, "onde": _v3(v["casas"][livre]["origem"]), "madeira": 0, "pecas": lista, "feitas": 0}


## Um construtor põe a próxima peça (se tiver madeira na obra). Devolve false
## se não pôs (sem madeira, ou a casa ficou pronta).
func por_peca(chave: String) -> bool:
	var v: Dictionary = dados[chave]
	var o: Dictionary = v["obra"]
	if o.is_empty() or int(o["madeira"]) < MADEIRA_POR_PECA:
		return false
	var k := int(o["feitas"])
	var lista: Array = o["pecas"]
	if k >= lista.size():
		return false
	var p: Array = lista[k]
	mundo.call("_por_construcao", p[0], Construcao.transform_de(p[1]), Construcao.transform_de(p[2]), {})
	o["madeira"] = int(o["madeira"]) - MADEIRA_POR_PECA
	o["feitas"] = k + 1
	if k + 1 >= lista.size():
		v["casas"][int(o["casa"])]["pronta"] = true
		v["obra"] = {}
		return false
	return true


## Árvore em pé (jovem ou adulta) perto da vila, mas fora dela, a mais perto do ponto.
func arvore_perto(centro: Vector3, de: Vector3) -> Dictionary:
	var melhor := {}
	var d := INF
	for p: Pedaco in planeta.get("_perto"):
		if not is_instance_valid(p) or p.centro.distance_to(centro) > 45.0 + p.tamanho:
			continue
		for i in p.troncos.size():
			var base := p.troncos[i]
			var dc := base.distance_to(centro)
			if dc > 45.0 or dc < RAIO_DAS_CASAS + 5.0:
				continue
			var chave := "%s/%s" % [p.chave, p.troncos_id[i]]
			if planeta.tirados.has(chave):
				continue
			var partes := p.troncos_id[i].split("/")
			var e := p.estagio_de(partes[0], int(partes[1]))
			if e == Flora.Estagio.MUDA:
				continue
			var dd := base.distance_to(de)
			if dd < d:
				d = dd
				melhor = {"chave": chave, "base": base, "raio": p.raios_dos_troncos[i]}
	return melhor


func cortar_arvore(chave: String, base: Vector3) -> void:
	if planeta.tirados.has(chave):
		return
	planeta.tirar(chave)
	Sons.tocar("arvore_cai", base + base.normalized() * 3.0, -2.0, 0.06, 60.0)
	Lascas.soltar(get_parent(), base + base.normalized() * 1.5, base.normalized(), [Color("4a3a2e"), Color("3a5a2e"), Color("6b5a40")], 20, 3.0, 0.1)


# --- salvamento --------------------------------------------------------------------

func para_salvar() -> Dictionary:
	var d := {}
	for chave: String in dados:
		var v: Dictionary = (dados[chave] as Dictionary).duplicate(true)
		var moradores: Array = v["moradores"]
		for c: Variant in vivos.get(chave, []):
			if is_instance_valid(c) and (c as Coelhano).vivo:
				moradores.append((c as Coelhano).para_guardar())
		var o: Dictionary = v["obra"]
		if o.has("onde"):
			o["onde"] = _a3(o["onde"])
		d[chave] = v
	return d


func carregar(d: Dictionary) -> void:
	for chave: String in d:
		var v: Dictionary = d[chave]
		var o: Dictionary = v.get("obra", {})
		if o.has("onde"):
			o["onde"] = _v3(o["onde"])
		dados[chave] = v
