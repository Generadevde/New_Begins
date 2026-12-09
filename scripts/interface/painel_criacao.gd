class_name PainelCriacao
extends Control
## Criação ligando materiais (versão para ele ver e aprovar):
## - os materiais que o jogador tem (os que entram em alguma receita) ficam
##   em volta de um núcleo;
## - arrastando de um material até outro, faz uma linha entre os dois; clicar
##   num material sozinho também o escolhe (receita de um material só);
## - cada clique a mais num material escolhido põe mais uma unidade dele
##   (losanguinhos em volta); botão direito nele tira uma. A receita só fecha
##   com as quantidades certas, então cada combinação dá uma coisa só;
## - escolhido o primeiro, só ficam à mão os que combinam com ele em alguma
##   receita (chegam perto e brilham); os outros apagam e se afastam;
## - quando os materiais ligados formam uma receita, as linhas correm para o
##   meio e o item aparece no núcleo: clique nele para criar;
## - botão direito fora dos materiais desfaz tudo.
## De mão (tecla C): roda pequena com abas por tipo, só o que é simples.
## Na bancada (clique nela): mesa grande, com os materiais agrupados por tipo
## nos cantos; arrastando o fundo a mesa anda, a rodinha aproxima e afasta.

signal soltar_no_chao(id: String, quantidade: int)
signal abrir_livro  ## clicou no livrinho do canto (o livro guia de receitas)

const LADO := 58.0  ## de um espaço de material
const RAIO_MAO := 170.0
const POR_ANEL := 12  ## materiais por anel da roda
const MADEIRA := Color("3a2c20")
const MADEIRA_CLARA := Color("5a4532")
const ARRASTO := 6.0
const ZOOM_MIN := 0.5
const ZOOM_MAX := 1.6

## Tipos de material (abas da roda e cantos da mesa).
const TIPOS := ["Madeira", "Pedra e minério", "Planta", "Bicho", "Feitos"]
const TIPO_DO_ITEM := {
	"madeira": "Madeira",
	"pedra": "Pedra e minério", "carvao": "Pedra e minério", "argila": "Pedra e minério", "areia": "Pedra e minério", "terra": "Pedra e minério",
	"resina": "Planta",
	"linguica": "Bicho", "carne_bovina": "Bicho", "carne_frango": "Bicho", "ovo": "Bicho", "presa": "Bicho", "teia": "Bicho",
	"madeira_refinada": "Feitos", "cabo": "Feitos",
	"minerio_ferro": "Pedra e minério", "lingote_ferro": "Pedra e minério", "chapa_ferro": "Feitos", "cabo_ferro": "Feitos",
	"couro": "Bicho", "linha": "Feitos",
	"trigo": "Planta", "semente_milho": "Planta", "semente_trigo": "Planta", "semente_abobora": "Planta", "semente_melancia": "Planta",
}

var inventario: Inventario
var hud: Hud  ## a barra de itens some enquanto o painel está aberto
var aberto := false
var na_bancada := false
var na_bancada_pedra := false  ## aberto pela bancada de pedra: saem as coisas de ferro
var _escolha := 0  ## qual das receitas, quando os mesmos materiais dão mais de uma
var _materiais: Array[String] = []
var _ligacoes: Array = []  ## [id, id]
var _escolhidos := {}  ## id -> quantas unidades o jogador pôs
var _de := ""  ## material de onde a linha sai, enquanto arrasta
var _mouse := Vector2.ZERO
var _clarao := 0.0  ## brilho no núcleo depois de criar
var _ultimo := ""  ## o que acabou de sair (mostra no núcleo um instante)
var _aba := "Todos"
var _pos := {}  ## id -> posição na tela agora (anda suave até o alvo)
var _visivel := {}  ## id -> 0 a 1 (some aos poucos)
# mesa da bancada
var _desvio := Vector2.ZERO
var _zoom := 1.0
var _apertou_em := Vector2.ZERO
var _apertado := false
var _arrastando_mesa := false


func preparar(o_inventario: Inventario) -> void:
	inventario = o_inventario
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventario.mudou.connect(_atualizar_materiais)
	_mostrar(false)


