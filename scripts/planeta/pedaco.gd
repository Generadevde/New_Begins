class_name Pedaco
extends Node3D
## Um pedaço (chunk) da superfície do planeta.
##
## O planeta é um cubo inflado em esfera: seis faces, cada uma dividida em
## quatro, e cada quarto em quatro de novo, até o nível mais fino (pedaços de
## uns 61 metros). Cada pedaço sabe a sua face, o seu nível e a sua posição
## na grade daquele nível.
##
## A conta pesada (`calcular`) não mexe em nó nenhum e por isso roda fora da
## linha principal do jogo. Depois `aplicar` só transforma o resultado em malha.

const NIVEL_MAXIMO := 7
const LADO_DA_FACE_RAD := PI / 2.0
const MATERIAIS := 7  # grama, chão de floresta, areia, neve, rocha, grama seca, terra

## Para cada face: a direção para fora e os dois eixos que varrem a face.
const FACES := [
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
]

## Cor de cada material do chão (de dia fica bonito; a noite escurece tudo): grama, chão de floresta,
## areia, neve, rocha, grama seca e terra.
const PALETA := [Color("45603a"), Color("38492c"), Color("b3a27a"), Color("dce1e8"), Color("6c6d71"), Color("858049"), Color("6b533e")]

## Qual material de chão cada bioma usa (índice em MATERIAIS).
const MATERIAL_DO_BIOMA := [2, 2, 0, 1, 0, 5, 2, 3, 4]

var face := 0
var nivel := 0
var ix := 0
var iy := 0
var centro := Vector3.ZERO  ## ponto do meio do pedaço, na superfície
var tamanho := 0.0  ## lado do pedaço em metros
var filhos: Array[Pedaco] = []
var pronto := false  ## já tem malha
var pedido := false  ## a malha já foi encomendada
var ultimo_uso := 0.0
var troncos := PackedVector3Array()  ## posição de cada árvore que bloqueia
var raios_dos_troncos := PackedFloat32Array()
var troncos_id := PackedStringArray()  ## "tipo/indice" de cada tronco, para a chave da árvore
## Plantas que os bichos comem: chave -> [tipo, índice no conjunto, ponto no mundo]
var comiveis := {}
## Coisas que o jogador pega no chão (pedras): chave -> [tipo, indice, ponto]
var pegaveis := {}
## Plantas que quebram com golpe (arbustos): chave -> [tipo, indice, ponto]
var quebraveis := {}
var chave := ""  ## endereço do pedaço: face/ix/iy

var _malha: MeshInstance3D
var _agua: MeshInstance3D  ## lagos e rios de longe (some quando o chão vira bloco)
var _malha_do_chao: ArrayMesh
var _chao_ligado := true
var _colisao: StaticBody3D
var _conjuntos := {}  ## tipo de planta -> MultiMesh
var _lugares := {}  ## tipo de planta -> lugares originais
var _conjuntos_longe := {}  ## tipo de árvore -> MultiMesh da versão de longe


static func criar(a_face: int, o_nivel: int, o_ix: int, o_iy: int, gerador: GeradorDoPlaneta) -> Pedaco:
	var p := Pedaco.new()
	p.face = a_face
	p.nivel = o_nivel
	p.ix = o_ix
	p.iy = o_iy
	p.name = "F%dN%d_%d_%d" % [a_face, o_nivel, o_ix, o_iy]
	var lado := 2.0 / float(1 << o_nivel)
	var direcao := direcao_na_face(a_face, -1.0 + (o_ix + 0.5) * lado, -1.0 + (o_iy + 0.5) * lado)
	p.centro = direcao * (gerador.raio + maxf(gerador.altitude(direcao), 0.0))
	p.tamanho = gerador.raio * LADO_DA_FACE_RAD / float(1 << o_nivel)
	p.position = p.centro
	p.chave = "%d/%d/%d" % [a_face, o_ix, o_iy]
	return p


