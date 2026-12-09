class_name PainelLivro
extends Control
## O livro guia: todas as receitas do jogo, como um livro de verdade aberto
## no meio da tela (capa de couro, duas páginas de pergaminho). Abre pelo
## livrinho no canto da criação (tecla C ou bancada).
##
## Em cima, as abas por categoria (marcadores de fita saindo do livro). Cada
## receita é uma linha: os ícones do que entra (com a quantidade), a seta e o
## que sai; embaixo, onde se faz (na mão, na bancada, na bancada de pedra, no
## fogo). Páginas viram com as setas do canto, a rodinha ou as setas do
## teclado (cima e baixo trocam de aba). Passando o mouse num ícone, aparece o nome.

signal fechou

const LINHAS_POR_PAGINA := 5
const ICONE := 58.0
const COURO := Color("4a2c1c")
const COURO_ESCURO := Color("2a170e")
const COURO_LUZ := Color("6b4228")
const PAPEL := Color("d9c9a3")
const PAPEL_ESCURO := Color("b8a47a")
const TINTA := Color("3a2a1c")
const TINTA_APAGADA := Color("7a6548")
const OURO := Color("c9a45a")

## categorias: nome e cor da fita
const CATEGORIAS := [
	["Ferramentas e armas", Color("8e2420")],
	["Armaduras", Color("6b4a32")],
	["Ferro", Color("5f6a74")],
	["Construção", Color("3f6a3a")],
	["Materiais", Color("8a6a2a")],
	["Lavoura", Color("6a8a2a")],
	["Fogo", Color("b0561c")],
]

var aberto := false
var _categoria := 0
var _pagina := 0  ## página da esquerda (as duas andam juntas)
var _mouse := Vector2.ZERO
var _virando := 0.0  ## animação de virar (1 -> 0)
var _lado_da_virada := 1.0
var _cache := {}  ## categoria -> lista de entradas


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func abrir() -> void:
	aberto = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pagina = 0
	_cache.clear()
	Sons.tocar("ui_abrir")
	queue_redraw()


func fechar() -> void:
	if not aberto:
		return
	aberto = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Sons.tocar("ui_fechar")
	fechou.emit()


# --- o que vai em cada categoria ----------------------------------------------

## Entradas de uma categoria: {"entra": {id: n}, "sai": {id, quantidade}, "onde": texto}.
func _entradas(cat: int) -> Array:
	if _cache.has(cat):
		return _cache[cat]
	var lista := []
	var nome: String = CATEGORIAS[cat][0]
	if nome == "Fogo":
		for id: String in Itens.DADOS:
			var assa: Dictionary = Itens.dados(id).get("assa", {})
			if assa.is_empty():
				continue
			var onde := "Na fornalha" if assa.get("so_fornalha", false) else "Na fogueira ou na fornalha"
			lista.append({"entra": {id: 1}, "sai": {"id": assa["vira"], "quantidade": 1}, "onde": onde + " (%d s)" % int(assa.get("tempo", 30.0))})
	else:
		for r: Dictionary in Receitas.todas_as_receitas():
			if _categoria_de(r) != nome:
				continue
			var precisa: Variant = r.get("precisa_bancada", false)
			var onde := "Na mão (tecla C)"
			if precisa is String:
				onde = "Na bancada de pedra"
			elif precisa:
				onde = "Na bancada"
			lista.append({"entra": r["entra"], "sai": r["sai"], "onde": onde})
	_cache[cat] = lista
	return lista


static func _categoria_de(r: Dictionary) -> String:
	var id: String = r["sai"]["id"]
	var d := Itens.dados(id)
	if d.has("armadura"):
		return "Armaduras"
	if d.has("ara") or id == "pao_cru":
		return "Lavoura"
	var de_ferro := id.contains("ferro")
	if de_ferro and not (d.has("arma") or d.has("cava")):
		return "Ferro"  # cabo, chapa, lingote
	if d.has("arma") or d.has("cava") or d.has("arco") or d.has("flecha") or id == "tocha":
		return "Ferramentas e armas"
	if d.has("constroi"):
		return "Construção"
	return "Materiais"