func abrir(bancada: bool, de_pedra := false) -> void:
	na_bancada = bancada
	na_bancada_pedra = de_pedra
	_limpar()
	_aba = "Todos"
	_desvio = Vector2.ZERO
	_zoom = 0.85 if bancada else 1.0
	_pos.clear()
	_visivel.clear()
	_atualizar_materiais()
	_mostrar(true)


func fechar() -> void:
	_mostrar(false)


func _mostrar(sim: bool) -> void:
	if sim != aberto:
		Sons.tocar("ui_abrir" if sim else "ui_fechar")
	aberto = sim
	visible = sim
	_de = ""
	_apertado = false
	if hud != null:
		hud.barra_visivel = not sim
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _limpar() -> void:
	_escolha = 0
	_ligacoes.clear()
	_escolhidos.clear()


static func tipo_de(id: String) -> String:
	return TIPO_DO_ITEM.get(id, Itens.dados(id).get("tipo_de_material", "Feitos"))


## As receitas que valem aqui (as de bancada só na bancada).
func _receitas_daqui() -> Array:
	var lista: Array = []
	for r: Dictionary in Receitas.todas_as_receitas():
		var precisa: Variant = r.get("precisa_bancada", false)
		if (precisa is bool and precisa and not na_bancada) or (precisa is String and precisa == "pedra" and not na_bancada_pedra):
			continue
		lista.append(r)
	return lista


## Os materiais que aparecem: o que o jogador tem e entra em alguma receita
## que dá para fazer aqui (em ordem de tipo e de nome).
func _atualizar_materiais() -> void:
	var usados := {}
	for r: Dictionary in _receitas_daqui():
		for id: String in r["entra"]:
			usados[id] = true
	var novos: Array[String] = []
	for id: String in usados:
		if inventario.contar(id) > 0:
			novos.append(id)
	novos.sort_custom(func(a: String, b: String) -> bool:
		var ta := TIPOS.find(tipo_de(a))
		var tb := TIPOS.find(tipo_de(b))
		if ta != tb:
			return ta < tb
		return str(Itens.dados(a)["nome"]) < str(Itens.dados(b)["nome"]))
	_materiais = novos
	for id: String in _escolhidos.keys():
		if not id in _materiais:
			_tirar(id)
	queue_redraw()


## Existe receita daqui que leva todos os escolhidos (pelo menos na
## quantidade posta) e também `id`?
func _combina(id: String) -> bool:
	if _escolhidos.is_empty() or _escolhidos.has(id):
		return true
	for r: Dictionary in _receitas_daqui():
		var entra: Dictionary = r["entra"]
		if entra.has(id) and _cabe_em(entra):
			return true
	return false


## Os escolhidos cabem na receita? (todos estão nela, sem passar da quantidade)
func _cabe_em(entra: Dictionary) -> bool:
	for e: String in _escolhidos:
		if not entra.has(e) or int(_escolhidos[e]) > int(entra[e]):
			return false
	return true


func _process(delta: float) -> void:
	if not aberto:
		return
	_clarao = maxf(_clarao - delta * 1.5, 0.0)
	var alvos := _alvos()
	var k := 1.0 - exp(-delta * 10.0)
	for id: String in _materiais:
		var alvo: Vector2 = alvos.get(id, _pos.get(id, _nucleo()))
		_pos[id] = (_pos.get(id, _nucleo()) as Vector2).lerp(alvo, k)
		var ver := 1.0 if alvos.has(id) and _combina(id) else (0.25 if alvos.has(id) else 0.0)
		_visivel[id] = lerpf(float(_visivel.get(id, 0.0)), ver, k)
	queue_redraw()


func _centro() -> Vector2:
	return size / 2.0 + Vector2(0, -10)


## Onde fica o núcleo (na bancada ele anda com a mesa).
func _nucleo() -> Vector2:
	return _centro() + (_desvio if na_bancada else Vector2.ZERO)


func _escala() -> float:
	return _zoom if na_bancada else 1.0