## Direção (do centro do planeta para fora) do ponto (a, b) da face, com a e b
## de -1 a 1. A tangente deixa os pedaços quase do mesmo tamanho na face inteira.
static func direcao_na_face(a_face: int, a: float, b: float) -> Vector3:
	var eixos: Array = FACES[a_face]
	return (eixos[0] + eixos[1] * tan(a * PI / 4.0) + eixos[2] * tan(b * PI / 4.0)).normalized()


## Quantos quadrados por lado a malha de um pedaço tem: mais fina perto do jogador.
static func quadros_do_nivel(o_nivel: int) -> int:
	return 32 if o_nivel >= NIVEL_MAXIMO - 1 else 16


## Faz toda a conta do pedaço: pontos, normais, materiais e vegetação.
## Pode rodar fora da linha principal: só lê o gerador e devolve dados.
static func calcular(gerador: GeradorDoPlaneta, a_face: int, o_nivel: int, o_ix: int, o_iy: int, o_centro: Vector3) -> Dictionary:
	var inicio := Time.get_ticks_usec()
	var n := quadros_do_nivel(o_nivel)
	var lado := 2.0 / float(1 << o_nivel)
	var a0 := -1.0 + o_ix * lado
	var b0 := -1.0 + o_iy * lado
	var passo := lado / n

	# Grade com uma volta a mais em cada borda, para as normais das beiradas
	# saírem iguais às do pedaço vizinho.
	var m := n + 3
	var direcoes := PackedVector3Array()
	var pontos_largos := PackedVector3Array()
	var altitudes := PackedFloat32Array()
	var aguas := PackedFloat32Array()
	direcoes.resize(m * m)
	pontos_largos.resize(m * m)
	altitudes.resize(m * m)
	aguas.resize(m * m)
	for j in m:
		for i in m:
			var direcao := direcao_na_face(a_face, a0 + (i - 1) * passo, b0 + (j - 1) * passo)
			var relevo := gerador.relevo_e_agua(direcao)
			var alt := relevo.x
			direcoes[j * m + i] = direcao
			altitudes[j * m + i] = alt
			# o mar fica com a esfera do mar; aqui só lagos, rios e riachos
			aguas[j * m + i] = relevo.y if not (alt < 0.0 and relevo.y == 0.0) else -INF
			pontos_largos[j * m + i] = direcao * (gerador.raio + alt)

	var lado_v := n + 1
	var total := lado_v * lado_v
	var saia := 4 * lado_v
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var mats := PackedInt32Array()
	mats.resize(total + saia)
	pontos.resize(total + saia)
	normais.resize(total + saia)
	for j in lado_v:
		for i in lado_v:
			var k := (j + 1) * m + (i + 1)
			var direcao := direcoes[k]
			var alt := altitudes[k]
			var normal := (pontos_largos[k + 1] - pontos_largos[k - 1]).cross(pontos_largos[k + m] - pontos_largos[k - m]).normalized()
			var material: int = MATERIAL_DO_BIOMA[gerador.bioma(alt, gerador.temperatura(direcao, alt), gerador.umidade(direcao))]
			if normal.dot(direcao) < 0.8 and alt > 1.0:
				material = 4  # ladeira muito inclinada vira rocha
			var v := j * lado_v + i
			mats[v] = material
			pontos[v] = pontos_largos[k] - o_centro
			normais[v] = normal

	# Saia: uma aba para baixo em toda a borda. Se o vizinho estiver em outro
	# nível de detalhe, a aba tapa a fresta.
	var descida := gerador.raio * LADO_DA_FACE_RAD / float(1 << o_nivel) * 0.04 + 1.5
	var indices := PackedInt32Array()
	for j in n:
		for i in n:
			var a := j * lado_v + i
			var b := a + 1
			var c := a + lado_v
			var d := c + 1
			indices.append_array([a, c, b, b, c, d])
	var bordas := [[], [], [], []]
	for i in lado_v:
		bordas[0].append(i)  # embaixo
		bordas[1].append(n * lado_v + i)  # em cima
		bordas[2].append(i * lado_v)  # esquerda
		bordas[3].append(i * lado_v + n)  # direita
	var proximo := total
	for borda: Array in bordas:
		for i in lado_v:
			var origem: int = borda[i]
			var direcao := direcoes[(origem / lado_v + 1) * m + (origem % lado_v + 1)]
			pontos[proximo + i] = pontos[origem] - direcao * descida
			normais[proximo + i] = normais[origem]
			mats[proximo + i] = mats[origem]
		for i in n:
			var a: int = borda[i]
			var b: int = borda[i + 1]
			indices.append_array([a, b, proximo + i, b, proximo + i + 1, proximo + i])
		proximo += lado_v

	var facetas := _facetar(pontos, mats, indices, o_centro)
	var resultado := {
		"pontos": facetas[0], "normais": facetas[1], "cores": facetas[2], "plantas": {}, "troncos": PackedVector3Array(), "raios": PackedFloat32Array(), "troncos_id": PackedStringArray(),
	}
	# a água (lagos e rios) de longe: um triângulo onde algum canto é molhado
	var agua_p := PackedVector3Array()
	var agua_c := PackedColorArray()
	var cor_agua := Color("1f4a6e").srgb_to_linear()
	cor_agua.a = 0.0
	for j in n:
		for i in n:
			var ks := [(j + 1) * m + (i + 1), (j + 1) * m + (i + 2), (j + 2) * m + (i + 1), (j + 2) * m + (i + 2)]
			var mais := -INF
			for k: int in ks:
				mais = maxf(mais, aguas[k])
			if mais == -INF:
				continue
			var vs: Array[Vector3] = []
			for k: int in ks:
				var w := aguas[k] if aguas[k] > -INF else mais
				vs.append(direcoes[k] * (gerador.raio + w) - o_centro)
			for v: int in [0, 2, 1, 1, 2, 3]:
				agua_p.append(vs[v])
				agua_c.append(cor_agua)
	resultado["agua"] = [agua_p, agua_c]
	if o_nivel == NIVEL_MAXIMO:
		_plantar(gerador, a_face, o_ix, o_iy, a0, b0, lado, o_centro, resultado)
	resultado["tempo_ms"] = (Time.get_ticks_usec() - inicio) / 1000.0
	return resultado


