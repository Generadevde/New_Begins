class_name Subsolo
extends Node3D
## O chão de verdade perto do jogador: em voxels (blocos de 1 m), com
## cavernas naturais por dentro, e que se pode cavar. Longe dele continua o
## chão em placas dos pedaços (Pedaco), que é bem mais leve.
##
## Como funciona:
## - Cada ponto do espaço tem uma "densidade": positiva é chão maciço,
##   negativa é ar. Ela sai do relevo do gerador (o chão fica onde sempre
##   esteve), menos as cavernas (túneis e salões feitos de ruído 3D), menos o
##   que o jogador cavou (`_edicoes`).
## - O espaço é dividido em blocos de TAM x TAM x TAM voxels, numa grade única
##   do mundo (sem emendas entre blocos). Cada bloco vira uma malha facetada
##   (superfície pelo método "surface nets") com cor por triângulo e colisão.
## - Os triângulos de cada bloco são separados pelo pedaço fino (nível 7) a
##   que pertencem. Um pedaço passa a usar o voxel ("voxelado") quando todos
##   os seus blocos ficam prontos: aí o chão em placas dele some e os
##   triângulos dele aparecem. Assim nunca há buraco nem chão em dobro.
## - A conta pesada roda fora da linha principal.

const TAM := 16  ## voxels por lado de um bloco (1 voxel = 1 m)
const RAIO_DO_VOXEL := 78.0  ## pedaços com o meio a menos disso do jogador viram voxel
const RAIO_PARA_SAIR := 110.0  ## e voltam a placas além disso (se não foram cavados)
const FUNDO := 36.0  ## até quantos metros abaixo do chão vão os blocos (e as cavernas)
const ACIMA := 6.0  ## quantos metros acima do chão mais alto do pedaço
const TAREFAS := 4
const SEMPRE := "fundo"  ## grupo dos triângulos de caverna: sempre visíveis
const FUNDO_SEMPRE := 3.0  ## metros abaixo do chão a partir dos quais o triângulo é "de caverna"
const BLOCOS_POR_QUADRO := 4

## Materiais de dentro do chão (cor e o item que sai ao cavar).
enum Mat { SUPERFICIE, TERRA, AREIA, ARGILA, PEDRA, CARVAO }
const CORES_MAT := {
	Mat.TERRA: Color("6b533e"), Mat.AREIA: Color("b3a27a"), Mat.ARGILA: Color("9a6a52"),
	Mat.PEDRA: Color("6c6d71"), Mat.CARVAO: Color("2a2a2e"),
}
const ITEM_DO_MAT := {
	Mat.SUPERFICIE: "terra", Mat.TERRA: "terra", Mat.AREIA: "areia", Mat.ARGILA: "argila",
	Mat.PEDRA: "pedra", Mat.CARVAO: "carvao",
}

var planeta: Planeta
var gerador: GeradorDoPlaneta
var material: ShaderMaterial

## blocos prontos: Vector3i -> {"no": Node3D, "grupos": {chave_do_pedaco: MeshInstance3D}}
var _blocos := {}
var _pedidos := {}  ## blocos encomendados (Vector3i -> true)
var _fila: Array[Vector3i] = []
var _em_andamento := 0
var _resultados: Array = []
var _a_fazer: Array = []  ## [bloco, edições] esperando uma linha de trabalho (protegido pela trava)
var _trabalhadores := 0  ## linhas de trabalho rodando (protegido pela trava)
var _trava := Mutex.new()
## pedaços voxelados: chave -> {"blocos": Array[Vector3i], "pronto": bool, "pedaco": Pedaco}
var _voxelados := {}
## o que o jogador cavou: bloco dono -> {voxel (Vector3i): densidade}
var _edicoes := {}
var _pedacos_cavados := {}  ## chave do pedaço -> true (ficam voxelados enquanto carregados)

var _cavernas_a: FastNoiseLite
var _cavernas_b: FastNoiseLite
var _saloes: FastNoiseLite
var _entradas: FastNoiseLite
var _veios: FastNoiseLite
var _argila: FastNoiseLite


func preparar(o_planeta: Planeta) -> void:
	planeta = o_planeta
	gerador = planeta.gerador
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/terreno.gdshader")
	var s := gerador.semente
	_cavernas_a = _ruido(s, 21, 0.022)
	_cavernas_b = _ruido(s, 22, 0.022)
	_saloes = _ruido(s, 23, 0.011)
	_entradas = _ruido(s, 24, 0.02)
	_veios = _ruido(s, 25, 0.11)
	_argila = _ruido(s, 26, 0.05)


