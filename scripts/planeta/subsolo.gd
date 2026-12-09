class_name Subsolo
extends Node3D
## O chão de verdade perto do jogador: em blocos de 1 m, com cavernas
## naturais por dentro, que se cavam um a um. Longe dele continua o chão em
## placas dos pedaços (Pedaco), que é bem mais leve.
##
## A grade de blocos é "enrolada" no planeta: cada face do cubo que vira a
## esfera (as mesmas faces dos Pedacos) é dividida em N x N colunas, e cada
## coluna em camadas de 1 m a partir do centro. Assim, em qualquer lugar,
## parede é em pé e chão é reto. Um bloco é Vector4i(face, i, j, camada);
## a camada 0 começa no raio do planeta (o nível do mar).
##
## - Maciço ou ar: abaixo da altitude do relevo é maciço; as cavernas (túneis
##   e salões de ruído 3D) furam; o que o jogador mexeu (`_edicoes`) manda.
## - O trabalho é dividido em "pedaços de trabalho" de TAM m numa grade
##   cartesiana do mundo (cada bloco pertence ao pedaço onde cai o meio dele).
##   Cada um vira uma malha só com as faces de bloco que dão para o ar, com
##   cor, cantinho escuro (oclusão), luz do céu e das tochas gravados nos
##   vértices, e colisão.
## - As faces são separadas pelo pedaço fino (nível 7) do chão em placas. Um
##   pedaço passa a usar os blocos ("voxelado") quando todos os pedaços de
##   trabalho dele ficam prontos: aí o chão em placas dele some.
## - A conta pesada roda fora da linha principal.

## Um bloco foi posto ou tirado (as cercas vizinhas se reajustam).
signal bloco_mudou(id: Vector4i)
## A água estourou um bloco (pressão demais).
signal estourou(id: Vector4i)

const LADO := 1.0  ## metros de um bloco (perto disso: 1,006 m de lado no nível do mar)
const N := 7808  ## colunas por lado de uma face (128 pedaços finos x 61)
const TAM := 16  ## metros por lado de um pedaço de trabalho
const RAIO_DO_VOXEL := 78.0  ## pedaços com o meio a menos disso do jogador viram blocos
const RAIO_PARA_SAIR := 110.0  ## e voltam a placas além disso (se não foram cavados)
const FUNDO := 36.0  ## até quantos metros abaixo do chão vão os blocos (e as cavernas)
const ACIMA := 6.0  ## quantos metros acima do chão mais alto do pedaço
const RASO := 6.0  ## o chão de um pedaço vai até essa fundura; mais fundo só perto do jogador
const RAIO_FUNDO := 40.0  ## o fundo (cavernas) é montado só a essa distância do jogador
const TAREFAS := 4
const SEMPRE := "fundo"  ## grupo das faces de caverna: sempre visíveis
const FUNDO_SEMPRE := 3.0  ## metros abaixo do chão a partir dos quais a face é "de caverna"
const BLOCOS_POR_QUADRO := 4
const NENHUM := Vector4i(-1, -1, -1, -1)
## os 6 vizinhos de um bloco: +i, -i, +j, -j, +camada (em cima), -camada
const LADOS := [Vector4i(0, 1, 0, 0), Vector4i(0, -1, 0, 0), Vector4i(0, 0, 1, 0), Vector4i(0, 0, -1, 0), Vector4i(0, 0, 0, 1), Vector4i(0, 0, 0, -1)]
## cantos de cada face (ci, cj, ck) em volta, e quais coordenadas viram u e v
const CANTOS_DA_FACE := [
	[Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(1, 1, 1), Vector3i(1, 0, 1)],
	[Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 1, 1), Vector3i(0, 0, 1)],
	[Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(1, 1, 1), Vector3i(0, 1, 1)],
	[Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(0, 0, 1)],
	[Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(0, 1, 1)],
	[Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0)],
]
const UV_DA_FACE := [Vector2i(1, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 1)]

## Materiais de dentro do chão (cor e o item que sai ao cavar).
enum Mat { SUPERFICIE, TERRA, AREIA, ARGILA, PEDRA, CARVAO, FERRO, ARADO, ENXOFRE, SILEX }
const CORES_MAT := {
	Mat.TERRA: Color("6b533e"), Mat.AREIA: Color("b3a27a"), Mat.ARGILA: Color("9a6a52"),
	Mat.PEDRA: Color("6c6d71"), Mat.CARVAO: Color("2a2a2e"), Mat.FERRO: Color("8a5e46"), Mat.ARADO: Color("4a3324"),
	Mat.ENXOFRE: Color("c9b236"), Mat.SILEX: Color("34313a"),
}
const ITEM_DO_MAT := {
	Mat.SUPERFICIE: "terra", Mat.TERRA: "terra", Mat.AREIA: "areia", Mat.ARGILA: "argila",
	Mat.PEDRA: "pedra", Mat.CARVAO: "carvao", Mat.FERRO: "minerio_ferro", Mat.ARADO: "terra",
	Mat.ENXOFRE: "enxofre", Mat.SILEX: "silex",
}

## O material do bloco que cada item põe (Itens: "bloco").
const MAT_DO_ITEM := {"terra": Mat.TERRA, "areia": Mat.AREIA, "argila": Mat.ARGILA, "pedra": Mat.PEDRA, "carvao": Mat.CARVAO, "minerio_ferro": Mat.FERRO, "enxofre": Mat.ENXOFRE, "silex": Mat.SILEX}

var planeta: Planeta
var agua_viva: AguaViva  ## a água que acordou e escorre
## Marca, nas edições, a coluna cuja água é a da AguaViva (o chão não desenha
## a água natural dela): Vector4i(face, i, j, MARCA_AGUA).
const MARCA_AGUA := -1000000
var _vivas := {}  ## dono -> {marca: -1}
var gerador: GeradorDoPlaneta
var material: ShaderMaterial

## pedaços de trabalho prontos: Vector3i -> {"no": Node3D, "grupos": {chave_do_pedaco: MeshInstance3D}}
var _blocos := {}
var _pedidos := {}  ## pedaços de trabalho encomendados (Vector3i -> true)
var _versao := {}  ## pedaço de trabalho -> quantas vezes foi encomendado (resultados velhos são jogados fora)
var _fila: Array[Vector3i] = []
var _em_andamento := 0
var _resultados: Array = []
var _urgentes: Array = []  ## contas de pedaços com bloco mexido (protegido pela trava)
var _resultados_urgentes: Array = []
var _a_fazer: Array = []  ## [pedaço, edições, luzes] esperando uma linha de trabalho (protegido pela trava)
var _trabalhadores := 0  ## linhas de trabalho rodando (protegido pela trava)
var _trava := Mutex.new()
## pedaços voxelados: chave -> {"blocos": Array[Vector3i], "pronto": bool, "pedaco": Pedaco}
var _voxelados := {}
## o que o jogador mexeu: pedaço de trabalho dono -> {bloco (Vector4i): 0 ar,
## 1 maciço natural, 2 + Mat posto pelo jogador}
var _edicoes := {}
var _pedacos_cavados := {}  ## chave do pedaço -> true (ficam voxelados enquanto carregados)
var _colunas := {}  ## dados das colunas para a linha principal (cache)
var _fundos := {}  ## pedaços de trabalho do fundo perto do jogador (Vector3i -> true)
var _foco_do_fundo := Vector3.INF

