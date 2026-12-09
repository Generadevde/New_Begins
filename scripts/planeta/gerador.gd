class_name GeradorDoPlaneta
extends RefCounted
## Gerador de dados do planeta. Só faz contas: não cria malha nem nó nenhum.
##
## Tudo sai de três ruídos tridimensionais (relevo, temperatura e umidade),
## amostrados na direção que vai do centro do planeta até o ponto da
## superfície. Como a amostra é 3D, não existe emenda nos polos nem nas
## junções das faces. A mesma semente e a mesma versão dão sempre o mesmo mundo.

## Mudar este número quando a conta do gerador mudar: mundos salvos com outra
## versão não seriam mais iguais.
const VERSAO := 2  ## 2: relevo da exploração (costa recortada, ilhas, morros, serras altas com penhascos, pilares)

enum Bioma { OCEANO, PRAIA, CAMPO, FLORESTA, PINHEIRAL, SAVANA, DESERTO, NEVE, MONTANHA }

const NOMES: PackedStringArray = ["Oceano", "Praia", "Campo", "Floresta", "Pinheiral", "Savana", "Deserto", "Neve", "Montanha"]
const CORES: Array[Color] = [
	Color("2d6fb5"), Color("e8d59a"), Color("6fb24a"), Color("2f7d3a"), Color("3f6f5c"),
	Color("b9a14a"), Color("e0b46a"), Color("f2f6fb"), Color("8a7a6c"),
]

const ALTURA_DA_PRAIA := 3.5  ## até quantos metros acima do mar ainda é areia
const ALTURA_DA_MONTANHA := 230.0  ## acima disso o chão vira rocha
const ALTURA_DAS_SERRAS := 640.0  ## o mais alto que uma crista chega
const DEGRAU_DO_PENHASCO := 14.0  ## altura dos degraus (paredões) nas serras e chapadas
const FRIO_DA_NEVE := 0.2  ## temperatura abaixo da qual há neve

var semente: int
var raio: float

var _continente: FastNoiseLite
var _colinas: FastNoiseLite
var _cordilheira: FastNoiseLite
var _onde_ha_montanha: FastNoiseLite
var _detalhe: FastNoiseLite
var _costa: FastNoiseLite  ## recorta o litoral: baías, enseadas e pontas
var _ilhas: FastNoiseLite  ## ilhas perto da costa
var _morros: FastNoiseLite  ## morros redondos
var _onde_ha_pilar: FastNoiseLite  ## regiões de pilares de pedra
var _pilares: FastNoiseLite
var _chapada: FastNoiseLite  ## onde o chão vira mesa com paredão (mirantes)
var _onde_ha_planicie: FastNoiseLite  ## planícies baixas cortadas por muitos riachos
var _riachos: FastNoiseLite
var _beira_do_lago: FastNoiseLite  ## deixa a beira dos lagos torta
var _clareiras: FastNoiseLite  ## clareiras pequenas no meio da mata
var _florada: FastNoiseLite  ## campos floridos
var _marcos := {}  ## célula -> [direção, tipo, giro] ou [] (cache)
var _trava_marcos := Mutex.new()
var _lavas := {}  ## célula -> lugar de lava (ver lavas_perto) ou [] (cache)
var _vilas := {}  ## célula -> vila dos coelhanos (ver vilas_perto) ou [] (cache)
var _trava_vilas := Mutex.new()
var _trava_lavas := Mutex.new()
var rios: Rios
var _lagos := {}  ## célula -> [centro, raio, nível, fundura, represa] ou [] (cache)
var _trava_lagos := Mutex.new()
var _temperatura: FastNoiseLite
var _umidade: FastNoiseLite