## Desfaz a malha em triângulos soltos, cada um com a sua normal e a sua cor:
## o chão fica facetado. Onde dois materiais se encontram, cada triângulo
## sorteia (sempre igual) qual deles fica, e a fronteira sai em dente.
static func _facetar(pontos: PackedVector3Array, mats: PackedInt32Array, indices: PackedInt32Array, o_centro: Vector3) -> Array:
	var n := indices.size()
	var fp := PackedVector3Array()
	var fn := PackedVector3Array()
	var fc := PackedColorArray()
	fp.resize(n)
	fn.resize(n)
	fc.resize(n)
	var paleta: Array[Color] = []
	for c: Color in PALETA:
		paleta.append(c.srgb_to_linear())
	for t in range(0, n, 3):
		var ia := indices[t]
		var ib := indices[t + 1]
		var ic := indices[t + 2]
		var a := pontos[ia]
		var b := pontos[ib]
		var c := pontos[ic]
		var normal := (b - a).cross(c - a).normalized()
		var meio := (a + b + c) / 3.0 + o_centro
		if normal.dot(meio) < 0.0:
			normal = -normal
		var h := fposmod(sin(meio.x * 12.9898 + meio.y * 78.233 + meio.z * 37.719) * 43758.5453, 1.0)
		var h2 := fposmod(h * 91.17, 1.0)
		var mat := mats[ia]
		if mats[ib] == mats[ic]:
			mat = mats[ib]
		elif h > 0.66:
			mat = mats[ic]
		elif h > 0.33:
			mat = mats[ib]
		var cor: Color = paleta[mat] * (0.84 + 0.24 * h2)
		cor.a = 1.0
		fp[t] = a
		fp[t + 1] = b
		fp[t + 2] = c
		for k in 3:
			fn[t + k] = normal
			fc[t + k] = cor
	return [fp, fn, fc]


