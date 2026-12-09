class_name Mundo
extends Node3D
## Monta o mundo: céu com dia e noite, o planeta, o jogador e a fauna.

signal pronto  ## o chão em volta do jogador já carregou e dá para jogar

var jogador: Jogador
var ceu: Ceu
var planeta: Planeta
var mapa_local: MapaLocal
var fauna: Fauna
var perigo: Perigo  ## dificuldade por região e noite vermelha
var clima: Clima  ## o tempo de cada lugar (chuva, neve, vento, raios)
var iluminacao: Iluminacao
var fogo: Fogo  ## o fogo que pega no mundo (isqueiro, lava, pólvora)
var lava: Lava
var vilas: Vilas  ## as vilas dos coelhanos
var modo_construcao: ModoConstrucao  ## tecla B: obras grandes arrastando
var construcoes: Node3D  ## bancadas e o que mais o jogador construir
var previa: Previa  ## mostra onde a construção vai ficar
var ponto_inicial := Vector3.RIGHT  ## onde o jogador começa e renasce
var carregando := true
const ESPERA_MAXIMA := 120.0  ## segundos: depois disso entra mesmo sem o fundo pronto
var _carregando_ha := 0.0


func _ready() -> void:
	var salvo := Salvamento.carregar() if Sessao.carregar else {}
	var semente: int = salvo.get("semente", Sessao.semente)
	if not salvo.is_empty() and int(salvo.get("versao_do_gerador", 0)) != GeradorDoPlaneta.VERSAO:
		# o relevo mudou: o que estava preso ao lugar não serve mais (posição,
		# blocos mexidos, construções, bichos...). Fica o que é do jogador:
		# inventário, nível e habilidades, vida, e o dia e a hora.
		var fica := {}
		for chave in ["semente", "inventario", "progresso", "vida", "hora", "dias"]:
			if salvo.has(chave):
				fica[chave] = salvo[chave]
		salvo = fica
	if semente == 0:
		semente = randi_range(1, 999999)

	ceu = Ceu.new()
	ceu.name = "Ceu"
	add_child(ceu)
	planeta = Planeta.new()
	planeta.name = "Planeta"
	add_child(planeta)
	planeta.preparar(semente)
	Construcao.subsolo = planeta.subsolo
	Construcao.por_bloco.clear()
	planeta.subsolo.bloco_mudou.connect(Construcao.ao_mudar_bloco)
	mapa_local = MapaLocal.new(planeta.gerador)
	construcoes = Node3D.new()
	construcoes.name = "Construcoes"
	add_child(construcoes)
	previa = Previa.new()
	previa.name = "Previa"
	add_child(previa)
	modo_construcao = ModoConstrucao.new()
	modo_construcao.name = "ModoConstrucao"
	modo_construcao.mundo = self
	add_child(modo_construcao)
	jogador = Jogador.new()
	jogador.name = "Jogador"
	jogador.planeta = planeta
	add_child(jogador)

	iluminacao = Iluminacao.new()
	iluminacao.name = "Iluminacao"
	add_child(iluminacao)
	iluminacao.preparar(ceu, planeta)
	fauna = Fauna.new()
	fauna.name = "Fauna"
	add_child(fauna)
	fauna.preparar(planeta, jogador, ceu)
	fauna.iluminacao = iluminacao
	planeta.fauna = fauna
	perigo = Perigo.new()
	perigo.name = "Perigo"
	perigo.ceu = ceu
	perigo.fauna = fauna
	perigo.jogador = jogador
	fauna.perigo = perigo
	add_child(perigo)
	clima = Clima.new()
	clima.name = "Clima"
	add_child(clima)
	clima.preparar(planeta.gerador, ceu, jogador, planeta)
	ceu.clima = clima
	var ambiente := Ambiente.new()
	ambiente.name = "Ambiente"
	ambiente.mundo = self
	ambiente.jogador = jogador
	ambiente.planeta = planeta
	ambiente.clima = clima
	ambiente.ceu = ceu
	ambiente.perigo = perigo
	add_child(ambiente)
	var nevoa := NevoaRasteira.new()
	nevoa.name = "NevoaRasteira"
	nevoa.ceu = ceu
	nevoa.planeta = planeta
	nevoa.jogador = jogador
	add_child(nevoa)
	fogo = Fogo.new()
	fogo.name = "Fogo"
	add_child(fogo)
	fogo.preparar(planeta, fauna, jogador)
	vilas = Vilas.new()
	vilas.name = "Vilas"
	add_child(vilas)
	vilas.preparar(self)
	if salvo.has("vilas"):
		vilas.carregar(salvo["vilas"])
	lava = Lava.new()
	lava.name = "Lava"
	add_child(lava)
	lava.preparar(planeta, fauna, jogador)
	if salvo.has("lava"):
		lava.carregar(salvo["lava"])
	jogador.fauna = fauna
	jogador.construir = _construir
	jogador.por_bloco = _por_bloco
	jogador.morreu.connect(_ao_jogador_morrer)

	ponto_inicial = _ponto_de_partida()
	if salvo.has("inventario"):
		jogador.inventario.carregar(salvo["inventario"])
	if salvo.has("vida"):
		jogador.vida = minf(float(salvo["vida"]), jogador.vida_max)
		jogador.fome = float(salvo.get("fome", Jogador.FOME_MAX))
	if salvo.has("progresso"):
		jogador.carregar_progresso(salvo["progresso"])
	if salvo.has("comidas"):
		for chave: String in salvo["comidas"]:
			planeta.comidas[chave] = true
	# a vegetação mudou de lugar: o que foi tirado antes não vale mais
	if salvo.has("tirados") and int(salvo.get("versao_da_flora", 1)) == Flora.VERSAO:
		for chave: String in salvo["tirados"]:
			planeta.tirados[chave] = true
	# o que foi mexido só vale na mesma grade de blocos (de 50 cm não serve para os de 1 m)
	if int(salvo.get("grade_dos_blocos", 0)) == Subsolo.N:
		planeta.subsolo.carregar(salvo.get("cavado", []))
		planeta.subsolo.agua_viva.carregar(salvo.get("agua", {}))
	perigo.carregar(salvo.get("perigo", []))
	clima.carregar(salvo.get("clima", {}))
	fauna.carregar_ninhos(salvo.get("ninhos", []))
	fauna.carregar(salvo.get("bichos", []))
	for c: Dictionary in salvo.get("construcoes", []):
		if not Construcao.TIPOS.has(c.get("tipo", "")):
			continue
		if c.has("lugar"):
			_por_construcao(c["tipo"], Construcao.transform_de(c["lugar"]), Construcao.transform_de(c["grade"]), c)
		else:
			# salvamento antigo: só a posição, de pé no chão
			var cp: Array = c["posicao"]
			var ponto := Vector3(cp[0], cp[1], cp[2])
			_por_construcao(c["tipo"], Transform3D(Planeta.base_local(ponto.normalized()), ponto))
	for item: Dictionary in salvo.get("itens_no_chao", []):
		var p: Array = item["posicao"]
		fauna.repor_item(item["id"], Vector3(p[0], p[1], p[2]), int(item["quantidade"]), float(item["restante"]), int(item.get("uso", 0)))
	if salvo.has("posicao"):
		var p: Array = salvo["posicao"]
		var f: Array = salvo.get("frente", [0, 0, -1])
		jogador.colocar(Vector3(p[0], p[1], p[2]), Vector3(f[0], f[1], f[2]))
	else:
		jogador.colocar(ponto_inicial)
	if salvo.has("hora"):
		ceu.dias = int(salvo.get("dias", 0))
		ceu.ir_para(float(salvo.get("hora", 8.0)))
	# os rios em volta já, antes do chão ser montado (o chão depende deles)
	planeta.gerador.rios.preparar_em_volta(jogador.global_position, true)
	if not salvo.has("posicao"):
		jogador.colocar(jogador.global_position.normalized(), jogador.frente)
	jogador.set_physics_process(false)
	planeta.foco = jogador.global_position