## Para onde vai cada material agora: id -> posição. Quem não está na lista
## some (aba fechada).
func _alvos() -> Dictionary:
	var alvos := {}
	if na_bancada:
		# cada tipo num canto da mesa, num montinho em grade
		var montes := {}
		for id: String in _materiais:
			var t := tipo_de(id)
			if not montes.has(t):
				montes[t] = []
			montes[t].append(id)
		for t: String in montes:
			var i := TIPOS.find(t)
			var a := -PI / 2.0 + TAU * (i + 0.5) / TIPOS.size()
			var canto := Vector2(cos(a) * 360.0, sin(a) * 250.0)
			var lista: Array = montes[t]
			var colunas := mini(lista.size(), 3)
			var linhas := ceili(lista.size() / 3.0)
			for k in lista.size():
				var g := Vector2(k % colunas - (colunas - 1) / 2.0, k / colunas - (linhas - 1) / 2.0) * 74.0
				var p := canto + g
				# os que combinam com o escolhido chegam um pouco para perto do meio
				if not _escolhidos.is_empty() and _combina(lista[k]) and not _escolhidos.has(lista[k]):
					p = p.lerp(Vector2.ZERO, 0.18)
				alvos[lista[k]] = _nucleo() + p * _zoom
		return alvos
	# roda de mão: escolhido algo, ficam os escolhidos e os que combinam (de
	# qualquer aba), perto do núcleo; senão, os da aba, em anéis
	var lista: Array[String] = []
	var de_fora: Array[String] = []
	for id: String in _materiais:
		if not _escolhidos.is_empty():
			if _combina(id):
				lista.append(id)
			elif _aba == "Todos" or tipo_de(id) == _aba:
				de_fora.append(id)
		elif _aba == "Todos" or tipo_de(id) == _aba:
			lista.append(id)
	var aneis := ceili(lista.size() / float(POR_ANEL))
	for k in lista.size():
		var anel := k / POR_ANEL
		var neste := mini(POR_ANEL, lista.size() - anel * POR_ANEL)
		var a := -PI / 2.0 + TAU * (k % POR_ANEL) / neste + anel * 0.26
		var r := RAIO_MAO * (0.72 if not _escolhidos.is_empty() else 1.0)
		if aneis > 1:
			r += (anel - (aneis - 1) * 0.5) * 74.0
		alvos[lista[k]] = _centro() + Vector2(cos(a), sin(a)) * r
	# os que não combinam ficam apagados, do lado de fora da roda
	for k in de_fora.size():
		var a := -PI / 2.0 + TAU * (k + 0.5) / maxf(de_fora.size(), 1.0)
		alvos[de_fora[k]] = _centro() + Vector2(cos(a), sin(a)) * (RAIO_MAO + 95.0)
	return alvos


func _material_em(pos: Vector2) -> String:
	var meio := LADO * _escala() / 2.0
	for id: String in _materiais:
		if float(_visivel.get(id, 0.0)) < 0.6 or not _pos.has(id):
			continue
		var d: Vector2 = (pos - (_pos[id] as Vector2)).abs()
		if d.x < meio and d.y < meio:
			return id
	return ""


## As abas da roda de mão (só os tipos que o jogador tem): [nome, retângulo].
func _abas() -> Array:
	if na_bancada:
		return []
	var nomes: Array[String] = ["Todos"]
	for t: String in TIPOS:
		for id in _materiais:
			if tipo_de(id) == t:
				nomes.append(t)
				break
	var larguras := 0.0
	for n in nomes:
		larguras += Estilo.largura(n, 15) + 26.0
	var x := _centro().x - larguras / 2.0
	var y := _centro().y - RAIO_MAO - 112.0
	var lista: Array = []
	for n in nomes:
		var w := Estilo.largura(n, 15) + 20.0
		lista.append([n, Rect2(x, y, w, 26)])
		x += w + 6.0
	return lista


## A receita que bate certinho com o que foi posto (materiais e quantidades), ou {}.
func _receita() -> Dictionary:
	var batem := _receitas_que_batem()
	if batem.is_empty():
		return {}
	return batem[posmod(_escolha, batem.size())]


## As receitas que fecham com o que foi escolhido (quase sempre uma só; a
## tora sozinha dá madeira refinada ou flechas: aí as setinhas escolhem).
func _receitas_que_batem() -> Array:
	var batem := []
	if _escolhidos.is_empty():
		return batem
	for r: Dictionary in _receitas_daqui():
		var entra: Dictionary = r["entra"]
		if entra.size() != _escolhidos.size():
			continue
		var bate := true
		for id: String in entra:
			if int(_escolhidos.get(id, 0)) != int(entra[id]):
				bate = false
				break
		if bate:
			batem.append(r)
	return batem


