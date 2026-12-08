class_name Rios
extends RefCounted
## Os rios do planeta. Nascem em nascentes nas serras e descem até o mar
## seguindo o relevo: a cada passo vão para o lado mais baixo; onde não há
## lado mais baixo, seguem em frente e cavam (é aí que nascem os cânions).
## A superfície da água só desce; onde ela cai de uma vez, é cachoeira.
##
## O planeta é dividido em regiões (REGIAO metros); cada região tem as suas
## nascentes, sempre as mesmas para a mesma semente. Os rios de uma região
## são traçados uma vez (numa linha de trabalho, antes de o jogador chegar
## perto) e guardados num índice por células de CELULA metros, para a conta
## do relevo achar depressa o rio mais perto de um ponto.

const REGIAO := 4000.0
const NASCENTES_POR_REGIAO := 7
const ALTURA_DA_NASCENTE := 75.0  ## só nasce rio acima disso
const PASSO := 30.0  ## metros entre um ponto e o outro do rio
const PASSOS := 220  ## o rio mais comprido (~6,6 km)
const CELULA := 64.0
const RAIO_DE_PREPARO := 12000.0  ## prepara as regiões até essa distância do jogador
const MARGEM := 14.0  ## quanto em volta do leito o rio ainda mexe no chão (barranco)

var gerador: GeradorDoPlaneta
var _trava := Mutex.new()
var _indice := {}  ## Vector3i (célula) -> Array de índices de trecho
var _feitas := {}  ## Vector3i (região) -> true
var _pedidas := {}
var _fila: Array[Vector3i] = []
var _trabalhando := false
## trechos: início e fim (direção), nível da água em cada ponta, largura,
## cachoeira (a água cai na ponta final)
var _a := PackedVector3Array()
var _b := PackedVector3Array()
var _na := PackedFloat32Array()
var _nb := PackedFloat32Array()
var _largura := PackedFloat32Array()
var _cascata := PackedByteArray()
var nascentes: Array[Vector3] = []  ## onde cada rio nasce (água mais escura)


func _init(o_gerador: GeradorDoPlaneta) -> void:
	gerador = o_gerador


## As regiões em volta do ponto (na superfície), dentro do raio.
func _regioes_em_volta(ponto: Vector3, raio: float) -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	var vistas := {}
	var cima := ponto.normalized()
	var base := Planeta.base_local(cima)
	var n := ceili(raio / (REGIAO * 0.5))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var q := (cima * gerador.raio + base.x * i * REGIAO * 0.5 + base.z * j * REGIAO * 0.5).normalized() * gerador.raio
			if q.distance_to(cima * gerador.raio) > raio:
				continue
			var r := Vector3i(floori(q.x / REGIAO), floori(q.y / REGIAO), floori(q.z / REGIAO))
			if not vistas.has(r):
				vistas[r] = true
				lista.append(r)
	return lista


## Faz os rios das regiões em volta do ponto: já (antes do mundo carregar)
## ou numa linha de trabalho, sem travar o jogo.
func preparar_em_volta(ponto: Vector3, ja := false) -> void:
	var regioes := _regioes_em_volta(ponto, RAIO_DE_PREPARO)
	if ja:
		for r in regioes:
			if not _feitas.has(r):
				_tracar_regiao(r)
		return
	_trava.lock()
	for r in regioes:
		if not _feitas.has(r) and not _pedidas.has(r):
			_pedidas[r] = true
			_fila.append(r)
	var acordar := not _trabalhando and not _fila.is_empty()
	if acordar:
		_trabalhando = true
	_trava.unlock()
	if acordar:
		WorkerThreadPool.add_task(_trabalhar)


func _trabalhar() -> void:
	while true:
		_trava.lock()
		if _fila.is_empty():
			_trabalhando = false
			_trava.unlock()
			return
		var r: Vector3i = _fila.pop_front()
		_trava.unlock()
		_tracar_regiao(r)