var _cavernas_a: FastNoiseLite
var _cavernas_b: FastNoiseLite
var _saloes: FastNoiseLite
var _entradas: FastNoiseLite
var _veios: FastNoiseLite
var _argila: FastNoiseLite
const LIMIAR_DO_FERRO := 0.8  ## veios de uns 4 a 60 blocos (medido: mediana 8)
var _ferro: FastNoiseLite  ## veios de ferro: bolotas de 4 a 60 blocos, só no fundo
const LIMIAR_DO_ENXOFRE := 0.82  ## veios de uns 2 a 18 blocos (medido: 10% até 2, mediana 5, 90% até 14)
var _enxofre: FastNoiseLite  ## nas montanhas e em volta da lava
const LIMIAR_DO_SILEX := 0.8  ## veios de uns 2 a 6 blocos (medido: mediana 2, 90% até 6)
var _silex: FastNoiseLite  ## no fundo dos rios e na areia do deserto


func preparar(o_planeta: Planeta) -> void:
	planeta = o_planeta
	gerador = planeta.gerador
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/blocos.gdshader")
	add_to_group("subsolo")
	agua_viva = AguaViva.new()
	agua_viva.name = "AguaViva"
	add_child(agua_viva)
	agua_viva.preparar(self)
	var s := gerador.semente
	_cavernas_a = _ruido(s, 21, 0.022)
	_cavernas_b = _ruido(s, 22, 0.022)
	_saloes = _ruido(s, 23, 0.011)
	_entradas = _ruido(s, 24, 0.02)
	_veios = _ruido(s, 25, 0.11)
	_argila = _ruido(s, 26, 0.05)
	_ferro = _ruido(s, 27, 0.13)
	_enxofre = _ruido(s, 28, 0.14)
	_silex = _ruido(s, 29, 0.2)


# --- a grade de blocos -------------------------------------------------------

## Altura do topo do chão em blocos para uma altitude do relevo (o chão de
## blocos fica em degraus de um bloco).
static func topo_em_blocos(alt: float) -> float:
	return ceilf(alt / LADO - 0.5) * LADO


func _dir(f: int, ci: float, cj: float) -> Vector3:
	return Pedaco.direcao_na_face(f, -1.0 + 2.0 * ci / N, -1.0 + 2.0 * cj / N)


## Como _dir, mas em precisão dupla: [x, y, z] (os Vector3 são de precisão simples).
func _dir_dupla(f: int, ci: float, cj: float) -> Array:
	var e: Array = Pedaco.FACES[f]
	var ta := tan((-1.0 + 2.0 * ci / N) * PI / 4.0)
	var tb := tan((-1.0 + 2.0 * cj / N) * PI / 4.0)
	var e0: Vector3 = e[0]
	var e1: Vector3 = e[1]
	var e2: Vector3 = e[2]
	var x: float = e0.x + e1.x * ta + e2.x * tb
	var y: float = e0.y + e1.y * ta + e2.y * tb
	var z: float = e0.z + e1.z * ta + e2.z * tb
	var n := sqrt(x * x + y * y + z * z)
	return [x / n, y / n, z / n]


static func face_de(d: Vector3) -> int:
	var face := 0
	var melhor := -INF
	for f in 6:
		var v := d.dot(Pedaco.FACES[f][0])
		if v > melhor:
			melhor = v
			face = f
	return face


## O bloco onde cai um ponto do espaço.
func id_de(p: Vector3) -> Vector4i:
	var d := p.normalized()
	var face := Subsolo.face_de(d)
	var e: Array = Pedaco.FACES[face]
	var dn := d.dot(e[0])
	var a := atan(d.dot(e[1]) / dn) * 4.0 / PI
	var b := atan(d.dot(e[2]) / dn) * 4.0 / PI
	return Vector4i(face, clampi(floori((a + 1.0) * 0.5 * N), 0, N - 1), clampi(floori((b + 1.0) * 0.5 * N), 0, N - 1), floori((p.length() - gerador.raio) / LADO))


## Meio do bloco.
func centro(id: Vector4i) -> Vector3:
	return _dir(id.x, id.y + 0.5, id.z + 0.5) * (gerador.raio + (id.w + 0.5) * LADO)


## Os 8 cantos do bloco (índice: bit 1 = i, bit 2 = j, bit 4 = camada).
func cantos(id: Vector4i) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for c in 8:
		var d := _dir(id.x, id.y + (c & 1), id.z + ((c >> 1) & 1))
		lista.append(d * (gerador.raio + (id.w + ((c >> 2) & 1)) * LADO))
	return lista


## O bloco ao lado (passa de uma face do cubo para a outra se precisar).
func vizinho(id: Vector4i, desvio: Vector4i) -> Vector4i:
	var i := id.y + desvio.y
	var j := id.z + desvio.z
	if i >= 0 and i < N and j >= 0 and j < N:
		return Vector4i(id.x, i, j, id.w + desvio.w)
	return id_de(_dir(id.x, i + 0.5, j + 0.5) * (gerador.raio + (id.w + desvio.w + 0.5) * LADO))


## [altitude, entrada de caverna, bioma, camada do topo, direção] de uma coluna.
func _coluna_de(id: Vector4i, cols: Dictionary) -> Array:
	var chave := Vector3i(id.x, id.y, id.z)
	if cols.has(chave):
		return cols[chave]
	var d := _dir(id.x, id.y + 0.5, id.z + 0.5)
	var relevo := gerador.relevo_e_agua(d)
	var alt := relevo.x
	var entrada := 1 if _entradas.get_noise_3dv(d * gerador.raio) > 0.58 else 0
	# [altitude, entrada de caverna, bioma (só quando precisar: _bioma_de),
	#  camada do topo, direção, nível da água (ou -INF)]
	var info := [alt, entrada, -1, ceili(alt / LADO - 0.5) - 1, d, relevo.y]
	cols[chave] = info
	return info


func _bioma_de(col: Array) -> int:
	if int(col[2]) < 0:
		var d: Vector3 = col[4]
		var alt: float = col[0]
		col[2] = gerador.bioma(alt, gerador.temperatura(d, alt), gerador.umidade(d))
	return col[2]


## O bloco é maciço? (natural, ou o que foi mexido em `edicoes`)
func _solido(id: Vector4i, cols: Dictionary, edicoes: Dictionary) -> bool:
	if edicoes.has(id):
		return int(edicoes[id]) >= 1
	var col := _coluna_de(id, cols)
	if id.w > int(col[3]):
		return false
	var alt: float = col[0]
	var fundo := alt - (id.w + 0.5) * LADO
	if alt < 3.0 or fundo > FUNDO:
		return true
	var topo := 0.0 if int(col[1]) == 1 else 4.0
	if fundo < topo - 1.5:
		return true
	var p: Vector3 = (col[4] as Vector3) * (gerador.raio + (id.w + 0.5) * LADO)
	var caverna := _caverna_bruta(p, cols)
	caverna += maxf(topo - fundo, 0.0) * 3.0
	caverna += maxf(fundo - (FUNDO - 4.0), 0.0) * 3.0
	return caverna > 0.0


## O campo das cavernas sem os ajustes de fundo, amostrado numa grade de 1 m
## e interpolado (bem mais barato que o ruído em cada bloco). A amostra vai
## guardada em `cache` (a mesma dos dados das colunas).
func _caverna_bruta(p: Vector3, cache: Dictionary) -> float:
	var base := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var f := p - Vector3(base)
	var v := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for c in 8:
		var q := base + Vector3i(c & 1, (c >> 1) & 1, (c >> 2) & 1)
		var chave := Vector4i(q.x, q.y, q.z, 7)  # 7: marca de amostra de caverna
		if cache.has(chave):
			v[c] = cache[chave]
		else:
			var qp := Vector3(q)
			var a := _cavernas_a.get_noise_3dv(qp)
			var b := _cavernas_b.get_noise_3dv(qp)
			var valor := minf((sqrt(a * a + b * b) - 0.085) * 34.0, (0.62 - _saloes.get_noise_3dv(qp)) * 45.0)
			cache[chave] = valor
			v[c] = valor
	var x0 := lerpf(v[0], v[1], f.x)
	var x1 := lerpf(v[2], v[3], f.x)
	var x2 := lerpf(v[4], v[5], f.x)
	var x3 := lerpf(v[6], v[7], f.x)
	return lerpf(lerpf(x0, x1, f.y), lerpf(x2, x3, f.y), f.z)


