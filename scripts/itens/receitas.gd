class_name Receitas
extends RefCounted
## Receitas da criação. Cada uma diz o que entra (id -> quantidade, em
## qualquer ordem e em qualquer dos 3 espaços) e o que sai.
##
## Uma combinação vale quando os itens da bancada são exatamente os da receita
## (nenhum a mais) e há pelo menos a quantidade pedida de cada um. Ao criar,
## gasta só o pedido; o que sobrar fica na bancada.
##
## Exemplo de como fica uma receita:
##   {"entra": {"madeira": 2, "pedra": 1}, "sai": {"id": "machado", "quantidade": 1}}

static var lista: Array[Dictionary] = []


## A receita que bate com o que está na bancada (id -> quantidade somada), ou {}.
static func achar(na_bancada: Dictionary) -> Dictionary:
	if na_bancada.is_empty():
		return {}
	for receita in lista:
		var entra: Dictionary = receita["entra"]
		if entra.size() != na_bancada.size():
			continue
		var bate := true
		for id: String in entra:
			if int(na_bancada.get(id, 0)) < int(entra[id]):
				bate = false
				break
		if bate:
			return receita
	return {}
