class_name ArvoreDeHabilidades
extends Control
## A árvore de habilidades (tecla T): uma árvore de verdade, com raízes,
## tronco e galhos. O jogador começa na base; cada habilidade é um losango.
## Dourado: aprendida. Borda dourada pulsando: dá para aprender (clique).
## Cinza: falta ponto ou falta a de baixo.
##
## Arrastando o fundo com o mouse a árvore anda para os lados, para cima e
## para baixo; a rodinha aproxima e afasta. Ao lado ficam os dois atalhos (Q e
## R): uma habilidade ativa aprendida vai para um deles arrastando-a até lá.

const LARGURA := 640.0
const ALTURA := 600.0
const PASSO := 150.0  ## distância entre um andar da árvore e o outro
const RAIO := 30.0  ## dos losangos (no zoom 1)
const ZOOM_MIN := 0.45
const ZOOM_MAX := 1.8
const CASCA := Color("4a3a2c")
const CASCA_LUZ := Color("6b5440")
const APAGADO := Color("3a3833")
const ARRASTO := 6.0  ## pixels: menos que isso é clique

var jogador: Jogador
var aberto := false
var _quadro: Control  ## a parte onde a árvore aparece (corta o que sai)
var _sob_o_mouse := ""
var _zoom := 1.0
var _desvio := Vector2.ZERO  ## quanto a árvore foi arrastada
var _apertou_em := Vector2.ZERO
var _apertado := false
var _arrastando_fundo := false
var _levando := ""  ## habilidade sendo arrastada para um atalho
var _mouse := Vector2.ZERO


func preparar(o_jogador: Jogador) -> void:
	jogador = o_jogador
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quadro = Control.new()
	_quadro.clip_contents = true
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quadro.draw.connect(_desenhar_quadro)
	add_child(_quadro)
	_mostrar(false)


func alternar() -> void:
	_mostrar(not aberto)


func _mostrar(sim: bool) -> void:
	if sim != aberto:
		Sons.tocar("ui_abrir" if sim else "ui_fechar")
	aberto = sim
	visible = sim
	_levando = ""
	_apertado = false
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(_delta: float) -> void:
	if aberto:
		_quadro.position = _area().position
		_quadro.size = _area().size
		queue_redraw()
		_quadro.queue_redraw()


func _painel() -> Rect2:
	return Rect2((size - Vector2(LARGURA, ALTURA)) / 2.0 - Vector2(60, 0), Vector2(LARGURA, ALTURA))


## Onde a árvore é desenhada (dentro do painel, abaixo do título).
func _area() -> Rect2:
	var p := _painel()
	return Rect2(p.position + Vector2(14, 92), p.size - Vector2(28, 126))


## Onde fica o losango da habilidade (na tela).
func _onde(id: String) -> Vector2:
	var a := _area()
	var o: Vector2 = Habilidades.ARVORE[id]["onde"]
	var base := Vector2(a.get_center().x, a.end.y - 90.0)
	var local := Vector2(o.x * 110.0, -o.y * PASSO)
	return a.get_center() + (base - a.get_center() + local) * _zoom + _desvio


## Os dois atalhos (Q e R), ao lado do painel.
func _atalho(k: int) -> Vector2:
	var p := _painel()
	return Vector2(p.end.x + 70.0, p.get_center().y - 60.0 + k * 120.0)


func _habilidade_em(pos: Vector2) -> String:
	if not _area().has_point(pos):
		return ""
	for id: String in Habilidades.ARVORE:
		var d: Vector2 = (pos - _onde(id)).abs()
		if d.x + d.y < RAIO * _zoom:
			return id
	return ""


func _atalho_em(pos: Vector2) -> int:
	for k in 2:
		var d: Vector2 = (pos - _atalho(k)).abs()
		if d.x + d.y < 36.0:
			return k
	return -1


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_mouse = evento.position
		_sob_o_mouse = _habilidade_em(evento.position)
		if _apertado and not _arrastando_fundo and _levando.is_empty() and evento.position.distance_to(_apertou_em) > ARRASTO:
			var id := _habilidade_em(_apertou_em)
			if not id.is_empty() and Habilidades.ativa(id) and id in jogador.habilidades:
				_levando = id  # leva a habilidade para um atalho
			elif _area().has_point(_apertou_em):
				_arrastando_fundo = true
		if _arrastando_fundo:
			_desvio += evento.relative
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			_apertado = true
			_apertou_em = evento.position
			_arrastando_fundo = false
		else:
			if not _levando.is_empty():
				var k := _atalho_em(evento.position)
				if k >= 0:
					jogador.por_no_atalho(_levando, k)
			elif not _arrastando_fundo:
				var id := _habilidade_em(evento.position)
				if not id.is_empty():
					jogador.aprender(id)
				# clique num atalho: tira a habilidade dele
				var k := _atalho_em(evento.position)
				if k >= 0:
					jogador.atalhos[k] = ""
			_apertado = false
			_arrastando_fundo = false
			_levando = ""
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# zoom em volta do mouse
		var antes := _zoom
		_zoom = clampf(_zoom * (1.12 if evento.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), ZOOM_MIN, ZOOM_MAX)
		var centro := _area().get_center()
		var ponto: Vector2 = evento.position - centro - _desvio
		_desvio -= ponto * (_zoom / antes - 1.0)
	accept_event()