## Para a linha principal: o bloco é maciço agora?
func macico(id: Vector4i) -> bool:
	if _colunas.size() > 60000:
		_colunas.clear()
	return _solido(id, _colunas, _edicoes_do_bloco(id))


func _dono_do_bloco(id: Vector4i) -> Vector3i:
	var c := centro(id)
	return _dono(Vector3i(floori(c.x), floori(c.y), floori(c.z)))


func _edicoes_do_bloco(id: Vector4i) -> Dictionary:
	return _edicoes.get(_dono_do_bloco(id), {})


## Densidade do jeito antigo, para quem só quer saber "chão ou ar" num ponto:
## 1 maciço, -1 ar.
func densidade(p: Vector3) -> float:
	return 1.0 if macico(id_de(p)) else -1.0


## De que material é o bloco (o que sai ao cavar).
func material_do_bloco(id: Vector4i) -> Mat:
	var posto := int(_edicoes_do_bloco(id).get(id, 0))
	if posto >= 2:
		return posto - 2 as Mat
	var col := _coluna_de(id, _colunas)
	return _material(centro(id), col[4], col[0], _bioma_de(col), false)


func material_em(p: Vector3) -> Mat:
	return material_do_bloco(id_de(p))


# --- cavar -------------------------------------------------------------------

## Qual bloco o golpe pega: o maciço onde bateu (um tiquinho para dentro).
## NENHUM se não achar.
func bloco_na_mira(ponto: Vector3, normal: Vector3) -> Vector4i:
	for fundo in [0.12, 0.3]:
		var id := id_de(ponto - normal * fundo)
		if macico(id):
			return id
	return NENHUM


## Onde vai um bloco posto mirando num ponto de uma face: o ar logo na
## frente dela. NENHUM se ali não é ar.
func bloco_para_por(ponto: Vector3, normal: Vector3) -> Vector4i:
	var id := id_de(ponto + normal * 0.2)
	return NENHUM if macico(id) else id


## Põe um bloco do material. Devolve true se pôs.
func por_bloco(id: Vector4i, m: Mat) -> bool:
	if macico(id):
		return false
	_mexer(id, 2 + m)
	return true


## Tira um bloco (vira ar). Devolve o material que saiu, ou -1.
func cavar_bloco(id: Vector4i) -> int:
	if not macico(id):
		return -1
	# o fundo do mundo de blocos: daqui para baixo não cava (não tem o que desenhar)
	var col := _coluna_de(id, _colunas)
	if float(col[0]) - (id.w + 0.5) * LADO > FUNDO - 2.0:
		return -1
	var m := material_do_bloco(id)
	_mexer(id, 0)
	return m


## Troca o material de um bloco maciço (a enxada ara a terra: vira ARADO).
func trocar_bloco(id: Vector4i, m: Mat) -> bool:
	if not macico(id):
		return false
	_mexer(id, 2 + m)
	return true


## Põe ou tira um bloco e refaz o que enxerga ele.
func _mexer(id: Vector4i, valor: int) -> void:
	_mexer_varios([id], valor)


## Põe vários blocos de uma vez (modo construção): só os que são ar. Cada
## pedaço é refeito uma vez só. Devolve quantos pôs.
func por_blocos(ids: Array, m: Mat) -> int:
	var postos: Array = []
	for id: Vector4i in ids:
		if not macico(id):
			postos.append(id)
	if not postos.is_empty():
		_mexer_varios(postos, 2 + m)
	return postos.size()


func _mexer_varios(ids: Array, valor: int) -> void:
	# na hora (nesta linha): os pedaços de trabalho que encostam nos blocos (as
	# faces deles e das vizinhas); na fila, os que só mudam a luz do céu (até
	# 4 blocos de lado)
	var ja := {}
	var depois := {}
	var centros: Array[Vector3] = []
	for id: Vector4i in ids:
		var dono := _dono_do_bloco(id)
		if not _edicoes.has(dono):
			_edicoes[dono] = {}
		_edicoes[dono][id] = valor
		var c := centro(id)
		centros.append(c)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var p := c + Vector3(dx, dy, dz) * LADO * 1.6
					ja[_dono(Vector3i(floori(p.x), floori(p.y), floori(p.z)))] = true
					var q := c + Vector3(dx, dy, dz) * LADO * 4.5
					depois[_dono(Vector3i(floori(q.x), floori(q.y), floori(q.z)))] = true
		_pedacos_cavados[Subsolo.chave_fina(c.normalized())] = true
	for b: Vector3i in depois:
		if not ja.has(b) and (_blocos.has(b) or _pedidos.has(b)):
			_encomendar(b, true)
	# os pedaços que encostam no bloco são refeitos fora da linha principal,
	# na frente de tudo (sem travar o jogo); o resultado entra assim que sai
	for b: Vector3i in ja:
		if _blocos.has(b) or _pedidos.has(b):
			_encomendar(b, true)
			_fila.erase(b)
			_trava.lock()
			_urgentes.append([b, _edicoes_para(b), _luzes_para(b), int(_versao.get(b, 0))])
			_trabalhadores += 1
			_trava.unlock()
			_em_andamento += 1
			WorkerThreadPool.add_task(_trabalhar_urgente)
	# a luz das tochas perto agora passa (ou não) por ali
	for luz: int in _luzes:
		for c in centros:
			if Vector3(_luzes[luz]["centro"]).distance_to(c) < RAIO_DA_LUZ + 2.0:
				_espalhar_luz(luz)
				break
	for id: Vector4i in ids:
		bloco_mudou.emit(id)


## Tira os blocos numa bola (do jeito antigo). Devolve {Mat: blocos}.
func cavar(centro_da_bola: Vector3, raio: float) -> Dictionary:
	var saiu := {}
	var vistos := {}
	var passo := LADO * 0.5
	var n := ceili(raio / passo)
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			for z in range(-n, n + 1):
				var d := Vector3(x, y, z) * passo
				if d.length() > raio:
					continue
				var id := id_de(centro_da_bola + d)
				if vistos.has(id):
					continue
				vistos[id] = true
				var m := cavar_bloco(id)
				if m >= 0:
					saiu[m] = int(saiu.get(m, 0)) + 1
	return saiu


# --- luz das tochas (espalha de bloco em bloco, gravada no chão) ------------

## Como no Minecraft: a luz de uma tocha fincada anda pelo ar (não atravessa
## chão, mas dobra esquinas) e fica gravada nos vértices do chão. Não é uma
## luz do motor: dá para ter muitas sem pesar. A busca é numa grade de 1 m.
const RAIO_DA_LUZ := 22.0
var _luzes := {}  ## id do nó -> {"centro": Vector3i, "niveis": {Vector3i: brilho 0..1}}


func por_luz(no: Node3D) -> void:
	var p := no.global_position
	_luzes[no.get_instance_id()] = {"centro": Vector3i(roundi(p.x), roundi(p.y), roundi(p.z)), "niveis": {}}
	_espalhar_luz(no.get_instance_id())


func tirar_luz(no: Node3D) -> void:
	var id := no.get_instance_id()
	if not _luzes.has(id):
		return
	var centro: Vector3i = _luzes[id]["centro"]
	_luzes.erase(id)
	_refazer_perto(centro)


