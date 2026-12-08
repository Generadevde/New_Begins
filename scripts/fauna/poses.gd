class_name Poses
extends RefCounted
## Animações dos seres em 3D, feitas por código. Cada função recebe o nome da
## animação e o tempo (segundos) e devolve, para cada parte que mexe,
## [giro (x, y, z em radianos), desvio da posição (metros)].
##
## Dentro de cada parte: x é para o lado, y para cima e z para a frente.
## Girar em x: uma parte que aponta para cima (tronco, cabeça) inclina para a
## frente com valor positivo; uma que aponta para baixo (perna, braço) vai
## para a frente com valor negativo.


## Pose da espécie (nome da função aqui) na animação e no tempo dados.
static func de(especie: String, animacao: String, t: float) -> Dictionary:
	match especie:
		"esqueleto":
			return esqueleto(animacao, t)
		"porco":
			return porco(animacao, t)
		"ave":
			return ave(animacao, t)
		"aranha":
			return aranha(animacao, t)
	return {}


## Valor de uma curva feita de pontos [tempo, valor], com passagem suave.
static func curva(t: float, pontos: Array) -> float:
	if t <= pontos[0][0]:
		return pontos[0][1]
	for i in range(1, pontos.size()):
		if t <= pontos[i][0]:
			var a: Array = pontos[i - 1]
			var b: Array = pontos[i]
			var k := smoothstep(0.0, 1.0, (t - a[0]) / maxf(b[0] - a[0], 0.0001))
			return lerpf(a[1], b[1], k)
	return pontos[-1][1]