## As setinhas de escolher a receita (esquerda e direita do núcleo).
func _setinhas() -> Array[Rect2]:
	var c := _nucleo()
	var e := _escala()
	var lado := 30.0 * e
	return [Rect2(c + Vector2(-100, 0) * e - Vector2(lado, lado) / 2.0, Vector2(lado, lado)),
		Rect2(c + Vector2(100, 0) * e - Vector2(lado, lado) / 2.0, Vector2(lado, lado))]


## Dá para criar a receita com o que tem no inventário?
func _tem_tudo(r: Dictionary) -> bool:
	for id: String in r["entra"]:
		if inventario.contar(id) < int(r["entra"][id]):
			return false
	return true


## Tem alguma receita onde o que foi posto ainda cabe? (falta ligar ou falta
## pôr mais de algum)
func _falta_ligar() -> bool:
	for r: Dictionary in _receitas_daqui():
		if _cabe_em(r["entra"]):
			return true
	return false


func _tirar(id: String) -> void:
	_escolhidos.erase(id)
	var ficam: Array = []
	for l: Array in _ligacoes:
		if not id in l:
			ficam.append(l)
	_ligacoes = ficam


func _ligar(a: String, b: String) -> void:
	for l: Array in _ligacoes:
		if a in l and b in l:
			return
	_ligacoes.append([a, b])
	for id in [a, b]:
		if not _escolhidos.has(id):
			_escolhidos[id] = 1


func _criar() -> void:
	var r := _receita()
	if r.is_empty() or not _tem_tudo(r):
		Sons.tocar("ui_erro")
		return
	Sons.tocar("criar_item")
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
		if na_bancada and _apertado and _de.is_empty() and not _arrastando_mesa and evento.position.distance_to(_apertou_em) > ARRASTO:
			_arrastando_mesa = true
		if _arrastando_mesa:
			_desvio += evento.relative
			for id: String in _pos:
				_pos[id] = (_pos[id] as Vector2) + evento.relative
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT:
		# num material escolhido: tira uma unidade; fora deles: desfaz tudo
		var m := _material_em(evento.position)
		if _escolhidos.has(m):
			_escolhidos[m] = int(_escolhidos[m]) - 1
			if int(_escolhidos[m]) <= 0:
				_tirar(m)
		else:
			_limpar()
	elif evento is InputEventMouseButton and evento.pressed and na_bancada and evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var antes := _zoom
		_zoom = clampf(_zoom * (1.12 if evento.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), ZOOM_MIN, ZOOM_MAX)
		var ponto: Vector2 = evento.position - _centro() - _desvio
		_desvio -= ponto * (_zoom / antes - 1.0)
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed and _botao_do_livro().has_point(evento.position):
			Sons.tocar("ui_clique")
			abrir_livro.emit()
			accept_event()
			return
		if evento.pressed:
			_apertado = true
			_apertou_em = evento.position
			_arrastando_mesa = false
			for aba: Array in _abas():
				if (aba[1] as Rect2).has_point(evento.position):
					_aba = aba[0]
					_apertado = false
					accept_event()
					return
			var m := _material_em(evento.position)
			if not m.is_empty():
				_de = m
		else:
			if not _de.is_empty():
				var ate := _material_em(evento.position)
				if ate == _de:
					# clique num material: escolhe (1) ou põe mais uma unidade
					_escolhidos[_de] = int(_escolhidos.get(_de, 0)) + 1
				elif not ate.is_empty() and _combina(ate):
					_ligar(_de, ate)
				_de = ""
			elif _apertado and not _arrastando_mesa:
				var setas := _setinhas()
				if _receitas_que_batem().size() > 1 and setas[0].has_point(evento.position):
					_escolha -= 1
					Sons.tocar("ui_clique")
				elif _receitas_que_batem().size() > 1 and setas[1].has_point(evento.position):
					_escolha += 1
					Sons.tocar("ui_clique")
				elif evento.position.distance_to(_nucleo()) < 66.0 * _escala():
					_criar()
			_apertado = false
			_arrastando_mesa = false
	accept_event()