func _espalhar_luz(id: int) -> void:
	var c: Vector3i = _luzes[id]["centro"]
	# as edições em volta vão copiadas (a outra linha só lê a cópia)
	var edicoes := {}
	var r := ceili(RAIO_DA_LUZ / TAM) + 1
	var d0 := _dono(c)
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var dono := d0 + Vector3i(dx, dy, dz)
				if _edicoes.has(dono):
					edicoes.merge(_edicoes[dono])
	WorkerThreadPool.add_task(func() -> void:
		var niveis := _calcular_luz(c, edicoes)
		_luz_pronta.call_deferred(id, niveis))


func _luz_pronta(id: int, niveis: Dictionary) -> void:
	if not _luzes.has(id):
		return
	_luzes[id]["niveis"] = niveis
	_refazer_perto(_luzes[id]["centro"])


func _refazer_perto(c: Vector3i) -> void:
	# só os pedaços de trabalho que a bola da luz toca
	var r := ceili(RAIO_DA_LUZ / TAM) + 1
	var d0 := _dono(c)
	var cp := Vector3(c)
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var b := d0 + Vector3i(dx, dy, dz)
				if not (_blocos.has(b) or _pedidos.has(b)):
					continue
				var caixa := AABB(Vector3(b * TAM), Vector3.ONE * TAM)
				var perto := cp.clamp(caixa.position, caixa.end)
				if perto.distance_to(cp) < RAIO_DA_LUZ:
					_encomendar(b, true)


## Busca pelo ar a partir da tocha. O brilho cai com a distância em linha reta,
## mas só chega onde dá para ir pelo ar (caminho até 1,4 x o raio).
func _calcular_luz(c: Vector3i, edicoes: Dictionary) -> Dictionary:
	var cols := {}
	var niveis := {}
	var caminho := {c: 0}
	var fila: Array[Vector3i] = [c]
	var lados := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	var limite := int(RAIO_DA_LUZ * 1.4)
	var i := 0
	while i < fila.size():
		var v: Vector3i = fila[i]
		i += 1
		var d := Vector3(v - c).length()
		var brilho := clampf(1.0 - d / RAIO_DA_LUZ, 0.0, 1.0)
		niveis[v] = pow(brilho, 2.4)  # poça de luz: forte perto, cai rápido
		if v != c and _solido(id_de(Vector3(v)), cols, edicoes):
			continue  # chão recebe luz mas não deixa passar
		var passos: int = caminho[v]
		if passos >= limite:
			continue
		for lado: Vector3i in lados:
			var w: Vector3i = v + lado
			if caminho.has(w) or Vector3(w - c).length() > RAIO_DA_LUZ:
				continue
			caminho[w] = passos + 1
			fila.append(w)
	return niveis


## As luzes que alcançam um bloco (para a outra linha só ler).
func _luzes_para(b: Vector3i) -> Array:
	var meio := Vector3(b * TAM) + Vector3.ONE * TAM * 0.5
	var lista := []
	for id: int in _luzes:
		var l: Dictionary = _luzes[id]
		if not (l["niveis"] as Dictionary).is_empty() and Vector3(l["centro"]).distance_to(meio) < RAIO_DA_LUZ + TAM:
			lista.append(l["niveis"])
	return lista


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
	_atualizar_fundos(foco)
	# a fila sai pelo fim: os mais perto do foco por último na lista; o fundo
	# (cavernas) espera o chão de cima
	var f := foco / TAM
	_fila.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return Vector3(a).distance_to(f) + (5.0 if _fundos.has(a) else 0.0) > Vector3(b).distance_to(f) + (5.0 if _fundos.has(b) else 0.0))
	_limpar_blocos()


## O fundo perto do jogador: os pedaços de trabalho abaixo do chão raso, até
## RAIO_FUNDO dele (refeito quando ele anda uns metros).
func _atualizar_fundos(foco: Vector3) -> void:
	# só depois que o chão de cima de todos os pedaços ficou pronto
	if _voxelados.is_empty():
		return
	for chave: String in _voxelados:
		if not _voxelados[chave]["pronto"]:
			return
	if foco.distance_to(_foco_do_fundo) < 6.0:
		for b: Vector3i in _fundos:
			if not _blocos.has(b) and not _pedidos.has(b):
				_encomendar(b, false)
		return
	_foco_do_fundo = foco
	var novos := {}
	var c := _dono(Vector3i(floori(foco.x), floori(foco.y), floori(foco.z)))
	var r := ceili(RAIO_FUNDO / TAM) + 1
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var b := c + Vector3i(dx, dy, dz)
				var meio := (Vector3(b) + Vector3.ONE * 0.5) * TAM
				var longe := meio.distance_to(foco)
				if longe > RAIO_FUNDO + TAM * 0.87 and not (_fundos.has(b) and longe < RAIO_FUNDO + TAM * 2.0):
					continue
				var alt := gerador.altitude(meio.normalized())
				var fundo := gerador.raio + alt - meio.length()
				if fundo < RASO - TAM * 0.5 or fundo > FUNDO + TAM:
					continue
				novos[b] = true
	_fundos = novos
	for b: Vector3i in _fundos:
		if not _blocos.has(b) and not _pedidos.has(b):
			_encomendar(b, false)


## Tem chão de blocos montado em volta do ponto? (a superfície do pedaço
## dele, ou o pedaço de trabalho do fundo onde ele está)
func tem_chao_em(p: Vector3) -> bool:
	if voxelado(Subsolo.chave_fina(p.normalized())):
		return true
	return _blocos.has(_dono(Vector3i(floori(p.x), floori(p.y), floori(p.z))))


## Quanto do chão em volta já está montado, para a tela de carregamento:
## [chão de cima prontos, total, fundo pronto, total]. O fundo só começa
## depois de todo o chão de cima (total 0 até lá).
func carga() -> Array:
	var raso := 0
	for chave: String in _voxelados:
		if _voxelados[chave]["pronto"]:
			raso += 1
	var fundo := 0
	for b: Vector3i in _fundos:
		if _blocos.has(b) and not _pedidos.has(b):
			fundo += 1
	return [raso, _voxelados.size(), fundo, _fundos.size()]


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
		for r in [gerador.raio + baixo - RASO, gerador.raio + alto + ACIMA]:
			var ponto: Vector3 = d * r
			if primeiro:
				caixa = AABB(ponto, Vector3.ZERO)
				primeiro = false
			else:
				caixa = caixa.expand(ponto)
	var de := _dono(Vector3i(floori(caixa.position.x), floori(caixa.position.y), floori(caixa.position.z)))
	var ate := _dono(Vector3i(floori(caixa.end.x), floori(caixa.end.y), floori(caixa.end.z)))
	var lista: Array[Vector3i] = []
	var r_min := gerador.raio + baixo - RASO - TAM * 0.87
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
	var usados := _fundos.duplicate()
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


func _encomendar(b: Vector3i, urgente: bool) -> void:
	_pedidos[b] = true
	_versao[b] = int(_versao.get(b, 0)) + 1  # a conta que já estiver na fila fica velha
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
			novos.append([b, _edicoes_para(b), _luzes_para(b), int(_versao.get(b, 0))])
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
	# os urgentes (bloco mexido) entram todos, sem esperar a vez
	_trava.lock()
	var urgentes := _resultados_urgentes.duplicate()
	_resultados_urgentes.clear()
	_trava.unlock()
	for r: Array in urgentes:
		_em_andamento -= 1
		if int(r[2]) == int(_versao.get(r[0], 0)):
			_aplicar(r[0], r[1])
	# blocos vazios (todo ar ou todo maciço) entram de graça; os com malha, poucos por quadro
	var com_malha := 0
	while com_malha < BLOCOS_POR_QUADRO:
		_trava.lock()
		var r: Variant = _resultados.pop_front() if not _resultados.is_empty() else null
		_trava.unlock()
		if r == null:
			break
		_em_andamento -= 1
		if int(r[2]) != int(_versao.get(r[0], 0)):
			continue  # conta velha: já tem outra mais nova (o bloco foi mexido)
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
				if _vivas.has(vizinho):
					lista.merge(_vivas[vizinho])
	return lista