func _draw() -> void:
	if jogador == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var p := _painel()
	Estilo.moldura(self, p)
	var titulo := "Habilidades"
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(titulo, 30) / 2.0, p.position.y + 44), titulo, 30)
	var pts := "Nível %d   ·   Pontos: %d" % [jogador.nivel, jogador.pontos]
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(pts, 18) / 2.0, p.position.y + 72), pts, 18,
		Estilo.FURIA_LUZ if jogador.pontos > 0 else Estilo.TEXTO_APAGADO)
	var a := _area()
	draw_rect(a, Color(0, 0, 0, 0.25))
	draw_rect(a, Estilo.BORDA_ESCURA, false, 2.0)
	var rodape := "Arraste para mover  ·  rodinha: zoom  ·  arraste uma habilidade ativa até o Q ou o R  ·  T fecha"
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(rodape, 13) / 2.0, p.end.y - 14), rodape, 13, Estilo.TEXTO_APAGADO)
	_desenhar_atalhos()


## A árvore em si (no quadro, que corta o que sai da área).
func _desenhar_quadro() -> void:
	if jogador == null:
		return
	var de := _area().position  # o quadro desenha em coordenadas dele
	_desenhar_arvore(de)
	for id: String in Habilidades.ARVORE:
		_desenhar_habilidade(id, de)
	_desenhar_dica(de)


func _desenhar_arvore(de: Vector2) -> void:
	var c := _quadro
	var z := _zoom
	var base := _onde("raiz") - de
	# raízes
	for k in 5:
		var a := lerpf(-0.9, 0.9, k / 4.0)
		var fim := base + Vector2(sin(a) * 120.0, 60.0 + cos(a * 2.0) * 10.0) * z
		_galho(c, base + Vector2(0, 10) * z, fim, 9.0 * z, 0.8)
	var topo := base
	for id: String in Habilidades.ARVORE:
		var o := _onde(id) - de
		if o.y < topo.y:
			topo = o
	_galho(c, base, topo, 18.0 * z, 1.0)
	_galho(c, topo, topo + Vector2(0, -200) * z, 14.0 * z, 0.25)
	# galhos que ainda não têm habilidade: só a sombra deles
	for lado in [-1.0, 1.0]:
		var d := topo + Vector2(0, -50) * z
		_galho(c, d, d + Vector2(lado * 150.0, -110.0) * z, 9.0 * z, 0.18)
		for f in [0.35, 0.7]:
			var meio := base.lerp(topo, f)
			_galho(c, meio, meio + Vector2(lado * (110.0 + f * 40.0), -60.0) * z, 7.0 * z, 0.15)
	for id: String in Habilidades.ARVORE:
		var pai: String = Habilidades.ARVORE[id]["pai"]
		if pai.is_empty():
			continue
		var aceso: bool = id in jogador.habilidades
		c.draw_line(_onde(pai) - de, _onde(id) - de, Estilo.FURIA if aceso else APAGADO, 4.0 * z)


func _galho(c: CanvasItem, de: Vector2, ate: Vector2, grosso: float, forca: float) -> void:
	c.draw_line(de, ate, Color(Estilo.BORDA_ESCURA, forca), grosso + 4.0)
	c.draw_line(de, ate, Color(CASCA, forca), grosso)
	var lado := (ate - de).orthogonal().normalized() * grosso * 0.25
	c.draw_line(de - lado, ate - lado, Color(CASCA_LUZ, forca), maxf(grosso * 0.25, 1.0))