func _init(a_semente: int, o_raio := 5000.0) -> void:
	semente = a_semente
	raio = o_raio
	# As frequências valem para a esfera de raio 1: frequência 1 = formas do
	# tamanho do raio do planeta.
	# --- Relevo ---
	_continente = _ruido(1, 0.75, 5)
	_colinas = _ruido(2, 9.0, 3)
	_cordilheira = _ruido(3, 5.0, 4)
	_onde_ha_montanha = _ruido(4, 2.2, 2)
	_detalhe = _ruido(5, 180.0, 2)
	_costa = _ruido(8, 14.0, 3)
	_ilhas = _ruido(9, 22.0, 2)
	_morros = _ruido(10, 30.0, 2)
	_onde_ha_pilar = _ruido(11, 6.0, 1)
	_pilares = _ruido(12, 420.0, 1)
	_chapada = _ruido(13, 4.0, 2)
	_onde_ha_planicie = _ruido(14, 3.0, 2)
	_riachos = _ruido(15, 28.0, 2)
	_beira_do_lago = _ruido(16, 260.0, 2)
	_clareiras = _ruido(17, 120.0, 2)
	_florada = _ruido(18, 70.0, 2)
	rios = Rios.new(self)
	# --- Temperatura ---
	_temperatura = _ruido(6, 2.5, 3)
	# --- Umidade ---
	_umidade = _ruido(7, 1.6, 4)


## Altitude do chão em metros, em relação ao nível do mar (negativa = fundo do mar).
## `direcao` é o vetor de tamanho 1 que aponta do centro do planeta ao ponto.
##
## Relevo da exploração (versão 2):
## - continentes grandes, com o litoral recortado em baías e pontas;
## - ilhas espalhadas no mar raso perto da costa;
## - praias largas (a costa sobe devagar);
## - morros redondos no interior e colinas;
## - serras de cristas altas (até ~640 m, com neve no alto), em degraus de
##   paredões (penhascos);
## - chapadas: mesas planas com paredão em volta (mirantes);
## - pilares de pedra em algumas regiões.
func altitude_base(direcao: Vector3) -> float:
	var terra := _continente.get_noise_3dv(direcao) + 0.1 + _costa.get_noise_3dv(direcao) * 0.07
	var alt: float
	if terra < 0.0:
		alt = -140.0 * smoothstep(0.0, 0.35, -terra)
		# ilhas: só no mar raso perto da costa
		if terra > -0.18:
			var ilha := _ilhas.get_noise_3dv(direcao) - 0.5
			if ilha > 0.0:
				var perto := smoothstep(-0.18, -0.03, terra)  # 1 colado na costa, 0 longe
				alt = maxf(alt, minf(ilha * 220.0 * (0.3 + 0.7 * perto) - 4.0, 26.0))
	else:
		var interior := smoothstep(0.02, 0.22, terra)
		alt = 60.0 * smoothstep(0.0, 0.5, terra)
		alt += _colinas.get_noise_3dv(direcao) * 22.0 * interior
		# morros: bolhas redondas que só sobem
		var morro := _morros.get_noise_3dv(direcao)
		alt += maxf(morro, 0.0) * maxf(morro, 0.0) * 160.0 * interior
		var serra := smoothstep(0.1, 0.45, _onde_ha_montanha.get_noise_3dv(direcao)) * smoothstep(0.08, 0.3, terra)
		if serra > 0.0:
			var crista := 1.0 - absf(_cordilheira.get_noise_3dv(direcao))
			alt += serra * pow(crista, 2.6) * ALTURA_DAS_SERRAS
		# chapadas: o chão vira mesa plana com paredão
		var chapada := smoothstep(0.25, 0.4, _chapada.get_noise_3dv(direcao)) * interior
		var degraus := maxf(serra * 0.7, chapada)
		if degraus > 0.0 and alt > 8.0:
			var d := alt / DEGRAU_DO_PENHASCO
			var piso := floorf(d)
			var em_degrau := (piso + smoothstep(0.82, 1.0, d - piso)) * DEGRAU_DO_PENHASCO
			alt = lerpf(alt, em_degrau, degraus)
		# pilares de pedra: agulhas altas e finas em algumas regiões
		var onde_pilar := smoothstep(0.5, 0.65, _onde_ha_pilar.get_noise_3dv(direcao)) * interior
		if onde_pilar > 0.0:
			var p := _pilares.get_noise_3dv(direcao)
			if p > 0.72:
				alt += sqrt((p - 0.72) / 0.28) * 34.0 * onde_pilar
	return alt + _detalhe.get_noise_3dv(direcao) * 1.6 * smoothstep(-6.0, 4.0, alt)


