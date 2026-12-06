class_name Inventario
extends RefCounted
## Os dez espaços da barra de itens. Cada espaço é vazio (null) ou
## {"id": String, "quantidade": int}.

signal mudou

const ESPACOS := 10

var espacos: Array = []


func _init() -> void:
	espacos.resize(ESPACOS)


## Guarda itens: primeiro completa as pilhas do mesmo item, depois usa os
## espaços vazios. Devolve quantos não couberam.
func adicionar(id: String, quantidade: int) -> int:
	var pilha: int = Itens.dados(id).get("pilha", 1)
	for i in ESPACOS:
		if quantidade <= 0:
			break
		var e: Variant = espacos[i]
		if e != null and e["id"] == id and e["quantidade"] < pilha:
			var cabe := mini(pilha - e["quantidade"], quantidade)
			e["quantidade"] += cabe
			quantidade -= cabe
	for i in ESPACOS:
		if quantidade <= 0:
			break
		if espacos[i] == null:
			var cabe := mini(pilha, quantidade)
			espacos[i] = {"id": id, "quantidade": cabe}
			quantidade -= cabe
	mudou.emit()
	return quantidade


## O id do item no espaço, ou "" se estiver vazio.
func item(espaco: int) -> String:
	var e: Variant = espacos[espaco]
	return "" if e == null else e["id"]


func quantidade(espaco: int) -> int:
	var e: Variant = espacos[espaco]
	return 0 if e == null else e["quantidade"]


func gastar(espaco: int, quanto := 1) -> void:
	var e: Variant = espacos[espaco]
	if e == null:
		return
	e["quantidade"] -= quanto
	if e["quantidade"] <= 0:
		espacos[espaco] = null
	mudou.emit()


## Tira tudo da barra e devolve o que havia: lista de {"id", "quantidade"}.
func esvaziar() -> Array:
	var tudo := []
	for k in ESPACOS:
		if espacos[k] != null:
			tudo.append(espacos[k])
			espacos[k] = null
	mudou.emit()
	return tudo


func para_salvar() -> Array:
	return espacos.duplicate(true)


func carregar(lista: Array) -> void:
	for i in mini(lista.size(), ESPACOS):
		var e: Variant = lista[i]
		if e is Dictionary and Itens.DADOS.has(e.get("id", "")):
			espacos[i] = {"id": e["id"], "quantidade": int(e["quantidade"])}
	mudou.emit()