## As colunas cuja água passou a ser a da AguaViva: o chão para de desenhar
## a água natural delas (refaz os pedaços).
func marcar_colunas_vivas(cols: Array[Vector3i]) -> void:
	var refazer := {}
	for col in cols:
		var id := Vector4i(col.x, col.y, col.z, 0)
		var w := float(_coluna_de(id, _colunas)[5])
		if w == -INF:
			continue
		var p := _dir(col.x, col.y + 0.5, col.z + 0.5) * (gerador.raio + w)
		var dono := _dono(Vector3i(floori(p.x), floori(p.y), floori(p.z)))
		if not _vivas.has(dono):
			_vivas[dono] = {}
		_vivas[dono][Vector4i(col.x, col.y, col.z, MARCA_AGUA)] = -1
		refazer[dono] = true
	for b: Vector3i in refazer:
		if _blocos.has(b) or _pedidos.has(b):
			_encomendar(b, true)


## A direção de um canto de coluna (precisão dupla, devolvida em Vector3).
func direcao_do_canto(f: int, ci: int, cj: int) -> Vector3:
	var d := _dir_dupla(f, ci, cj)
	return Vector3(d[0], d[1], d[2])


## Saindo do jogo: as linhas de trabalho param e a gente espera elas.
var _saindo := false

func _exit_tree() -> void:
	_saindo = true
	var limite := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < limite:
		_trava.lock()
		var rodando := _trabalhadores
		_trava.unlock()
		if rodando <= 0:
			break
		OS.delay_msec(10)


## Uma conta urgente (bloco posto ou tirado): roda já, fora da fila.
func _trabalhar_urgente() -> void:
	_trava.lock()
	var item: Variant = _urgentes.pop_back() if not _urgentes.is_empty() and not _saindo else null
	_trava.unlock()
	if item != null:
		var dados := _calcular(item[0], item[1], item[2])
		_trava.lock()
		_resultados_urgentes.append([item[0], dados, item[3]])
		_trava.unlock()
	_trava.lock()
	_trabalhadores -= 1
	_trava.unlock()


## Uma linha de trabalho: vai pegando blocos da fila até ela acabar.
func _trabalhar() -> void:
	while true:
		_trava.lock()
		var item: Variant = _a_fazer.pop_back() if not _a_fazer.is_empty() and not _saindo else null
		if item == null:
			_trabalhadores -= 1
			_trava.unlock()
			return
		_trava.unlock()
		var dados := _calcular(item[0], item[1], item[2])
		_trava.lock()
		_resultados.append([item[0], dados, item[3]])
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
		var relevo := gerador.relevo_e_agua(canto.normalized())
		var alt := relevo.x
		amin = minf(amin, alt)
		amax = maxf(amax, maxf(alt, relevo.y))  # a superfície da água também conta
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


# --- a malha de um pedaço de trabalho -----------------------------------------

## Tem caverna dentro do pedaço de trabalho? (olha numa grade grossa)
func _tem_caverna(b: Vector3i) -> bool:
	var origem := Vector3(b * TAM)
	var passo := TAM / 4.0
	var r := gerador.raio
	for z in 5:
		for y in 5:
			for x in 5:
				var p := origem + Vector3(x, y, z) * passo
				var alt := gerador.altitude(p.normalized())
				if alt < 3.0:
					continue
				var fundo := r + alt - p.length()
				if fundo > FUNDO or fundo < -1.0:
					continue
				var topo := 0.0 if _entradas.get_noise_3dv(p.normalized() * r) > 0.58 else 4.0
				if fundo < topo - 2.5:
					continue
				if _caverna(p, maxf(fundo, topo), topo) < passo * 0.9:
					return true
	return false


## A conta de um pedaço de trabalho: as faces de bloco que dão para o ar,
## separadas por pedaço fino do chão. Roda fora da linha principal.
func _calcular(b: Vector3i, edicoes: Dictionary, luzes: Array) -> Dictionary:
	if edicoes.is_empty() and _bloco_uniforme(b):
		return {"grupos": {}}
	var cols := {}
	var macicos := {}  # bloco -> bool (cache)
	var ceus := {}  # bloco de ar -> luz do céu (cache)
	var topos := {}  # coluna -> camada do bloco maciço mais alto
	var dirs := {}  # canto de coluna -> direção
	var grupos := {}
	var aguas := {}  ## chave fina -> [pontos, cores] da superfície da água
	var tem_caverna := _tem_caverna(b)
	# colunas que têm algo mexido (podem ter bloco acima do relevo)
	var editadas := {}
	var k_editado := {}
	var vivas := {}  # colunas com água viva (não desenha a água natural)
	for id: Vector4i in edicoes:
		var chave := Vector3i(id.x, id.y, id.z)
		if id.w == MARCA_AGUA:
			vivas[chave] = true
			continue
		editadas[chave] = true
		k_editado[chave] = maxi(int(k_editado.get(chave, -100000)), id.w)
		# as colunas do lado também: num buraco fundo, as paredes dele ficam
		# abaixo do "tudo maciço" delas e não seriam desenhadas (o jogador via
		# o vazio e parecia cair no nada)
		for lado in 4:
			var viz := vizinho(id, LADOS[lado])
			var chave_viz := Vector3i(viz.x, viz.y, viz.z)
			editadas[chave_viz] = true
			if not k_editado.has(chave_viz):
				k_editado[chave_viz] = -100000
	# faces do cubo que o pedaço de trabalho toca, e as colunas de cada uma
	var origem := Vector3(b * TAM)
	var meio := origem + Vector3.ONE * TAM * 0.5
	var r_meio := meio.length()
	var kmin := floori((r_meio - TAM * 0.87 - gerador.raio) / LADO)
	var kmax := floori((r_meio + TAM * 0.87 - gerador.raio) / LADO)
	var faces := {}
	for c in 9:
		var canto := meio if c == 8 else origem + Vector3((c & 1) * TAM, ((c >> 1) & 1) * TAM, ((c >> 2) & 1) * TAM)
		faces[Subsolo.face_de(canto.normalized())] = true
	for f: int in faces:
		var e: Array = Pedaco.FACES[f]
		var imin := N
		var imax := -1
		var jmin := N
		var jmax := -1
		for c in 8:
			var canto := origem + Vector3((c & 1) * TAM, ((c >> 1) & 1) * TAM, ((c >> 2) & 1) * TAM)
			var dn := canto.dot(e[0])
			if dn <= 0.0:
				continue
			var ia := floori((atan(canto.dot(e[1]) / dn) * 4.0 / PI + 1.0) * 0.5 * N)
			var ja := floori((atan(canto.dot(e[2]) / dn) * 4.0 / PI + 1.0) * 0.5 * N)
			imin = mini(imin, ia)
			imax = maxi(imax, ia)
			jmin = mini(jmin, ja)
			jmax = maxi(jmax, ja)
		imin = maxi(imin - 1, 0)
		jmin = maxi(jmin - 1, 0)
		imax = mini(imax + 1, N - 1)
		jmax = mini(jmax + 1, N - 1)
		for j in range(jmin, jmax + 1):
			for i in range(imin, imax + 1):
				var id0 := Vector4i(f, i, j, 0)
				var col := _coluna_de(id0, cols)
				var ktop: int = col[3]
				var alt: float = col[0]
				var chave := Vector3i(f, i, j)
				var k_alto := mini(kmax, ktop)
				if editadas.has(chave):
					k_alto = mini(kmax, maxi(ktop, int(k_editado[chave])))
				var d: Vector3 = col[4]
				# perto da superfície: abaixo do topo mais baixo dos vizinhos é
				# tudo maciço por dentro (sem contar caverna)
				var menor := ktop
				for s in 4:
					menor = mini(menor, int(_coluna_de(vizinho(id0, LADOS[s]), cols)[3]))
				var k_sup := maxi(kmin, mini(menor + 1, ktop))
				var camadas: Array[int] = []
				if editadas.has(chave):
					for k in range(maxi(kmin, floori((alt - FUNDO) / LADO) - 1), k_alto + 1):
						camadas.append(k)
				else:
					if tem_caverna and alt >= 3.0:
						# mais fundo: de 2 em 2 m, pula o que está longe de qualquer
						# caverna (maciço por dentro, nada a mostrar)
						var k := maxi(kmin, floori((alt - FUNDO) / LADO) - 1)
						var k_ate := mini(k_sup - 1, k_alto)
						while k <= k_ate:
							var k2 := mini(k + int(2.0 / LADO), k_ate)
							var v1 := _caverna_bruta(d * (gerador.raio + (k + 0.5) * LADO), cols)
							var v2 := _caverna_bruta(d * (gerador.raio + (k2 + 0.5) * LADO), cols)
							if v1 < 4.5 or v2 < 4.5:
								for kk in range(k, k2 + 1):
									camadas.append(kk)
							k = k2 + 1
					for k in range(k_sup, k_alto + 1):
						camadas.append(k)
				for k in camadas:
					var c := d * (gerador.raio + (k + 0.5) * LADO)
					if Vector3i(floori(c.x / TAM), floori(c.y / TAM), floori(c.z / TAM)) != b:
						continue
					var id := Vector4i(f, i, j, k)
					if not _m(id, cols, edicoes, macicos):
						continue
					_faces_do_bloco(id, c, col, cols, edicoes, macicos, ceus, topos, dirs, luzes, grupos, b * TAM)
				# a água desta coluna (se a superfície dela cai neste pedaço)
				var w: float = col[5]
				if w > -INF and not vivas.has(chave):
					var sup := d * (gerador.raio + w)
					if Vector3i(floori(sup.x / TAM), floori(sup.y / TAM), floori(sup.z / TAM)) == b:
						_agua_da_coluna(id0, col, cols, dirs, aguas, b * TAM)
	# para as malhas: listas viram arrays compactos
	for chave: String in grupos:
		var g: Array = grupos[chave]
		grupos[chave] = [PackedVector3Array(g[0]), PackedVector3Array(g[1]), PackedColorArray(g[2]),
			PackedVector2Array(g[3]), PackedVector2Array(g[4]), PackedFloat32Array(g[5]), PackedFloat32Array(g[6])]
	for chave: String in aguas:
		aguas[chave] = [PackedVector3Array(aguas[chave][0]), PackedColorArray(aguas[chave][1])]
	return {"grupos": grupos, "aguas": aguas}