# --- água: lagos, represas, rios e a planície dos riachos -------------------

const MARCO_ESPACO := 520.0  ## metros entre um possível lugar especial e outro
const MARCO_CHANCE := 40  ## % das células que têm um
const RAIO_DA_CLAREIRA := 26.0  ## em volta da árvore anciã não nasce árvore
const LAGO_ESPACO := 700.0  ## metros entre um possível lago e outro
const LAGO_CHANCE := 9  ## % das células que têm lago
const NIVEL_DA_PLANICIE := 0.3  ## a água dos riachos fica tanto abaixo do chão da planície


## Altitude do chão com os lagos, os rios e os riachos já cavados.
func altitude(direcao: Vector3) -> float:
	return relevo_e_agua(direcao).x


## O nível da água no ponto (metros, em relação ao mar), ou -INF se ali não
## tem água por cima do chão. O mar conta (nível 0).
func agua_em(direcao: Vector3) -> float:
	return relevo_e_agua(direcao).y


## [altitude do chão, nível da água (ou -INF)] numa conta só.
func relevo_e_agua(direcao: Vector3) -> Vector2:
	var base := altitude_base(direcao)
	var alt := base
	var agua := -INF
	if base < 0.0:
		return Vector2(base, 0.0)
	# lagos (e represas: lago segurado por um paredão)
	var lago := lago_em(direcao, 1.6)
	if not lago.is_empty():
		var d := (direcao * raio).distance_to((lago[0] as Vector3) * raio)
		var r: float = float(lago[1]) * (1.0 + _beira_do_lago.get_noise_3dv(direcao) * 0.35)
		var nivel: float = lago[2]
		if d < r:
			var fundo: float = nivel - float(lago[3]) * (1.0 - pow(d / r, 2.0)) - 0.6
			alt = minf(alt, fundo)
			agua = nivel
		else:
			# a margem: desce até a água; onde o chão de fora é mais baixo, o
			# paredão (a represa) sobe e segura o lago
			var k := smoothstep(r, r * 1.6, d)
			var margem := nivel + 0.6
			if alt > margem:
				alt = lerpf(margem, alt, k)
			else:
				alt = lerpf(margem + (1.5 if lago[4] else 0.6), alt, k * k)
	# rios
	var p := direcao * raio
	var rio := rios.no_ponto(p) if rios != null else []
	if not rio.is_empty():
		var nivel: float = rio[0]
		var dist: float = rio[1]
		var meia: float = rio[2]
		if dist < meia:
			var fundo: float = nivel - (0.9 + meia * 0.12) * (1.0 - pow(dist / meia, 2.0)) - 0.3
			alt = minf(alt, fundo)
			agua = maxf(agua, nivel)
		else:
			# barranco: fundo (cânion) fica de paredão; raso, desce em rampa
			var fundura := alt - nivel
			var largura_do_barranco := clampf(Rios.MARGEM - fundura * 0.25, 2.0, Rios.MARGEM)
			var k := smoothstep(meia, meia + largura_do_barranco, dist)
			alt = minf(alt, lerpf(nivel + 0.4, alt, k))
	# planície baixa cortada por riachos
	if base > 1.0 and base < 26.0:
		var plano := smoothstep(0.3, 0.5, _onde_ha_planicie.get_noise_3dv(direcao)) * (1.0 - smoothstep(16.0, 26.0, base))
		if plano > 0.0:
			alt = lerpf(alt, minf(alt, 3.0 + (base - 3.0) * 0.25), plano)
			var canal := absf(_riachos.get_noise_3dv(direcao))
			var largura := 0.09 * plano
			if canal < largura:
				var nivel := alt - NIVEL_DA_PLANICIE
				alt = minf(alt, nivel - 0.9 * (1.0 - canal / largura) - 0.2)
				agua = maxf(agua, nivel)
	if agua != -INF and agua <= alt:
		agua = -INF
	return Vector2(alt, agua)