## Sorteia as plantas do pedaço. O sorteio depende só da semente do mundo e do
## endereço do pedaço, então o mesmo lugar tem sempre as mesmas plantas.
static func _plantar(gerador: GeradorDoPlaneta, a_face: int, o_ix: int, o_iy: int, a0: float, b0: float, lado: float, o_centro: Vector3, resultado: Dictionary) -> void:
	var acaso := RandomNumberGenerator.new()
	acaso.seed = hash([gerador.semente, a_face, o_ix, o_iy])
	var plantas: Dictionary = resultado["plantas"]
	var troncos: PackedVector3Array = resultado["troncos"]
	var raios: PackedFloat32Array = resultado["raios"]
	var ids: PackedStringArray = resultado["troncos_id"]
	# lugares especiais que caem neste pedaço
	var meio := direcao_na_face(a_face, a0 + lado * 0.5, b0 + lado * 0.5)
	var marcos := gerador.marcos_perto(meio)
	var minha_chave := "%d/%d/%d" % [a_face, o_ix, o_iy]
	var ancias: Array[Vector3] = []
	var reservados: Array[Vector4] = []  # [ponto, raio]: nada grande nasce ali
	const VAO_DO_MARCO := {"arvore_ancia": 7.0, "arco_de_pedra": 11.0, "mirante": 4.5}
	for marco: Array in marcos:
		var dm: Vector3 = marco[0]
		var pr: Vector3 = dm * gerador.raio
		reservados.append(Vector4(pr.x, pr.y, pr.z, VAO_DO_MARCO[marco[1]]))
		if marco[1] == "arvore_ancia":
			ancias.append(pr)
		if Subsolo.chave_fina(dm) != minha_chave:
			continue
		var am := gerador.relevo_e_agua(dm).x
		var fundo := 1.6 if marco[1] == "arco_de_pedra" else 0.35
		var pm := dm * (gerador.raio + Subsolo.topo_em_blocos(am) - fundo)
		var lx := dm.cross(Vector3.UP if absf(dm.y) < 0.9 else Vector3.RIGHT).normalized()
		var bm := Basis(dm, float(marco[2])) * Basis(lx, dm, lx.cross(dm))
		if not plantas.has(marco[1]):
			plantas[marco[1]] = []
		plantas[marco[1]].append(Transform3D(bm, pm - o_centro))
	for _i in Flora.PONTOS_POR_PEDACO:
		var direcao := direcao_na_face(a_face, a0 + acaso.randf() * lado, b0 + acaso.randf() * lado)
		var sorte := acaso.randf()
		var escala := acaso.randf_range(0.8, 1.25)
		var vale := acaso.randf()
		var relevo := gerador.relevo_e_agua(direcao)
		var alt := relevo.x
		if alt < 0.8 or relevo.y > -INF:
			continue  # nada nasce dentro da água
		var bio := gerador.bioma(alt, gerador.temperatura(direcao, alt), gerador.umidade(direcao))
		var na_mata := bio in Flora.BIOMAS_DE_MATA
		var flor := gerador.florada(direcao) if bio == GeradorDoPlaneta.Bioma.CAMPO else 0.0
		if not na_mata and vale > maxf(Flora.FORA_DA_MATA, flor):
			continue
		var chances: Dictionary = Flora.POR_BIOMA.get(bio, {})
		# clareira em volta da árvore anciã, clareiras pequenas na mata e campos floridos
		var na_ancia := false
		for pa in ancias:
			if pa.distance_squared_to(direcao * gerador.raio) < GeradorDoPlaneta.RAIO_DA_CLAREIRA * GeradorDoPlaneta.RAIO_DA_CLAREIRA:
				na_ancia = true
		if na_ancia or (na_mata and gerador.clareira(direcao) > vale * 0.8 + 0.2):
			chances = Flora.NA_CLAREIRA
		elif flor > fposmod(vale * 7.31, 1.0):
			chances = Flora.NA_FLORADA
			escala *= 1.35
		var tipo := ""
		for nome: String in chances:
			sorte -= float(chances[nome])
			if sorte < 0.0:
				tipo = nome
				break
		if tipo.is_empty():
			continue
		if tipo != "flores_campo" and tipo != "flores" and tipo != "capim":
			var sobre := direcao * gerador.raio
			var tapado := false
			for r4 in reservados:
				if Vector3(r4.x, r4.y, r4.z).distance_squared_to(sobre) < r4.w * r4.w:
					tapado = true
			if tapado:
				continue
		var raio_do_tronco: float = Flora.TIPOS[tipo]["tronco"] * escala
		var ponto := direcao * (gerador.raio + Subsolo.topo_em_blocos(alt))  # em cima do bloco
		if raio_do_tronco > 0.0:
			# árvores não nascem coladas umas nas outras
			var perto := false
			var vao := Flora.VAO_NA_MATA if na_mata else 5.0
			for outra in troncos:
				if outra.distance_squared_to(ponto) < vao * vao:
					perto = true
					break
			if perto:
				continue
			troncos.append(ponto)
			raios.append(raio_do_tronco)
			ids.append("%s/%d" % [tipo, plantas[tipo].size() if plantas.has(tipo) else 0])
		var lado_x := direcao.cross(Vector3.UP if absf(direcao.y) < 0.9 else Vector3.RIGHT).normalized()
		# cada planta virada para um lado; tirado do lugar, para não mexer no sorteio
		var giro := fposmod(ponto.x * 12.9898 + ponto.z * 78.233 + ponto.y * 37.719, TAU)
		var base := (Basis(direcao, giro) * Basis(lado_x, direcao, lado_x.cross(direcao))).scaled(Vector3.ONE * escala)
		if not plantas.has(tipo):
			plantas[tipo] = []
		plantas[tipo].append(Transform3D(base, ponto - o_centro))
	# campos floridos: um punhado a mais de pontos só para flores
	for _i in Flora.PONTOS_DE_FLOR:
		var direcao := direcao_na_face(a_face, a0 + acaso.randf() * lado, b0 + acaso.randf() * lado)
		var vale := acaso.randf()
		var escala := acaso.randf_range(1.1, 1.7)
		if gerador.florada(direcao) <= vale:
			continue
		var relevo := gerador.relevo_e_agua(direcao)
		if relevo.x < 0.8 or relevo.y > -INF:
			continue
		if gerador.bioma(relevo.x, gerador.temperatura(direcao, relevo.x), gerador.umidade(direcao)) != GeradorDoPlaneta.Bioma.CAMPO:
			continue
		var tipo := "flores_campo" if vale < 0.8 else "flores"
		var ponto := direcao * (gerador.raio + Subsolo.topo_em_blocos(relevo.x))
		var lado_x := direcao.cross(Vector3.UP if absf(direcao.y) < 0.9 else Vector3.RIGHT).normalized()
		var giro := fposmod(ponto.x * 12.9898 + ponto.z * 78.233 + ponto.y * 37.719, TAU)
		var base := (Basis(direcao, giro) * Basis(lado_x, direcao, lado_x.cross(direcao))).scaled(Vector3.ONE * escala)
		if not plantas.has(tipo):
			plantas[tipo] = []
		plantas[tipo].append(Transform3D(base, ponto - o_centro))
	# árvores de fruta (Ex 0.28.0): à parte, com outro sorteio, para não mexer
	# no lugar das plantas de antes
	var acaso2 := RandomNumberGenerator.new()
	acaso2.seed = hash([gerador.semente, a_face, o_ix, o_iy, 28])
	for _i in Flora.PONTOS_DE_FRUTA:
		var direcao := direcao_na_face(a_face, a0 + acaso2.randf() * lado, b0 + acaso2.randf() * lado)
		var sorte := acaso2.randf()
		var escala := acaso2.randf_range(0.85, 1.15)
		var relevo := gerador.relevo_e_agua(direcao)
		if relevo.x < 0.8 or relevo.y > -INF:
			continue
		var bio := gerador.bioma(relevo.x, gerador.temperatura(direcao, relevo.x), gerador.umidade(direcao))
		var chances: Dictionary = Flora.FRUTA_POR_BIOMA.get(bio, {})
		var tipo := ""
		for nome: String in chances:
			sorte -= float(chances[nome])
			if sorte < 0.0:
				tipo = nome
				break
		if tipo.is_empty():
			continue
		var ponto := direcao * (gerador.raio + Subsolo.topo_em_blocos(relevo.x))
		var perto := false
		for outra in troncos:
			if outra.distance_squared_to(ponto) < 16.0:
				perto = true
				break
		for r4 in reservados:
			if Vector3(r4.x, r4.y, r4.z).distance_squared_to(direcao * gerador.raio) < r4.w * r4.w:
				perto = true
		if perto:
			continue
		troncos.append(ponto)
		raios.append(Flora.TIPOS[tipo]["tronco"] * escala)
		ids.append("%s/%d" % [tipo, plantas[tipo].size() if plantas.has(tipo) else 0])
		var lado_x := direcao.cross(Vector3.UP if absf(direcao.y) < 0.9 else Vector3.RIGHT).normalized()
		var giro := fposmod(ponto.x * 12.9898 + ponto.z * 78.233 + ponto.y * 37.719, TAU)
		var base := (Basis(direcao, giro) * Basis(lado_x, direcao, lado_x.cross(direcao))).scaled(Vector3.ONE * escala)
		if not plantas.has(tipo):
			plantas[tipo] = []
		plantas[tipo].append(Transform3D(base, ponto - o_centro))
	resultado["troncos"] = troncos
	resultado["raios"] = raios
	resultado["troncos_id"] = ids