# --- água (superfície low poly) ----------------------------------------------

static var MATERIAL_DA_AGUA: ShaderMaterial = _material_da_agua()


static func _material_da_agua() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/agua_lowpoly.gdshader")
	return m


const AGUA_FUNDA := Color("1b3f63")
const AGUA_RASA := Color("2f7a8a")
const AGUA_DA_NASCENTE := Color("12284d")  ## perto da nascente, mais azul escuro
const PERTO_DA_NASCENTE := 160.0


## A superfície da água de uma coluna: dois triângulos com os cantos na média
## do nível das colunas molhadas em volta (a água fica lisa entre elas e
## facetada), e uma cortina para baixo onde a vizinha está bem mais baixa
## (cachoeira, degrau do rio).
func _agua_da_coluna(id0: Vector4i, col: Array, cols: Dictionary, dirs: Dictionary, aguas: Dictionary, origem: Vector3i) -> void:
	var w: float = col[5]
	var d: Vector3 = col[4]
	# o nível das 8 vizinhas (para os cantos e as cortinas)
	var niveis := {}
	for di in [-1, 0, 1]:
		for dj in [-1, 0, 1]:
			if di == 0 and dj == 0:
				continue
			var viz := vizinho(id0, Vector4i(0, di, dj, 0))
			niveis[Vector2i(di, dj)] = float(_coluna_de(viz, cols)[5])
	var cantos: Array[Vector3] = []
	var raio := gerador.raio
	for c in 4:
		var ci := c & 1
		var cj := (c >> 1) & 1
		var soma := w
		var quantos := 1.0
		for dx in [ci - 1, ci]:
			for dy in [cj - 1, cj]:
				if dx == 0 and dy == 0:
					continue
				var n: float = niveis[Vector2i(dx, dy)]
				if n > -INF and absf(n - w) < 0.8:
					soma += n
					quantos += 1.0
		var chave_canto := Vector3i(id0.x, id0.y + ci, id0.z + cj)
		var dc: Array
		if dirs.has(chave_canto):
			dc = dirs[chave_canto]
		else:
			dc = _dir_dupla(id0.x, id0.y + ci, id0.z + cj)
			dirs[chave_canto] = dc
		# em precisão dupla e perto da origem do pedaço (como o chão)
		var r: float = raio + soma / quantos
		cantos.append(Vector3(float(dc[0]) * r - origem.x, float(dc[1]) * r - origem.y, float(dc[2]) * r - origem.z))
	var fundura := w - float(col[0])
	var cor := AGUA_RASA.lerp(AGUA_FUNDA, clampf(fundura / 4.0, 0.0, 1.0))
	if w > 0.5 and gerador.rios.distancia_da_nascente(d * raio) < PERTO_DA_NASCENTE:
		cor = cor.lerp(AGUA_DA_NASCENTE, 0.75)
	var h := fposmod(sin(d.x * 12989.8 + d.y * 78233.0 + d.z * 37719.0) * 43758.5453, 1.0)
	var linear := (cor * (0.94 + 0.12 * h)).srgb_to_linear()
	linear.a = 0.0  # alfa = espuma
	var chave := Subsolo.chave_fina(d)
	if not aguas.has(chave):
		aguas[chave] = [[], []]
	var g: Array = aguas[chave]
	var tri := [0, 1, 3, 0, 3, 2] if (id0.y + id0.z) % 2 == 0 else [0, 1, 2, 1, 3, 2]
	for k: int in tri:
		g[0].append(cantos[k])
		g[1].append(linear)
	# cortinas: onde a vizinha de lado está bem mais baixa (ou é seca e o
	# chão dela fica abaixo da água: a beira da cachoeira)
	var espuma := Color(0.85, 0.9, 0.95).srgb_to_linear()
	espuma.a = 1.0
	for lado in [[Vector2i(1, 0), 1, 3], [Vector2i(-1, 0), 0, 2], [Vector2i(0, 1), 2, 3], [Vector2i(0, -1), 0, 1]]:
		var n: float = niveis[lado[0]]
		var viz_col := _coluna_de(vizinho(id0, Vector4i(0, (lado[0] as Vector2i).x, (lado[0] as Vector2i).y, 0)), cols)
		var baixo := n if n > -INF else float(viz_col[0])
		if w - baixo < 0.8:
			continue
		var a: Vector3 = cantos[lado[1]]
		var b: Vector3 = cantos[lado[2]]
		var da := (a + Vector3(origem)).normalized()
		var db := (b + Vector3(origem)).normalized()
		var a2 := da * (raio + baixo) - Vector3(origem)
		var b2 := db * (raio + baixo) - Vector3(origem)
		for v in [a, b, a2, b, b2, a2]:
			g[0].append(v)
			g[1].append(espuma)