## O lago perto do ponto (dentro de `folga` vezes o raio dele):
## [centro, raio, nível, fundura, represa] ou [].
func lago_em(direcao: Vector3, folga := 1.0) -> Array:
	var p := direcao * raio
	var c0 := Vector3i(floori(p.x / LAGO_ESPACO - 0.5), floori(p.y / LAGO_ESPACO - 0.5), floori(p.z / LAGO_ESPACO - 0.5))
	var melhor: Array = []
	var menor := INF
	for dx in 2:
		for dy in 2:
			for dz in 2:
				var lago := _lago_da_celula(c0 + Vector3i(dx, dy, dz))
				if lago.is_empty():
					continue
				var d := p.distance_to((lago[0] as Vector3) * raio)
				if d < float(lago[1]) * folga and d < menor:
					menor = d
					melhor = lago
	return melhor


func _lago_da_celula(c: Vector3i) -> Array:
	_trava_lagos.lock()
	var guardado: Variant = _lagos.get(c)
	_trava_lagos.unlock()
	if guardado != null:
		return guardado
	var lago: Array = []
	var h := hash(Vector4i(c.x, c.y, c.z, semente + 7))
	if posmod(h, 100) < LAGO_CHANCE:
		var rnd := RandomNumberGenerator.new()
		rnd.seed = h
		var centro := ((Vector3(c) + Vector3(0.25, 0.25, 0.25) + Vector3(rnd.randf(), rnd.randf(), rnd.randf()) * 0.5) * LAGO_ESPACO).normalized()
		var a := altitude_base(centro)
		# lago em terra firme, longe do mar e abaixo dos picos
		if a > 6.0 and a < 420.0:
			var r := rnd.randf_range(40.0, 130.0)
			# o nível é o chão mais baixo da beira (a água não passa por cima),
			# menos nas represas, em que um paredão segura a água mais alto
			var beira := INF
			for k in 8:
				var ang := k * TAU / 8.0
				var b := Planeta.base_local(centro)
				var q := (centro * raio + (b.x * cos(ang) + b.z * sin(ang)) * r).normalized()
				beira = minf(beira, altitude_base(q))
			var represa := beira < a - 8.0
			var nivel := (a - 2.0) if represa else minf(a - 1.0, beira - 0.4)
			if nivel > 2.0:
				lago = [centro, r, nivel, rnd.randf_range(3.0, 9.0) + (4.0 if represa else 0.0), represa]
	_trava_lagos.lock()
	_lagos[c] = lago
	_trava_lagos.unlock()
	return lago


## Quanto o ponto está numa clareira pequena da mata (0 = mata, 1 = clareira).
func clareira(direcao: Vector3) -> float:
	return clampf((_clareiras.get_noise_3dv(direcao) - 0.42) * 6.0, 0.0, 1.0)


## Quanto o ponto está num campo florido (0 a 1).
func florada(direcao: Vector3) -> float:
	return clampf((_florada.get_noise_3dv(direcao) - 0.18) * 3.0, 0.0, 1.0)


## Lugares especiais (árvore anciã na clareira, arco de pedra, mirante) a até
## uns 250 m da direção: lista de [direção, tipo, giro].
func marcos_perto(direcao: Vector3) -> Array:
	var p := direcao * raio
	var c0 := Vector3i(floori(p.x / MARCO_ESPACO - 0.5), floori(p.y / MARCO_ESPACO - 0.5), floori(p.z / MARCO_ESPACO - 0.5))
	var lista := []
	for dx in 2:
		for dy in 2:
			for dz in 2:
				var m := _marco_da_celula(c0 + Vector3i(dx, dy, dz))
				if not m.is_empty():
					lista.append(m)
	return lista


