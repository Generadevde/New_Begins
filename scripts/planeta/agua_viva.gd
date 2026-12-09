class_name AguaViva
extends Node3D
## A água que escorre (finita). A água da natureza (mar, lagos, rios,
## riachos) fica "dormindo", desenhada pelo chão (Subsolo) sem gastar nada.
## Quando um bloco muda encostado nela, a água ali acorda: vira células, cada
## uma com uma quantidade (0 a 1 bloco), que escorrem para baixo e para os
## lados conservando o total. Não se cria água: só as nascentes (o rio) soltam
## uma vazão fixa por segundo, e o mar engole e dá sem fim. O lago que perde
## água abaixa de nível.
##
## A água tem força: cada bloco que segura água de lado aguenta uma altura de
## água conforme o material e quantas camadas tem atrás (até 6). Passou disso,
## o bloco estoura e a enxurrada arrasta e machuca quem estiver nela.
##
## Desenho: a superfície das células vivas numa malha low poly própria (a
## mesma água de agua_lowpoly.gdshader), refeita a cada passo.

const PASSO := 0.125  ## segundos entre um passo e outro
const RAIO := 12  ## blocos em volta de onde acordou
const MINIMO := 0.004  ## menos que isso, a célula seca
const VAZAO_DO_RIO := 0.6  ## blocos de água por segundo que cada célula de rio na beira dá
const FORCA := {Subsolo.Mat.SUPERFICIE: 1.2, Subsolo.Mat.TERRA: 1.2, Subsolo.Mat.AREIA: 0.6, Subsolo.Mat.ARGILA: 2.0,
	Subsolo.Mat.PEDRA: 5.0, Subsolo.Mat.CARVAO: 5.0, Subsolo.Mat.FERRO: 5.0, Subsolo.Mat.ARADO: 1.0,
	Subsolo.Mat.ENXOFRE: 4.0, Subsolo.Mat.SILEX: 5.0}
const METROS_POR_FORCA := 1.5  ## cada ponto de força segura tanto de água em cima
const CAMADAS_QUE_CONTAM := 6
const DANO_DA_ENXURRADA := 4.0  ## por segundo
const DORMIR := 3.0  ## segundos parada até voltar a dormir

var subsolo: Subsolo
var gerador: GeradorDoPlaneta
var celulas := {}  ## Vector4i -> quantidade
var colunas := {}  ## Vector3i (face, i, j) -> true: água desta coluna é a das células
var fontes := {}  ## Vector4i -> "mar" | "rio" | [lago]: beira com água dormindo
var lagos := {}  ## Vector3i (célula do lago) -> nível agora (abaixou)
var _corrente := {}  ## Vector4i -> Vector3: para onde a água andou forte no passo
var _tempo := 0.0
var _parada := 0.0
var acordada := false
var chuva := 0.0  ## a chuva aqui (o Clima põe): enche o que está vivo e os lagos baixados
var _nivel_original := {}  ## chave do lago -> nível de antes de baixar
var _malha: MeshInstance3D
var _solidos := {}  ## cache de maciço
var _fixas := {}  ## água funda parada: faz de chão para a de cima
const FUNDURA_VIVA := 7  ## camadas de água que escorrem (abaixo disso, parada)


func preparar(o_subsolo: Subsolo) -> void:
	subsolo = o_subsolo
	gerador = o_subsolo.gerador
	_malha = MeshInstance3D.new()
	_malha.name = "Malha"
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malha)
	subsolo.bloco_mudou.connect(_ao_mudar_bloco)


# --- quanto de água tem numa célula -------------------------------------------

## Água da natureza numa célula (o que tem antes de acordar).
func _natural(id: Vector4i) -> float:
	var col := Vector3i(id.x, id.y, id.z)
	var w := _nivel_natural(col)
	if w == -INF:
		return 0.0
	var fundo := id.w * Subsolo.LADO
	return clampf(w - fundo, 0.0, 1.0)