## Segurando um item que constrói, o clique põe a construção onde o jogador
## olha (até ALCANCE_DE_CONSTRUIR), encaixando as peças na grade. A prévia
## (Previa) mostra antes onde vai ficar. Devolve true se construiu.
const ALCANCE_DE_CONSTRUIR := 6.0


## Para onde o jogador está mirando para construir: {"ponto", "normal"} ou {}.
func mira_de_construir() -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	var origem := camera.global_position
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem - camera.global_basis.z * ALCANCE_DE_CONSTRUIR, Jogador.CAMADA_DO_MUNDO)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if achou.is_empty():
		return {}
	var ponto: Vector3 = achou["position"]
	# não constrói dentro do mar
	if planeta.gerador.altitude(ponto.normalized()) < 0.3 and ponto.length() < planeta.raio + 0.3:
		return {}
	return {"ponto": ponto, "normal": achou["normal"], "collider": achou["collider"]}


func onde_construir(tipo: String, giro := 0) -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if Construcao.TIPOS[tipo].get("encaixe", "") == "bloco":
		var id := onde_por_bloco()
		if id == Subsolo.NENHUM:
			return {}
		return {"lugar": Construcao.lugar_no_bloco(id, -camera.global_basis.z, giro), "grade": Transform3D.IDENTITY,
			"valido": true, "bloco": id}
	var mira := mira_de_construir()
	if mira.is_empty():
		return {}
	return Construcao.lugar(tipo, get_tree(), mira["ponto"], mira["normal"], -camera.global_basis.z)