static func _ruido(semente: int, desvio: int, frequencia: float) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = hash(Vector2i(semente, desvio))
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = frequencia
	r.fractal_type = FastNoiseLite.FRACTAL_NONE
	return r


# --- densidade ---------------------------------------------------------------

## Densidade natural (sem o que foi cavado). `alt` é a altitude do chão
## naquela direção e `entrada` se ali é boca de caverna (passar para não
## calcular de novo; -1 = calcular).
func densidade_natural(p: Vector3, alt: float, entrada := -1) -> float:
	var raio_do_chao := gerador.raio + alt
	var fundo := raio_do_chao - p.length()  # metros abaixo do chão (negativo = acima)
	if fundo < -1.0 or alt < 3.0 or fundo > FUNDO:
		return fundo  # ar acima do chão; perto do mar e muito fundo não tem caverna
	if entrada < 0:
		entrada = 1 if _entradas.get_noise_3dv(p.normalized() * gerador.raio) > 0.58 else 0
	# as cavernas ficam a partir de 4 m de fundo; nas "entradas", sobem até o chão
	var topo := 0.0 if entrada == 1 else 4.0
	if fundo < topo - 1.5:
		return fundo
	return minf(fundo, _caverna(p, fundo, topo))


## Campo das cavernas em metros (negativo = ar): túneis onde dois ruídos
## passam por zero juntos, e salões.
func _caverna(p: Vector3, fundo: float, topo: float) -> float:
	var a := _cavernas_a.get_noise_3dv(p)
	var b := _cavernas_b.get_noise_3dv(p)
	var tunel := (sqrt(a * a + b * b) - 0.085) * 34.0
	var salao := (0.62 - _saloes.get_noise_3dv(p)) * 45.0
	var caverna := minf(tunel, salao)
	caverna += maxf(topo - fundo, 0.0) * 3.0
	caverna += maxf(fundo - (FUNDO - 4.0), 0.0) * 3.0
	return caverna


## Densidade com o que foi cavado (para a linha principal).
func densidade(p: Vector3) -> float:
	var v := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
	var dono := _dono(v)
	if _edicoes.has(dono) and (_edicoes[dono] as Dictionary).has(v):
		return _edicoes[dono][v]
	var col := _dados_da_coluna(Subsolo._coluna(Vector3(v), gerador.raio))
	return densidade_natural(Vector3(v), col[0], col[1])


## A "coluna" (vertical de 1 m na superfície) de um ponto. Todo voxel da
## mesma coluna usa a mesma altitude, calculada no meio dela: assim dois
## blocos vizinhos sempre chegam na mesma densidade e não abre fresta.
static func _coluna(p: Vector3, raio: float) -> Vector3i:
	return Vector3i((p.normalized() * raio).round())


func _dados_da_coluna(coluna: Vector3i) -> Array:
	var direcao := Vector3(coluna).normalized()
	return [gerador.altitude(direcao), 1 if _entradas.get_noise_3dv(direcao * gerador.raio) > 0.58 else 0]


## De que material é o chão no ponto (o que sai ao cavar ali).
func material_em(p: Vector3) -> Mat:
	var direcao := p.normalized()
	var alt := gerador.altitude(direcao)
	return _material(p, direcao, alt, gerador.bioma(alt, gerador.temperatura(direcao, alt), gerador.umidade(direcao)), false)


func _material(p: Vector3, direcao: Vector3, alt: float, bioma: int, de_cima: bool) -> Mat:
	var fundo := gerador.raio + alt - p.length()
	var arenoso := bioma in [GeradorDoPlaneta.Bioma.PRAIA, GeradorDoPlaneta.Bioma.DESERTO]
	if fundo < 1.3 and de_cima:
		return Mat.SUPERFICIE
	if fundo < 3.5:
		if arenoso:
			return Mat.AREIA
		if _argila.get_noise_3dv(p) > 0.45:
			return Mat.ARGILA
		return Mat.TERRA
	if _veios.get_noise_3dv(p) > 0.58:
		return Mat.CARVAO
	return Mat.PEDRA