static func esqueleto(animacao: String, t: float) -> Dictionary:
	match animacao:
		"parado":
			var r := sin(t * 1.8)
			return {
				"tronco": [Vector3(0.08 + 0.03 * r, 0, 0)],
				"cabeca": [Vector3(0.05 - 0.04 * r, sin(t * 0.7) * 0.25, 0.03 * r)],
				"braco_e": [Vector3(0.02 * r, 0, -0.05)],
				"braco_d": [Vector3(-0.1 - 0.02 * r, 0, 0.05)],
				"antebraco_d": [Vector3(-0.35, 0, 0)],
			}
		"andar":
			var w := t * TAU * 1.1
			var s := sin(w)
			return {
				"quadril": [Vector3(0, 0.08 * s, 0), Vector3(0, 0.025 * absf(cos(w)), 0)],
				"tronco": [Vector3(0.16, -0.1 * s, 0)],
				"cabeca": [Vector3(0.0, 0.08 * s, 0)],
				"coxa_e": [Vector3(-0.45 * s, 0, 0)],
				"coxa_d": [Vector3(0.45 * s, 0, 0)],
				"canela_e": [Vector3(0.55 * maxf(0.0, cos(w)), 0, 0)],
				"canela_d": [Vector3(0.55 * maxf(0.0, -cos(w)), 0, 0)],
				"braco_e": [Vector3(0.35 * s, 0, -0.05)],
				"antebraco_e": [Vector3(-0.25, 0, 0)],
				"braco_d": [Vector3(-0.2 - 0.15 * s, 0, 0.05)],
				"antebraco_d": [Vector3(-0.45, 0, 0)],
			}
		"atacar":  # 0,75 s; a espada pega em 0,42 s
			var braco := curva(t, [[0.0, -0.2], [0.3, -2.6], [0.4, -2.7], [0.5, 0.0], [0.58, 0.15], [0.75, -0.2]])
			var cotovelo := curva(t, [[0.0, -0.4], [0.3, -1.1], [0.42, -0.2], [0.58, -0.3], [0.75, -0.4]])
			var lomba := curva(t, [[0.0, 0.1], [0.3, -0.12], [0.45, 0.4], [0.75, 0.12]])
			var torce := curva(t, [[0.0, 0.0], [0.3, -0.35], [0.45, 0.25], [0.75, 0.0]])
			return {
				"tronco": [Vector3(lomba, torce, 0)],
				"cabeca": [Vector3(-lomba * 0.4, -torce * 0.5, 0)],
				"braco_d": [Vector3(braco, 0, 0.15)],
				"antebraco_d": [Vector3(cotovelo, 0, 0)],
				"braco_e": [Vector3(0.3, 0, -0.35)],
				"coxa_e": [Vector3(-0.3, 0, 0)],
				"coxa_d": [Vector3(0.25, 0, 0)],
				"canela_e": [Vector3(0.25, 0, 0)],
			}
		"dano":  # 0,42 s
			var golpe := curva(t, [[0.0, 0.0], [0.1, 1.0], [0.42, 0.0]])
			return {
				"tronco": [Vector3(-0.35 * golpe, 0.15 * golpe, 0)],
				"cabeca": [Vector3(-0.4 * golpe, 0, 0.2 * golpe)],
				"braco_e": [Vector3(-0.5 * golpe, 0, -0.3 * golpe)],
				"braco_d": [Vector3(-0.3 * golpe, 0, 0.3 * golpe)],
				"quadril": [Vector3.ZERO, Vector3(0, 0, -0.08 * golpe)],
			}
		"desmontar", "cranio", "levantar":
			# o sol nasceu: a ossada desaba e afunda no chão; o crânio cai e
			# fica rolado de lado. "levantar" é o mesmo ao contrário.
			var u := t
			if animacao == "cranio":
				u = 1.4
			elif animacao == "levantar":
				u = 1.4 - t
			var c := curva(u, [[0.0, 0.0], [0.35, 0.25], [1.1, 1.0], [1.4, 1.0]])
			var j := curva(u, [[0.0, 0.0], [0.4, 1.0], [1.4, 1.0]])
			var rola := curva(u, [[0.0, 0.0], [0.8, 0.0], [1.25, 1.0], [1.4, 1.0]])
			return {
				"quadril": [Vector3(0, 0, 0.1 * c), Vector3(0, -1.47 * c, 0)],
				"tronco": [Vector3(0.3 * j - 0.3 * c, 0, 0)],
				"cabeca": [Vector3(0.25 * rola, 0.6 * rola, 1.3 * rola), Vector3(0.03 * rola, 0, 0.03 * rola)],
				"coxa_e": [Vector3(-1.2 * j, 0, -0.6 * j)],
				"coxa_d": [Vector3(-1.1 * j, 0, 0.7 * j)],
				"canela_e": [Vector3(1.5 * j, 0, 0)],
				"canela_d": [Vector3(1.4 * j, 0, 0)],
				"braco_e": [Vector3(-0.3 * j, 0, -1.3 * j)],
				"braco_d": [Vector3(-0.5 * j, 0, 1.3 * j)],
				"antebraco_d": [Vector3(0.3 * j, 0, 0)],
			}
		"morrer":  # desmonta: cai de joelhos e os ossos se espalham no chão
			var c := curva(t, [[0.0, 0.0], [0.5, 0.45], [1.2, 1.0]])
			var j := curva(t, [[0.0, 0.0], [0.5, 1.0], [1.2, 1.0]])
			return {
				"quadril": [Vector3(-0.3 * c, 0, 0.2 * c), Vector3(0, -0.85 * c, 0.05 * c)],
				"tronco": [Vector3(1.25 * c, 0.3 * c, 0.2 * c), Vector3(0, -0.05 * c, 0)],
				"cabeca": [Vector3(0.6 * c, 0.8 * c, 0.9 * c), Vector3(0.12 * c, -0.25 * c, 0.25 * c)],
				"coxa_e": [Vector3(-1.4 * j, 0, -0.4 * c)],
				"coxa_d": [Vector3(-1.2 * j, 0, 0.5 * c)],
				"canela_e": [Vector3(1.6 * j, 0, 0)],
				"canela_d": [Vector3(1.4 * j, 0, 0)],
				"braco_e": [Vector3(-0.6 * c, 0, -1.2 * c)],
				"braco_d": [Vector3(-1.0 * c, 0, 1.1 * c)],
				"antebraco_d": [Vector3(0.4 * c, 0, 0)],
			}
	return {}