func _construir(tipo: String) -> bool:
	var onde := onde_construir(tipo)
	if onde.is_empty() or not onde["valido"]:
		return false
	var extra := {}
	if onde.has("bloco"):
		var b: Vector4i = onde["bloco"]
		extra["bloco"] = [b.x, b.y, b.z, b.w]
	_por_construcao(tipo, onde["lugar"], onde["grade"], extra)
	return true


## Onde vai o bloco se pôr agora (o ar na frente da face mirada), ou
## Subsolo.NENHUM: fora do alcance, no mar, ou em cima de alguém.
func onde_por_bloco() -> Vector4i:
	var mira := mira_de_construir()
	if mira.is_empty():
		return Subsolo.NENHUM
	var subsolo := planeta.subsolo
	var id := subsolo.bloco_para_por(mira["ponto"], mira["normal"])
	# mirando numa cerca ou porteira: a célula ao lado dela, para onde a face olha
	var peca := Construcao.de(mira["collider"])
	if peca != null and peca.bloco != Subsolo.NENHUM:
		id = subsolo.id_de(subsolo.centro(peca.bloco) + (mira["normal"] as Vector3) * Subsolo.LADO)
		if subsolo.macico(id):
			id = Subsolo.NENHUM
	if id == Subsolo.NENHUM or livre_para_por(id) == false:
		return Subsolo.NENHUM
	return id


## A célula está livre para um bloco, cerca ou porteira? (ar, sem peça e sem
## ninguém dentro)
func livre_para_por(id: Vector4i) -> bool:
	var subsolo := planeta.subsolo
	if subsolo.macico(id):
		return false
	var outra: Construcao = Construcao.por_bloco.get(id)
	if outra != null and is_instance_valid(outra):
		return false
	# não põe bloco dentro de quem está ali (jogador ou bicho)
	var c := subsolo.centro(id)
	var corpos: Array[Node3D] = [jogador]
	for ser in fauna.seres:
		corpos.append(ser)
	for corpo in corpos:
		var pe := corpo.global_position
		var cabeca := pe + pe.normalized() * (Jogador.ALTURA_DO_CORPO if corpo == jogador else float(corpo.get("altura_do_corpo")))
		var raio := Jogador.RAIO_DO_CORPO if corpo == jogador else float(corpo.get("raio_do_corpo"))
		var perto := Geometry3D.get_closest_point_to_segment(c, pe, cabeca)
		if perto.distance_to(c) < raio + Subsolo.LADO * 0.6:
			return false
	return true