static func _dono(v: Vector3i) -> Vector3i:
	return Vector3i(floori(v.x / float(TAM)), floori(v.y / float(TAM)), floori(v.z / float(TAM)))


# --- cavar -------------------------------------------------------------------

## Tira o chão numa bola de `raio` metros em volta do ponto. Devolve quanto de
## cada material saiu: {Mat: voxels}.
func cavar(centro: Vector3, raio: float) -> Dictionary:
	var saiu := {}
	var r := ceili(raio) + 1
	var c := Vector3i(roundi(centro.x), roundi(centro.y), roundi(centro.z))
	var mexidos := {}
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			for z in range(-r, r + 1):
				var v := c + Vector3i(x, y, z)
				var d := Vector3(v).distance_to(centro)
				if d > raio + 1.0:
					continue
				var antes := densidade(Vector3(v))
				var depois := minf(antes, d - raio)
				if depois >= antes:
					continue
				if antes > 0.0 and depois <= 0.0:
					var m := material_em(Vector3(v))
					saiu[m] = int(saiu.get(m, 0)) + 1
				var dono := _dono(v)
				if not _edicoes.has(dono):
					_edicoes[dono] = {}
				_edicoes[dono][v] = depois
				mexidos[v] = true
	# refaz os blocos que enxergam os voxels mexidos (o dono e os vizinhos de borda)
	var refazer := {}
	for v: Vector3i in mexidos:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					refazer[_dono(v + Vector3i(dx, dy, dz))] = true
	for b: Vector3i in refazer:
		if _blocos.has(b) or _pedidos.has(b):
			_encomendar(b, true)
	# o pedaço cavado fica voxelado enquanto estiver carregado
	var chave := Subsolo.chave_fina(centro.normalized())
	_pedacos_cavados[chave] = true
	return saiu


# --- quais pedaços e blocos --------------------------------------------------

## Chamado pelo planeta: os pedaços finos visíveis agora e onde está o foco.
func atualizar(finos_visiveis: Array[Pedaco], foco: Vector3) -> void:
	var querem := {}
	for p in finos_visiveis:
		var d := p.centro.distance_to(foco)
		var ja := _voxelados.has(p.chave)
		if d < RAIO_DO_VOXEL or (ja and d < RAIO_PARA_SAIR) or _pedacos_cavados.has(p.chave):
			querem[p.chave] = p
	# sai quem não é mais querido
	for chave: String in _voxelados.keys():
		if not querem.has(chave):
			var info: Dictionary = _voxelados[chave]
			if is_instance_valid(info["pedaco"]):
				(info["pedaco"] as Pedaco).mostrar_chao(true)
			_voxelados.erase(chave)
			_mostrar_grupo(chave, false)
	# entra quem é novo
	for chave: String in querem:
		if not _voxelados.has(chave):
			var p: Pedaco = querem[chave]
			_voxelados[chave] = {"blocos": _blocos_do_pedaco(p), "pronto": false, "pedaco": p}
	# pede blocos (os perto do foco primeiro) e confere quem ficou pronto
	for chave: String in _voxelados:
		var info: Dictionary = _voxelados[chave]
		var todos := true
		for b: Vector3i in info["blocos"]:
			if not _blocos.has(b):
				todos = false
				if not _pedidos.has(b):
					_encomendar(b, false)
		if todos and not info["pronto"] and is_instance_valid(info["pedaco"]):
			info["pronto"] = true
			_mostrar_grupo(chave, true)
			(info["pedaco"] as Pedaco).mostrar_chao(false)
	_fila.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return Vector3(a).distance_squared_to(foco / TAM) > Vector3(b).distance_squared_to(foco / TAM))
	_limpar_blocos()


## Pedaço já está em voxel e pronto (o chão dele é o do subsolo)?
func voxelado(chave: String) -> bool:
	return _voxelados.has(chave) and _voxelados[chave]["pronto"]