static func porco(animacao: String, t: float) -> Dictionary:
	match animacao:
		"parado":
			var r := sin(t * 1.6)
			return {
				"corpo": [Vector3.ZERO, Vector3(0, 0.006 * r, 0)],
				"cabeca": [Vector3(0.05 + 0.05 * r, 0.25 * sin(t * 0.5), 0)],
				"rabo": [Vector3(0, 0.4 * sin(t * 6.0), 0)],
			}
		"andar", "correr":
			var correndo := animacao == "correr"
			var w := t * TAU * (2.2 if correndo else 1.1)
			var a := 0.65 if correndo else 0.35
			var s := sin(w)
			# andando: pares em diagonal; correndo: as da frente juntas e as de trás juntas
			var frente_e := s
			var frente_d := s if correndo else -s
			var tras_e := -s if correndo else -s
			var tras_d := -s if correndo else s
			return {
				"corpo": [Vector3((0.1 * cos(w)) if correndo else 0.0, 0, 0.03 * s), Vector3(0, (0.06 if correndo else 0.02) * absf(cos(w)), 0)],
				"cabeca": [Vector3(0.06 * sin(w * 2.0) + (0.1 if correndo else 0.0), 0, 0)],
				"pata_fe": [Vector3(-a * frente_e, 0, 0)],
				"pata_fd": [Vector3(-a * frente_d, 0, 0)],
				"pata_te": [Vector3(-a * tras_e, 0, 0)],
				"pata_td": [Vector3(-a * tras_d, 0, 0)],
				"rabo": [Vector3(0, 0.5 * sin(w * 2.0), 0)],
			}
		"comer":  # 1,5 s: abaixa, fuça o chão e levanta
			var baixa := curva(t, [[0.0, 0.0], [0.3, 1.0], [1.2, 1.0], [1.5, 0.0]])
			var fuca := sin(t * 18.0) * 0.08 * baixa
			return {
				"cabeca": [Vector3(0.75 * baixa + fuca, 0.1 * sin(t * 5.0) * baixa, 0)],
				"corpo": [Vector3(0.08 * baixa, 0, 0)],
				"pata_fe": [Vector3(0.12 * baixa, 0, 0)],
				"pata_fd": [Vector3(0.12 * baixa, 0, 0)],
				"rabo": [Vector3(0, 0.6 * sin(t * 9.0), 0)],
			}
		"dano":  # 0,43 s: encolhe e levanta a cabeça
			var g := curva(t, [[0.0, 0.0], [0.1, 1.0], [0.43, 0.0]])
			return {
				"corpo": [Vector3(-0.2 * g, 0, 0.25 * g), Vector3(0, 0.05 * g, 0)],
				"cabeca": [Vector3(-0.5 * g, 0.3 * g, 0)],
				"pata_fe": [Vector3(-0.4 * g, 0, 0)],
				"pata_fd": [Vector3(-0.3 * g, 0, 0)],
			}
		"atacar":  # 0,64 s: abaixa a cabeça, investe e joga as presas para cima
			var baixa := curva(t, [[0.0, 0.0], [0.22, 1.0], [0.32, -0.7], [0.64, 0.0]])
			var vai := curva(t, [[0.0, 0.0], [0.22, -0.4], [0.32, 1.0], [0.64, 0.0]])
			return {
				"cabeca": [Vector3(0.55 * baixa, 0, 0)],
				"corpo": [Vector3(0.12 * baixa, 0, 0), Vector3(0, 0, -0.18 * vai)],
				"pata_fe": [Vector3(-0.5 * vai, 0, 0)],
				"pata_fd": [Vector3(-0.5 * vai, 0, 0)],
				"pata_te": [Vector3(0.4 * vai, 0, 0)],
				"pata_td": [Vector3(0.4 * vai, 0, 0)],
				"rabo": [Vector3(0, 0.6 * sin(t * 14.0), 0)],
			}
		"morto":
			return {
				"pata_fe": [Vector3(-0.4, 0, -0.2)],
				"pata_fd": [Vector3(-0.3, 0, 0.2)],
				"pata_te": [Vector3(0.4, 0, -0.2)],
				"pata_td": [Vector3(0.3, 0, 0.2)],
				"cabeca": [Vector3(0.2, 0, 0)],
			}
	return {}


