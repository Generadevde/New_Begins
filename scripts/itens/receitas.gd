class_name Receitas
extends RefCounted
## Receitas da criação. Cada uma diz o que entra (id -> quantidade, em
## qualquer ordem e em qualquer dos 3 espaços) e o que sai.
##
## Uma combinação vale quando os itens da bancada são exatamente os da receita
## (nenhum a mais) e há pelo menos a quantidade pedida de cada um. Ao criar,
## gasta só o pedido; o que sobrar fica na bancada. Se mais de uma receita
## servir (a faca e o machado usam os mesmos itens), o jogador escolhe com
## as setinhas ao lado do resultado; a primeira é a que pede mais.
##
## "precisa_bancada": true quer dizer que só sai perto de uma bancada de
## trabalho construída (lá a criação ganha o 4º espaço); "pedra", só na
## bancada de pedra (as coisas de ferro). A de pedra também faz as de madeira.

static var lista: Array[Dictionary] = [
	{"entra": {"madeira": 1}, "sai": {"id": "madeira_refinada", "quantidade": 2}},
	{"entra": {"madeira_refinada": 1}, "sai": {"id": "cabo", "quantidade": 4}},
	{"entra": {"cabo": 1, "pedra": 1, "resina": 1}, "sai": {"id": "faca", "quantidade": 1}},
	{"entra": {"madeira_refinada": 4, "pedra": 3}, "sai": {"id": "bancada", "quantidade": 1}},
	{"entra": {"carvao": 1, "cabo": 1, "resina": 1}, "sai": {"id": "tocha", "quantidade": 2}},
	{"entra": {"cabo": 2, "resina": 2, "pedra": 4}, "sai": {"id": "picareta", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"cabo": 3, "resina": 2, "pedra": 2}, "sai": {"id": "pa", "quantidade": 1}, "precisa_bancada": true},
	# peças de casa (na bancada): madeira refinada; pedra com argila de liga
	{"entra": {"madeira_refinada": 2}, "sai": {"id": "piso_madeira", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"madeira_refinada": 3}, "sai": {"id": "parede_madeira", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"madeira_refinada": 2, "cabo": 1}, "sai": {"id": "teto_madeira", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"madeira_refinada": 2, "resina": 1}, "sai": {"id": "telhado_madeira", "quantidade": 1}, "precisa_bancada": true},
	# fogueira (de mão), muro, porta, espinhos, fornalha e faca de presa (0.13.0)
	{"entra": {"madeira": 1, "cabo": 1, "resina": 1}, "sai": {"id": "fogueira", "quantidade": 1}},
	{"entra": {"madeira": 1, "carvao": 1}, "sai": {"id": "fogueira", "quantidade": 1}},
	{"entra": {"pedra": 2}, "sai": {"id": "muro_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"madeira_refinada": 6}, "sai": {"id": "porta_madeira", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"madeira": 6}, "sai": {"id": "espinhos", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"pedra": 8, "argila": 2}, "sai": {"id": "fornalha", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"presa": 2, "resina": 4, "pedra": 2}, "sai": {"id": "faca_presa", "quantidade": 1}, "precisa_bancada": true},
	# cerca e porteira (peças de 1 bloco)
	{"entra": {"madeira_refinada": 1, "cabo": 2}, "sai": {"id": "cerca_madeira", "quantidade": 3}, "precisa_bancada": true},
	{"entra": {"madeira_refinada": 2, "cabo": 1, "resina": 1}, "sai": {"id": "porteira_madeira", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"pedra": 4, "argila": 1}, "sai": {"id": "piso_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"pedra": 4}, "sai": {"id": "parede_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"pedra": 3, "argila": 1}, "sai": {"id": "teto_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"pedra": 3, "argila": 1, "madeira_refinada": 1}, "sai": {"id": "telhado_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"cabo": 2, "pedra": 4, "resina": 4}, "sai": {"id": "machado_de_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"cabo": 4, "pedra": 1, "resina": 2}, "sai": {"id": "lanca", "quantidade": 1}, "precisa_bancada": true},
	# Cb 0.22.0: arco e flecha, ferro, couro
	{"entra": {"teia": 2}, "sai": {"id": "linha", "quantidade": 1}},
	# Ex 0.28.0: pólvora e isqueiro
	{"entra": {"enxofre": 1}, "sai": {"id": "polvora", "quantidade": 2}},
	{"entra": {"silex": 1, "lingote_ferro": 1}, "sai": {"id": "isqueiro", "quantidade": 1}},
	{"entra": {"cabo": 1}, "sai": {"id": "flecha", "quantidade": 3}},
	{"entra": {"cabo": 2, "linha": 4}, "sai": {"id": "arco", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"pedra": 12, "madeira_refinada": 4, "argila": 2}, "sai": {"id": "bancada_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"couro": 6}, "sai": {"id": "capuz_couro", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"couro": 16}, "sai": {"id": "colete_couro", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"couro": 10}, "sai": {"id": "calcas_couro", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"couro": 4}, "sai": {"id": "sapatos_couro", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"lingote_ferro": 6}, "sai": {"id": "cabo_ferro", "quantidade": 1}, "precisa_bancada": "pedra"},
	{"entra": {"lingote_ferro": 14}, "sai": {"id": "chapa_ferro", "quantidade": 1}, "precisa_bancada": "pedra"},
	# Co 0.26.0: lavoura (receitas das enxadas para ele aprovar)
	{"entra": {"cabo": 2, "madeira_refinada": 2}, "sai": {"id": "enxada_madeira", "quantidade": 1}},
	{"entra": {"cabo": 2, "pedra": 2, "resina": 1}, "sai": {"id": "enxada_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"trigo": 20}, "sai": {"id": "pao_cru", "quantidade": 1}},
]


## As ferramentas de ferro: a receita da de pedra com chapa no lugar da pedra,
## com cabo de madeira ou de ferro. E a espada (1 cabo e 3 chapas).
static func _de_ferro() -> void:
	var pedra := {"faca": "faca_ferro", "picareta": "picareta_ferro", "pa": "pa_ferro", "machado_de_pedra": "machado_ferro", "lanca": "lanca_ferro", "enxada_pedra": "enxada_ferro"}
	var novas: Array[Dictionary] = []
	for r: Dictionary in lista:
		var sai: String = r["sai"]["id"]
		if not pedra.has(sai):
			continue
		for cabo: String in ["cabo", "cabo_ferro"]:
			var entra := {}
			for id: String in r["entra"]:
				var vira: String = id
				if id == "pedra":
					vira = "chapa_ferro"
				elif id == "cabo":
					vira = cabo
				entra[vira] = r["entra"][id]
			novas.append({"entra": entra, "sai": {"id": pedra[sai] + ("_cf" if cabo == "cabo_ferro" else ""), "quantidade": 1}, "precisa_bancada": "pedra"})
	novas.append({"entra": {"cabo": 1, "chapa_ferro": 3}, "sai": {"id": "espada_ferro", "quantidade": 1}, "precisa_bancada": "pedra"})
	novas.append({"entra": {"cabo_ferro": 1, "chapa_ferro": 3}, "sai": {"id": "espada_ferro_cf", "quantidade": 1}, "precisa_bancada": "pedra"})
	lista.append_array(novas)


static var _pronta := false


## A lista inteira (com as de ferro, montadas na primeira vez).
static func todas_as_receitas() -> Array[Dictionary]:
	_preparar()
	return lista


static func _preparar() -> void:
	if not _pronta:
		_pronta = true
		_de_ferro()


## Todas as receitas que batem com o que está na bancada (id -> quantidade
## somada), da que pede mais para a que pede menos.
static func todas(na_bancada: Dictionary, perto_da_bancada: Variant = false) -> Array[Dictionary]:
	_preparar()
	var achadas: Array[Dictionary] = []
	if na_bancada.is_empty():
		return achadas
	for receita in lista:
		var precisa: Variant = receita.get("precisa_bancada", false)
		if precisa is bool and precisa and not perto_da_bancada:
			continue
		if precisa is String and not (perto_da_bancada is String and perto_da_bancada == "pedra"):
			continue
		var entra: Dictionary = receita["entra"]
		if entra.size() != na_bancada.size():
			continue
		var bate := true
		for id: String in entra:
			if int(na_bancada.get(id, 0)) < int(entra[id]):
				bate = false
				break
		if bate:
			achadas.append(receita)
	achadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _total(a) > _total(b))
	return achadas


## A primeira das que batem, ou {}.
static func achar(na_bancada: Dictionary, perto_da_bancada: Variant = false) -> Dictionary:
	var achadas := todas(na_bancada, perto_da_bancada)
	return achadas[0] if not achadas.is_empty() else {}


static func _total(receita: Dictionary) -> int:
	var total := 0
	for id: String in receita["entra"]:
		total += int(receita["entra"][id])
	return total
