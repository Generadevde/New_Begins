class_name Assador
extends Node
## O que assa comida numa construção (fogueira, fornalha). Quatro espaços,
## um item em cada; cada item tem o tempo dele (Itens: "assa"), e pronto vira
## o assado. A fogueira fica acesa sozinha até apagar de vez (ela desmancha);
## a fornalha queima combustível (Itens: "queima": madeira, resina, carvão) e
## assa mais rápido.

signal mudou

const ESPACOS := 4

var velocidade := 1.0  ## 1 na fogueira; a fornalha é 25% mais rápida
var usa_combustivel := false
var espacos: Array = [null, null, null, null]  ## null ou {"id", "t" (segundos), "pronto": bool}
var combustivel: Variant = null  ## null ou {"id", "quantidade"}
var queimando := 0.0  ## segundos de fogo que ainda tem (fornalha)
var vida := -1.0  ## segundos até a fogueira apagar de vez (-1: não apaga)
var vida_total := 1.0


func aceso() -> bool:
	if usa_combustivel:
		return queimando > 0.0
	return vida != 0.0


## Tem algo cru esperando o fogo?
func tem_cru() -> bool:
	for e: Variant in espacos:
		if e != null and not e["pronto"]:
			return true
	return false


func _process(delta: float) -> void:
	if vida > 0.0:
		vida = maxf(vida - delta, 0.0)
	if usa_combustivel:
		if queimando > 0.0:
			queimando = maxf(queimando - delta, 0.0)
		# acende de novo se tem o que assar e combustível
		if queimando <= 0.0 and tem_cru() and combustivel != null:
			queimando = float(Itens.dados(combustivel["id"]).get("queima", 30.0))
			combustivel["quantidade"] = int(combustivel["quantidade"]) - 1
			if int(combustivel["quantidade"]) <= 0:
				combustivel = null
			mudou.emit()
	if not aceso():
		return
	for i in ESPACOS:
		var e: Variant = espacos[i]
		if e == null or e["pronto"]:
			continue
		var assa: Dictionary = Itens.dados(e["id"]).get("assa", {})
		e["t"] = float(e["t"]) + delta * velocidade
		if e["t"] >= float(assa.get("tempo", 30.0)):
			espacos[i] = {"id": assa.get("vira", e["id"]), "t": 0.0, "pronto": true}
			mudou.emit()


## Quanto falta (0 a 1) para o item do espaço ficar pronto.
func progresso(i: int) -> float:
	var e: Variant = espacos[i]
	if e == null:
		return 0.0
	if e["pronto"]:
		return 1.0
	return clampf(float(e["t"]) / float(Itens.dados(e["id"]).get("assa", {}).get("tempo", 30.0)), 0.0, 1.0)


## Põe um item cru num espaço vazio. Devolve true se coube.
func por(id: String) -> bool:
	if not Itens.dados(id).has("assa"):
		return false
	# minério só derrete na fornalha; a fogueira é só para comida
	if Itens.dados(id)["assa"].get("so_fornalha", false) and not usa_combustivel:
		return false
	for i in ESPACOS:
		if espacos[i] == null:
			espacos[i] = {"id": id, "t": 0.0, "pronto": false}
			mudou.emit()
			return true
	return false


func por_combustivel(id: String, quanto: int) -> int:
	if not usa_combustivel or not Itens.dados(id).has("queima"):
		return 0
	if combustivel == null:
		combustivel = {"id": id, "quantidade": 0}
	elif combustivel["id"] != id:
		return 0
	combustivel["quantidade"] = int(combustivel["quantidade"]) + quanto
	mudou.emit()
	return quanto


## Tira o que estiver no espaço (cru ou assado): {"id", "quantidade"} ou null.
func tirar(i: int) -> Variant:
	var e: Variant = espacos[i]
	if e == null:
		return null
	espacos[i] = null
	mudou.emit()
	return {"id": e["id"], "quantidade": 1}


func tirar_combustivel() -> Variant:
	var c: Variant = combustivel
	combustivel = null
	mudou.emit()
	return c


## Tudo o que tem dentro (para soltar no chão quando a peça some).
func conteudo() -> Array:
	var lista: Array = []
	for e: Variant in espacos:
		if e != null:
			lista.append({"id": e["id"], "quantidade": 1})
	if combustivel != null:
		lista.append(combustivel)
	return lista


func para_salvar() -> Dictionary:
	return {"espacos": espacos, "combustivel": combustivel, "queimando": queimando, "vida": vida}


func carregar(d: Dictionary) -> void:
	var e: Array = d.get("espacos", [])
	for i in mini(e.size(), ESPACOS):
		espacos[i] = e[i]
	combustivel = d.get("combustivel", null)
	queimando = float(d.get("queimando", 0.0))
	vida = float(d.get("vida", vida))