## Os blocos que cobrem o pedaço, do chão mais alto até FUNDO metros abaixo do mais baixo.
func _blocos_do_pedaco(p: Pedaco) -> Array[Vector3i]:
	var lado := 2.0 / float(1 << p.nivel)
	var a0 := -1.0 + p.ix * lado
	var b0 := -1.0 + p.iy * lado
	var baixo := INF
	var alto := -INF
	var direcoes: Array[Vector3] = []
	for j in 5:
		for i in 5:
			var d := Pedaco.direcao_na_face(p.face, a0 + i * lado / 4.0, b0 + j * lado / 4.0)
			direcoes.append(d)
			var alt := gerador.altitude(d)
			baixo = minf(baixo, alt)
			alto = maxf(alto, alt)
	var caixa := AABB()
	var primeiro := true
	for d in direcoes:
		for r in [gerador.raio + baixo - FUNDO, gerador.raio + alto + ACIMA]:
			var ponto: Vector3 = d * r
			if primeiro:
				caixa = AABB(ponto, Vector3.ZERO)
				primeiro = false
			else:
				caixa = caixa.expand(ponto)
	var de := _dono(Vector3i(floori(caixa.position.x), floori(caixa.position.y), floori(caixa.position.z)))
	var ate := _dono(Vector3i(floori(caixa.end.x), floori(caixa.end.y), floori(caixa.end.z)))
	var lista: Array[Vector3i] = []
	var r_min := gerador.raio + baixo - FUNDO - TAM * 0.87
	var r_max := gerador.raio + alto + ACIMA + TAM * 0.87
	for x in range(de.x, ate.x + 1):
		for y in range(de.y, ate.y + 1):
			for z in range(de.z, ate.z + 1):
				var meio := (Vector3(x, y, z) + Vector3.ONE * 0.5) * TAM
				var r := meio.length()
				if r < r_min or r > r_max:
					continue
				# o bloco precisa estar na direção do pedaço
				if meio.normalized().dot(p.centro.normalized()) < cos(lado * PI / 8.0 * 1.42 + TAM * 0.9 / gerador.raio):
					continue
				lista.append(Vector3i(x, y, z))
	return lista


## Endereço do pedaço fino (nível 7) que contém a direção: "face/ix/iy".
static func chave_fina(direcao: Vector3) -> String:
	var face := 0
	var melhor := -INF
	for f in 6:
		var eixo: Vector3 = Pedaco.FACES[f][0]
		var d := direcao.dot(eixo)
		if d > melhor:
			melhor = d
			face = f
	var eixos: Array = Pedaco.FACES[face]
	var a := atan(direcao.dot(eixos[1]) / melhor) * 4.0 / PI
	var b := atan(direcao.dot(eixos[2]) / melhor) * 4.0 / PI
	var n := 1 << Pedaco.NIVEL_MAXIMO
	var ix := clampi(floori((a + 1.0) / 2.0 * n), 0, n - 1)
	var iy := clampi(floori((b + 1.0) / 2.0 * n), 0, n - 1)
	return "%d/%d/%d" % [face, ix, iy]


func _mostrar_grupo(chave: String, sim: bool) -> void:
	if chave == SEMPRE:
		return
	for b: Vector3i in _blocos:
		var grupos: Dictionary = _blocos[b]["grupos"]
		if grupos.has(chave):
			_ligar(grupos[chave], sim)


static func _ligar(malha: MeshInstance3D, sim: bool) -> void:
	malha.visible = sim
	var corpo := malha.get_node_or_null("Corpo") as StaticBody3D
	if corpo != null:
		corpo.process_mode = Node.PROCESS_MODE_INHERIT if sim else Node.PROCESS_MODE_DISABLED
		(corpo.get_child(0) as CollisionShape3D).disabled = not sim


func _limpar_blocos() -> void:
	var usados := {}
	for chave: String in _voxelados:
		for b: Vector3i in _voxelados[chave]["blocos"]:
			usados[b] = true
	for b: Vector3i in _blocos.keys():
		if not usados.has(b):
			(_blocos[b]["no"] as Node).queue_free()
			_blocos.erase(b)
	for b: Vector3i in _pedidos.keys():
		if not usados.has(b):
			_pedidos.erase(b)
			_fila.erase(b)


# --- encomendar e montar blocos ---------------------------------------------

func _encomendar(b: Vector3i, urgente: bool) -> void:
	_pedidos[b] = true
	_fila.erase(b)
	if urgente:
		_fila.push_back(b)  # o fim da fila sai primeiro
	else:
		_fila.push_front(b)


