class_name ArvoreDeHabilidades
extends Control
## A árvore de habilidades (tecla T): uma árvore de verdade, com raízes,
## tronco e galhos. O jogador começa na base; cada habilidade é um losango.
## Dourado: aprendida. Borda dourada pulsando: dá para aprender (clique).
## Cinza: falta ponto ou falta a de baixo.
## Por enquanto só aparecem a base e a primeira à frente.

const LARGURA := 560.0
const ALTURA := 620.0
const PASSO := 150.0  ## distância entre um andar da árvore e o outro
const RAIO := 30.0  ## dos losangos
const CASCA := Color("4a3a2c")
const CASCA_LUZ := Color("6b5440")
const APAGADO := Color("3a3833")

var jogador: Jogador
var aberto := false
var _sob_o_mouse := ""


func preparar(o_jogador: Jogador) -> void:
	jogador = o_jogador
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mostrar(false)


func alternar() -> void:
	_mostrar(not aberto)


func _mostrar(sim: bool) -> void:
	aberto = sim
	visible = sim
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(_delta: float) -> void:
	if aberto:
		queue_redraw()


func _painel() -> Rect2:
	return Rect2((size - Vector2(LARGURA, ALTURA)) / 2.0, Vector2(LARGURA, ALTURA))


## Onde fica o losango da habilidade na tela.
func _onde(id: String) -> Vector2:
	var p := _painel()
	var o: Vector2 = Habilidades.ARVORE[id]["onde"]
	return Vector2(p.get_center().x + o.x * 110.0, p.end.y - 120.0 - o.y * PASSO)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_sob_o_mouse = ""
		for id: String in Habilidades.ARVORE:
			var d: Vector2 = (evento.position - _onde(id)).abs()
			if d.x + d.y < RAIO:
				_sob_o_mouse = id
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		if not _sob_o_mouse.is_empty():
			jogador.aprender(_sob_o_mouse)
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
	_desenhar_arvore()
	for id: String in Habilidades.ARVORE:
		_desenhar_habilidade(id)
	_desenhar_dica()
	var rodape := "T fecha"
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(rodape, 14) / 2.0, p.end.y - 14), rodape, 14, Estilo.TEXTO_APAGADO)


## O desenho da árvore: raízes na base, tronco subindo pelas habilidades e
## galhos que somem no escuro (o que ainda não se conhece).
func _desenhar_arvore() -> void:
	var base := _onde("raiz")
	var p := _painel()
	# raízes
	for k in 5:
		var a := lerpf(-0.9, 0.9, k / 4.0)
		var fim := base + Vector2(sin(a) * 120.0, 60.0 + cos(a * 2.0) * 10.0)
		_galho(base + Vector2(0, 10), fim, 9.0, 0.8)
	# tronco até a mais alta e um pouco além, sumindo
	var topo := base
	for id: String in Habilidades.ARVORE:
		if _onde(id).y < topo.y:
			topo = _onde(id)
	_galho(base, topo, 18.0, 1.0)
	_galho(topo, Vector2(topo.x, p.position.y + 130), 14.0, 0.25)
	# galhos que ainda não têm habilidade: só a sombra deles
	for lado in [-1.0, 1.0]:
		var de := Vector2(topo.x, topo.y - 50)
		_galho(de, de + Vector2(lado * 150.0, -110.0), 9.0, 0.18)
		var meio := base.lerp(topo, 0.55)
		_galho(meio, meio + Vector2(lado * 120.0, -60.0), 7.0, 0.15)
	# as ligações de verdade, entre cada habilidade e a de baixo
	for id: String in Habilidades.ARVORE:
		var pai: String = Habilidades.ARVORE[id]["pai"]
		if pai.is_empty():
			continue
		var aceso: bool = id in jogador.habilidades
		draw_line(_onde(pai), _onde(id), Estilo.FURIA if aceso else APAGADO, 4.0)


func _galho(de: Vector2, ate: Vector2, grosso: float, forca: float) -> void:
	draw_line(de, ate, Color(Estilo.BORDA_ESCURA, forca), grosso + 4.0)
	draw_line(de, ate, Color(CASCA, forca), grosso)
	var lado := (ate - de).orthogonal().normalized() * grosso * 0.25
	draw_line(de - lado, ate - lado, Color(CASCA_LUZ, forca), maxf(grosso * 0.25, 1.0))


func _desenhar_habilidade(id: String) -> void:
	var meio := _onde(id)
	var tem: bool = id in jogador.habilidades
	var pode := jogador.pode_aprender(id)
	var brilho := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	var dentro := Estilo.FURIA if tem else Estilo.FUNDO
	var borda := Estilo.FURIA_LUZ if tem else (Estilo.BORDA.lerp(Estilo.FURIA_LUZ, brilho) if pode else APAGADO)
	var r := RAIO * (1.12 if id == _sob_o_mouse else 1.0)
	Estilo.losango(self, meio, r, dentro, borda, 3.0)
	# o desenhinho de dentro
	var cor := Estilo.BORDA_ESCURA if tem else (Estilo.TEXTO if pode else APAGADO)
	match id:
		"raiz":
			draw_circle(meio, 6.0, cor)
		"punho_firme":
			draw_rect(Rect2(meio + Vector2(-8, -6), Vector2(16, 12)), cor)
			for k in 4:
				draw_line(meio + Vector2(-8 + k * 4 + 2, -6), meio + Vector2(-8 + k * 4 + 2, -1), Estilo.FUNDO if not tem else Estilo.FURIA, 1.0)
	var nome: String = Habilidades.ARVORE[id]["nome"]
	Estilo.texto(self, meio + Vector2(-Estilo.largura(nome, 15) / 2.0, RAIO + 22), nome, 15, Estilo.TEXTO if tem or pode else Estilo.TEXTO_APAGADO)


func _desenhar_dica() -> void:
	if _sob_o_mouse.is_empty():
		return
	var h: Dictionary = Habilidades.ARVORE[_sob_o_mouse]
	var linhas: Array[String] = [h["nome"], h["texto"]]
	if _sob_o_mouse in jogador.habilidades:
		linhas.append("Aprendida")
	elif int(h["custo"]) > 0:
		linhas.append("Custa %d ponto%s%s" % [h["custo"], "" if int(h["custo"]) == 1 else "s", " · clique para aprender" if jogador.pode_aprender(_sob_o_mouse) else ""])
	var larg := 0.0
	for l in linhas:
		larg = maxf(larg, Estilo.largura(l, 15))
	var meio := _onde(_sob_o_mouse)
	var r := Rect2(meio + Vector2(RAIO + 18, -36), Vector2(larg + 28, 22.0 * linhas.size() + 18))
	Estilo.moldura(self, r)
	for k in linhas.size():
		Estilo.texto(self, r.position + Vector2(14, 28 + k * 22), linhas[k], 15, Estilo.FURIA_LUZ if k == 0 else Estilo.TEXTO)