func _m(id: Vector4i, cols: Dictionary, edicoes: Dictionary, macicos: Dictionary) -> bool:
	if macicos.has(id):
		return macicos[id]
	var sim := _solido(id, cols, edicoes)
	macicos[id] = sim
	return sim


## As faces de um bloco maciço que dão para o ar.
func _faces_do_bloco(id: Vector4i, c: Vector3, col: Array, cols: Dictionary, edicoes: Dictionary, macicos: Dictionary, ceus: Dictionary, topos: Dictionary, dirs: Dictionary, luzes: Array, grupos: Dictionary, origem: Vector3i) -> void:
	# primeiro: alguma face dá para o ar? (quase todo bloco de dentro não tem)
	var abertas: Array[int] = []
	var foras: Array[Vector4i] = []
	for s in 6:
		var fora := vizinho(id, LADOS[s])
		if not _m(fora, cols, edicoes, macicos):
			abertas.append(s)
			foras.append(fora)
	if abertas.is_empty():
		return
	var alt: float = col[0]
	var direcao: Vector3 = col[4]
	var fundo := alt - (id.w + 0.5) * LADO
	var em_cima_ar := 4 in abertas
	# bloco de grama: o de cima do chão natural (o topo é da cor do bioma e
	# os lados têm uma franja dela por cima da terra)
	var grama := em_cima_ar and fundo < 1.3 and not edicoes.has(id)
	var bioma := _bioma_de(col)
	var posto := int(edicoes.get(id, 0))
	var m_lado := (posto - 2 as Mat) if posto >= 2 else _material(c, direcao, alt, bioma, false)
	var cor_lado: Color = CORES_MAT.get(m_lado, CORES_MAT[Mat.TERRA])
	var cor_bioma: Color = Pedaco.PALETA[Pedaco.MATERIAL_DO_BIOMA[bioma]]
	var h := fposmod(sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453, 1.0)
	var tom := 0.88 + 0.2 * h
	# grupo: o pedaço fino do bloco (e os vizinhos a até 1,5 m, para não abrir
	# fresta na borda); os fundos ficam no grupo sempre visível
	var chaves: Dictionary
	if fundo > FUNDO_SEMPRE:
		chaves = {SEMPRE: true}
	elif col.size() > 6:
		chaves = col[6]
	else:
		chaves = {}
		chaves[Subsolo.chave_fina(direcao)] = true
		var base := Planeta.base_local(direcao)
		for desvio in [base.x, -base.x, base.z, -base.z]:
			chaves[Subsolo.chave_fina((c + desvio * 1.5).normalized())] = true
		col.append(chaves)
	for qual in abertas.size():
		var s := abertas[qual]
		var fora := foras[qual]
		var cor: Color
		var franja := Color(0, 0, 0, 0)
		if grama and s == 4:
			cor = cor_bioma
		elif grama and s < 4:
			cor = cor_lado
			franja = cor_bioma * tom
			franja = franja.srgb_to_linear()
			franja.a = 1.0
		else:
			cor = cor_lado
		cor = (cor * tom).srgb_to_linear()
		# luz que chega na face: a do bloco de ar na frente dela
		var ceu := _ceu(fora, cols, edicoes, macicos, ceus, topos)
		var tocha := 0.0
		if not luzes.is_empty():
			var cf := centro(fora)
			var lp := Vector3i(roundi(cf.x), roundi(cf.y), roundi(cf.z))
			for niveis: Dictionary in luzes:
				tocha = maxf(tocha, float(niveis.get(lp, 0.0)))
		# bordas da face: só onde a face não continua no bloco do lado (quina
		# de degrau, beira de buraco); no chão plano os blocos emendam lisos
		var bordas := [0.0, 0.0, 0.0, 0.0]  # u=0, u=1, v=0, v=1
		var n_livre := 0
		for eixo in 3:
			if eixo == s / 2:
				continue
			for lado in 2:
				var sinal := 1 if lado == 1 else -1
				var t := Vector4i(0, sinal if eixo == 0 else 0, sinal if eixo == 1 else 0, sinal if eixo == 2 else 0)
				var ao_lado := vizinho(id, t)
				var continua := _m(ao_lado, cols, edicoes, macicos) and not _m(vizinho(ao_lado, LADOS[s]), cols, edicoes, macicos)
				bordas[n_livre * 2 + lado] = 0.0 if continua else 1.0
			n_livre += 1
		# os 4 cantos, com o cantinho escuro (oclusão) de cada um
		var lista: Array = CANTOS_DA_FACE[s]
		var uvs: Vector2i = UV_DA_FACE[s]
		var pts: Array[Vector3] = []
		var aos: Array[float] = []
		var uv: Array[Vector2] = []
		for canto: Vector3i in lista:
			var chave_d := Vector3i(id.x, id.y + canto.x, id.z + canto.y)
			var d: Array
			if dirs.has(chave_d):
				d = dirs[chave_d]
			else:
				d = _dir_dupla(id.x, id.y + canto.x, id.z + canto.y)
				dirs[chave_d] = d
			# conta em precisão dupla e guarda perto da origem do pedaço de
			# trabalho: a 5 km do centro, em precisão simples, as faces
			# vizinhas ficariam com degraus de meio milímetro e o corpo enrosca
			var r: float = gerador.raio + (id.w + canto.z) * LADO
			pts.append(Vector3(float(d[0]) * r - origem.x, float(d[1]) * r - origem.y, float(d[2]) * r - origem.z))
			uv.append(Vector2(canto[uvs.x], canto[uvs.y]))
			# os dois eixos da face e para que lado o canto fica em cada um
			var t1 := Vector4i(0, 0, 0, 0)
			var t2 := Vector4i(0, 0, 0, 0)
			var eixo_livre := 0
			for eixo in 3:
				if eixo == s / 2:
					continue
				var sinal := 1 if canto[eixo] == 1 else -1
				var t := Vector4i(0, sinal if eixo == 0 else 0, sinal if eixo == 1 else 0, sinal if eixo == 2 else 0)
				if eixo_livre == 0:
					t1 = t
				else:
					t2 = t
				eixo_livre += 1
			var o := LADOS[s] as Vector4i
			var lado1 := _m(vizinho(id, o + t1), cols, edicoes, macicos)
			var lado2 := _m(vizinho(id, o + t2), cols, edicoes, macicos)
			var quina := _m(vizinho(id, o + t1 + t2), cols, edicoes, macicos)
			var ao := 0.0 if (lado1 and lado2) else (3.0 - float(int(lado1) + int(lado2) + int(quina))) / 3.0
			aos.append(ao)
		# sentido: o Godot vê a frente no sentido horário; a conta
		# (b-a)x(c-a) tem que apontar para dentro do bloco
		var para_fora := centro(fora) - c
		var n := (pts[1] - pts[0]).cross(pts[2] - pts[0])
		var ordem := [0, 1, 2, 3]
		if n.dot(para_fora) > 0.0:
			ordem = [0, 3, 2, 1]
		# a diagonal do quadrado vai pelo lado que deixa a sombra certa
		var tri := [ordem[0], ordem[1], ordem[2], ordem[0], ordem[2], ordem[3]]
		if aos[ordem[0]] + aos[ordem[2]] < aos[ordem[1]] + aos[ordem[3]]:
			tri = [ordem[1], ordem[2], ordem[3], ordem[1], ordem[3], ordem[0]]
		var normal := para_fora.normalized()
		for chave: String in chaves:
			if not grupos.has(chave):
				grupos[chave] = [[], [], [], [], [], [], []]  # listas comuns (as "Packed" seriam copiadas a cada append)
			var g: Array = grupos[chave]
			for k: int in tri:
				(g[0] as Array).append(pts[k])
				(g[1] as Array).append(normal)
				var cv := cor
				cv.a = aos[k]
				(g[2] as Array).append(cv)
				(g[3] as Array).append(uv[k])
				(g[4] as Array).append(Vector2(ceu, tocha))
				(g[5] as Array).append_array([franja.r, franja.g, franja.b, 1.0 if franja.a > 0.5 else 0.0])
				(g[6] as Array).append_array(bordas)