func _nivel_natural(col: Vector3i) -> float:
	var d := subsolo.centro(Vector4i(col.x, col.y, col.z, 0)).normalized()
	var w := gerador.agua_em(d)
	if w == -INF:
		return w
	var lago := gerador.lago_em(d)
	if not lago.is_empty():
		var chave := _chave_do_lago(lago)
		if lagos.has(chave):
			w = minf(w, float(lagos[chave]))
	return w


func _chave_do_lago(lago: Array) -> Vector3i:
	var c: Vector3 = lago[0]
	return Vector3i(roundi(c.x * 100000.0), roundi(c.y * 100000.0), roundi(c.z * 100000.0))


func quantidade(id: Vector4i) -> float:
	if celulas.has(id):
		return celulas[id]
	if colunas.has(Vector3i(id.x, id.y, id.z)):
		return 0.0
	return _natural(id)


func _macico(id: Vector4i) -> bool:
	if _solidos.has(id):
		return _solidos[id]
	if _fixas.has(id):
		return true
	var sim := subsolo.macico(id)
	_solidos[id] = sim
	return sim


## O nível da água na coluna do ponto (metros acima do mar), ou -INF.
func nivel_em(ponto: Vector3) -> float:
	var id := subsolo.id_de(ponto)
	var col := Vector3i(id.x, id.y, id.z)
	if not colunas.has(col):
		return _nivel_natural(col)
	# procura a célula com água mais alta perto da altura do ponto
	var melhor := -INF
	for dk in range(-3, 3):
		var c := Vector4i(id.x, id.y, id.z, id.w + dk)
		var a := float(celulas.get(c, 0.0))
		if a > 0.05:
			melhor = maxf(melhor, c.w * Subsolo.LADO + a)
	return melhor


# --- acordar ---------------------------------------------------------------

func _ao_mudar_bloco(id: Vector4i) -> void:
	_solidos.clear()
	for f: Vector4i in _fixas:
		_solidos[f] = true
	# bloco posto onde tinha água: a água sobe para a célula de cima
	if celulas.has(id) and subsolo.macico(id):
		var cima := subsolo.vizinho(id, Vector4i(0, 0, 0, 1))
		if not subsolo.macico(cima):
			celulas[cima] = float(celulas.get(cima, 0.0)) + float(celulas[id])
		celulas.erase(id)
	# tem água encostada (ou na própria célula)?
	var molhado := quantidade(id) > 0.0
	if not molhado:
		for lado: Vector4i in Subsolo.LADOS:
			if quantidade(subsolo.vizinho(id, lado)) > 0.0:
				molhado = true
				break
	if molhado:
		acordar(id)


## Acorda a água em volta do bloco: as colunas perto viram células vivas.
func acordar(id: Vector4i) -> void:
	acordada = true
	_parada = 0.0
	var novas_colunas: Array[Vector3i] = []
	for di in range(-RAIO, RAIO + 1):
		for dj in range(-RAIO, RAIO + 1):
			if di * di + dj * dj > RAIO * RAIO:
				continue
			var c := subsolo.vizinho(Vector4i(id.x, id.y, id.z, 0), Vector4i(0, di, dj, 0))
			var col := Vector3i(c.x, c.y, c.z)
			if colunas.has(col):
				continue
			var w := _nivel_natural(col)
			colunas[col] = true
			novas_colunas.append(col)
			if w == -INF:
				continue
			# as células com água natural desta coluna (de cima até o chão);
			# mais fundo que FUNDURA_VIVA, a água fica parada (faz de chão)
			var topo := floori(w / Subsolo.LADO)
			for k in range(topo, topo - 60, -1):
				var cel := Vector4i(col.x, col.y, col.z, k)
				if _macico(cel):
					break
				if topo - k >= FUNDURA_VIVA:
					_fixas[cel] = true
					_solidos[cel] = true
					break
				var a := clampf(w - k * Subsolo.LADO, 0.0, 1.0)
				if a > MINIMO:
					celulas[cel] = a
	# a beira: água dormindo logo fora das colunas vivas vira fonte/ralo
	_refazer_fontes()
	subsolo.marcar_colunas_vivas(novas_colunas)