## Galinha, galo e pintinho: peças corpo, cabeca, pata_e, pata_d, asa_e,
## asa_d e rabo. A asa esquerda sobe girando para trás no eixo z, a direita
## para a frente.
static func ave(animacao: String, t: float) -> Dictionary:
	match animacao:
		"parado":
			var r := sin(t * 2.2)
			return {
				"corpo": [Vector3.ZERO, Vector3(0, 0.004 * r, 0)],
				"cabeca": [Vector3(0.08 * maxf(sin(t * 0.9), 0.0), 0.5 * sin(t * 0.7), 0)],
				"rabo": [Vector3(0.05 * r, 0, 0)],
			}
		"andar", "correr":
			var correndo := animacao == "correr"
			var w := t * TAU * (3.2 if correndo else 1.8)
			var a := 0.7 if correndo else 0.45
			var s := sin(w)
			var bate := (0.6 + 0.4 * sin(w * 2.0)) if correndo else 0.0
			return {
				# o pescoço vai e vem a cada passo (o jeito de andar da galinha)
				"corpo": [Vector3(0.15 if correndo else 0.0, 0, 0.06 * s), Vector3(0, 0.02 * absf(cos(w)), 0)],
				"cabeca": [Vector3(0.1 * sin(w * 2.0), 0, 0), Vector3(0, 0, -0.035 * sin(w * 2.0))],
				"pata_e": [Vector3(-a * s, 0, 0)],
				"pata_d": [Vector3(a * s, 0, 0)],
				"asa_e": [Vector3(0, 0, -0.9 * bate)],
				"asa_d": [Vector3(0, 0, 0.9 * bate)],
				"rabo": [Vector3(0.1 * sin(w * 2.0), 0, 0)],
			}
		"comer":  # 1,5 s: bica o chão três vezes
			var baixa := curva(t, [[0.0, 0.0], [0.2, 1.0], [1.3, 1.0], [1.5, 0.0]])
			var bica := maxf(sin(t * 12.0), 0.0) * baixa
			return {
				"corpo": [Vector3(0.35 * baixa, 0, 0)],
				"cabeca": [Vector3(0.6 * baixa + 0.5 * bica, 0, 0)],
				"rabo": [Vector3(-0.3 * baixa, 0, 0)],
			}
		"dano":  # 0,43 s: pula de susto, de asas abertas
			var g := curva(t, [[0.0, 0.0], [0.12, 1.0], [0.43, 0.0]])
			return {
				"corpo": [Vector3(-0.3 * g, 0, 0), Vector3(0, 0.12 * g, 0)],
				"cabeca": [Vector3(-0.5 * g, 0, 0)],
				"asa_e": [Vector3(0, 0, -1.3 * g)],
				"asa_d": [Vector3(0, 0, 1.3 * g)],
				"pata_e": [Vector3(0.5 * g, 0, 0)],
				"pata_d": [Vector3(0.3 * g, 0, 0)],
			}
		"atacar":  # 0,64 s: salta de asas abertas e bica
			var sobe := curva(t, [[0.0, 0.0], [0.25, 1.0], [0.4, 0.4], [0.64, 0.0]])
			var bica := curva(t, [[0.0, 0.0], [0.25, -0.5], [0.34, 1.0], [0.64, 0.0]])
			return {
				"corpo": [Vector3(0.2 * bica, 0, 0), Vector3(0, 0.25 * sobe, -0.12 * maxf(bica, 0.0))],
				"cabeca": [Vector3(0.8 * bica, 0, 0)],
				"asa_e": [Vector3(0, 0, -1.4 * sobe)],
				"asa_d": [Vector3(0, 0, 1.4 * sobe)],
				"pata_e": [Vector3(-0.8 * sobe, 0, 0)],
				"pata_d": [Vector3(-0.8 * sobe, 0, 0)],
			}
		"chocar":  # sentada no ninho: o corpo baixa e cobre as pernas
			return {
				"corpo": [Vector3.ZERO, Vector3(0, -0.13, 0)],
				"cabeca": [Vector3(-0.1 + 0.06 * sin(t * 0.8), 0.4 * sin(t * 0.4), 0)],
				"asa_e": [Vector3(0, 0, -0.15)],
				"asa_d": [Vector3(0, 0, 0.15)],
				"pata_e": [Vector3(1.2, 0, 0)],
				"pata_d": [Vector3(1.2, 0, 0)],
			}
		"morto":
			return {
				"pata_e": [Vector3(-0.6, 0, 0)],
				"pata_d": [Vector3(-0.4, 0, 0)],
				"asa_e": [Vector3(0, 0, -0.6)],
				"cabeca": [Vector3(0.6, 0, 0)],
			}
	return {}


