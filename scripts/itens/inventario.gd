class_name Inventario
extends RefCounted
## O que o jogador carrega: 30 espaços (os 10 primeiros são a barra de itens
## embaixo da tela, os outros 20 só aparecem no painel do inventário, no TAB)
## e os 6 lugares de equipamento. Cada espaço é vazio (null) ou
## {"id": String, "quantidade": int}. Ferramentas, armas e armaduras com
## durabilidade (campo "dura" em Itens) guardam também "uso": quanto já
## gastaram (sem ele, estão novas).
##
## Um "lugar" é um número (espaço 0 a 29) ou o nome de um lugar de equipamento.

signal mudou

const ESPACOS := 30
const NA_BARRA := 10  ## os primeiros espaços, que ficam na barra de itens
const EQUIPAMENTO := ["cabeca", "tronco", "pernas", "pes", "maos", "acessorio_1", "acessorio_2"]
## Os espaços de criação do painel ("bancada_0" a "bancada_3"; o 4º só vale
## perto de uma bancada construída): o que está neles volta para a bolsa
## quando o painel fecha.
const BANCADA := ["bancada_0", "bancada_1", "bancada_2", "bancada_3"]

var espacos: Array = []
var equipamento := {}
var bancada := {}


func _init() -> void:
	espacos.resize(ESPACOS)
	for lugar in EQUIPAMENTO:
		equipamento[lugar] = null
	for lugar in BANCADA:
		bancada[lugar] = null


## Guarda itens: primeiro completa as pilhas do mesmo item, depois usa os
## espaços vazios (a barra antes da bolsa). Devolve quantos não couberam.
func adicionar(id: String, quantidade: int, uso := 0) -> int:
	var pilha := _pilha(id)
	if uso > 0:  # ferramenta gasta: vai sozinha num espaço vazio
		for i in ESPACOS:
			if espacos[i] == null:
				espacos[i] = {"id": id, "quantidade": 1, "uso": uso}
				mudou.emit()
				return quantidade - 1
		return quantidade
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


## Quantos do item há nos 30 espaços.
func contar(id: String) -> int:
	var total := 0
	for e: Variant in espacos:
		if e != null and e["id"] == id:
			total += int(e["quantidade"])
	return total


## Tira `quanto` do item, começando pelo espaço `primeiro` (a mão) e depois
## dos outros. Devolve quantos tirou.
func tirar(id: String, quanto: int, primeiro := -1) -> int:
	var ordem: Array[int] = []
	if primeiro >= 0:
		ordem.append(primeiro)
	for i in ESPACOS:
		if i != primeiro:
			ordem.append(i)
	var tirou := 0
	for i in ordem:
		if tirou >= quanto:
			break
		var e: Variant = espacos[i]
		if e == null or e["id"] != id:
			continue
		var t := mini(int(e["quantidade"]), quanto - tirou)
		e["quantidade"] -= t
		tirou += t
		if e["quantidade"] <= 0:
			espacos[i] = null
	mudou.emit()
	return tirou


# --- lugares (espaços e equipamento) -------------------------------------

## O que há num lugar: null ou {"id", "quantidade"}.
func em(lugar: Variant) -> Variant:
	if lugar is int:
		return espacos[lugar]
	return bancada[lugar] if bancada.has(lugar) else equipamento[lugar]


func por(lugar: Variant, conteudo: Variant) -> void:
	if lugar is int:
		espacos[lugar] = conteudo
	elif bancada.has(lugar):
		bancada[lugar] = conteudo
	else:
		equipamento[lugar] = conteudo
	mudou.emit()


## Se o item pode ir para o lugar. Os espaços aceitam tudo; um lugar de
## equipamento só aceita o item feito para ele (campo "equipa" em Itens).
func aceita(lugar: Variant, id: String) -> bool:
	if lugar is int or bancada.has(lugar):
		return true
	var equipa: String = Itens.dados(id).get("equipa", "")
	if equipa.is_empty():
		return false
	return lugar == equipa or (equipa == "acessorio" and String(lugar).begins_with("acessorio"))