func _marco_da_celula(c: Vector3i) -> Array:
	_trava_marcos.lock()
	var guardado: Variant = _marcos.get(c)
	_trava_marcos.unlock()
	if guardado != null:
		return guardado
	var marco: Array = []
	var h := hash(Vector4i(c.x, c.y, c.z, semente + 31))
	if posmod(h, 100) < MARCO_CHANCE:
		var rnd := RandomNumberGenerator.new()
		rnd.seed = h
		var centro := ((Vector3(c) + Vector3(0.2, 0.2, 0.2) + Vector3(rnd.randf(), rnd.randf(), rnd.randf()) * 0.6) * MARCO_ESPACO).normalized()
		# só na superfície da esfera: a célula tem que cortar o chão
		if absf(centro.length() * raio - (Vector3(c) + Vector3(0.5, 0.5, 0.5)).length() * MARCO_ESPACO) < MARCO_ESPACO:
			var r := relevo_e_agua(centro)
			var alt := r.x
			if r.y == -INF and alt > ALTURA_DA_PRAIA + 1.0:
				# chão em volta: plano o bastante? é topo de morro?
				var b := Planeta.base_local(centro)
				var menor := INF
				var maior := -INF
				var em_volta := 0.0
				for k in 8:
					var ang := k * TAU / 8.0
					var lado := b.x * cos(ang) + b.z * sin(ang)
					var q8 := relevo_e_agua((centro * raio + lado * 8.0).normalized())
					menor = minf(menor, q8.x)
					maior = maxf(maior, q8.x)
					if relevo_e_agua((centro * raio + lado * 70.0).normalized()).x < alt - 15.0:
						em_volta += 1.0  # para este lado a vista desce
				var plano := maior - menor < 4.0 and menor > alt - 2.5
				var bio := bioma(alt, temperatura(centro, alt), umidade(centro))
				var tipo := ""
				if alt > 25.0 and em_volta >= 2.0 and maior - menor < 9.0:
					tipo = "mirante"  # topo de morro ou beira de chapada: vista longe
				elif plano and (bio == Bioma.FLORESTA or bio == Bioma.PINHEIRAL or bio == Bioma.CAMPO) and rnd.randf() < 0.5:
					tipo = "arvore_ancia"
				elif plano and (bio == Bioma.MONTANHA or bio == Bioma.SAVANA or bio == Bioma.DESERTO or (bio == Bioma.CAMPO and rnd.randf() < 0.3)):
					tipo = "arco_de_pedra"
				if not tipo.is_empty():
					marco = [centro, tipo, rnd.randf() * TAU]
	_trava_marcos.lock()
	_marcos[c] = marco
	_trava_marcos.unlock()
	return marco


# --- lava (Ex 0.28.0) -------------------------------------------------------

const LAVA_ESPACO := 420.0  ## metros entre um possível lugar de lava e outro
const LAVA_CHANCE := 45  ## % das células que têm um


## Lugares de lava a até uns 200 m da direção: lista de
## [direção, tipo ("vulcao", "poca", "caverna"), raio (m), fundura (m abaixo
## do chão onde fica a superfície da lava; 0 nas de cima)].
func lavas_perto(direcao: Vector3) -> Array:
	var p := direcao * raio
	var c0 := Vector3i(floori(p.x / LAVA_ESPACO - 0.5), floori(p.y / LAVA_ESPACO - 0.5), floori(p.z / LAVA_ESPACO - 0.5))
	var lista := []
	for dx in 2:
		for dy in 2:
			for dz in 2:
				var l := _lava_da_celula(c0 + Vector3i(dx, dy, dz))
				if not l.is_empty():
					lista.append(l)
	return lista


## Tem lava a até `folga` metros da beira dela? (o enxofre nasce em volta)
func perto_de_lava(direcao: Vector3, folga: float) -> bool:
	for l: Array in lavas_perto(direcao):
		if (direcao * raio).distance_to((l[0] as Vector3) * raio) < float(l[2]) + folga:
			return true
	return false