func _draw() -> void:
	if inventario == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	var c := _nucleo()
	var e := _escala()
	var receita := _receita()
	var pronto := not receita.is_empty() and _tem_tudo(receita)
	if na_bancada:
		_desenhar_mesa(c)
	else:
		_desenhar_roda(c)
	var titulo := ("Criação na bancada de pedra" if na_bancada_pedra else "Criação na bancada") if na_bancada else "Criação"
	var ty := 46.0 if na_bancada else c.y - RAIO_MAO - 128.0
	Estilo.texto(self, Vector2(size.x / 2.0 - Estilo.largura(titulo, 28) / 2.0, ty), titulo, 28)
	# as ligações
	var brilho := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
	for l: Array in _ligacoes:
		if not _pos.has(l[0]) or not _pos.has(l[1]):
			continue
		var a: Vector2 = _pos[l[0]]
		var b: Vector2 = _pos[l[1]]
		draw_line(a, b, Estilo.BORDA_ESCURA, 8.0)
		draw_line(a, b, Estilo.FURIA_LUZ if pronto else Estilo.FURIA, 4.0)
		if pronto:
			draw_line(a, b, Color(1, 1, 1, 0.35 * brilho), 1.5)
	# pronto: dos materiais escolhidos correm linhas para o núcleo
	if pronto:
		var t := fmod(Time.get_ticks_msec() * 0.0012, 1.0)
		for id: String in _escolhidos:
			if not _pos.has(id):
				continue
			var p: Vector2 = _pos[id]
			draw_line(p, c, Color(Estilo.FURIA_LUZ, 0.35), 2.0)
			draw_circle(p.lerp(c, t), 4.0, Estilo.FURIA_LUZ)
	if not _de.is_empty() and _pos.has(_de):
		draw_line(_pos[_de], _mouse, Color(Estilo.FURIA_LUZ, 0.8), 3.0)
	# os materiais
	var sob := ""
	for id: String in _materiais:
		var v := float(_visivel.get(id, 0.0))
		if v < 0.03 or not _pos.has(id):
			continue
		var lado := LADO * e * lerpf(0.75, 1.0, v)
		var q := Rect2((_pos[id] as Vector2) - Vector2.ONE * lado / 2.0, Vector2.ONE * lado)
		draw_rect(q, Color(Estilo.ESPACO_FUNDO, v))
		draw_rect(q, Color(Estilo.ESPACO_LUZ, v), false, 2.0)
		Estilo.pilha(self, {"id": id, "quantidade": inventario.contar(id)}, q, Color(1, 1, 1, v))
		if _escolhidos.has(id):
			draw_rect(q.grow(3), Estilo.FURIA_LUZ, false, 3.0)
			_desenhar_unidades(q, int(_escolhidos[id]), inventario.contar(id))
		elif not _escolhidos.is_empty() and _combina(id):
			draw_rect(q.grow(2), Color(Estilo.FURIA, 0.4 + 0.4 * brilho), false, 2.0)
		if q.has_point(_mouse) and v > 0.6:
			sob = id
	if not sob.is_empty():
		var q2: Vector2 = _pos[sob]
		var nome: String = Itens.dados(sob)["nome"]
		Estilo.texto(self, Vector2(q2.x - Estilo.largura(nome, 14) / 2.0, q2.y + LADO * e / 2.0 + 18), nome, 14)
	# o núcleo
	Estilo.losango(self, c, 62 * e, Estilo.FUNDO, Estilo.FURIA_LUZ.lerp(Color.WHITE, _clarao) if pronto else Estilo.BORDA, 3.0)
	if _clarao > 0.0:
		draw_circle(c, 70.0 * e * (1.0 + (1.0 - _clarao) * 0.6), Color(Estilo.FURIA_LUZ, _clarao * 0.35))
	var dica := ""
	if not receita.is_empty() and not pronto:
		# bate a receita, mas não tem material que chegue
		var sai0: Dictionary = receita["sai"]
		draw_texture_rect(Itens.icone(sai0["id"]), Rect2(c - Vector2(34, 34) * e, Vector2(68, 68) * e), false, Color(1, 1, 1, 0.3))
		dica = "Falta material para isso"
	elif pronto:
		var sai: Dictionary = receita["sai"]
		draw_texture_rect(Itens.icone(sai["id"]), Rect2(c - Vector2(34, 34) * e, Vector2(68, 68) * e), false)
		var n := int(sai.get("quantidade", 1))
		if n > 1:
			Estilo.texto(self, c + Vector2(18, 34) * e, "x%d" % n, 18, Color.WHITE)
		var nome: String = Itens.dados(sai["id"])["nome"]
		Estilo.texto(self, Vector2(c.x - Estilo.largura(nome, 18) / 2.0, c.y + 88 * e), nome, 18, Estilo.FURIA_LUZ)
		dica = "Clique no meio para criar"
		var batem := _receitas_que_batem()
		if batem.size() > 1:
			var setas := _setinhas()
			for k in 2:
				var a := setas[k]
				var m := a.get_center()
				var d := -1.0 if k == 0 else 1.0
				var cor := Estilo.FURIA_LUZ if a.has_point(_mouse) else Estilo.BORDA_CLARA
				draw_colored_polygon(PackedVector2Array([m + Vector2(-7 * d, -11) * e, m + Vector2(-7 * d, 11) * e, m + Vector2(8 * d, 0) * e]), cor)
			var conta := "%d/%d" % [posmod(_escolha, batem.size()) + 1, batem.size()]
			Estilo.texto(self, Vector2(c.x - Estilo.largura(conta, 14) / 2.0, c.y - 74 * e), conta, 14, Estilo.TEXTO_APAGADO)
			dica = "Clique no meio para criar  ·  setinhas: outra coisa com os mesmos materiais"
	elif _clarao > 0.0 and not _ultimo.is_empty():
		draw_texture_rect(Itens.icone(_ultimo), Rect2(c - Vector2(34, 34) * e, Vector2(68, 68) * e), false, Color(1, 1, 1, _clarao))
	elif _escolhidos.is_empty():
		dica = "Escolha um material: os que combinam com ele ficam à mão"
	elif _falta_ligar():
		dica = "Falta ligar mais alguma coisa ou pôr mais de algum (clique no material)"
	else:
		dica = "Assim não dá em nada (botão direito no material tira um)"
	if _materiais.is_empty():
		dica = "Você não tem nada que sirva para criar aqui"
	if not dica.is_empty():
		var dy := size.y - 52.0 if na_bancada else _centro().y + RAIO_MAO + 76.0
		Estilo.texto(self, Vector2(size.x / 2.0 - Estilo.largura(dica, 16) / 2.0, dy), dica, 16, Estilo.TEXTO)
	_desenhar_botao_do_livro()
	var rodape := "Clique no material: +1  ·  botão direito nele: −1, fora: desfaz tudo  ·  C ou Esc fecha"
	rodape += "  ·  arraste a mesa  ·  rodinha: zoom" if na_bancada else "  ·  ferramentas e peças só na bancada"
	Estilo.texto(self, Vector2(size.x / 2.0 - Estilo.largura(rodape, 13) / 2.0, size.y - 16), rodape, 13, Estilo.TEXTO_APAGADO)