func _refazer_fontes() -> void:
	fontes.clear()
	for col: Vector3i in colunas:
		for lado: Vector4i in [Subsolo.LADOS[0], Subsolo.LADOS[1], Subsolo.LADOS[2], Subsolo.LADOS[3]]:
			var v := subsolo.vizinho(Vector4i(col.x, col.y, col.z, 0), lado)
			var vc := Vector3i(v.x, v.y, v.z)
			if colunas.has(vc):
				continue
			var w := _nivel_natural(vc)
			if w == -INF:
				continue
			var d := subsolo.centro(v).normalized()
			var tipo: Variant = "mar"
			if w > 0.25:
				var lago := gerador.lago_em(d)
				if not lago.is_empty():
					tipo = lago
				else:
					tipo = "rio"
			var topo := floori(w / Subsolo.LADO)
			for k in range(topo, topo - 3, -1):
				var cel := Vector4i(vc.x, vc.y, vc.z, k)
				if not _macico(cel):
					fontes[cel] = [tipo, w]


# --- o passo da água ------------------------------------------------------------

# --- chuva enchendo os buracos (Ex 0.28.0) ----------------------------------------

const ENCHER_A_CADA := 3.0  ## segundos entre uma olhada e outra
const CHUVA_ENCHE := 0.006  ## blocos de água por segundo num buraco com chuva forte (devagar; a água viva ainda ganha a chuva que cai nela)
const SECA_POR_SEGUNDO := 0.006  ## água rasa que o sol seca por segundo
const FUNDA_FICA := 1.5  ## com tanto de água na coluna (ou mais), vira lago e não seca
const BURACOS_PERTO := 1  ## pedaços de trabalho (16 m) em volta do jogador olhados
var _encher := ENCHER_A_CADA
var _chuva_pos := {}  ## células que a chuva encheu (só essas secam)


## Buracos cavados abertos para o céu, perto do jogador: o chão do buraco (o
## primeiro ar em cima de um bloco maciço).
func _buracos_perto(foco: Vector3) -> Array:
	var lista := []
	var b0 := Vector3i(floori(foco.x / Subsolo.TAM), floori(foco.y / Subsolo.TAM), floori(foco.z / Subsolo.TAM))
	var edicoes: Dictionary = subsolo.get("_edicoes")
	for dx in range(-BURACOS_PERTO, BURACOS_PERTO + 1):
		for dy in range(-BURACOS_PERTO, BURACOS_PERTO + 1):
			for dz in range(-BURACOS_PERTO, BURACOS_PERTO + 1):
				var ed: Dictionary = edicoes.get(b0 + Vector3i(dx, dy, dz), {})
				for id: Vector4i in ed:
					if lista.size() >= 40:
						return lista
					if int(ed[id]) != 0:
						continue
					if subsolo.macico(id) or not subsolo.macico(subsolo.vizinho(id, Subsolo.LADOS[5])):
						continue
					# aberto para o céu: nada maciço em cima (até 12 blocos)
					var aberto := true
					var c := id
					for k in 12:
						c = subsolo.vizinho(c, Subsolo.LADOS[4])
						if subsolo.macico(c):
							aberto = false
							break
					if aberto:
						lista.append(id)
	return lista