func _tracar_regiao(r: Vector3i) -> void:
	_trava.lock()
	var ja: bool = _feitas.has(r)
	_trava.unlock()
	if ja:
		return
	var semente := hash(Vector4i(r.x, r.y, r.z, gerador.semente))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semente
	var trechos: Array = []
	for k in NASCENTES_POR_REGIAO:
		var p := (Vector3(r) + Vector3(rnd.randf(), rnd.randf(), rnd.randf())) * REGIAO
		var d := p.normalized()
		# fica só se o ponto cair dentro da região (cada nascente é de uma só)
		var q := d * gerador.raio
		if Vector3i(floori(q.x / REGIAO), floori(q.y / REGIAO), floori(q.z / REGIAO)) != r:
			continue
		var alt := gerador.altitude_base(d)
		if alt < ALTURA_DA_NASCENTE or gerador.lago_em(d).size() > 0:
			continue
		trechos.append_array(_tracar(d, rnd))
	_trava.lock()
	for t: Array in trechos:
		_guardar(t)
	_feitas[r] = true
	_trava.unlock()


## Traça um rio da nascente `d` até o mar (ou um lago, ou o fim). Devolve os
## trechos [a, b, nível a, nível b, largura, cachoeira].
func _tracar(d: Vector3, rnd: RandomNumberGenerator) -> Array:
	var trechos: Array = []
	var raio := gerador.raio
	var base := Planeta.base_local(d)
	var rumo := (base.x * cos(rnd.randf() * TAU) + base.z * sin(rnd.randf() * TAU)).normalized()
	var alt := gerador.altitude_base(d)
	var nivel := alt - 0.8
	var largura := 2.5
	_trava.lock()
	nascentes.append(d)
	_trava.unlock()
	for i in PASSOS:
		var cima := d
		var frente := (rumo - cima * rumo.dot(cima)).normalized()
		var lado := frente.cross(cima)
		# o lado mais baixo, entre os da frente
		var melhor := Vector3.ZERO
		var mais_baixo := INF
		for ang in [-1.1, -0.6, -0.25, 0.0, 0.25, 0.6, 1.1]:
			var dir := (frente * cos(ang) + lado * sin(ang))
			var c := (cima * raio + dir * PASSO).normalized()
			var a := gerador.altitude_base(c)
			if a < mais_baixo - 0.01 or (is_equal_approx(a, mais_baixo) and absf(ang) < 0.01):
				mais_baixo = a
				melhor = c
		var prox := melhor
		if mais_baixo >= alt:
			# nenhum lado desce: segue em frente cavando (cânion)
			prox = (cima * raio + frente * PASSO).normalized()
			mais_baixo = gerador.altitude_base(prox)
		var novo_nivel := minf(nivel - 0.05, mais_baixo - 0.8)
		largura = minf(largura + 0.06, 12.0)
		var cai := nivel - novo_nivel > 3.0
		trechos.append([d, prox, nivel, novo_nivel, largura, cai])
		# chegou no mar: acabou
		if mais_baixo < -0.5:
			break
		# entrou num lago: a água sai do outro lado (pela beira mais baixa,
		# ou por cima do paredão da represa: cachoeira) e o rio continua
		var lago := gerador.lago_em(prox)
		if not lago.is_empty():
			var centro: Vector3 = lago[0]
			var r: float = lago[1]
			var saida := _saida_do_lago(centro, r, rumo)
			var nivel_do_lago: float = lago[2]
			trechos.append([prox, saida, minf(novo_nivel, nivel_do_lago), minf(novo_nivel, nivel_do_lago), largura, false])
			d = saida
			alt = gerador.altitude_base(saida)
			nivel = minf(nivel_do_lago, alt - 0.8)
			rumo = (saida - centro).normalized()
			continue
		if i > 4 and _tem_rio_perto(prox * raio, largura + 6.0):
			break
		rumo = (prox - d).normalized()
		d = prox
		alt = mais_baixo
		nivel = novo_nivel
	return trechos