func _por_bloco(item: String) -> bool:
	var id := onde_por_bloco()
	if id == Subsolo.NENHUM:
		return false
	var pos := planeta.subsolo.por_bloco(id, Subsolo.MAT_DO_ITEM[item])
	if pos:
		Sons.tocar("colocar_" + Golpe.som_do_mat(Subsolo.MAT_DO_ITEM[item]), planeta.subsolo.centro(id), -2.0)
	return pos


func _por_construcao(tipo: String, lugar: Transform3D, grade := Transform3D.IDENTITY, extra := {}) -> void:
	var c := Construcao.new()
	c.name = "Construcao"
	c.fauna = fauna
	if extra.get("do_mundo", false):
		pass  # a árvore soltou uma muda: sem som
	elif tipo == "fogueira" or tipo == "tocha" or tipo == "fornalha":
		Sons.tocar("fogo_acender", lugar.origin, -3.0)
	else:
		Sons.tocar("colocar_pedra" if tipo in ["muro", "parede"] else ("colocar_terra" if tipo == "muda" or Construcao.TIPOS[tipo].has("cultura") or Construcao.TIPOS[tipo].has("fruto") else "colocar_madeira"), lugar.origin, -2.0)
	construcoes.add_child(c)
	c.preparar(tipo, lugar, grade, extra)


func _process(delta: float) -> void:
	planeta.foco = jogador.global_position
	planeta.dia_do_mundo = ceu.dias + ceu.hora / 24.0
	ceu.global_transform = Transform3D(Planeta.base_local(jogador.cima()), jogador.global_position + jogador.cima() * Jogador.ALTURA_DOS_OLHOS)
	if carregando:
		_carregando_ha += delta
		if planeta.area_pronta(jogador.global_position) and (progresso_da_carga()[0] >= 1.0 or _carregando_ha > ESPERA_MAXIMA):
			carregando = false
			jogador.set_physics_process(true)
			pronto.emit()


## Quanto do mundo em volta já está pronto (0 a 1) e o que está sendo feito:
## o relevo do planeta, o chão de cima em blocos e o fundo (cavernas).
func progresso_da_carga() -> Array:
	var c: Array = planeta.subsolo.carga()
	var relevo := 1.0 if planeta.area_pronta(jogador.global_position) or c[1] > 0 else 0.3
	var raso := float(c[0]) / float(c[1]) if c[1] > 0 else 0.0
	var fundo := float(c[2]) / float(c[3]) if c[3] > 0 else 0.0
	var parte := relevo * 0.15 + raso * 0.55 + fundo * 0.3
	if c[1] > 0 and c[0] >= c[1] and c[3] > 0 and c[2] >= c[3]:
		parte = 1.0
	var etapa := "Moldando o relevo"
	if c[1] > 0:
		etapa = "Assentando os blocos" if raso < 1.0 else "Cavando as cavernas"
	return [minf(parte, 1.0), etapa]


## O jogador morreu: tudo o que ele carregava cai onde ele estava.
func _ao_jogador_morrer() -> void:
	var onde := jogador.global_position + jogador.cima() * 0.6
	for item: Dictionary in jogador.inventario.esvaziar():
		fauna.soltar_item(item["id"], onde, item["quantidade"], int(item.get("uso", 0)))


## Procura um lugar agradável para começar: campo ou floresta, longe do mar e
## sem ser no alto de uma serra. O sorteio vem da semente, então o mesmo mundo
## começa sempre no mesmo lugar.
func _ponto_de_partida() -> Vector3:
	var gerador := planeta.gerador
	var acaso := RandomNumberGenerator.new()
	acaso.seed = gerador.semente
	var melhor := Vector3.RIGHT
	for _i in 4000:
		var direcao := Vector3(acaso.randfn(), acaso.randfn() * 0.5, acaso.randfn()).normalized()
		var alt := gerador.altitude(direcao)
		if alt < 8.0 or alt > 70.0:
			continue
		var bioma := gerador.bioma(alt, gerador.temperatura(direcao, alt), gerador.umidade(direcao))
		if bioma == GeradorDoPlaneta.Bioma.CAMPO:
			return direcao
		if bioma == GeradorDoPlaneta.Bioma.FLORESTA:
			melhor = direcao
	return melhor