func _chuva_nos_buracos() -> void:
	var planeta: Planeta = subsolo.planeta
	if planeta == null:
		return
	var foco := planeta.foco
	if chuva > 0.15:
		# os lagos que baixaram enchem de volta, devagar (até o nível de antes)
		for chave: Vector3i in lagos.keys():
			var teto := float(_nivel_original.get(chave, lagos[chave]))
			lagos[chave] = minf(float(lagos[chave]) + chuva * 0.012 * ENCHER_A_CADA, teto)
		var mudou := false
		for id: Vector4i in _buracos_perto(foco):
			var col := Vector3i(id.x, id.y, id.z)
			if not colunas.has(col):
				acordar(id)
			# a água sobe pela coluna: põe na célula mais alta que já tem água ali
			var alvo := id
			while float(celulas.get(alvo, 0.0)) >= 0.999:
				alvo = subsolo.vizinho(alvo, Subsolo.LADOS[4])
			if _macico(alvo):
				continue
			# só dentro do que foi cavado: o buraco enche até a boca e não transborda
			if int((subsolo.call("_edicoes_do_bloco", alvo) as Dictionary).get(alvo, -1)) != 0:
				continue
			if float(celulas.get(alvo, 0.0)) >= 0.98:
				continue
			celulas[alvo] = minf(float(celulas.get(alvo, 0.0)) + CHUVA_ENCHE * chuva * ENCHER_A_CADA, 1.0)
			_chuva_pos[alvo] = true
			mudou = true
		if mudou:
			acordada = true
			_parada = 0.0
			_desenhar()
		return
	# sem chuva, de dia: a água rasa que a chuva pôs vai secando; a funda fica
	var mundo := planeta.get_parent() as Mundo
	if mundo == null or mundo.ceu == null or mundo.ceu.luz_do_dia() < 0.2:
		return
	var secou := false
	for id: Vector4i in _chuva_pos.keys():
		if not celulas.has(id):
			_chuva_pos.erase(id)
			continue
		# quanta água tem na coluna (em volta do ponto)
		var total := 0.0
		var c := id
		while celulas.has(c) and total < 5.0:
			total += float(celulas[c])
			c = subsolo.vizinho(c, Subsolo.LADOS[4])
		c = subsolo.vizinho(id, Subsolo.LADOS[5])
		while celulas.has(c) and total < 5.0:
			total += float(celulas[c])
			c = subsolo.vizinho(c, Subsolo.LADOS[5])
		if total >= FUNDA_FICA:
			continue  # muita água: virou lago
		var a := float(celulas[id]) - SECA_POR_SEGUNDO * ENCHER_A_CADA
		if a <= MINIMO:
			celulas.erase(id)
			_chuva_pos.erase(id)
		else:
			celulas[id] = a
		secou = true
	if secou:
		_desenhar()


func _process(delta: float) -> void:
	_encher -= delta
	if _encher <= 0.0:
		_encher = ENCHER_A_CADA
		_chuva_nos_buracos()
	if not acordada:
		return
	_tempo += delta
	var andou := 0.0
	while _tempo >= PASSO:
		_tempo -= PASSO
		andou += _passo()
	if andou < 0.01:
		_parada += delta
		if _parada > DORMIR:
			acordada = false  # parou: fica como está (as células continuam)
	else:
		_parada = 0.0
	_desenhar()
	_machucar(delta)