func _desenhar_habilidade(id: String, de: Vector2) -> void:
	var c := _quadro
	var meio := _onde(id) - de
	var tem: bool = id in jogador.habilidades
	var pode := jogador.pode_aprender(id)
	var brilho := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	var dentro := Estilo.FURIA if tem else Estilo.FUNDO
	var borda := Estilo.FURIA_LUZ if tem else (Estilo.BORDA.lerp(Estilo.FURIA_LUZ, brilho) if pode else APAGADO)
	var r := RAIO * _zoom * (1.12 if id == _sob_o_mouse else 1.0)
	if Habilidades.ativa(id):
		# ativa: um contorno a mais por fora, para diferenciar das passivas
		var fora := PackedVector2Array()
		for p: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			fora.append(meio + p * (r + 8.0 * _zoom))
		c.draw_polyline(fora, Color(borda, 0.7), 2.0)
	Estilo.losango(c, meio, r, dentro, borda, 3.0)
	var cor := Estilo.BORDA_ESCURA if tem else (Estilo.TEXTO if pode else APAGADO)
	Habilidades.desenhar_icone(c, id, meio, _zoom, cor, Estilo.FURIA if tem else Estilo.FUNDO)
	var nome: String = Habilidades.ARVORE[id]["nome"]
	var tam := int(clampf(15.0 * _zoom, 10.0, 22.0))
	Estilo.texto(c, meio + Vector2(-Estilo.largura(nome, tam) / 2.0, r + 22.0 * _zoom), nome, tam, Estilo.TEXTO if tem or pode else Estilo.TEXTO_APAGADO)


func _desenhar_dica(de: Vector2) -> void:
	if _sob_o_mouse.is_empty() or not _levando.is_empty():
		return
	var c := _quadro
	var h: Dictionary = Habilidades.ARVORE[_sob_o_mouse]
	var linhas: Array[String] = [h["nome"]]
	linhas.append_array(_quebrar(h["texto"], 40))
	if Habilidades.ativa(_sob_o_mouse):
		linhas.append("Recarga: %d s" % int(h.get("recarga", 0.0)))
	if _sob_o_mouse in jogador.habilidades:
		linhas.append("Aprendida" + ("  ·  arraste até o Q ou o R" if Habilidades.ativa(_sob_o_mouse) else ""))
	elif int(h["custo"]) > 0:
		linhas.append("Custa %d ponto%s%s" % [h["custo"], "" if int(h["custo"]) == 1 else "s", " · clique para aprender" if jogador.pode_aprender(_sob_o_mouse) else ""])
	var larg := 0.0
	for l in linhas:
		larg = maxf(larg, Estilo.largura(l, 15))
	var meio := _onde(_sob_o_mouse) - de
	var r := Rect2(meio + Vector2(RAIO * _zoom + 18, -36), Vector2(larg + 28, 22.0 * linhas.size() + 18))
	if r.end.x > _quadro.size.x:
		r.position.x = meio.x - RAIO * _zoom - 18 - r.size.x
	r.position.x = clampf(r.position.x, 4.0, maxf(_quadro.size.x - r.size.x - 4.0, 4.0))
	r.position.y = clampf(r.position.y, 4.0, maxf(_quadro.size.y - r.size.y - 4.0, 4.0))
	Estilo.moldura(c, r)
	for k in linhas.size():
		Estilo.texto(c, r.position + Vector2(14, 28 + k * 22), linhas[k], 15, Estilo.FURIA_LUZ if k == 0 else Estilo.TEXTO)


static func _quebrar(texto: String, largura: int) -> Array[String]:
	var linhas: Array[String] = []
	var linha := ""
	for palavra in texto.split(" "):
		if linha.length() + palavra.length() + 1 > largura and not linha.is_empty():
			linhas.append(linha)
			linha = palavra
		else:
			linha = palavra if linha.is_empty() else linha + " " + palavra
	if not linha.is_empty():
		linhas.append(linha)
	return linhas


func _desenhar_atalhos() -> void:
	for k in 2:
		var meio := _atalho(k)
		var id: String = jogador.atalhos[k]
		var alvo := not _levando.is_empty() and _atalho_em(_mouse) == k
		Estilo.losango(self, meio, 34, Estilo.FUNDO, Estilo.FURIA_LUZ if alvo or not id.is_empty() else Estilo.BORDA, 3.0)
		if not id.is_empty():
			Habilidades.desenhar_icone(self, id, meio, 1.4, Estilo.FURIA_LUZ, Estilo.FUNDO)
		var tecla := "Q" if k == 0 else "R"
		Estilo.texto(self, meio + Vector2(-Estilo.largura(tecla, 18) / 2.0, -44), tecla, 18, Estilo.FURIA_LUZ)
	if not _levando.is_empty():
		# a habilidade indo atrás do mouse
		Estilo.losango(self, _mouse, 24, Estilo.FURIA, Estilo.FURIA_LUZ, 2.0)
		Habilidades.desenhar_icone(self, _levando, _mouse, 0.9, Estilo.BORDA_ESCURA, Estilo.FURIA)