# --- medidas -----------------------------------------------------------------

func _livro() -> Rect2:
	var tam := Vector2(minf(size.x - 40.0, 1240.0), minf(size.y - 84.0, 760.0))
	return Rect2((size - tam) / 2.0 + Vector2(0, 26), tam)


func _pagina_rect(lado: int) -> Rect2:
	var l := _livro()
	var meia := (l.size.x - 52.0) / 2.0
	var x := l.position.x + 22.0 + (meia + 8.0) * lado
	return Rect2(Vector2(x, l.position.y + 18.0), Vector2(meia, l.size.y - 36.0))


func _abas() -> Array:
	var l := _livro()
	var lista := []
	var x := l.position.x + 30.0
	for k in CATEGORIAS.size():
		var nome: String = CATEGORIAS[k][0]
		var w := Estilo.largura(nome, 14) + 26.0
		var alto := 34.0 if k == _categoria else 28.0
		lista.append(Rect2(Vector2(x, l.position.y - alto - 6.0), Vector2(w, alto + 2.0)))
		x += w + 6.0
	return lista


func _setas() -> Array:
	var l := _livro()
	return [Rect2(Vector2(l.position.x + 30.0, l.end.y - 52.0), Vector2(40, 30)),
		Rect2(Vector2(l.end.x - 70.0, l.end.y - 52.0), Vector2(40, 30))]


func _botao_fechar() -> Rect2:
	var l := _livro()
	return Rect2(Vector2(l.end.x - 22.0, l.position.y - 18.0), Vector2(34, 34))


func _total_de_paginas() -> int:
	return maxi(1, ceili(_entradas(_categoria).size() / float(LINHAS_POR_PAGINA)))


func _virar(passo: int) -> void:
	var novo := _pagina + passo * 2
	if novo < 0 or novo >= _total_de_paginas():
		return
	_pagina = novo
	_virando = 1.0
	_lado_da_virada = float(passo)
	Sons.tocar("ui_arrastar", null, -2.0, 0.15)


# --- entrada -----------------------------------------------------------------

func _gui_input(evento: InputEvent) -> void:
	if not aberto:
		return
	if evento is InputEventMouseMotion:
		_mouse = evento.position
	elif evento is InputEventMouseButton and evento.pressed:
		match evento.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:
				_virar(1)
			MOUSE_BUTTON_WHEEL_UP:
				_virar(-1)
			MOUSE_BUTTON_RIGHT:
				fechar()
			MOUSE_BUTTON_LEFT:
				if _botao_fechar().has_point(evento.position):
					fechar()
					accept_event()
					return
				var abas := _abas()
				for k in abas.size():
					if (abas[k] as Rect2).has_point(evento.position) and k != _categoria:
						_categoria = k
						_pagina = 0
						_virando = 1.0
						_lado_da_virada = 1.0
						Sons.tocar("ui_clique")
				var setas := _setas()
				if (setas[0] as Rect2).has_point(evento.position):
					_virar(-1)
				elif (setas[1] as Rect2).has_point(evento.position):
					_virar(1)
	accept_event()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not aberto or not (evento is InputEventKey) or not evento.pressed:
		return
	match evento.physical_keycode:
		KEY_RIGHT:
			_virar(1)
		KEY_LEFT:
			_virar(-1)
		KEY_ESCAPE, KEY_C:
			fechar()
		KEY_UP:
			_categoria = posmod(_categoria - 1, CATEGORIAS.size())
			_pagina = 0
		KEY_DOWN:
			_categoria = posmod(_categoria + 1, CATEGORIAS.size())
			_pagina = 0
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if aberto:
		_virando = maxf(_virando - delta * 3.5, 0.0)
		queue_redraw()


# --- desenho -----------------------------------------------------------------

