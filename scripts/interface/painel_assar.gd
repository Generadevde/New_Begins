class_name PainelAssar
extends Control
## A telinha da fogueira e da fornalha (mão livre mirando nela): quatro
## espaços para assar, cada um com a barrinha do tempo; embaixo, o que o
## jogador tem que dá para assar (clique põe um no primeiro espaço vazio).
## Clique num espaço tira o que estiver nele (cru ou assado). Na fornalha há
## também o espaço do combustível (madeira, resina, carvão: clique põe tudo).

const LADO := 64.0
const LARGURA := 520.0

var inventario: Inventario
var hud: Hud
var aberto := false
var construcao: Construcao
var _mouse := Vector2.ZERO
signal soltar_no_chao(id: String, quantidade: int)


func preparar(o_inventario: Inventario) -> void:
	inventario = o_inventario
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mostrar(false)


func abrir(c: Construcao) -> void:
	construcao = c
	_mostrar(true)


func fechar() -> void:
	_mostrar(false)


func _mostrar(sim: bool) -> void:
	if sim != aberto:
		Sons.tocar("ui_abrir" if sim else "ui_fechar")
	aberto = sim
	visible = sim
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	if hud != null:
		hud.barra_visivel = not sim
	queue_redraw()


func _process(_delta: float) -> void:
	if not aberto:
		return
	if construcao == null or not is_instance_valid(construcao) or construcao.is_queued_for_deletion():
		fechar()
		return
	queue_redraw()


func _fornalha() -> bool:
	return construcao != null and construcao.assador.usa_combustivel


func _painel() -> Rect2:
	var alto := 350.0 if _fornalha() else 320.0
	return Rect2((size - Vector2(LARGURA, alto)) / 2.0, Vector2(LARGURA, alto))


func _espaco(i: int) -> Rect2:
	var p := _painel()
	var total := Assador.ESPACOS * LADO + (Assador.ESPACOS - 1) * 18.0
	return Rect2(Vector2(p.get_center().x - total / 2.0 + i * (LADO + 18.0), p.position.y + 74.0), Vector2.ONE * LADO)


func _espaco_combustivel() -> Rect2:
	var p := _painel()
	return Rect2(Vector2(p.get_center().x - LADO / 2.0, p.position.y + 186.0), Vector2.ONE * LADO)


## Os itens do jogador que servem aqui (assáveis e, na fornalha, combustíveis).
func _servem() -> Array[String]:
	var lista: Array[String] = []
	for e: Variant in inventario.espacos:
		if e == null or lista.has(e["id"]):
			continue
		var dados := Itens.dados(e["id"])
		var assa_aqui: bool = dados.has("assa") and (_fornalha() or not dados["assa"].get("so_fornalha", false))
		if assa_aqui or (_fornalha() and dados.has("queima")):
			lista.append(e["id"])
	return lista


func _do_jogador(i: int) -> Rect2:
	var p := _painel()
	var n := _servem().size()
	var total := n * 52.0 + maxf(n - 1, 0) * 8.0
	return Rect2(Vector2(p.get_center().x - total / 2.0 + i * 60.0, p.end.y - 84.0), Vector2(52, 52))


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_mouse = evento.position
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		var a := construcao.assador
		for i in Assador.ESPACOS:
			if _espaco(i).has_point(evento.position):
				var tirado: Variant = a.tirar(i)
				if tirado != null:
					_guardar(tirado)
		if _fornalha() and _espaco_combustivel().has_point(evento.position):
			var c: Variant = a.tirar_combustivel()
			if c != null:
				_guardar(c)
		var servem := _servem()
		for i in servem.size():
			if _do_jogador(i).has_point(evento.position):
				var id := servem[i]
				var dados := Itens.dados(id)
				if dados.has("assa"):
					if a.por(id):
						inventario.tirar(id, 1)
				elif _fornalha() and dados.has("queima"):
					var n := inventario.contar(id)
					var pos := a.por_combustivel(id, n)
					inventario.tirar(id, pos)
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT:
		fechar()
	accept_event()


func _guardar(pilha: Dictionary) -> void:
	var sobra := inventario.adicionar(pilha["id"], int(pilha["quantidade"]))
	if sobra > 0:
		soltar_no_chao.emit(pilha["id"], sobra)


func _draw() -> void:
	if construcao == null or not is_instance_valid(construcao):
		return
	var a := construcao.assador
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	var p := _painel()
	Estilo.moldura(self, p)
	var titulo := "Fornalha" if _fornalha() else "Fogueira"
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(titulo, 26) / 2.0, p.position.y + 40), titulo, 26)
	# situação do fogo
	var sit := ""
	if _fornalha():
		sit = "Queimando: %d s" % ceili(a.queimando) if a.queimando > 0.0 else ("Apagada: ponha combustível" if a.combustivel == null else "Apagada: ponha algo para assar")
	else:
		var resta := int(a.vida)
		sit = "Apaga em %d:%02d" % [resta / 60, resta % 60]
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(sit, 15) / 2.0, p.position.y + 62), sit, 15,
		Estilo.FURIA_LUZ if a.aceso() else Estilo.TEXTO_APAGADO)
	# os quatro espaços
	for i in Assador.ESPACOS:
		var r := _espaco(i)
		Estilo.espaco(self, r, r.has_point(_mouse))
		var e: Variant = a.espacos[i]
		if e == null:
			continue
		Estilo.pilha(self, {"id": e["id"], "quantidade": 1}, r)
		var barra := Rect2(r.position + Vector2(0, LADO + 6), Vector2(LADO, 8))
		Estilo.barra(self, barra, a.progresso(i), Estilo.FURIA if not e["pronto"] else Color("5a8a3a"), Estilo.FURIA_LUZ if not e["pronto"] else Color("8ac25a"))
		if e["pronto"]:
			Estilo.texto(self, r.position + Vector2(LADO / 2.0 - Estilo.largura("Pronto", 13) / 2.0, LADO + 30), "Pronto", 13, Color("8ac25a"))
		else:
			var falta := (float(Itens.dados(e["id"])["assa"]["tempo"]) - float(e["t"])) / a.velocidade
			var s := "%d s" % ceili(falta)
			Estilo.texto(self, r.position + Vector2(LADO / 2.0 - Estilo.largura(s, 13) / 2.0, LADO + 30), s, 13, Estilo.TEXTO_APAGADO)
	if _fornalha():
		var r := _espaco_combustivel()
		Estilo.espaco(self, r, r.has_point(_mouse))
		Estilo.pilha(self, a.combustivel, r)
		var t := "Combustível"
		Estilo.texto(self, Vector2(r.get_center().x - Estilo.largura(t, 13) / 2.0, r.position.y - 6), t, 13, Estilo.TEXTO_APAGADO)
	# o que o jogador tem que serve
	var servem := _servem()
	var dica := "Clique para pôr  ·  clique num espaço para tirar  ·  botão direito ou Esc fecha"
	if servem.is_empty():
		dica = "Você não tem nada para assar" + (" nem para queimar" if _fornalha() else "")
	for i in servem.size():
		var r := _do_jogador(i)
		Estilo.espaco(self, r, r.has_point(_mouse))
		Estilo.pilha(self, {"id": servem[i], "quantidade": inventario.contar(servem[i])}, r)
		if r.has_point(_mouse):
			var nome: String = Itens.dados(servem[i])["nome"]
			Estilo.texto(self, Vector2(r.get_center().x - Estilo.largura(nome, 14) / 2.0, r.position.y - 6), nome, 14)
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(dica, 13) / 2.0, p.end.y - 14), dica, 13, Estilo.TEXTO_APAGADO)