func _process(_delta: float) -> void:
	# passa os pedidos para a fila das outras linhas (com as edições de cada um)
	_trava.lock()
	var na_vez := _a_fazer.size()
	_trava.unlock()
	var novos := []
	while na_vez + novos.size() < 64 and not _fila.is_empty():
		var b: Vector3i = _fila.pop_back()
		if _pedidos.has(b):
			novos.append([b, _edicoes_para(b)])
	if not novos.is_empty():
		_trava.lock()
		# o fim da lista sai primeiro: os novos (mais urgentes) vão para o fim
		_a_fazer.append_array(novos)
		_trava.unlock()
		_em_andamento += novos.size()
	# acorda linhas de trabalho para o que estiver esperando
	_trava.lock()
	var faltam := mini(TAREFAS - _trabalhadores, _a_fazer.size())
	if faltam > 0:
		_trabalhadores += faltam
	_trava.unlock()
	for _i in faltam:
		WorkerThreadPool.add_task(_trabalhar)
	# blocos vazios (todo ar ou todo maciço) entram de graça; os com malha, poucos por quadro
	var com_malha := 0
	while com_malha < BLOCOS_POR_QUADRO:
		_trava.lock()
		var r: Variant = _resultados.pop_front() if not _resultados.is_empty() else null
		_trava.unlock()
		if r == null:
			break
		_em_andamento -= 1
		if not (r[1]["grupos"] as Dictionary).is_empty():
			com_malha += 1
		_aplicar(r[0], r[1])


## As edições que caem na área de amostra do bloco (uma cópia, para a outra linha).
func _edicoes_para(b: Vector3i) -> Dictionary:
	var lista := {}
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var vizinho: Vector3i = b + Vector3i(dx, dy, dz)
				if _edicoes.has(vizinho):
					lista.merge(_edicoes[vizinho])
	return lista


## Uma linha de trabalho: vai pegando blocos da fila até ela acabar.
func _trabalhar() -> void:
	while true:
		_trava.lock()
		var item: Variant = _a_fazer.pop_back() if not _a_fazer.is_empty() else null
		if item == null:
			_trabalhadores -= 1
			_trava.unlock()
			return
		_trava.unlock()
		var dados := _calcular(item[0], item[1])
		_trava.lock()
		_resultados.append([item[0], dados])
		_trava.unlock()


## Atalho: o bloco é todo maciço ou todo ar? (sem edições). Olha a altitude
## nos cantos e, embaixo do chão, as cavernas numa grade grossa.
func _bloco_uniforme(b: Vector3i) -> bool:
	var origem := Vector3(b * TAM)
	var amin := INF
	var amax := -INF
	var rmin := INF
	var rmax := -INF
	for c in 8:
		var canto := origem + Vector3((c & 1) * TAM, ((c >> 1) & 1) * TAM, ((c >> 2) & 1) * TAM)
		var alt := gerador.altitude(canto.normalized())
		amin = minf(amin, alt)
		amax = maxf(amax, alt)
		rmin = minf(rmin, canto.length())
		rmax = maxf(rmax, canto.length())
	var meio := (origem + Vector3.ONE * TAM * 0.5).length()
	rmin = minf(rmin, meio - TAM * 0.87)
	rmax = maxf(rmax, meio + TAM * 0.87)
	var r := gerador.raio
	if rmin > r + amax + 3.0:
		return true  # todo ar
	if rmax > r + amin - 3.0:
		return false  # cruza o chão
	# todo embaixo do chão: só não é maciço se tiver caverna
	if amax < 3.0:
		return true
	var passo := TAM / 4.0
	for z in 5:
		for y in 5:
			for x in 5:
				var p := origem + Vector3(x, y, z) * passo
				var alt := gerador.altitude(p.normalized())
				var fundo := r + alt - p.length()
				if fundo > FUNDO:
					continue
				if _caverna(p, fundo, 0.0) < passo * 1.2:
					return false
	return true