## Transforma o resultado de `calcular` em malha e vegetação. Linha principal.
func aplicar(dados: Dictionary, material: Material) -> void:
	var matriz := []
	matriz.resize(Mesh.ARRAY_MAX)
	matriz[Mesh.ARRAY_VERTEX] = dados["pontos"]
	matriz[Mesh.ARRAY_NORMAL] = dados["normais"]
	matriz[Mesh.ARRAY_COLOR] = dados["cores"]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matriz)
	malha.surface_set_material(0, material)
	_malha = MeshInstance3D.new()
	_malha.name = "Malha"
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_malha_do_chao = malha
	_malha.mesh = malha
	_malha.visible = false
	add_child(_malha)
	var agua: Array = dados.get("agua", [])
	if not agua.is_empty() and not (agua[0] as PackedVector3Array).is_empty():
		var m2 := []
		m2.resize(Mesh.ARRAY_MAX)
		m2[Mesh.ARRAY_VERTEX] = agua[0]
		m2[Mesh.ARRAY_COLOR] = agua[1]
		var malha_agua := ArrayMesh.new()
		malha_agua.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m2)
		malha_agua.surface_set_material(0, Subsolo.MATERIAL_DA_AGUA)
		_agua = MeshInstance3D.new()
		_agua.name = "Agua"
		_agua.mesh = malha_agua
		_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_malha.add_child(_agua)
	troncos = dados["troncos"]
	raios_dos_troncos = dados["raios"]
	troncos_id = dados["troncos_id"]
	var plantas: Dictionary = dados["plantas"]
	for tipo: String in plantas:
		var lugares: Array = plantas[tipo]
		var conjunto := MultiMesh.new()
		conjunto.transform_format = MultiMesh.TRANSFORM_3D
		conjunto.mesh = Flora.malha(tipo)
		conjunto.instance_count = lugares.size()
		for i in lugares.size():
			conjunto.set_instance_transform(i, lugares[i])
		_conjuntos[tipo] = conjunto
		_lugares[tipo] = lugares
		if tipo in Flora.COMESTIVEIS:
			for i in lugares.size():
				comiveis["%s/%s/%d" % [chave, tipo, i]] = [tipo, i, centro + (lugares[i] as Transform3D).origin]
		if tipo in Flora.PEGAVEIS:
			for i in lugares.size():
				pegaveis["%s/%s/%d" % [chave, tipo, i]] = [tipo, i, centro + (lugares[i] as Transform3D).origin]
		if tipo in Flora.QUEBRAVEIS:
			for i in lugares.size():
				quebraveis["%s/%s/%d" % [chave, tipo, i]] = [tipo, i, centro + (lugares[i] as Transform3D).origin]
		if tipo in Flora.SOLIDOS:
			for i in lugares.size():
				var corpo := StaticBody3D.new()
				corpo.name = "Corpo" + tipo.capitalize()
				corpo.transform = lugares[i]
				var forma := CollisionShape3D.new()
				forma.shape = Flora.forma(tipo)
				corpo.add_child(forma)
				add_child(corpo)
		var visual := MultiMeshInstance3D.new()
		visual.name = tipo.capitalize()
		visual.multimesh = conjunto
		visual.extra_cull_margin = 8.0
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Flora.TIPOS[tipo]["tronco"] > 0.0 or tipo in Flora.SOLIDOS else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_malha.add_child(visual)
		# árvores: de longe, a mesma árvore com menos faces
		var simples := Flora.malha_de_longe(tipo)
		if simples != null:
			visual.visibility_range_end = Flora.DISTANCIA_DE_LONGE
			var longe := MultiMeshInstance3D.new()
			longe.name = tipo.capitalize() + "Longe"
			longe.multimesh = conjunto.duplicate() as MultiMesh
			longe.multimesh.mesh = simples
			longe.extra_cull_margin = 8.0
			longe.visibility_range_begin = Flora.DISTANCIA_DE_LONGE
			longe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_conjuntos_longe[tipo] = longe.multimesh
			_malha.add_child(longe)
	_preparar_idades()
	pronto = true


