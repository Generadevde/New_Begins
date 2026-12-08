class_name Perigo
extends Node
## Dificuldade por região e a noite vermelha.
##
## O planeta é dividido em pedaços de PEDACO metros (na grade do cubo, como
## os blocos). A região do jogador é o pedaço onde ele está mais os 8 em
## volta. Cada noite que acaba (às 6h) com o jogador numa região soma +1 de
## perigo nos 9 pedaços dela. O perigo do lugar é o nível dos bichos que
## nascem ali (mais vida, mais dano, maiores) e faz nascer mais bicho.
##
## A cada DIAS_DA_NOITE_VERMELHA noites vem a noite vermelha: a lua fica
## vermelha, o vento para e chegam as hordas, de fora, atrás do jogador. As
## hordas quebram blocos e construções. Cada noite vermelha vem com bichos
## NIVEL_POR_NOITE_VERMELHA níveis acima da anterior, e a região onde o
## jogador passou ela ganha esse tanto a mais de perigo. Ao amanhecer, o que
## sobrou da horda vai embora.

const PEDACO := 64.0  ## metros de cada pedaço da região
const DIAS_DA_NOITE_VERMELHA := 10
const NIVEL_POR_NOITE_VERMELHA := 3
const ONDA_A_CADA := Vector2(22.0, 32.0)  ## segundos entre uma onda da horda e a outra
const ONDA_TAMANHO := 3  ## bichos na onda da primeira noite vermelha (cresce 2 a cada uma)
const ONDA_DISTANCIA := Vector2(38.0, 55.0)  ## de quão longe a horda chega

var ceu: Ceu
var fauna: Fauna
var jogador: Jogador
var perigo := {}  ## Vector3i(face, i, j) -> perigo do pedaço
var _hora_antes := -1.0
var _proxima_onda := 5.0
var _vermelha_antes := false

signal noite_vermelha_comecou
signal noite_vermelha_acabou


## Quantos pedaços por lado de cada face do cubo.
static func _por_lado() -> int:
	return maxi(1, roundi(5000.0 * PI / 2.0 / PEDACO))


## O pedaço onde fica a direção.
static func pedaco_de(direcao: Vector3) -> Vector3i:
	var face := Subsolo.face_de(direcao)
	var e: Array = Pedaco.FACES[face]
	var dn := direcao.dot(e[0])
	var a := atan(direcao.dot(e[1]) / dn) * 4.0 / PI
	var b := atan(direcao.dot(e[2]) / dn) * 4.0 / PI
	var n := _por_lado()
	return Vector3i(face, clampi(floori((a + 1.0) * 0.5 * n), 0, n - 1), clampi(floori((b + 1.0) * 0.5 * n), 0, n - 1))


## O meio do pedaço (direção).
static func meio_do_pedaco(p: Vector3i) -> Vector3:
	var n := float(_por_lado())
	return Pedaco.direcao_na_face(p.x, -1.0 + (p.y + 0.5) * 2.0 / n, -1.0 + (p.z + 0.5) * 2.0 / n)


## Os 9 pedaços da região em volta da direção (passa de uma face para a
## outra do cubo sem problema: o vizinho é achado andando PEDACO metros).
func regiao(direcao: Vector3) -> Array[Vector3i]:
	var meio := pedaco_de(direcao)
	var centro := meio_do_pedaco(meio)
	var e: Array = Pedaco.FACES[meio.x]
	# eixos da face, rentes ao chão do meio
	var ea: Vector3 = (e[1] as Vector3) - centro * centro.dot(e[1])
	var eb: Vector3 = (e[2] as Vector3) - centro * centro.dot(e[2])
	ea = ea.normalized()
	eb = eb.normalized()
	var lista: Array[Vector3i] = []
	for da in [-1, 0, 1]:
		for db in [-1, 0, 1]:
			var p := pedaco_de((centro * 5000.0 + (ea * da + eb * db) * PEDACO).normalized())
			if not p in lista:
				lista.append(p)
	return lista


## O perigo (nível dos bichos) num ponto do mundo.
func perigo_em(ponto: Vector3) -> int:
	return int(perigo.get(pedaco_de(ponto.normalized()), 0))


## Qual noite é agora (1 = a primeira), ou 0 se é dia.
func noite_de_agora() -> int:
	if ceu == null:
		return 0
	if ceu.hora >= 18.0:
		return ceu.dias + 1
	if ceu.hora < 6.0:
		return ceu.dias
	return 0


## A noite vermelha número k (1, 2, 3...) da noite n; 0 se não é vermelha.
static func vermelha_da_noite(n: int) -> int:
	return n / DIAS_DA_NOITE_VERMELHA if n > 0 and n % DIAS_DA_NOITE_VERMELHA == 0 else 0


func noite_vermelha() -> bool:
	return vermelha_da_noite(noite_de_agora()) > 0


## Quantas noites faltam para a próxima vermelha (0 = é hoje à noite / agora).
func noites_ate_a_vermelha() -> int:
	var n := noite_de_agora()
	if n == 0:
		n = ceu.dias + 1  # de dia: a próxima noite
	return (DIAS_DA_NOITE_VERMELHA - n % DIAS_DA_NOITE_VERMELHA) % DIAS_DA_NOITE_VERMELHA


## Nível dos bichos da horda desta noite vermelha.
func nivel_da_horda() -> int:
	return vermelha_da_noite(noite_de_agora()) * NIVEL_POR_NOITE_VERMELHA


func _process(delta: float) -> void:
	if ceu == null or jogador == null:
		return
	var h := ceu.hora
	# amanheceu (passou das 6h): a noite que acabou conta para a região
	if _hora_antes >= 0.0 and _hora_antes < 6.0 and h >= 6.0 and h < 12.0:
		_noite_passou(ceu.dias)
	_hora_antes = h
	var vermelha := noite_vermelha()
	ceu.noite_vermelha = vermelha
	if vermelha != _vermelha_antes:
		_vermelha_antes = vermelha
		if vermelha:
			_proxima_onda = 6.0
			noite_vermelha_comecou.emit()
		else:
			noite_vermelha_acabou.emit()
			if fauna != null:
				fauna.dispersar_horda()
	var carregando: bool = get_parent().get("carregando") == true
	if vermelha and fauna != null and fauna.ligada and jogador.vivo and not carregando:
		_proxima_onda -= delta
		if _proxima_onda <= 0.0:
			_proxima_onda = randf_range(ONDA_A_CADA.x, ONDA_A_CADA.y)
			var k := vermelha_da_noite(noite_de_agora())
			fauna.trazer_horda(ONDA_TAMANHO + 2 * (k - 1), perigo_em(jogador.global_position) + nivel_da_horda(), ONDA_DISTANCIA)


func _noite_passou(n: int) -> void:
	if n <= 0:
		return
	var soma := 1 + (NIVEL_POR_NOITE_VERMELHA if vermelha_da_noite(n) > 0 else 0)
	for p in regiao(jogador.global_position.normalized()):
		perigo[p] = int(perigo.get(p, 0)) + soma


func para_salvar() -> Array:
	var lista := []
	for p: Vector3i in perigo:
		lista.append([p.x, p.y, p.z, perigo[p]])
	return lista


func carregar(lista: Array) -> void:
	perigo.clear()
	for d: Array in lista:
		perigo[Vector3i(int(d[0]), int(d[1]), int(d[2]))] = int(d[3])