## O livrinho do canto de cima: abre o livro guia de receitas.
func _botao_do_livro() -> Rect2:
	return Rect2(Vector2(size.x - 96.0, 24.0), Vector2(64, 64))


func _desenhar_botao_do_livro() -> void:
	var r := _botao_do_livro()
	var sob := r.has_point(_mouse)
	Estilo.moldura(self, r, 0.95)
	var c := r.get_center()
	# um livrinho fechado de couro, com fita e cantoneiras
	var capa := Rect2(c - Vector2(17, 21), Vector2(34, 42))
	draw_rect(Rect2(capa.position + Vector2(4, 3), capa.size), Color(0, 0, 0, 0.5))
	draw_rect(capa, Color("6b4228") if sob else Color("4a2c1c"))
	draw_rect(Rect2(capa.position, Vector2(6, capa.size.y)), Color("2a170e"))
	draw_rect(Rect2(capa.position + Vector2(capa.size.x - 3, 3), Vector2(3, capa.size.y - 6)), Color("d9c9a3"))
	draw_rect(Rect2(capa.position + Vector2(12, 10), Vector2(16, 3)), Color("c9a45a"))
	draw_rect(Rect2(capa.position + Vector2(12, 16), Vector2(16, 2)), Color("c9a45a", 0.7))
	draw_colored_polygon(PackedVector2Array([capa.end - Vector2(12, 0), capa.end - Vector2(6, 0), capa.end + Vector2(-6, 9), capa.end + Vector2(-9, 6), capa.end + Vector2(-12, 9)]), Color("8e2420"))
	if sob:
		draw_rect(r.grow(2), Estilo.DESTAQUE, false, 2.0)
		var t := "Livro de receitas"
		Estilo.texto(self, Vector2(r.end.x - Estilo.largura(t, 14), r.end.y + 18), t, 14, Estilo.DESTAQUE)
	else:
		Estilo.texto(self, Vector2(r.get_center().x - Estilo.largura("Receitas", 12) / 2.0, r.end.y + 15), "Receitas", 12, Estilo.TEXTO_APAGADO)