func _lava_da_celula(c: Vector3i) -> Array:
	_trava_lavas.lock()
	var guardado: Variant = _lavas.get(c)
	_trava_lavas.unlock()
	if guardado != null:
		return guardado
	var lava: Array = []
	var h := hash(Vector4i(c.x, c.y, c.z, semente + 53))
	if posmod(h, 100) < LAVA_CHANCE:
		var rnd := RandomNumberGenerator.new()
		rnd.seed = h
		var centro := ((Vector3(c) + Vector3(0.2, 0.2, 0.2) + Vector3(rnd.randf(), rnd.randf(), rnd.randf()) * 0.6) * LAVA_ESPACO).normalized()
		if absf(centro.length() * raio - (Vector3(c) + Vector3(0.5, 0.5, 0.5)).length() * LAVA_ESPACO) < LAVA_ESPACO:
			var r := relevo_e_agua(centro)
			if r.y == -INF and r.x > ALTURA_DA_PRAIA + 2.0:
				var bio := bioma(r.x, temperatura(centro, r.x), umidade(centro))
				if bio == Bioma.MONTANHA or r.x > 110.0:
					lava = [centro, "vulcao", rnd.randf_range(4.0, 7.0), 0.0]
				elif bio == Bioma.DESERTO and rnd.randf() < 0.35:
					lava = [centro, "poca", rnd.randf_range(2.0, 3.2), 0.0]
				elif rnd.randf() < 0.12 and (bio == Bioma.DESERTO or bio == Bioma.SAVANA):
					lava = [centro, "poca", rnd.randf_range(2.0, 3.0), 0.0]
				else:
					lava = [centro, "caverna", rnd.randf_range(4.0, 8.0), rnd.randf_range(16.0, 26.0)]
	_trava_lavas.lock()
	_lavas[c] = lava
	_trava_lavas.unlock()
	return lava


# --- vilas dos coelhanos (Ex 0.28.0) -----------------------------------------------

const VILA_ESPACO := 560.0  ## metros entre uma possível vila e outra
const VILA_CHANCE := 70  ## % das matas (floresta) que têm vila (pedido dele)


## Vilas a até uns 280 m da direção: [direção do centro, giro, moradores no começo (4 a 12)].
func vilas_perto(direcao: Vector3) -> Array:
	var p := direcao * raio
	var c0 := Vector3i(floori(p.x / VILA_ESPACO - 0.5), floori(p.y / VILA_ESPACO - 0.5), floori(p.z / VILA_ESPACO - 0.5))
	var lista := []
	for dx in 2:
		for dy in 2:
			for dz in 2:
				var v := _vila_da_celula(c0 + Vector3i(dx, dy, dz))
				if not v.is_empty():
					lista.append(v)
	return lista


func _vila_da_celula(c: Vector3i) -> Array:
	_trava_vilas.lock()
	var guardado: Variant = _vilas.get(c)
	_trava_vilas.unlock()
	if guardado != null:
		return guardado
	var vila: Array = []
	var h := hash(Vector4i(c.x, c.y, c.z, semente + 71))
	if posmod(h, 100) < VILA_CHANCE:
		var rnd := RandomNumberGenerator.new()
		rnd.seed = h
		# procura, perto do meio da célula, um lugar de mata plano e seco
		for tentativa in 6:
			var centro := ((Vector3(c) + Vector3(0.3, 0.3, 0.3) + Vector3(rnd.randf(), rnd.randf(), rnd.randf()) * 0.4) * VILA_ESPACO).normalized()
			if absf(centro.length() * raio - (Vector3(c) + Vector3(0.5, 0.5, 0.5)).length() * VILA_ESPACO) > VILA_ESPACO:
				continue
			var r := relevo_e_agua(centro)
			if r.y != -INF or r.x < ALTURA_DA_PRAIA + 2.0:
				continue
			if bioma(r.x, temperatura(centro, r.x), umidade(centro)) != Bioma.FLORESTA:
				continue
			var b := Planeta.base_local(centro)
			var menor := INF
			var maior := -INF
			var molhado := false
			for k in 8:
				var ang := k * TAU / 8.0
				var q := relevo_e_agua((centro * raio + (b.x * cos(ang) + b.z * sin(ang)) * 16.0).normalized())
				menor = minf(menor, q.x)
				maior = maxf(maior, q.x)
				molhado = molhado or q.y != -INF
			if molhado or maior - menor > 6.0 or perto_de_lava(centro, 30.0):
				continue
			vila = [centro, rnd.randf() * TAU, rnd.randi_range(4, 12)]
			break
	_trava_vilas.lock()
	_vilas[c] = vila
	_trava_vilas.unlock()
	return vila