## Quanto do céu um bloco de ar vê (0 a 1): 1 se a coluna dele está aberta
## acima; perto de uma coluna aberta (boca de caverna, buraco), um pouco.
func _ceu(id: Vector4i, cols: Dictionary, edicoes: Dictionary, macicos: Dictionary, ceus: Dictionary, topos: Dictionary) -> float:
	if ceus.has(id):
		return ceus[id]
	var v := 0.0
	if _aberto(id, cols, edicoes, macicos, topos):
		v = 1.0
	else:
		var col := _coluna_de(id, cols)
		var fundo: float = float(col[0]) - (id.w + 0.5) * LADO
		if fundo < 8.0:
			for r in range(1, 5):
				var achou := false
				for di in range(-r, r + 1):
					for dj in range(-r, r + 1):
						if maxi(absi(di), absi(dj)) != r:
							continue
						if _aberto(vizinho(id, Vector4i(0, di, dj, 0)), cols, edicoes, macicos, topos):
							achou = true
							break
					if achou:
						break
				if achou:
					v = 1.0 - r / 5.0
					break
	ceus[id] = v
	return v


## O bloco vê o céu subindo em linha reta? (está acima do maciço mais alto da coluna)
func _aberto(id: Vector4i, cols: Dictionary, edicoes: Dictionary, macicos: Dictionary, topos: Dictionary) -> bool:
	if _m(id, cols, edicoes, macicos):
		return false
	var chave := Vector3i(id.x, id.y, id.z)
	if not topos.has(chave):
		var col := _coluna_de(id, cols)
		var k := int(col[3]) + 8
		var fim := k - 200
		while k > fim and not _m(Vector4i(id.x, id.y, id.z, k), cols, edicoes, macicos):
			k -= 1
		topos[chave] = k
	return id.w > int(topos[chave])


func _aplicar(b: Vector3i, dados: Dictionary) -> void:
	if not _pedidos.has(b):
		return  # não é mais preciso
	_pedidos.erase(b)
	if _blocos.has(b):
		(_blocos[b]["no"] as Node).queue_free()
	var no := Node3D.new()
	no.name = "Bloco_%d_%d_%d" % [b.x, b.y, b.z]
	no.position = Vector3(b * TAM)  # a malha vem perto dessa origem (ver _faces_do_bloco)
	add_child(no)
	var grupos := {}
	for chave: String in dados["grupos"]:
		var g: Array = dados["grupos"][chave]
		var matriz := []
		matriz.resize(Mesh.ARRAY_MAX)
		matriz[Mesh.ARRAY_VERTEX] = g[0]
		matriz[Mesh.ARRAY_NORMAL] = g[1]
		matriz[Mesh.ARRAY_COLOR] = g[2]
		matriz[Mesh.ARRAY_TEX_UV] = g[3]
		matriz[Mesh.ARRAY_TEX_UV2] = g[4]
		matriz[Mesh.ARRAY_CUSTOM0] = g[5]
		matriz[Mesh.ARRAY_CUSTOM1] = g[6]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matriz, [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		malha.surface_set_material(0, material)
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		mi.layers = FonteDeLuz.CAMADA_DO_CHAO  # só nessa camada: a luz pequena das tochas fincadas não pega
		# sombra dos dois lados: com um lado só, o sol baixo vazava pelas
		# emendas entre os blocos e riscava a sombra de quadradinhos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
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
	# a água vai junto do chão do mesmo pedaço fino (aparece e some com ele)
	var aguas: Dictionary = dados.get("aguas", {})
	for chave: String in aguas:
		var g: Array = aguas[chave]
		if (g[0] as PackedVector3Array).is_empty():
			continue
		if not grupos.has(chave):
			var vazio := MeshInstance3D.new()
			no.add_child(vazio)
			grupos[chave] = vazio
			_ligar(vazio, voxelado(chave))
		var matriz := []
		matriz.resize(Mesh.ARRAY_MAX)
		matriz[Mesh.ARRAY_VERTEX] = g[0]
		matriz[Mesh.ARRAY_COLOR] = g[1]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matriz)
		malha.surface_set_material(0, MATERIAL_DA_AGUA)
		var agua := MeshInstance3D.new()
		agua.name = "Agua"
		agua.mesh = malha
		agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(grupos[chave] as MeshInstance3D).add_child(agua)
	_blocos[b] = {"no": no, "grupos": grupos}


# --- salvamento --------------------------------------------------------------

func para_salvar() -> Array:
	var lista := []
	for dono: Vector3i in _edicoes:
		for id: Vector4i in _edicoes[dono]:
			lista.append([id.x, id.y, id.z, id.w, int(_edicoes[dono][id])])
	return lista


func carregar(lista: Array) -> void:
	for item: Array in lista:
		if item.size() != 5:
			continue  # do chão antigo (suave): não vale para blocos
		var id := Vector4i(int(item[0]), int(item[1]), int(item[2]), int(item[3]))
		var dono := _dono_do_bloco(id)
		if not _edicoes.has(dono):
			_edicoes[dono] = {}
		_edicoes[dono][id] = int(item[4])
		_pedacos_cavados[Subsolo.chave_fina(centro(id).normalized())] = true


# --- relevo, cavernas e materiais --------------------------------------------

static func _ruido(semente: int, desvio: int, frequencia: float) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = hash(Vector2i(semente, desvio))
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = frequencia
	r.fractal_type = FastNoiseLite.FRACTAL_NONE
	return r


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


func _material(p: Vector3, direcao: Vector3, alt: float, bioma: int, de_cima: bool) -> Mat:
	var fundo := gerador.raio + alt - p.length()
	var arenoso := bioma in [GeradorDoPlaneta.Bioma.PRAIA, GeradorDoPlaneta.Bioma.DESERTO]
	if fundo < 1.3 and de_cima:
		return Mat.SUPERFICIE
	# sílex: pedrinhas escuras no fundo dos rios (embaixo da água) e no deserto
	if fundo < 4.5 and _silex.get_noise_3dv(p) > LIMIAR_DO_SILEX:
		if bioma == GeradorDoPlaneta.Bioma.DESERTO or gerador.agua_em(direcao) > alt:
			return Mat.SILEX
	if fundo < 3.5:
		if arenoso:
			return Mat.AREIA
		if _argila.get_noise_3dv(p) > 0.45:
			return Mat.ARGILA
		return Mat.TERRA
	# enxofre: amarelo, nas montanhas e em volta da lava
	if fundo > 1.0 and _enxofre.get_noise_3dv(p) > LIMIAR_DO_ENXOFRE:
		if bioma == GeradorDoPlaneta.Bioma.MONTANHA or alt > 80.0 or gerador.perto_de_lava(direcao, 14.0):
			return Mat.ENXOFRE
	if _veios.get_noise_3dv(p) > 0.58:
		return Mat.CARVAO
	if fundo > 5.0 and _ferro.get_noise_3dv(p) > LIMIAR_DO_FERRO:
		return Mat.FERRO
	return Mat.PEDRA


static func _dono(v: Vector3i) -> Vector3i:
	return Vector3i(floori(v.x / float(TAM)), floori(v.y / float(TAM)), floori(v.z / float(TAM)))