## Um passo: desce, espalha para os lados, a beira dá/engole e a pressão
## testa os blocos. Devolve quanto de água mudou de lugar.
func _passo() -> float:
	var movido := 0.0
	var novo := celulas.duplicate()
	_corrente.clear()
	# as células de baixo primeiro
	var ordem := celulas.keys()
	ordem.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.w < b.w)
	for id: Vector4i in ordem:
		var a := float(novo.get(id, 0.0))
		if a <= MINIMO:
			continue
		# cheia e cercada de água cheia ou chão: nada a fazer
		if a >= 0.999 and _parada_por_dentro(id, novo):
			continue
		# 1) para baixo
		var baixo := subsolo.vizinho(id, Vector4i(0, 0, 0, -1))
		if colunas.has(Vector3i(baixo.x, baixo.y, baixo.z)) and not _macico(baixo):
			var ab := float(novo.get(baixo, 0.0))
			var cabe := 1.0 - ab
			if cabe > 0.0:
				var m := minf(a, cabe)
				novo[baixo] = ab + m
				a -= m
				movido += m
				_corrente[baixo] = Vector3(0, -m, 0)
		# 2) para os lados (só se tiver chão ou água embaixo segurando)
		if a > MINIMO:
			var vizinhos: Array[Vector4i] = []
			for k in 4:
				var v := subsolo.vizinho(id, Subsolo.LADOS[k])
				if _macico(v):
					continue
				vizinhos.append(v)
			for v in vizinhos:
				var vc := Vector3i(v.x, v.y, v.z)
				if not colunas.has(vc):
					# a beira: o mar engole o que chega nele (lago e rio dão água
					# lá embaixo, na conta das fontes)
					if fontes.has(v) and (fontes[v] as Array)[0] is String and (fontes[v] as Array)[0] == "mar":
						var m := minf(a, 0.15)
						a -= m
						movido += m
					continue
				var av := float(novo.get(v, 0.0))
				if av < a:
					var m := (a - av) * 0.22
					novo[v] = av + m
					a -= m
					movido += m
					if m > 0.08:
						_corrente[v] = (subsolo.centro(v) - subsolo.centro(id)).normalized() * m
		# 3) cheia demais: sobe
		if a > 1.0:
			var cima := subsolo.vizinho(id, Vector4i(0, 0, 0, 1))
			if not _macico(cima) and colunas.has(Vector3i(cima.x, cima.y, cima.z)):
				novo[cima] = float(novo.get(cima, 0.0)) + (a - 1.0)
				a = 1.0
		if a <= MINIMO:
			novo.erase(id)
		else:
			novo[id] = a
	# (a chuva não enche mais toda a água viva: ela enche só os buracos, em
	# _chuva_nos_buracos, e nunca acima do chão em volta; antes ela fazia o
	# laguinho da vila e as represas transbordarem e pesava o jogo)
	# a beira dá água: o mar sem fim, o rio com a vazão dele, o lago perdendo nível
	for v: Vector4i in fontes:
		var f: Array = fontes[v]
		for k in 4:
			var dentro := subsolo.vizinho(v, Subsolo.LADOS[k])
			if not colunas.has(Vector3i(dentro.x, dentro.y, dentro.z)) or _macico(dentro):
				continue
			var ad := float(novo.get(dentro, 0.0))
			var nivel: float = f[1]
			var alvo := clampf(nivel - dentro.w * Subsolo.LADO, 0.0, 1.0)
			if ad >= alvo:
				continue
			var m := alvo - ad
			if f[0] is String and f[0] == "rio":
				m = minf(m, VAZAO_DO_RIO * PASSO * (1.0 + 1.5 * chuva))  # com chuva o rio vem cheio
			elif f[0] is Array:
				m = minf(m, 0.3)
				_baixar_lago(f[0], m)
			novo[dentro] = ad + m
			movido += m
			if m > 0.08:
				_corrente[dentro] = (subsolo.centro(dentro) - subsolo.centro(v)).normalized() * m
	celulas = novo
	_testar_pressao()
	return movido


func _parada_por_dentro(id: Vector4i, novo: Dictionary) -> bool:
	var baixo := subsolo.vizinho(id, Vector4i(0, 0, 0, -1))
	if not _macico(baixo) and float(novo.get(baixo, 0.0)) < 0.999:
		return false
	for k in 4:
		var v := subsolo.vizinho(id, Subsolo.LADOS[k])
		if not _macico(v) and float(novo.get(v, 0.0)) < 0.999:
			return false
	return true


## O lago perdeu água: o nível dele desce (área ~ círculo do raio dele).
func _baixar_lago(lago: Array, quanto: float) -> void:
	var chave := _chave_do_lago(lago)
	var nivel := float(lagos.get(chave, lago[2]))
	if not _nivel_original.has(chave):
		_nivel_original[chave] = float(lago[2])
	var area := PI * pow(float(lago[1]), 2.0)
	lagos[chave] = nivel - quanto / maxf(area, 1.0) * 40.0  # (o lago todo baixa junto)