## Losanguinhos dourados em cima do material: quantas unidades foram postas
## (vermelhos se passar do que tem).
func _desenhar_unidades(q: Rect2, n: int, tem: int) -> void:
	var mostra := mini(n, 8)
	var passo := 9.0
	var x0 := q.get_center().x - (mostra - 1) * passo / 2.0
	for k in mostra:
		var meio := Vector2(x0 + k * passo, q.position.y - 9.0)
		var cor := Estilo.FURIA_LUZ if k < tem else Color("c0443a")
		draw_colored_polygon(PackedVector2Array([meio + Vector2(0, -4), meio + Vector2(4, 0), meio + Vector2(0, 4), meio + Vector2(-4, 0)]), cor)
	if n > 8:
		Estilo.texto(self, Vector2(q.end.x + 2, q.position.y - 4), "x%d" % n, 13, Estilo.FURIA_LUZ)


func _desenhar_roda(c: Vector2) -> void:
	var r := RAIO_MAO
	var muitos := ceili(_materiais.size() / float(POR_ANEL)) > 1 and _escolhidos.is_empty()
	var fora := r + 50.0 + (40.0 if muitos else 0.0)
	draw_circle(c, fora, Color(Estilo.FUNDO, 0.95))
	draw_arc(c, fora, 0, TAU, 96, Estilo.BORDA_ESCURA, 8.0)
	draw_arc(c, fora - 2.0, 0, TAU, 96, Estilo.BORDA, 3.0)
	draw_arc(c, r * (0.72 if not _escolhidos.is_empty() else 1.0), 0, TAU, 96, Color(Estilo.BORDA, 0.5), 1.5)
	for aba: Array in _abas():
		var q: Rect2 = aba[1]
		var ativa: bool = aba[0] == _aba
		draw_rect(q, Estilo.FUNDO if not ativa else Color(Estilo.FURIA, 0.35))
		draw_rect(q, Estilo.FURIA_LUZ if ativa else Estilo.BORDA, false, 2.0)
		Estilo.texto(self, q.position + Vector2(10, 19), aba[0], 15, Estilo.FURIA_LUZ if ativa else Estilo.TEXTO)


## A mesa da bancada: tábuas, e o nome de cada tipo no canto dele.
func _desenhar_mesa(c: Vector2) -> void:
	var meia := Vector2(560, 400) * _zoom
	var mesa := Rect2(c - meia, meia * 2.0)
	draw_rect(mesa, MADEIRA)
	for k in 14:
		var y := mesa.position.y + mesa.size.y * (k + 0.5) / 14.0
		draw_line(Vector2(mesa.position.x, y), Vector2(mesa.end.x, y), MADEIRA_CLARA.darkened(0.3), 2.0)
	draw_rect(mesa, Estilo.BORDA_ESCURA, false, 6.0)
	draw_rect(mesa.grow(-3), Estilo.BORDA, false, 3.0)
	draw_arc(c, 110.0 * _zoom, 0, TAU, 64, Color(Estilo.FURIA, 0.25), 2.0)
	for i in TIPOS.size():
		var tem := false
		for id in _materiais:
			if tipo_de(id) == TIPOS[i]:
				tem = true
		if not tem:
			continue
		var a := -PI / 2.0 + TAU * (i + 0.5) / TIPOS.size()
		var canto := c + Vector2(cos(a) * 360.0, sin(a) * 250.0) * _zoom
		var nome: String = TIPOS[i]
		Estilo.texto(self, Vector2(canto.x - Estilo.largura(nome, 15) / 2.0, canto.y - 82.0 * _zoom), nome, 15, Color(Estilo.TEXTO, 0.7))