# --- idade das árvores (Ex 0.28.0) ----------------------------------------------

var _estagios := {}  ## tipo -> PackedByteArray (Flora.Estagio de cada árvore; 255 = escondida)
var _escondidas := {}  ## "tipo/i" -> true: tirada, comida ou derrubada
var _mudas: MultiMesh  ## as mudas de todas as árvores do pedaço (só aparece a das que estão em muda)
var _mudas_de := {}  ## tipo -> primeiro índice dele em _mudas
var _secas := {}  ## modelo seco -> MultiMesh
var _secas_de := {}  ## tipo -> [modelo seco, primeiro índice]


func _preparar_idades() -> void:
	var total := 0
	var por_seca := {}
	for tipo: String in Flora.ARVORES:
		if not _lugares.has(tipo):
			continue
		var n := (_lugares[tipo] as Array).size()
		var bytes := PackedByteArray()
		bytes.resize(n)
		bytes.fill(Flora.Estagio.ADULTA)
		_estagios[tipo] = bytes
		_mudas_de[tipo] = total
		total += n
		var seco: String = Flora.SECA_DE[tipo]
		_secas_de[tipo] = [seco, int(por_seca.get(seco, 0))]
		por_seca[seco] = int(por_seca.get(seco, 0)) + n
	if total == 0:
		return
	_mudas = MultiMesh.new()
	_mudas.transform_format = MultiMesh.TRANSFORM_3D
	_mudas.mesh = Flora.malha("muda_do_mundo")
	_mudas.instance_count = total
	var vazio := Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3.ZERO)
	for i in total:
		_mudas.set_instance_transform(i, vazio)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Mudas"
	mi.multimesh = _mudas
	mi.visibility_range_end = Flora.DISTANCIA_DE_LONGE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malha.add_child(mi)
	for seco: String in por_seca:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Flora.malha(seco)
		mm.instance_count = int(por_seca[seco])
		for i in mm.instance_count:
			mm.set_instance_transform(i, vazio)
		_secas[seco] = mm
		var ms := MultiMeshInstance3D.new()
		ms.name = seco.capitalize()
		ms.multimesh = mm
		ms.extra_cull_margin = 8.0
		ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_malha.add_child(ms)