## Cada bloco que segura água de lado aguenta uma altura de água; passou
## disso, estoura.
func _testar_pressao() -> void:
	var estourar: Array[Vector4i] = []
	for id: Vector4i in celulas:
		if float(celulas[id]) < 0.5:
			continue
		for k in 4:
			var lado: Vector4i = Subsolo.LADOS[k]
			var parede := subsolo.vizinho(id, lado)
			if not _macico(parede):
				continue
			# a água empurra com a altura da coluna de água em cima
			var coluna := 0.0
			var c := id
			while celulas.has(c) and coluna < 40.0:
				coluna += float(celulas[c])
				c = subsolo.vizinho(c, Vector4i(0, 0, 0, 1))
			if coluna < 1.6:
				continue
			# a força: o material e quantas camadas tem atrás (até 6)
			var forca := 0.0
			var p := parede
			for camada in CAMADAS_QUE_CONTAM:
				if not _macico(p):
					break
				forca += float(FORCA.get(subsolo.material_do_bloco(p), 1.2))
				p = subsolo.vizinho(p, lado)
			if coluna > forca * METROS_POR_FORCA:
				estourar.append(parede)
	for parede in estourar:
		if _macico(parede):
			var m := subsolo.material_do_bloco(parede)
			subsolo.cavar_bloco(parede)
			Lascas.soltar(get_parent(), subsolo.centro(parede), Vector3.UP, Lascas.cores_do_mat(m), 14, 4.0, 0.1)
			if subsolo.has_signal("estourou"):
				subsolo.emit_signal("estourou", parede)


## A enxurrada (onde a água andou forte) empurra e machuca.
func _machucar(delta: float) -> void:
	if _corrente.is_empty():
		return
	var arvore := get_tree()
	var corpos: Array = arvore.get_nodes_in_group("atingivel")
	var jogador: Node = arvore.get_first_node_in_group("jogador")
	if jogador != null:
		corpos.append(jogador)
	for corpo in corpos:
		var n := corpo as Node3D
		if n == null:
			continue
		var id := subsolo.id_de(n.global_position + n.global_position.normalized() * 0.4)
		if not _corrente.has(id):
			continue
		var forca: Vector3 = _corrente[id]
		if forca.length() < 0.12:
			continue
		if n is Jogador:
			(n as Jogador).receber_dano(DANO_DA_ENXURRADA * delta * 8.0, n.global_position - forca.normalized())
		elif n is Ser and (n as Ser).vivo:
			(n as Ser).receber_golpe(DANO_DA_ENXURRADA * delta * 8.0, n.global_position - forca.normalized())
			Empurrao.em(n as Ser, forca, 1.5)


# --- desenho ----------------------------------------------------------------

