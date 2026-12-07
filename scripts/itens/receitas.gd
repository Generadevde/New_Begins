class_name Receitas
extends RefCounted
## Receitas da criação. Cada uma diz o que entra (id -> quantidade, em
## qualquer ordem e em qualquer dos 3 espaços) e o que sai.
##
## Uma combinação vale quando os itens da bancada são exatamente os da receita
## (nenhum a mais) e há pelo menos a quantidade pedida de cada um. Ao criar,
## gasta só o pedido; o que sobrar fica na bancada. Se mais de uma receita
## servir (a faca e o machado usam os mesmos itens), vale a que pede mais.
##
## "precisa_bancada": true quer dizer que só sai perto de uma bancada de
## trabalho construída (lá a criação ganha o 4º espaço).

static var lista: Array[Dictionary] = [
	{"entra": {"madeira": 1}, "sai": {"id": "madeira_refinada", "quantidade": 2}},
	{"entra": {"madeira_refinada": 1}, "sai": {"id": "cabo", "quantidade": 4}},
	{"entra": {"cabo": 1, "pedra": 1, "resina": 1}, "sai": {"id": "faca", "quantidade": 1}},
	{"entra": {"madeira_refinada": 4, "pedra": 3}, "sai": {"id": "bancada", "quantidade": 1}},
	{"entra": {"cabo": 2, "pedra": 4, "resina": 4}, "sai": {"id": "machado_de_pedra", "quantidade": 1}, "precisa_bancada": true},
	{"entra": {"cabo": 4, "pedra": 1, "resina": 2}, "sai": {"id": "lanca", "quantidade": 1}, "precisa_bancada": true},
]


## A receita que bate com o que está na bancada (id -> quantidade somada), ou {}.
static func achar(na_bancada: Dictionary, perto_da_bancada := false) -> Dictionary:
	if na_bancada.is_empty():
		return {}
	var melhor := {}
	var maior := -1
	for receita in lista:
		if receita.get("precisa_bancada", false) and not perto_da_bancada:
			continue
		var entra: Dictionary = receita["entra"]
		if entra.size() != na_bancada.size():
			continue
		var bate := true
		var total := 0
		for id: String in entra:
			total += int(entra[id])
			if int(na_bancada.get(id, 0)) < int(entra[id]):
				bate = false
				break
		if bate and total > maior:
			maior = total
			melhor = receita
	return melhor
