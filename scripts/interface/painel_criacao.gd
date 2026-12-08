class_name PainelCriacao
extends Control
## Criação ligando materiais (versão para ele ver e aprovar):
## - os materiais que o jogador tem (os que entram em alguma receita) ficam
##   em volta de um núcleo;
## - arrastando de um material até outro, faz uma linha entre os dois; clicar
##   num material sozinho também o escolhe (receita de um material só);
## - quando os materiais ligados formam uma receita, as linhas correm para o
##   meio e o item aparece no núcleo: clique nele para criar;
## - botão direito desfaz tudo.
## De mão (tecla C): roda pequena, só o que é simples. Na bancada (clique
## nela): a mesa grande, com tudo, inclusive o que precisa da bancada.

signal soltar_no_chao(id: String, quantidade: int)

const LADO := 58.0  ## de um espaço de material
const RAIO_MAO := 170.0
const RAIO_BANCADA := 195.0
const MADEIRA := Color("3a2c20")
const MADEIRA_CLARA := Color("5a4532")

var inventario: Inventario
var hud: Hud  ## a barra de itens some enquanto o painel está aberto
var aberto := false
var na_bancada := false
var _materiais: Array[String] = []
var _ligacoes: Array = []  ## [id, id]
var _escolhidos := {}  ## id -> true
var _de := ""  ## material de onde a linha sai, enquanto arrasta
var _mouse := Vector2.ZERO
var _escolha := 0  ## qual receita, se mais de uma servir
var _clarao := 0.0  ## brilho no núcleo depois de criar
var _ultimo := ""  ## o que acabou de sair (mostra no núcleo um instante)


func preparar(o_inventario: Inventario) -> void:
	inventario = o_inventario
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventario.mudou.connect(_atualizar_materiais)
	_mostrar(false)


func abrir(bancada: bool) -> void:
	na_bancada = bancada
	_limpar()
	_atualizar_materiais()
	_mostrar(true)


func fechar() -> void:
	_mostrar(false)


func _mostrar(sim: bool) -> void:
	aberto = sim
	visible = sim
	_de = ""
	if hud != null:
		hud.barra_visivel = not sim
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _limpar() -> void:
	_ligacoes.clear()
	_escolhidos.clear()
	_escolha = 0


## Os materiais que aparecem: o que o jogador tem e entra em alguma receita
## que dá para fazer aqui.
func _atualizar_materiais() -> void:
	var usados := {}
	for r: Dictionary in Receitas.lista:
		if r.get("precisa_bancada", false) and not na_bancada:
			continue
		for id: String in r["entra"]:
			usados[id] = true
	var novos: Array[String] = []
	for id: String in usados:
		if inventario.contar(id) > 0:
			novos.append(id)
	novos.sort()
	_materiais = novos
	# o que acabou sai das ligações
	for id: String in _escolhidos.keys():
		if not id in _materiais:
			_tirar(id)
	queue_redraw()


func _process(delta: float) -> void:
	if aberto:
		_clarao = maxf(_clarao - delta * 1.5, 0.0)
		queue_redraw()


func _centro() -> Vector2:
	return size / 2.0 + Vector2(0, -10)


func _raio() -> float:
	return RAIO_BANCADA if na_bancada else RAIO_MAO


func _onde(i: int) -> Vector2:
	var n := maxi(_materiais.size(), 1)
	var a := -PI / 2.0 + TAU * i / n
	var r := _raio()
	# na bancada a mesa é mais larga que alta
	return _centro() + Vector2(cos(a) * r * (1.35 if na_bancada else 1.0), sin(a) * r)


func _material_em(pos: Vector2) -> String:
	for i in _materiais.size():
		if (pos - _onde(i)).abs().x < LADO / 2.0 and (pos - _onde(i)).abs().y < LADO / 2.0:
			return _materiais[i]
	return ""


func _receitas() -> Array[Dictionary]:
	var escolhidos := {}
	for id: String in _escolhidos:
		escolhidos[id] = inventario.contar(id)
	return Receitas.todas(escolhidos, na_bancada)


func _receita() -> Dictionary:
	var lista := _receitas()
	return {} if lista.is_empty() else lista[posmod(_escolha, lista.size())]