## Põe uma pilha num lugar, juntando com o que já tem se for o mesmo item.
## Devolve o que não coube (null se coube tudo).
func juntar(lugar: Variant, pilha: Dictionary) -> Variant:
	var atual: Variant = em(lugar)
	if atual == null:
		var cabe := mini(pilha["quantidade"], _limite(lugar, pilha["id"]))
		var vai: Dictionary = pilha.duplicate()
		vai["quantidade"] = cabe
		por(lugar, vai)
		var resto: int = pilha["quantidade"] - cabe
		if resto <= 0:
			return null
		var fica: Dictionary = pilha.duplicate()
		fica["quantidade"] = resto
		return fica
	if atual["id"] != pilha["id"]:
		return pilha
	var cabe2 := mini(_limite(lugar, pilha["id"]) - atual["quantidade"], pilha["quantidade"])
	atual["quantidade"] += cabe2
	mudou.emit()
	var resto2: int = pilha["quantidade"] - cabe2
	return null if resto2 <= 0 else {"id": pilha["id"], "quantidade": resto2}


## Primeiro espaço onde a pilha cabe (mesmo item com folga ou vazio), olhando
## de "de" até "ate" (sem incluir). -1 se não houver.
func espaco_livre(id: String, de := 0, ate := ESPACOS) -> int:
	for i in range(de, ate):
		var e: Variant = espacos[i]
		if e != null and e["id"] == id and e["quantidade"] < _pilha(id):
			return i
	for i in range(de, ate):
		if espacos[i] == null:
			return i
	return -1


# --- morte e salvamento ----------------------------------------------------

## Tira tudo (os 30 espaços e o equipamento) e devolve o que havia: lista de
## {"id", "quantidade"}. Usado quando o jogador morre: tudo cai no chão.
func esvaziar() -> Array:
	var tudo := []
	for k in ESPACOS:
		if espacos[k] != null:
			tudo.append(espacos[k])
			espacos[k] = null
	for lugar in EQUIPAMENTO:
		if equipamento[lugar] != null:
			tudo.append(equipamento[lugar])
			equipamento[lugar] = null
	for lugar in BANCADA:
		if bancada[lugar] != null:
			tudo.append(bancada[lugar])
			bancada[lugar] = null
	mudou.emit()
	return tudo


func para_salvar() -> Dictionary:
	# o que estiver na bancada é salvo junto da bolsa (volta para ela ao carregar)
	var na_bancada := []
	for lugar in BANCADA:
		if bancada[lugar] != null:
			na_bancada.append(bancada[lugar])
	return {"espacos": espacos.duplicate(true), "equipamento": equipamento.duplicate(true), "bancada": na_bancada}


## Aceita o formato novo ({"espacos", "equipamento"}) e o antigo (só a lista).
func carregar(salvo: Variant) -> void:
	var lista: Array = salvo if salvo is Array else salvo.get("espacos", [])
	for i in mini(lista.size(), ESPACOS):
		var e: Variant = lista[i]
		if e is Dictionary and Itens.DADOS.has(e.get("id", "")):
			espacos[i] = _ler(e)
	if salvo is Dictionary:
		var eq: Dictionary = salvo.get("equipamento", {})
		for lugar in EQUIPAMENTO:
			var e: Variant = eq.get(lugar)
			if e is Dictionary and Itens.DADOS.has(e.get("id", "")):
				equipamento[lugar] = _ler(e)
		for e: Variant in salvo.get("bancada", []):
			if e is Dictionary and Itens.DADOS.has(e.get("id", "")):
				adicionar(e["id"], int(e["quantidade"]), int(e.get("uso", 0)))
	mudou.emit()


func _ler(e: Dictionary) -> Dictionary:
	var d := {"id": e["id"], "quantidade": int(e["quantidade"])}
	if int(e.get("uso", 0)) > 0:
		d["uso"] = int(e["uso"])
	return d


# --- durabilidade ----------------------------------------------------------

## Quanto ainda aguenta o que está no lugar (-1 se não gasta).
func resta(lugar: Variant) -> int:
	var e: Variant = em(lugar)
	if e == null:
		return -1
	var dura := Itens.dura(e["id"])
	return -1 if dura <= 0 else dura - int(e.get("uso", 0))


## Gasta o que está no lugar. Devolve true se quebrou (e some).
func desgastar(lugar: Variant, quanto := 1) -> bool:
	var e: Variant = em(lugar)
	if e == null or Itens.dura(e["id"]) <= 0:
		return false
	e["uso"] = int(e.get("uso", 0)) + quanto
	if e["uso"] >= Itens.dura(e["id"]):
		por(lugar, null)
		return true
	mudou.emit()
	return false


## Quanto cabe num lugar: a pilha do item nos espaços e na bancada; 1 no equipamento.
func _limite(lugar: Variant, id: String) -> int:
	return _pilha(id) if (lugar is int or bancada.has(lugar)) else 1


func _pilha(id: String) -> int:
	return int(Itens.dados(id).get("pilha", 1))