func _draw() -> void:
	if not aberto:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.86))
	var l := _livro()
	# marcadores de fita (atrás da capa)
	var abas := _abas()
	for k in abas.size():
		var r: Rect2 = abas[k]
		var cor: Color = CATEGORIAS[k][1]
		if r.has_point(_mouse) and k != _categoria:
			cor = cor.lightened(0.15)
		draw_rect(r, cor.darkened(0.25 if k != _categoria else 0.0))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), cor.lightened(0.25))
		Estilo.texto(self, r.position + Vector2(13, 21), CATEGORIAS[k][0], 14, Color("f0e6cc") if k == _categoria else Color("d8ceb6", 0.8))
	# capa
	draw_rect(l.grow(6), COURO_ESCURO)
	draw_rect(l, COURO)
	draw_rect(Rect2(l.position, Vector2(l.size.x, 4)), COURO_LUZ)
	for canto in [l.position, Vector2(l.end.x - 18, l.position.y), Vector2(l.position.x, l.end.y - 18), l.end - Vector2(18, 18)]:
		draw_rect(Rect2(canto, Vector2(18, 18)), Color("8a7f62"))
		draw_rect(Rect2(canto + Vector2(4, 4), Vector2(10, 10)), Color("5a5140"))
	# páginas
	for lado in 2:
		var p := _pagina_rect(lado)
		draw_rect(p.grow(2), PAPEL_ESCURO)
		draw_rect(p, PAPEL)
		# sombra perto da lombada
		var sombra_x := p.end.x - 30.0 if lado == 0 else p.position.x
		for i in 6:
			draw_rect(Rect2(Vector2(sombra_x + (i * 5.0 if lado == 0 else (25.0 - i * 5.0)), p.position.y), Vector2(5, p.size.y)), Color(0.35, 0.25, 0.12, 0.035 * (i + 1)))
	# a lombada
	var meio_x := l.get_center().x
	draw_rect(Rect2(Vector2(meio_x - 4, l.position.y + 14), Vector2(8, l.size.y - 28)), COURO_ESCURO)

	# o conteúdo das duas páginas
	var lista := _entradas(_categoria)
	var titulo: String = CATEGORIAS[_categoria][0]
	var dica := ""
	for lado in 2:
		var p := _pagina_rect(lado)
		var n := _pagina + lado
		var y := p.position.y + 20.0
		if lado == 0:
			_escrever(Vector2(p.position.x + 24, y + 22), titulo, 26, TINTA)
			draw_line(Vector2(p.position.x + 24, y + 32), Vector2(p.end.x - 40, y + 32), Color(TINTA, 0.5), 1.5)
		y += 48.0
		var opac := 1.0 - _virando * 0.85 if (lado == 1) == (_lado_da_virada > 0.0) else 1.0 - _virando * 0.4
		for k in LINHAS_POR_PAGINA:
			var i := n * LINHAS_POR_PAGINA + k
			if i >= lista.size():
				break
			var sob := _desenhar_receita(lista[i], Vector2(p.position.x + 24, y), p.size.x - 60.0, opac)
			if not sob.is_empty():
				dica = sob
			y += (p.size.y - 120.0) / LINHAS_POR_PAGINA
		if lista.is_empty() and lado == 0:
			_escrever(Vector2(p.position.x + 24, y + 20), "Nada aqui ainda.", 16, TINTA_APAGADA)
		# número da página
		var num := str(n + 1)
		_escrever(Vector2(p.get_center().x - Estilo.largura(num, 14) / 2.0, p.end.y - 12), num, 14, TINTA_APAGADA)
	# setas de virar
	var setas := _setas()
	var total := _total_de_paginas()
	for k in 2:
		var r: Rect2 = setas[k]
		var pode := (k == 0 and _pagina > 0) or (k == 1 and _pagina + 2 < total)
		var c := r.get_center()
		var d := -1.0 if k == 0 else 1.0
		var cor := OURO if pode and r.has_point(_mouse) else (TINTA if pode else Color(TINTA, 0.2))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10 * d, -12), c + Vector2(-10 * d, 12), c + Vector2(12 * d, 0)]), cor)
	# fechar
	var x := _botao_fechar()
	draw_rect(x, COURO_ESCURO)
	draw_rect(x.grow(-3), Color("8e2420") if x.has_point(_mouse) else COURO)
	var xc := x.get_center()
	draw_line(xc + Vector2(-7, -7), xc + Vector2(7, 7), Color("f0e6cc"), 3.0)
	draw_line(xc + Vector2(7, -7), xc + Vector2(-7, 7), Color("f0e6cc"), 3.0)
	# rodapé
	var rodape := "Abas: escolha o tipo  ·  setas ou rodinha: vira a página  ·  Esc, C ou botão direito: fecha"
	Estilo.texto(self, Vector2(size.x / 2.0 - Estilo.largura(rodape, 13) / 2.0, size.y - 14), rodape, 13, Estilo.TEXTO_APAGADO)
	if not dica.is_empty():
		var w := Estilo.largura(dica, 15) + 16.0
		var r := Rect2(_mouse + Vector2(14, 10), Vector2(w, 26))
		draw_rect(r, Color(0.08, 0.06, 0.05, 0.92))
		draw_rect(r, OURO, false, 1.0)
		Estilo.texto(self, r.position + Vector2(8, 19), dica, 15, Estilo.TEXTO)