## Põe cada árvore no estágio da idade dela no dia dado (dias desde o começo do mundo).
func atualizar_idades(dia: float) -> void:
	for tipo: String in _estagios:
		var bytes: PackedByteArray = _estagios[tipo]
		for i in bytes.size():
			var e := Flora.estagio(Flora.idade_natural("%s/%s/%d" % [chave, tipo, i], dia))
			if bytes[i] != e:
				bytes[i] = e
				_aplicar_estagio(tipo, i)
		_estagios[tipo] = bytes


func estagio_de(tipo: String, indice: int) -> int:
	if not _estagios.has(tipo):
		return Flora.Estagio.ADULTA
	return (_estagios[tipo] as PackedByteArray)[indice]


func _aplicar_estagio(tipo: String, i: int) -> void:
	var e := estagio_de(tipo, i)
	var escondida := _escondidas.has("%s/%d" % [tipo, i])
	var lugar: Transform3D = _lugares[tipo][i]
	var some := Transform3D(lugar.basis.scaled(Vector3.ONE * 0.0001), lugar.origin)
	var arvore := some
	if not escondida and e == Flora.Estagio.ADULTA:
		arvore = lugar
	elif not escondida and e == Flora.Estagio.JOVEM:
		arvore = Transform3D(lugar.basis.scaled(Vector3.ONE * Flora.JOVEM), lugar.origin)
	(_conjuntos[tipo] as MultiMesh).set_instance_transform(i, arvore)
	if _conjuntos_longe.has(tipo):
		(_conjuntos_longe[tipo] as MultiMesh).set_instance_transform(i, arvore)
	if _mudas != null:
		var muda := some
		if not escondida and e == Flora.Estagio.MUDA:
			muda = Transform3D(lugar.basis.orthonormalized().scaled(Vector3.ONE * 1.6), lugar.origin)
		_mudas.set_instance_transform(int(_mudas_de[tipo]) + i, muda)
	if _secas_de.has(tipo):
		var sd: Array = _secas_de[tipo]
		var seca := some
		if not escondida and e == Flora.Estagio.SECA:
			seca = lugar
		(_secas[sd[0]] as MultiMesh).set_instance_transform(int(sd[1]) + i, seca)