## Temperatura de 0 (gelado) a 1 (muito quente): quente no equador, fria nos
## polos e mais fria quanto mais alto.
func temperatura(direcao: Vector3, alt: float) -> float:
	var latitude := absf(direcao.y)  # 0 no equador, 1 nos polos
	var t := 1.0 - 0.95 * pow(latitude, 1.5)
	t += _temperatura.get_noise_3dv(direcao) * 0.12
	t -= maxf(alt, 0.0) / 400.0 * 0.45
	return clampf(t, 0.0, 1.0)


## Umidade de 0 (seco) a 1 (encharcado).
func umidade(direcao: Vector3) -> float:
	return clampf(0.5 + _umidade.get_noise_3dv(direcao) * 0.75, 0.0, 1.0)


## O bioma sai só da combinação de altitude, temperatura e umidade.
func bioma(alt: float, temp: float, umid: float) -> Bioma:
	if alt < 0.0:
		return Bioma.OCEANO
	if temp < FRIO_DA_NEVE:
		return Bioma.NEVE
	if alt > ALTURA_DA_MONTANHA:
		return Bioma.MONTANHA
	if alt < ALTURA_DA_PRAIA:
		return Bioma.PRAIA
	if temp > 0.7 and umid < 0.33:
		return Bioma.DESERTO
	if temp > 0.6 and umid < 0.48:
		return Bioma.SAVANA
	if temp < 0.4:
		return Bioma.PINHEIRAL
	if umid > 0.56:
		return Bioma.FLORESTA
	return Bioma.CAMPO


func bioma_em(direcao: Vector3) -> Bioma:
	var alt := altitude(direcao)
	return bioma(alt, temperatura(direcao, alt), umidade(direcao))


## Mapa do planeta inteiro aberto num retângulo (longitude na horizontal,
## latitude na vertical). `tipo` é "relevo", "temperatura", "umidade" ou "biomas".
func mapa(tipo: String, largura := 512) -> Image:
	var altura := largura / 2
	var imagem := Image.create(largura, altura, false, Image.FORMAT_RGB8)
	for py in altura:
		var latitude := (0.5 - (py + 0.5) / altura) * PI
		for px in largura:
			var longitude := (px + 0.5) / largura * TAU - PI
			var direcao := Vector3(cos(latitude) * cos(longitude), sin(latitude), cos(latitude) * sin(longitude))
			var alt := altitude(direcao)
			var cor: Color
			match tipo:
				"relevo":
					cor = _cor_do_relevo(alt)
				"temperatura":
					cor = Color("2a4bd0").lerp(Color("f2e86a"), minf(temperatura(direcao, alt) * 2.0, 1.0)).lerp(Color("d8301e"), maxf(temperatura(direcao, alt) * 2.0 - 1.0, 0.0))
				"umidade":
					cor = Color("d9c08a").lerp(Color("1f7a8c"), umidade(direcao))
				_:
					cor = CORES[bioma(alt, temperatura(direcao, alt), umidade(direcao))]
					if alt < 0.0:
						cor = cor.darkened(0.45 * smoothstep(0.0, 140.0, -alt))
			imagem.set_pixel(px, py, cor)
	return imagem


func _cor_do_relevo(alt: float) -> Color:
	if alt < 0.0:
		return Color("4f97d6").lerp(Color("0e2a5c"), smoothstep(0.0, 140.0, -alt))
	if alt < 60.0:
		return Color("7fbf5a").lerp(Color("d9c77a"), alt / 60.0)
	if alt < 220.0:
		return Color("d9c77a").lerp(Color("8a6a4c"), (alt - 60.0) / 160.0)
	return Color("8a6a4c").lerp(Color.WHITE, minf((alt - 220.0) / 180.0, 1.0))


func _ruido(desvio: int, frequencia: float, oitavas: int) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = hash(Vector2i(semente, desvio))
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = frequencia
	r.fractal_type = FastNoiseLite.FRACTAL_FBM
	r.fractal_octaves = oitavas
	return r