## Uma linha de receita: ícones do que entra, seta e o que sai. Devolve o nome
## do item sob o mouse (ou "").
func _desenhar_receita(e: Dictionary, pos: Vector2, largura_max: float, opac: float) -> String:
	var sob := ""
	var x := pos.x
	var entra: Dictionary = e["entra"]
	var passo := minf(ICONE + 30.0, (largura_max - ICONE * 2.0 - 70.0) / maxf(entra.size(), 1))
	for id: String in entra:
		var r := Rect2(Vector2(x, pos.y), Vector2(ICONE, ICONE))
		if _icone(id, int(entra[id]), r, opac):
			sob = Itens.dados(id).get("nome", id)
		x += passo
	# seta
	var sy := pos.y + ICONE / 2.0
	var sx := maxf(x + 4.0, pos.x + largura_max - ICONE - 62.0)
	draw_rect(Rect2(Vector2(sx, sy - 3), Vector2(30, 6)), Color(TINTA, opac))
	draw_colored_polygon(PackedVector2Array([Vector2(sx + 28, sy - 10), Vector2(sx + 42, sy), Vector2(sx + 28, sy + 10)]), Color(TINTA, opac))
	var sai: Dictionary = e["sai"]
	var rs := Rect2(Vector2(sx + 52, pos.y - 2), Vector2(ICONE + 4, ICONE + 4))
	draw_rect(rs.grow(3), Color(OURO, 0.5 * opac), false, 2.0)
	if _icone(sai["id"], int(sai.get("quantidade", 1)), rs, opac):
		sob = Itens.dados(sai["id"]).get("nome", sai["id"])
	# nome e onde
	var nome: String = Itens.dados(sai["id"]).get("nome", sai["id"])
	_escrever(Vector2(pos.x, pos.y + ICONE + 21), nome, 17, Color(TINTA, opac))
	_escrever(Vector2(pos.x + Estilo.largura(nome, 17) + 10, pos.y + ICONE + 21), "· " + String(e["onde"]), 14, Color(TINTA_APAGADA, opac))
	return sob


## Ícone com a quantidade (x2) embaixo à direita. Devolve true se o mouse está em cima.
func _icone(id: String, n: int, r: Rect2, opac: float) -> bool:
	draw_rect(r, Color(PAPEL_ESCURO, 0.55 * opac))
	if Itens.DADOS.has(id):
		draw_texture_rect(Itens.icone(id), r.grow(-3), false, Color(1, 1, 1, opac))
	if n > 1:
		var s := "x%d" % n
		_escrever(Vector2(r.end.x - Estilo.largura(s, 17) + 8, r.end.y + 3), s, 17, Color(TINTA, opac))
	return r.has_point(_mouse)


## Escrita de tinta no papel (sem a sombra preta dos painéis).
func _escrever(pos: Vector2, s: String, tam: int, cor: Color) -> void:
	draw_string(Estilo.FONTE, pos + Vector2(0, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.95, 0.85, cor.a * 0.35))
	draw_string(Estilo.FONTE, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