## A conta de um bloco: densidades, superfície e triângulos separados por pedaço.
## Roda fora da linha principal.
func _calcular(b: Vector3i, edicoes: Dictionary) -> Dictionary:
	if edicoes.is_empty() and _bloco_uniforme(b):
		return {"grupos": {}}
	var n := TAM + 2  # amostras de -1 a TAM em cada eixo
	var origem := b * TAM
	var dens := PackedFloat32Array()
	dens.resize(n * n * n)
	var solido := PackedByteArray()
	solido.resize(n * n * n)
	var colunas := {}  # [altitude, entrada] por direção (voxels na mesma vertical)
	var tem_ar := false
	var tem_chao := false
	var i := 0
	for z in n:
		for y in n:
			for x in n:
				var v := origem + Vector3i(x - 1, y - 1, z - 1)
				var p := Vector3(v)
				var valor: float
				if edicoes.has(v):
					valor = edicoes[v]
				else:
					var chave_d := Subsolo._coluna(p, gerador.raio)
					var col: Array
					if colunas.has(chave_d):
						col = colunas[chave_d]
					else:
						col = _dados_da_coluna(chave_d)
						colunas[chave_d] = col
					valor = densidade_natural(p, col[0], col[1])
				dens[i] = valor
				if valor > 0.0:
					solido[i] = 1
					tem_chao = true
				else:
					tem_ar = true
				i += 1
	if not (tem_ar and tem_chao):
		return {"grupos": {}}
	# surface nets: um ponto por célula que cruza a superfície
	var nc := n - 1
	var pontos := {}  # índice da célula -> Vector3
	var desvio := [0, 1, n, n + 1, n * n, n * n + 1, n * n + n, n * n + n + 1]
	var cantos := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
	var arestas := [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]
	for z in nc:
		for y in nc:
			for x in nc:
				var base := (z * n + y) * n + x
				var quantos := 0
				for k in 8:
					quantos += solido[base + desvio[k]]
				if quantos == 0 or quantos == 8:
					continue
				var soma := Vector3.ZERO
				var conta := 0
				for e in 12:
					var ka: int = arestas[e * 2]
					var kb: int = arestas[e * 2 + 1]
					var da := dens[base + desvio[ka]]
					var db := dens[base + desvio[kb]]
					if (da > 0.0) != (db > 0.0):
						soma += (cantos[ka] as Vector3).lerp(cantos[kb], da / (da - db))
						conta += 1
				pontos[(z * nc + y) * nc + x] = Vector3(origem) + Vector3(x - 1, y - 1, z - 1) + soma / conta
	# quadriláteros: uma aresta da grade que cruza a superfície liga as 4 células em volta
	var grupos := {}  # chave do pedaço -> [pontos, normais, cores]
	var cache_bioma := {}
	for z in range(1, TAM + 1):
		for y in range(1, TAM + 1):
			for x in range(1, TAM + 1):
				var k0 := (z * n + y) * n + x
				var s0 := solido[k0]
				for eixo in 3:
					var k1 := k0 + (1 if eixo == 0 else (n if eixo == 1 else n * n))
					if solido[k1] == s0:
						continue
					var passo := Vector3i(1, 0, 0) if eixo == 0 else (Vector3i(0, 1, 0) if eixo == 1 else Vector3i(0, 0, 1))
					# as 4 células que dividem a aresta
					var u := Vector3i(0, 1, 0) if eixo == 0 else Vector3i(1, 0, 0)
					var w := Vector3i(0, 0, 1) if eixo != 2 else Vector3i(0, 1, 0)
					var c2 := Vector3i(x, y, z)
					var q: Array[Vector3] = []
					var falta := false
					for c: Vector3i in [c2 - u - w, c2 - w, c2, c2 - u]:
						var kc := (c.z * nc + c.y) * nc + c.x
						if not pontos.has(kc):
							falta = true
							break
						q.append(pontos[kc])
					if falta:
						continue
					# o lado do ar: para a frente no eixo se o começo é chão
					var para_o_ar := Vector3(passo) if s0 == 1 else -Vector3(passo)
					_triangulo(grupos, cache_bioma, q[0], q[1], q[2], para_o_ar)
					_triangulo(grupos, cache_bioma, q[0], q[2], q[3], para_o_ar)
	# para as malhas: listas viram arrays compactos
	for chave: String in grupos:
		var g: Array = grupos[chave]
		grupos[chave] = [PackedVector3Array(g[0]), PackedVector3Array(g[1]), PackedColorArray(g[2])]
	return {"grupos": grupos}


