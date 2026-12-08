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
## trabalho construída (lá a criação ganha o 4º espaço).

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
]


## Todas as receitas que batem com o que está na bancada (id -> quantidade
## somada), da que pede mais para a que pede menos.
static func todas(na_bancada: Dictionary, perto_da_bancada := false) -> Array[Dictionary]:
	var achadas: Array[Dictionary] = []
	if na_bancada.is_empty():
		return achadas
	for receita in lista:
		if receita.get("precisa_bancada", false) and not perto_da_bancada:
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
static func achar(na_bancada: Dictionary, perto_da_bancada := false) -> Dictionary:
	var achadas := todas(na_bancada, perto_da_bancada)
	return achadas[0] if not achadas.is_empty() else {}


static func _total(receita: Dictionary) -> int:
	var total := 0
	for id: String in receita["entra"]:
		total += int(receita["entra"][id])
	return total