## Tem alguma receita que leva tudo o que está ligado e mais coisa? (falta ligar)
func _falta_ligar() -> bool:
	for r: Dictionary in Receitas.lista:
		if r.get("precisa_bancada", false) and not na_bancada:
			continue
		var entra: Dictionary = r["entra"]
		if entra.size() <= _escolhidos.size():
			continue
		var cabe := true
		for id: String in _escolhidos:
			if not entra.has(id):
				cabe = false
		if cabe:
			return true
	return false


func _tirar(id: String) -> void:
	_escolhidos.erase(id)
	var ficam: Array = []
	for l: Array in _ligacoes:
		if not id in l:
			ficam.append(l)
	_ligacoes = ficam
	_escolha = 0


func _ligar(a: String, b: String) -> void:
	for l: Array in _ligacoes:
		if a in l and b in l:
			return
	_ligacoes.append([a, b])
	_escolhidos[a] = true
	_escolhidos[b] = true
	_escolha = 0


func _criar() -> void:
	var r := _receita()
	if r.is_empty():
		return
	var entra: Dictionary = r["entra"]
	for id: String in entra:
		inventario.tirar(id, int(entra[id]))
	var sai: Dictionary = r["sai"]
	var sobra := inventario.adicionar(sai["id"], int(sai.get("quantidade", 1)))
	if sobra > 0:
		soltar_no_chao.emit(sai["id"], sobra)
	_ultimo = sai["id"]
	_clarao = 1.0


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_mouse = evento.position
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT:
		_limpar()
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			var m := _material_em(evento.position)
			if not m.is_empty():
				_de = m
			elif evento.position.distance_to(_centro()) < 70.0:
				_criar()
			else:
				# setinhas ao lado do núcleo: troca de receita
				var lado: Vector2 = evento.position - _centro()
				if absf(lado.y) < 24.0 and absf(lado.x) > 80.0 and absf(lado.x) < 120.0:
					_escolha += 1 if lado.x > 0.0 else -1
		elif not _de.is_empty():
			var ate := _material_em(evento.position)
			if ate == _de:
				# clique num material: escolhe ou desfaz
				if _escolhidos.has(_de):
					_tirar(_de)
				else:
					_escolhidos[_de] = true
					_escolha = 0
			elif not ate.is_empty():
				_ligar(_de, ate)
			_de = ""
	accept_event()