func _triangulo(grupos: Dictionary, cache: Dictionary, a: Vector3, b: Vector3, c: Vector3, para_o_ar: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.000001:
		return
	normal = normal.normalized()
	# o Godot vê a frente do triângulo no sentido horário: a conta (b-a)x(c-a)
	# tem que apontar para dentro do chão, e a normal guardada, para o ar
	if normal.dot(para_o_ar) > 0.0:
		var troca := b
		b = c
		c = troca
	else:
		normal = -normal
	var meio := (a + b + c) / 3.0
	var direcao := meio.normalized()
	# o triângulo vai para o pedaço dele e também para os vizinhos a até 1,5 m:
	# a borda de um pedaço em voxel cobre um pouco o vizinho e não fica fresta.
	# Os do fundo (caverna) ficam num grupo sempre visível: lá embaixo não há
	# chão em placas para trocar com eles.
	var chaves := {}
	var cd := Vector3i((direcao * gerador.raio * 0.5).round())
	var info: Array
	if cache.has(cd):
		info = cache[cd]
	else:
		var alt := gerador.altitude(direcao)
		info = [alt, gerador.bioma(alt, gerador.temperatura(direcao, alt), gerador.umidade(direcao))]
		cache[cd] = info
	if gerador.raio + float(info[0]) - meio.length() > FUNDO_SEMPRE:
		chaves[SEMPRE] = true
	else:
		chaves[Subsolo.chave_fina(direcao)] = true
		var base := Planeta.base_local(direcao)
		for desvio in [base.x, -base.x, base.z, -base.z]:
			chaves[Subsolo.chave_fina((meio + desvio * 1.5).normalized())] = true
	var de_cima := normal.dot(direcao) > 0.55
	var m := _material(meio, direcao, info[0], info[1], de_cima)
	var cor: Color
	if m == Mat.SUPERFICIE:
		cor = Pedaco.PALETA[Pedaco.MATERIAL_DO_BIOMA[info[1]]]
	else:
		cor = CORES_MAT[m]
	var h := fposmod(sin(meio.x * 12.9898 + meio.y * 78.233 + meio.z * 37.719) * 43758.5453, 1.0)
	cor = (cor * (0.84 + 0.24 * h)).srgb_to_linear()
	cor.a = 1.0
	for chave: String in chaves:
		if not grupos.has(chave):
			grupos[chave] = [[], [], []]  # listas comuns (as "Packed" seriam copiadas a cada append)
		var g: Array = grupos[chave]
		var pts: Array = g[0]
		var nrm: Array = g[1]
		var crs: Array = g[2]
		pts.append(a)
		pts.append(b)
		pts.append(c)
		for _k in 3:
			nrm.append(normal)
			crs.append(cor)


func _aplicar(b: Vector3i, dados: Dictionary) -> void:
	if not _pedidos.has(b):
		return  # não é mais preciso
	_pedidos.erase(b)
	if _blocos.has(b):
		(_blocos[b]["no"] as Node).queue_free()
	var no := Node3D.new()
	no.name = "Bloco_%d_%d_%d" % [b.x, b.y, b.z]
	add_child(no)
	var grupos := {}
	for chave: String in dados["grupos"]:
		var g: Array = dados["grupos"][chave]
		var matriz := []
		matriz.resize(Mesh.ARRAY_MAX)
		matriz[Mesh.ARRAY_VERTEX] = g[0]
		matriz[Mesh.ARRAY_NORMAL] = g[1]
		matriz[Mesh.ARRAY_COLOR] = g[2]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matriz)
		malha.surface_set_material(0, material)
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		no.add_child(mi)
		var corpo := StaticBody3D.new()
		corpo.name = "Corpo"
		var forma := CollisionShape3D.new()
		var concava := ConcavePolygonShape3D.new()
		concava.backface_collision = true
		concava.set_faces(g[0])
		forma.shape = concava
		corpo.add_child(forma)
		mi.add_child(corpo)
		grupos[chave] = mi
		_ligar(mi, chave == SEMPRE or voxelado(chave))
	_blocos[b] = {"no": no, "grupos": grupos}


# --- salvamento --------------------------------------------------------------

func para_salvar() -> Array:
	var lista := []
	for dono: Vector3i in _edicoes:
		for v: Vector3i in _edicoes[dono]:
			lista.append([v.x, v.y, v.z, snappedf(_edicoes[dono][v], 0.01)])
	return lista


func carregar(lista: Array) -> void:
	for item: Array in lista:
		var v := Vector3i(int(item[0]), int(item[1]), int(item[2]))
		var dono := _dono(v)
		if not _edicoes.has(dono):
			_edicoes[dono] = {}
		_edicoes[dono][v] = float(item[3])
		_pedacos_cavados[Subsolo.chave_fina(Vector3(v).normalized())] = true
