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
## hordas saem de portais (Fauna.abrir_portais) e quebram blocos e construções (o que quebra cai no chão, como se o
## jogador tivesse quebrado). As ondas se espalham pela noite: 3 na primeira
## noite vermelha e 1 ou 2 a mais em cada uma depois, cada onda com 11 a 44
## bichos da mesma espécie. Cada noite vermelha vem com bichos
## NIVEL_POR_NOITE_VERMELHA níveis acima da anterior, e a região onde o
## jogador passou ela ganha esse tanto a mais de perigo. Ao amanhecer, a
## maior parte do que sobrou da horda vai embora; de 10 a 30% fica.

const PEDACO := 64.0  ## metros de cada pedaço da região
const DIAS_DA_NOITE_VERMELHA := 10
const NIVEL_POR_NOITE_VERMELHA := 3
const ONDAS_NA_PRIMEIRA := 3  ## ondas na primeira noite vermelha; cada uma depois tem 1 ou 2 a mais
const BICHOS_POR_ONDA := Vector2i(11, 44)  ## cada onda é de um bicho só (esqueletos ou aranhas); pedido dele: bem hardcore
const CHANCE_ONDA_DE_ARANHAS := 0.2
const HORAS_DAS_ONDAS := Vector2(19.0, 28.5)  ## da primeira à última onda (28,5 = 4h30 da manhã)
const ONDA_DISTANCIA := Vector2(38.0, 55.0)  ## de quão longe a horda chega
const FICAM_DE_DIA := Vector2(0.1, 0.3)  ## parte da horda que não vai embora ao amanhecer

var ceu: Ceu
var fauna: Fauna
var jogador: Jogador
var perigo := {}  ## Vector3i(face, i, j) -> perigo do pedaço
var _hora_antes := -1.0
var _ondas_feitas := 0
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


## O clima do ciclo de 10 dias (pedido dele): dias 1 a 6 mundo vivo e
## bonito; dias 7 a 9 a névoa cresce, o céu fecha e a cor lava (tensão);
## dia 10 a noite vermelha (lua vermelha, cinzas no ar); dia 11 amanhecer
## dourado (vitória). Calculado pelas horas até a próxima noite vermelha.
func _clima_do_ciclo() -> void:
	var h := ceu.hora
	var faltam := noites_ate_a_vermelha()
	var horas: float
	if h >= 18.0:
		horas = faltam * 24.0 - (h - 18.0)
	elif h < 6.0:
		horas = faltam * 24.0 - (h + 6.0)
	else:
		horas = faltam * 24.0 + (18.0 - h)
	var tensao := 1.0 - smoothstep(0.0, 84.0, horas)
	if noite_vermelha():
		tensao = 0.35  # na noite vermelha a névoa baixa: a horda tem que ser vista
	# a manhã depois de uma noite vermelha (vence quem sobreviveu)
	var vitoria := 0.0
	if h >= 4.5 and h < 15.0 and vermelha_da_noite(ceu.dias) > 0:
		vitoria = smoothstep(4.5, 6.5, h) * (1.0 - smoothstep(10.0, 15.0, h))
		tensao = 0.0
	ceu.tensao = tensao
	ceu.vitoria = vitoria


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
	_clima_do_ciclo()
	if vermelha != _vermelha_antes:
		_vermelha_antes = vermelha
		if vermelha:
			# ondas que já passaram (jogo carregado no meio da noite) não vêm mais
			_ondas_feitas = 0
			var total := ondas_da_noite(vermelha_da_noite(noite_de_agora()))
			while _ondas_feitas < total - 1 and _horas_da_noite() > _hora_da_onda(_ondas_feitas + 1, total):
				_ondas_feitas += 1
			Sons.tocar("noite_vermelha", null, 0.0, 0.0)
			noite_vermelha_comecou.emit()
		else:
			noite_vermelha_acabou.emit()
			if fauna != null:
				fauna.dispersar_horda(randf_range(FICAM_DE_DIA.x, FICAM_DE_DIA.y))
	var carregando: bool = get_parent().get("carregando") == true
	if vermelha and fauna != null and fauna.ligada and jogador.vivo and not carregando:
		var k := vermelha_da_noite(noite_de_agora())
		var total := ondas_da_noite(k)
		if _ondas_feitas < total and _horas_da_noite() >= _hora_da_onda(_ondas_feitas, total):
			_ondas_feitas += 1
			var especie: GDScript = Aranha if randf() < CHANCE_ONDA_DE_ARANHAS else Esqueleto
			fauna.abrir_portais(especie, randi_range(BICHOS_POR_ONDA.x, BICHOS_POR_ONDA.y), perigo_em(jogador.global_position) + nivel_da_horda())


## Quantas ondas tem a noite vermelha número k: 3 na primeira, e cada uma
## depois tem 1 ou 2 a mais que a anterior (sorteado, mas sempre igual).
static func ondas_da_noite(k: int) -> int:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7919
	var n := ONDAS_NA_PRIMEIRA
	for i in range(1, k):
		n += rnd.randi_range(1, 2)
	return n


## Horas desde as 18h (19h = 1, 4h da manhã = 10).
func _horas_da_noite() -> float:
	return ceu.hora - 18.0 if ceu.hora >= 18.0 else ceu.hora + 6.0


## Quando vem a onda i de total (em horas desde as 18h), espalhadas pela noite.
func _hora_da_onda(i: int, total: int) -> float:
	var de := HORAS_DAS_ONDAS.x - 18.0
	var ate := HORAS_DAS_ONDAS.y - 18.0
	return de + (ate - de) * (float(i) / maxf(total - 1, 1))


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