func _draw() -> void:
	if inventario == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	var c := _centro()
	var r := _raio()
	var receita := _receita()
	var pronto := not receita.is_empty()
	# o fundo: roda de pedra (mão) ou mesa de madeira (bancada)
	if na_bancada:
		var mesa := Rect2(c - Vector2(r * 1.35 + 70, r + 50), Vector2((r * 1.35 + 70) * 2, (r + 50) * 2))
		draw_rect(mesa, MADEIRA)
		for k in 9:
			var y := mesa.position.y + mesa.size.y * (k + 0.5) / 9.0
			draw_line(Vector2(mesa.position.x, y), Vector2(mesa.end.x, y), MADEIRA_CLARA.darkened(0.3), 2.0)
		draw_rect(mesa, Estilo.BORDA_ESCURA, false, 6.0)
		draw_rect(mesa.grow(-3), Estilo.BORDA, false, 3.0)
		draw_arc(c, r * 0.55, 0, TAU, 64, Color(Estilo.FURIA, 0.25), 2.0)
	else:
		draw_circle(c, r + 50, Color(Estilo.FUNDO, 0.95))
		draw_arc(c, r + 50, 0, TAU, 96, Estilo.BORDA_ESCURA, 8.0)
		draw_arc(c, r + 48, 0, TAU, 96, Estilo.BORDA, 3.0)
		draw_arc(c, r, 0, TAU, 96, Color(Estilo.BORDA, 0.5), 1.5)
	var titulo := "Criação na bancada" if na_bancada else "Criação"
	Estilo.texto(self, Vector2(c.x - Estilo.largura(titulo, 28) / 2.0, c.y - r - (88 if na_bancada else 70)), titulo, 28)
	# as ligações
	var brilho := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
	for l: Array in _ligacoes:
		var a := _onde(_materiais.find(l[0]))
		var b := _onde(_materiais.find(l[1]))
		draw_line(a, b, Estilo.BORDA_ESCURA, 8.0)
		draw_line(a, b, Estilo.FURIA_LUZ if pronto else Estilo.FURIA, 4.0)
		if pronto:
			draw_line(a, b, Color(1, 1, 1, 0.35 * brilho), 1.5)
	# pronto: do material escolhido correm linhas para o núcleo
	if pronto:
		for id: String in _escolhidos:
			var p := _onde(_materiais.find(id))
			var t := fmod(Time.get_ticks_msec() * 0.0012, 1.0)
			draw_line(p, c, Color(Estilo.FURIA_LUZ, 0.35), 2.0)
			draw_circle(p.lerp(c, t), 4.0, Estilo.FURIA_LUZ)
	if not _de.is_empty():
		draw_line(_onde(_materiais.find(_de)), _mouse, Color(Estilo.FURIA_LUZ, 0.8), 3.0)
	# os materiais
	for i in _materiais.size():
		var id := _materiais[i]
		var q := Rect2(_onde(i) - Vector2.ONE * LADO / 2.0, Vector2.ONE * LADO)
		Estilo.espaco(self, q)
		Estilo.pilha(self, {"id": id, "quantidade": inventario.contar(id)}, q)
		if _escolhidos.has(id):
			draw_rect(q.grow(3), Estilo.FURIA_LUZ, false, 3.0)
		if q.has_point(_mouse):
			var nome: String = Itens.dados(id)["nome"]
			Estilo.texto(self, Vector2(q.get_center().x - Estilo.largura(nome, 14) / 2.0, q.end.y + 18), nome, 14)
	# o núcleo
	Estilo.losango(self, c, 62, Estilo.FUNDO, Estilo.FURIA_LUZ.lerp(Color.WHITE, _clarao) if pronto else Estilo.BORDA, 3.0)
	if _clarao > 0.0:
		draw_circle(c, 70.0 * (1.0 + (1.0 - _clarao) * 0.6), Color(Estilo.FURIA_LUZ, _clarao * 0.35))
	var dica := ""
	if pronto:
		var sai: Dictionary = receita["sai"]
		var icone := Itens.icone(sai["id"])
		draw_texture_rect(icone, Rect2(c - Vector2(34, 34), Vector2(68, 68)), false)
		var n := int(sai.get("quantidade", 1))
		if n > 1:
			Estilo.texto(self, c + Vector2(18, 34), "x%d" % n, 18, Color.WHITE)
		var nome: String = Itens.dados(sai["id"])["nome"]
		Estilo.texto(self, Vector2(c.x - Estilo.largura(nome, 18) / 2.0, c.y + 88), nome, 18, Estilo.FURIA_LUZ)
		dica = "Clique no meio para criar"
		if _receitas().size() > 1:
			Estilo.texto(self, c + Vector2(-112, 8), "<", 26, Estilo.FURIA_LUZ)
			Estilo.texto(self, c + Vector2(98, 8), ">", 26, Estilo.FURIA_LUZ)
			dica += "  ·  < > troca (%d de %d)" % [posmod(_escolha, _receitas().size()) + 1, _receitas().size()]
	elif _clarao > 0.0 and not _ultimo.is_empty():
		draw_texture_rect(Itens.icone(_ultimo), Rect2(c - Vector2(34, 34), Vector2(68, 68)), false, Color(1, 1, 1, _clarao))
	elif _escolhidos.is_empty():
		dica = "Arraste de um material até outro para ligar"
	elif _falta_ligar():
		dica = "Falta ligar mais alguma coisa..."
	else:
		dica = "Essa ligação não dá em nada"
	if _materiais.is_empty():
		dica = "Você não tem nada que sirva para criar aqui"
	if not dica.is_empty():
		Estilo.texto(self, Vector2(c.x - Estilo.largura(dica, 16) / 2.0, c.y + r + (100 if na_bancada else 76)), dica, 16, Estilo.TEXTO)
	var rodape := "Botão direito desfaz  ·  C ou Esc fecha" + ("" if na_bancada else "  ·  ferramentas e peças só na bancada")
	Estilo.texto(self, Vector2(c.x - Estilo.largura(rodape, 13) / 2.0, size.y - 16), rodape, 13, Estilo.TEXTO_APAGADO)