## A superfície das células vivas: em cada coluna, o topo da água; os cantos
## na média das colunas vizinhas molhadas (liso entre elas, facetado).
func _desenhar() -> void:
	var tops := {}  ## coluna -> nível (metros)
	for id: Vector4i in celulas:
		var a := float(celulas[id])
		if a < 0.02:
			continue
		var col := Vector3i(id.x, id.y, id.z)
		var cima := subsolo.vizinho(id, Vector4i(0, 0, 0, 1))
		if float(celulas.get(cima, 0.0)) > 0.02:
			continue  # não é o topo
		var nivel := id.w * Subsolo.LADO + a
		tops[col] = maxf(float(tops.get(col, -INF)), nivel)
	if tops.is_empty():
		_malha.mesh = null
		return
	var pts := PackedVector3Array()
	var cores := PackedColorArray()
	var origem := Vector3.ZERO
	for col: Vector3i in tops:
		origem = subsolo.centro(Vector4i(col.x, col.y, col.z, 0))
		break
	global_position = origem
	var raio := gerador.raio
	var cor := Subsolo.AGUA_RASA.lerp(Subsolo.AGUA_FUNDA, 0.4).srgb_to_linear()
	cor.a = 0.0
	var espuma := Color(0.85, 0.9, 0.95).srgb_to_linear()
	espuma.a = 1.0
	for col: Vector3i in tops:
		var w: float = tops[col]
		var id0 := Vector4i(col.x, col.y, col.z, 0)
		var cantos: Array[Vector3] = []
		for c in 4:
			var ci := c & 1
			var cj := (c >> 1) & 1
			var soma := w
			var quantos := 1.0
			for dx in [ci - 1, ci]:
				for dy in [cj - 1, cj]:
					if dx == 0 and dy == 0:
						continue
					var v := subsolo.vizinho(id0, Vector4i(0, dx, dy, 0))
					var n: float = tops.get(Vector3i(v.x, v.y, v.z), -INF)
					if n > -INF and absf(n - w) < 0.8:
						soma += n
						quantos += 1.0
			var dc := subsolo.direcao_do_canto(col.x, col.y + ci, col.z + cj)
			cantos.append(dc * (raio + soma / quantos) - origem)
		var forte := _corrente.has(Vector4i(col.x, col.y, col.z, floori(w)))
		var c0 := espuma if forte else cor
		var tri := [0, 1, 3, 0, 3, 2] if (col.y + col.z) % 2 == 0 else [0, 1, 2, 1, 3, 2]
		for k: int in tri:
			pts.append(cantos[k])
			cores.append(c0)
		# cortina onde a vizinha está bem mais baixa (ou seca)
		for lado in [[Vector2i(1, 0), 1, 3], [Vector2i(-1, 0), 0, 2], [Vector2i(0, 1), 2, 3], [Vector2i(0, -1), 0, 1]]:
			var v := subsolo.vizinho(id0, Vector4i(0, (lado[0] as Vector2i).x, (lado[0] as Vector2i).y, 0))
			var vc := Vector3i(v.x, v.y, v.z)
			var n: float = tops.get(vc, -INF)
			if n == -INF and not colunas.has(vc):
				n = _nivel_natural(vc)  # fora da água viva: a água dormindo do lado
			var baixo := n
			if n == -INF:
				# seca: desce até o chão dela (se estiver mais baixo)
				var k := floori(w)
				while k > floori(w) - 30 and not _macico(Vector4i(v.x, v.y, v.z, k - 1)):
					k -= 1
				baixo = k * Subsolo.LADO
				if _macico(Vector4i(v.x, v.y, v.z, floori(w))):
					continue  # parede: nada a desenhar
			if w - baixo < 0.5:
				continue
			var a: Vector3 = cantos[lado[1]]
			var b: Vector3 = cantos[lado[2]]
			var da := (a + origem).normalized()
			var db := (b + origem).normalized()
			for p in [a, b, da * (raio + baixo) - origem, b, db * (raio + baixo) - origem, da * (raio + baixo) - origem]:
				pts.append(p)
				cores.append(espuma)
	var matriz := []
	matriz.resize(Mesh.ARRAY_MAX)
	matriz[Mesh.ARRAY_VERTEX] = pts
	matriz[Mesh.ARRAY_COLOR] = cores
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matriz)
	malha.surface_set_material(0, Subsolo.MATERIAL_DA_AGUA)
	_malha.mesh = malha


# --- salvamento ------------------------------------------------------------

func para_salvar() -> Dictionary:
	var cel := []
	for id: Vector4i in celulas:
		cel.append([id.x, id.y, id.z, id.w, snappedf(float(celulas[id]), 0.001)])
	var col := []
	for c: Vector3i in colunas:
		col.append([c.x, c.y, c.z])
	var lg := []
	for k: Vector3i in lagos:
		lg.append([k.x, k.y, k.z, lagos[k]])
	return {"celulas": cel, "colunas": col, "lagos": lg}


func carregar(d: Dictionary) -> void:
	for c: Array in d.get("celulas", []):
		celulas[Vector4i(c[0], c[1], c[2], c[3])] = float(c[4])
	var novas: Array[Vector3i] = []
	for c: Array in d.get("colunas", []):
		var v := Vector3i(c[0], c[1], c[2])
		colunas[v] = true
		novas.append(v)
	for l: Array in d.get("lagos", []):
		lagos[Vector3i(l[0], l[1], l[2])] = float(l[3])
	if not novas.is_empty():
		subsolo.marcar_colunas_vivas(novas)
		_refazer_fontes()
		_desenhar.call_deferred()