## Por onde a água sai do lago: o ponto mais baixo da beira, do lado para
## onde o rio vinha indo (até meia volta para cada lado).
func _saida_do_lago(centro: Vector3, r: float, rumo: Vector3) -> Vector3:
	var b := Planeta.base_local(centro)
	var melhor := Vector3.ZERO
	var mais_baixo := INF
	var a0 := atan2(rumo.dot(b.z), rumo.dot(b.x))
	for k in 9:
		var ang := a0 + (k - 4) * 0.35
		var q := (centro * gerador.raio + (b.x * cos(ang) + b.z * sin(ang)) * r * 1.75).normalized()
		var a := gerador.altitude_base(q)
		if a < mais_baixo:
			mais_baixo = a
			melhor = q
	return melhor


func _tem_rio_perto(p: Vector3, raio: float) -> bool:
	_trava.lock()
	var lista: Array = _indice.get(_celula(p), [])
	var achou := false
	for k: int in lista:
		if Geometry3D.get_closest_point_to_segment(p, _a[k] * gerador.raio, _b[k] * gerador.raio).distance_to(p) < raio:
			achou = true
			break
	_trava.unlock()
	return achou


func _celula(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELULA), floori(p.y / CELULA), floori(p.z / CELULA))


## Guarda um trecho e marca as células que ele toca (com a margem do barranco).
func _guardar(t: Array) -> void:
	var k := _a.size()
	_a.append(t[0])
	_b.append(t[1])
	_na.append(t[2])
	_nb.append(t[3])
	_largura.append(t[4])
	_cascata.append(1 if t[5] else 0)
	var pa: Vector3 = (t[0] as Vector3) * gerador.raio
	var pb: Vector3 = (t[1] as Vector3) * gerador.raio
	var folga := float(t[4]) * 0.5 + MARGEM + 4.0
	var lo := Vector3(minf(pa.x, pb.x), minf(pa.y, pb.y), minf(pa.z, pb.z)) - Vector3.ONE * folga
	var hi := Vector3(maxf(pa.x, pb.x), maxf(pa.y, pb.y), maxf(pa.z, pb.z)) + Vector3.ONE * folga
	var c0 := _celula(lo)
	var c1 := _celula(hi)
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			for z in range(c0.z, c1.z + 1):
				var c := Vector3i(x, y, z)
				if not _indice.has(c):
					_indice[c] = []
				(_indice[c] as Array).append(k)


## O rio no ponto `p` (em metros, na superfície): [nível da água, distância
## ao meio do leito, meia largura, cachoeira (0/1), quanto já andou (0 a 1)]
## do trecho mais perto, ou [] se não há rio ali.
func no_ponto(p: Vector3) -> Array:
	_trava.lock()
	var lista: Array = _indice.get(_celula(p), [])
	var melhor: Array = []
	var menor := INF
	for k: int in lista:
		var a := _a[k] * gerador.raio
		var b := _b[k] * gerador.raio
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var dist := p.distance_to(a + ab * t)
		var meia := _largura[k] * 0.5
		if dist - meia < menor and dist < meia + MARGEM:
			menor = dist - meia
			melhor = [lerpf(_na[k], _nb[k], t), dist, meia, _cascata[k], t]
	_trava.unlock()
	return melhor


## A nascente mais perto do ponto (metros), ou INF.
func distancia_da_nascente(p: Vector3) -> float:
	var menor := INF
	_trava.lock()
	for n in nascentes:
		menor = minf(menor, (n * gerador.raio).distance_to(p))
	_trava.unlock()
	return menor


func pronto_em(ponto: Vector3) -> bool:
	_trava.lock()
	var ok := true
	for r in _regioes_em_volta(ponto, RAIO_DE_PREPARO * 0.6):
		if not _feitas.has(r):
			ok = false
			break
	_trava.unlock()
	return ok