## Quantas plantas daquele tipo o pedaço tem.
func quantas_plantas(tipo: String) -> int:
	return (_lugares[tipo] as Array).size() if _lugares.has(tipo) else 0


## Onde está (no mundo) a planta, com giro e tamanho.
func lugar_da_planta(tipo: String, indice: int) -> Transform3D:
	var lugar: Transform3D = _lugares[tipo][indice]
	return Transform3D(lugar.basis, centro + lugar.origin)


## Esconde (comida, pega, derrubada) ou mostra uma planta do pedaço.
func mostrar_planta(tipo: String, indice: int, sim: bool) -> void:
	if not _conjuntos.has(tipo):
		return
	if _estagios.has(tipo):
		if sim:
			_escondidas.erase("%s/%d" % [tipo, indice])
		else:
			_escondidas["%s/%d" % [tipo, indice]] = true
		_aplicar_estagio(tipo, indice)
		return
	var lugar: Transform3D = _lugares[tipo][indice]
	if not sim:
		lugar.basis = lugar.basis.scaled(Vector3.ONE * 0.0001)
	(_conjuntos[tipo] as MultiMesh).set_instance_transform(indice, lugar)
	if _conjuntos_longe.has(tipo):
		(_conjuntos_longe[tipo] as MultiMesh).set_instance_transform(indice, lugar)


func mostrar(sim: bool) -> void:
	if _malha != null and _malha.visible != sim:
		_malha.visible = sim


## Mostra ou esconde só o chão em placas (as plantas ficam): quando o pedaço
## está em voxel (Subsolo), o chão dele é o do subsolo.
func mostrar_chao(sim: bool) -> void:
	_chao_ligado = sim
	if _malha != null:
		_malha.mesh = _malha_do_chao if sim else null
	if _agua != null:
		_agua.visible = sim
	if _colisao != null:
		(_colisao.get_child(0) as CollisionShape3D).disabled = not sim


func visivel() -> bool:
	return _malha != null and _malha.visible


## Cria o corpo de colisão detalhado. Só é chamado para os pedaços mais finos
## que estão perto do jogador.
func garantir_colisao() -> void:
	if _colisao != null or _malha == null:
		return
	_colisao = StaticBody3D.new()
	_colisao.name = "Colisao"
	var forma := CollisionShape3D.new()
	forma.shape = _malha_do_chao.create_trimesh_shape()
	forma.disabled = not _chao_ligado
	_colisao.add_child(forma)
	add_child(_colisao)


func tem_colisao() -> bool:
	return _colisao != null