## Aranha: 8 pernas (coxa_<lado><n>, pe_<lado><n>; lado e/d, n de 1 a 4 da
## frente para trás), corpo, abdomen e presas. Na coxa, girar em y leva a
## perna para a frente ou para trás e girar em z levanta (o sinal depende do
## lado); o pé dobra no joelho girando em z.
const _PERNAS := [["e", 1], ["e", 2], ["e", 3], ["e", 4], ["d", 1], ["d", 2], ["d", 3], ["d", 4]]


## Pose de uma perna: `frente` (radianos, para a frente), `sobe` (levanta a
## coxa) e `dobra` (fecha o joelho).
static func _perna(pose: Dictionary, lado: String, n: int, frente: float, sobe: float, dobra: float) -> void:
	var sinal := -1.0 if lado == "e" else 1.0
	pose["coxa_%s%d" % [lado, n]] = [Vector3(0, -sinal * frente, sinal * sobe)]
	pose["pe_%s%d" % [lado, n]] = [Vector3(0, 0, -sinal * dobra)]


static func aranha(animacao: String, t: float) -> Dictionary:
	var pose := {}
	match animacao:
		"parado":
			var r := sin(t * 1.6)
			pose["abdomen"] = [Vector3(0.04 * r, 0, 0)]
			pose["presas"] = [Vector3(0.1 + 0.08 * sin(t * 3.1), 0, 0)]
			pose["corpo"] = [Vector3(0, 0, 0), Vector3(0, 0.015 * r, 0)]
			for p: Array in _PERNAS:
				_perna(pose, p[0], p[1], 0.03 * sin(t * 1.3 + p[1]), 0.02 * r, 0.0)
		"andar":
			var w := t * TAU * 1.7
			pose["corpo"] = [Vector3(0, 0.05 * sin(w), 0), Vector3(0, 0.03 * absf(sin(w)), 0)]
			pose["abdomen"] = [Vector3(0.05 * sin(w * 2.0), -0.06 * sin(w), 0)]
			for p: Array in _PERNAS:
				var grupo_a: bool = (p[0] == "e") == (int(p[1]) % 2 == 1)
				var fase := w + (0.0 if grupo_a else PI)
				var no_ar := maxf(0.0, cos(fase))
				_perna(pose, p[0], p[1], 0.28 * sin(fase), 0.3 * no_ar, 0.25 * no_ar)
		"atacar":  # 0,67 s; a mordida pega em 0,33 s
			var avanca := curva(t, [[0.0, 0.0], [0.2, -0.25], [0.33, 0.4], [0.5, 0.2], [0.67, 0.0]])
			var boca := curva(t, [[0.0, 0.1], [0.2, -0.7], [0.33, 0.5], [0.67, 0.1]])
			var ergue := curva(t, [[0.0, 0.0], [0.2, 0.9], [0.33, -0.1], [0.67, 0.0]])
			pose["corpo"] = [Vector3(avanca, 0, 0), Vector3(0, 0.15 * maxf(-avanca, 0.0), 0.25 * maxf(avanca, 0.0))]
			pose["presas"] = [Vector3(boca, 0, 0)]
			pose["abdomen"] = [Vector3(-avanca * 0.5, 0, 0)]
			for p: Array in _PERNAS:
				if int(p[1]) <= 2:
					_perna(pose, p[0], p[1], 0.35 * ergue, ergue * (1.0 if int(p[1]) == 1 else 0.6), ergue * 0.6)
				else:
					_perna(pose, p[0], p[1], -0.1 * avanca, 0.0, 0.0)
		"teia":  # 0,8 s; a teia sai em 0,4 s
			var empina := curva(t, [[0.0, 0.0], [0.3, -0.35], [0.45, 0.15], [0.8, 0.0]])
			var rabo := curva(t, [[0.0, 0.0], [0.3, 0.5], [0.45, -0.2], [0.8, 0.0]])
			pose["corpo"] = [Vector3(empina, 0, 0), Vector3(0, -empina * 0.4, 0)]
			pose["abdomen"] = [Vector3(rabo, 0, 0)]
			pose["presas"] = [Vector3(curva(t, [[0.0, 0.1], [0.35, -0.8], [0.5, 0.2], [0.8, 0.1]]), 0, 0)]
			for p: Array in _PERNAS:
				_perna(pose, p[0], p[1], 0.0, -empina * (0.8 if int(p[1]) <= 2 else -0.3), 0.0)
		"dano":  # 0,42 s
			var tranco := curva(t, [[0.0, 0.0], [0.08, -0.3], [0.42, 0.0]])
			pose["corpo"] = [Vector3(tranco, 0, 0.15 * tranco)]
			pose["abdomen"] = [Vector3(-tranco, 0, 0)]
			for p: Array in _PERNAS:
				_perna(pose, p[0], p[1], 0.0, -tranco * 0.6, -tranco * 0.5)
		"morrer":  # 1,2 s: cai e encolhe as pernas
			var k := curva(t, [[0.0, 0.0], [0.6, 1.0], [1.2, 1.0]])
			var treme := sin(t * 40.0) * 0.08 * (1.0 - k) * float(t < 0.6)
			pose["corpo"] = [Vector3(0.15 * k, 0, 0.25 * k), Vector3(0, -0.45 * k, 0)]
			pose["abdomen"] = [Vector3(0.2 * k, 0, 0)]
			pose["presas"] = [Vector3(-0.5 * k, 0, 0)]
			for p: Array in _PERNAS:
				_perna(pose, p[0], p[1], 0.2 * k * (1.0 if int(p[1]) <= 2 else -1.0), 0.9 * k + treme, 2.0 * k)
		"enrolar", "casulo", "sair":
			var k := 1.0
			if animacao == "enrolar":
				k = curva(t, [[0.0, 0.0], [1.2, 1.0]])
			elif animacao == "sair":
				k = curva(t, [[0.0, 1.0], [1.2, 0.0]])
			pose["corpo"] = [Vector3(0, 0, 0), Vector3(0, -0.35 * k, 0)]
			pose["abdomen"] = [Vector3(0.15 * k, 0, 0)]
			for p: Array in _PERNAS:
				_perna(pose, p[0], p[1], 0.35 * k * (1.0 if int(p[1]) <= 2 else -1.0), 0.6 * k, 1.6 * k)
	return pose
