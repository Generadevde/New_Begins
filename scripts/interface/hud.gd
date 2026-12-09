class_name Hud
extends Control
## O que fica na frente da tela durante o jogo: vida e fôlego no canto de cima
## à esquerda (ali vai nascer o quadro com o rosto do personagem), a barra de
## itens embaixo, o minimapa no canto de cima à direita e o clarão vermelho
## quando o jogador apanha. As mãos são 3D, no mundo (ver Maos).
## Tudo desenhado por código no estilo sombrio (Estilo).

const SHADER_MINIMAPA := preload("res://shaders/minimapa.gdshader")
const ESPACO := 54.0  ## lado de um espaço da barra, em pixels da tela
const VAO := 4.0  ## entre um espaço e outro
const MARGEM := 10.0  ## da moldura até os espaços
const RAIO_MINIMAPA := 62.0
const ALCANCE_MINIMAPA := 80.0  ## metros de mundo que cabem no minimapa
const STATUS := Rect2(14, 14, 300, 74)  ## moldura da vida, do fôlego, da fome e da experiência
const FURIA_LARGURA := 520.0  ## barra dourada da fúria, em cima no meio

var jogador: Jogador
var barra_visivel := true  ## o inventário aberto desenha a própria barra
var barra_em := Vector2(-1, -1)  ## canto da barra quando o inventário a leva para cima (-1: embaixo)

var _material_mapa: ShaderMaterial
var _mapa: MapaLocal
var _mapa_redondo: ColorRect
var _clarao := 0.0
var _aviso_de_nivel := 0.0  ## segundos que ainda mostra "Nível N!"
var _por_cima: Control


## Liga o HUD ao jogador e ao mapa do terreno em volta dele.
func preparar(o_jogador: Jogador, mapa: MapaLocal) -> void:
	jogador = o_jogador
	_mapa = mapa
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material_mapa = ShaderMaterial.new()
	_material_mapa.shader = SHADER_MINIMAPA
	_material_mapa.set_shader_parameter("mapa", mapa.textura)
	_material_mapa.set_shader_parameter("alcance", ALCANCE_MINIMAPA / mapa.extensao)
	_mapa_redondo = ColorRect.new()
	_mapa_redondo.name = "Minimapa"
	_mapa_redondo.material = _material_mapa
	_mapa_redondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mapa_redondo.size = Vector2.ONE * RAIO_MINIMAPA * 2.0
	add_child(_mapa_redondo)
	# moldura e seta do minimapa vão por cima do mapa
	_por_cima = Control.new()
	_por_cima.name = "PorCima"
	_por_cima.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_por_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_cima.draw.connect(_desenhar_minimapa)
	add_child(_por_cima)
	jogador.inventario.mudou.connect(queue_redraw)
	jogador.ferido.connect(func(_dano: float) -> void: _clarao = 0.35)
	jogador.subiu_de_nivel.connect(func(_n: int) -> void: _aviso_de_nivel = 4.0)


var _conferir_pegavel := 0.0
var _pegavel := ""  ## nome do que a tecla E pegaria agora


func _process(delta: float) -> void:
	if jogador == null:
		return
	_clarao = move_toward(_clarao, 0.0, delta * 0.8)
	_conferir_pegavel -= delta
	if _conferir_pegavel <= 0.0:
		_conferir_pegavel = 0.12
		_pegavel = String(jogador.pegavel_na_frente().get("nome", "")) if jogador.vivo else ""
	_aviso_de_nivel = maxf(_aviso_de_nivel - delta, 0.0)
	_mapa_redondo.position = _centro_do_minimapa() - Vector2.ONE * RAIO_MINIMAPA
	_material_mapa.set_shader_parameter("centro", _mapa.atualizar(jogador.global_position))
	queue_redraw()
	_por_cima.queue_redraw()


func _unhandled_key_input(evento: InputEvent) -> void:
	# teclas 1 a 9 e 0 escolhem o espaço da mão esquerda; com Ctrl, da direita
	if evento.pressed and not evento.echo and evento.physical_keycode >= KEY_0 and evento.physical_keycode <= KEY_9:
		var numero: int = evento.physical_keycode - KEY_0
		var mao := "direita" if evento.ctrl_pressed else "esquerda"
		jogador.escolher_espaco(mao, 9 if numero == 0 else numero - 1)


# --- onde fica cada coisa -------------------------------------------------

func _moldura_da_barra() -> Rect2:
	var largura := ESPACO * Inventario.NA_BARRA + VAO * (Inventario.NA_BARRA - 1) + MARGEM * 2.0
	var alto := ESPACO + MARGEM * 2.0
	if barra_em.x >= 0.0:
		return Rect2(barra_em, Vector2(largura, alto))
	return Rect2(Vector2(round((size.x - largura) / 2.0), size.y - alto - 8.0), Vector2(largura, alto))


## Onde fica, na tela, o espaço i da barra de itens.
func retangulo_do_espaco(i: int) -> Rect2:
	var m := _moldura_da_barra()
	return Rect2(m.position + Vector2(MARGEM + i * (ESPACO + VAO), MARGEM), Vector2(ESPACO, ESPACO))


## O alto da barra de itens, na tela (o painel do inventário fica acima).
func topo_das_barras() -> float:
	return _moldura_da_barra().position.y


## Tamanho da moldura da barra de itens.
func tamanho_da_barra() -> Vector2:
	return Vector2(ESPACO * Inventario.NA_BARRA + VAO * (Inventario.NA_BARRA - 1) + MARGEM * 2.0, ESPACO + MARGEM * 2.0)


func _centro_do_minimapa() -> Vector2:
	return Vector2(size.x - RAIO_MINIMAPA - 18.0, RAIO_MINIMAPA + 28.0)


# --- desenho --------------------------------------------------------------

func _draw() -> void:
	if jogador == null:
		return
	if _clarao > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.02, 0.02, _clarao))
	_desenhar_teia()
	_desenhar_status()
	_desenhar_furia()
	_desenhar_perigo()
	var versao := Atualizador.versao_com_pilar()
	Estilo.texto(self, Vector2(size.x - Estilo.largura(versao, 13) - 8, size.y - 8), versao, 13, Estilo.TEXTO_APAGADO)
	if barra_visivel:
		desenhar_barra(self)
		_desenhar_atalhos()
		_desenhar_mira()
		_desenhar_puxada()
		if not _pegavel.is_empty():
			var dica := "E  pegar %s" % _pegavel
			var c := (size / 2.0).round()
			Estilo.texto(self, Vector2(c.x - Estilo.largura(dica, 14) / 2.0, c.y + 34), dica, 14, Estilo.TEXTO)


## Embaixo do minimapa: o dia, o perigo da região e quanto falta para a
## noite vermelha (na noite vermelha, o aviso em vermelho).
func _desenhar_perigo() -> void:
	var mundo := jogador.get_parent() as Mundo
	if mundo == null or mundo.perigo == null:
		return
	var p := mundo.perigo
	var c := _centro_do_minimapa() + Vector2(0, RAIO_MINIMAPA + 26)
	var linha1 := "Dia %d   ·   Perigo %d" % [mundo.ceu.dias + 1, p.perigo_em(jogador.global_position)]
	Estilo.texto(self, c - Vector2(Estilo.largura(linha1, 14) / 2.0, 0), linha1, 14, Estilo.TEXTO)
	var linha2 := ""
	var cor := Estilo.TEXTO_APAGADO
	if p.noite_vermelha():
		linha2 = "NOITE VERMELHA"
		cor = Color(0.95, 0.22, 0.16, 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
	else:
		var faltam := p.noites_ate_a_vermelha()
		linha2 = "Noite vermelha hoje" if faltam == 0 else ("Noite vermelha em %d noites" % faltam if faltam > 1 else "Noite vermelha amanhã")
		if faltam <= 1:
			cor = Color(0.85, 0.35, 0.28)
	Estilo.texto(self, c + Vector2(-Estilo.largura(linha2, 13) / 2.0, 18), linha2, 13, cor)


## Cruzinha cinza-clara no meio da tela, onde o jogador mira (com um contorno
## escuro fino para aparecer no céu claro).
func _desenhar_mira() -> void:
	var c := (size / 2.0).round()
	var braco := 6.0
	var escuro := Color(0, 0, 0, 0.45)
	var claro := Color(0.82, 0.82, 0.8, 0.9)
	draw_rect(Rect2(c + Vector2(-braco - 1, -2), Vector2(braco * 2 + 2, 4)), escuro)
	draw_rect(Rect2(c + Vector2(-2, -braco - 1), Vector2(4, braco * 2 + 2)), escuro)
	draw_rect(Rect2(c + Vector2(-braco, -1), Vector2(braco * 2, 2)), claro)
	draw_rect(Rect2(c + Vector2(-1, -braco), Vector2(2, braco * 2)), claro)


## Barrinha da corda do arco, embaixo da mira: enche de 0 a 100 enquanto
## puxa; a faixa dourada (70 a 80) é onde o tiro sai com 1,5x de dano.
func _desenhar_puxada() -> void:
	var arco := jogador.arco
	if arco == null or not arco.puxando:
		return
	var c := (size / 2.0).round()
	var r := Rect2(c + Vector2(-70, 70), Vector2(140, 10))
	draw_rect(r.grow(2), Color(0, 0, 0, 0.55))
	draw_rect(r, Color(0.12, 0.1, 0.09, 0.85))
	var doce := Rect2(r.position + Vector2(r.size.x * Arco.DOCE.x, 0), Vector2(r.size.x * (Arco.DOCE.y - Arco.DOCE.x), r.size.y))
	draw_rect(doce, Color(Estilo.DESTAQUE, 0.35))
	var cheia := Rect2(r.position, Vector2(r.size.x * arco.puxada, r.size.y))
	var cor := Estilo.DESTAQUE if arco.no_doce() else Color(0.78, 0.74, 0.66)
	draw_rect(cheia, cor)
	draw_rect(Rect2(cheia.position, Vector2(cheia.size.x, 3)), Color(1, 1, 1, 0.25))
	draw_rect(doce, Estilo.DESTAQUE, false, 1.0)
	var n := str(roundi(arco.puxada * 100.0))
	Estilo.texto(self, Vector2(r.end.x + 8, r.end.y), n, 13, cor)


func _desenhar_status() -> void:
	Estilo.moldura(self, STATUS)
	var dentro := STATUS.grow(-12)
	Estilo.barra(self, Rect2(dentro.position, Vector2(dentro.size.x, 18)), jogador.vida / jogador.vida_max, Estilo.VIDA, Estilo.VIDA_LUZ)
	Estilo.barra(self, Rect2(dentro.position + Vector2(0, 22), Vector2(dentro.size.x, 8)), jogador.folego / jogador.folego_max, Estilo.FOLEGO, Estilo.FOLEGO_LUZ)
	# fome: barra cor de trigo; pisca quando vazia (a vida está caindo)
	var cor_fome := Estilo.FOME
	if jogador.fome <= 0.0:
		cor_fome = Estilo.FOME.lerp(Estilo.VIDA_LUZ, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01))
	Estilo.barra(self, Rect2(dentro.position + Vector2(0, 34), Vector2(dentro.size.x, 8)), jogador.fome / Jogador.FOME_MAX, cor_fome, Estilo.FOME_LUZ)
	# experiência: barrinha fina embaixo; o nível num losango ao lado
	var parte := jogador.experiencia / Jogador.experiencia_do_nivel(jogador.nivel)
	Estilo.barra(self, Rect2(dentro.position + Vector2(0, 45), Vector2(dentro.size.x, 5)), parte, Estilo.NIVEL, Estilo.NIVEL_LUZ)
	var meio := Vector2(STATUS.end.x + 26, STATUS.get_center().y)
	var brilho := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006) if jogador.pontos > 0 else 0.0
	Estilo.losango(self, meio, 22, Estilo.FUNDO, Estilo.BORDA.lerp(Estilo.FURIA_LUZ, brilho))
	var n := str(jogador.nivel)
	Estilo.texto(self, meio + Vector2(-Estilo.largura(n, 20) / 2.0, 7), n, 20, Estilo.TEXTO)


## Preso na teia: fios brancos nos cantos da tela e o aviso com os segundos.
func _desenhar_teia() -> void:
	if jogador.preso <= 0.0:
		return
	var a := clampf(jogador.preso, 0.0, 1.0)
	var cor := Color(0.94, 0.93, 0.9, 0.55 * a)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7
	for canto in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var dentro: Vector2 = (size / 2.0 - canto).normalized()
		for k in 9:
			var ang := rnd.randf_range(-0.7, 0.7)
			var ponta: Vector2 = canto + dentro.rotated(ang) * rnd.randf_range(140.0, 300.0)
			draw_line(canto, ponta, cor, 2.0)
		for anel in [70.0, 140.0, 210.0]:
			var pts := PackedVector2Array()
			for k in 7:
				pts.append(canto + dentro.rotated(-0.75 + k * 0.25) * anel)
			draw_polyline(pts, cor, 1.5)
	var t := "Preso na teia! %d" % ceili(jogador.preso)
	Estilo.texto(self, Vector2((size.x - Estilo.largura(t, 24)) / 2.0, size.y * 0.32), t, 24, Color(0.95, 0.94, 0.9, a))


## A fúria: barra dourada comprida em cima, no meio. Cheia, ela pulsa.
func _desenhar_furia() -> void:
	var r := Rect2(Vector2((size.x - FURIA_LARGURA) / 2.0, 16), Vector2(FURIA_LARGURA, 14))
	var parte := jogador.furia / Jogador.FURIA_MAX
	var luz := Estilo.FURIA_LUZ
	if parte >= 0.999:
		luz = luz.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01))
	draw_rect(r.grow(3), Estilo.BORDA_ESCURA)
	draw_rect(r.grow(2), Estilo.BORDA, false, 2.0)
	Estilo.barra(self, r, parte, Estilo.FURIA, luz)
	# pontinhas de ouro nas duas beiradas
	for x in [r.position.x - 9.0, r.end.x + 9.0]:
		Estilo.losango(self, Vector2(x, r.get_center().y), 7, Estilo.FURIA, Estilo.BORDA, 2.0)
	if _aviso_de_nivel > 0.0:
		var t := "Nível %d!" % jogador.nivel
		var a := clampf(_aviso_de_nivel, 0.0, 1.0)
		Estilo.texto(self, Vector2((size.x - Estilo.largura(t, 30)) / 2.0, 72), t, 30, Color(Estilo.FURIA_LUZ, a))
		var d := "T: árvore de habilidades"
		Estilo.texto(self, Vector2((size.x - Estilo.largura(d, 16)) / 2.0, 96), d, 16, Color(Estilo.TEXTO, a))


func _desenhar_minimapa() -> void:
	var c := _centro_do_minimapa()
	_por_cima.draw_arc(c, RAIO_MINIMAPA + 4.0, 0.0, TAU, 64, Estilo.BORDA_ESCURA, 9.0)
	_por_cima.draw_arc(c, RAIO_MINIMAPA + 4.0, 0.0, TAU, 64, Estilo.BORDA, 5.0)
	_por_cima.draw_arc(c, RAIO_MINIMAPA + 6.0, PI * 1.1, PI * 1.9, 24, Estilo.BORDA_CLARA, 1.0)
	for k in 4:  # rebites nos quatro pontos
		var p := c + Vector2.from_angle(k * PI / 2.0) * (RAIO_MINIMAPA + 4.0)
		_por_cima.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Estilo.REBITE)
		_por_cima.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Estilo.BORDA_ESCURA, false, 1.0)
	Estilo.texto(_por_cima, c + Vector2(-5, -RAIO_MINIMAPA + 14), "N", 14, Estilo.TEXTO)
	# seta do jogador
	var r := jogador.rumo()
	var frente := Vector2(sin(r), -cos(r))
	var lado := Vector2(-frente.y, frente.x)
	var pontos := PackedVector2Array([c + frente * 10.0, c - frente * 7.0 + lado * 7.0, c - frente * 3.0, c - frente * 7.0 - lado * 7.0])
	_por_cima.draw_colored_polygon(pontos, Estilo.DESTAQUE)
	_por_cima.draw_polyline(pontos + PackedVector2Array([pontos[0]]), Estilo.BORDA_ESCURA, 1.5)
	# árvores e bichos por cima de tudo (o bicho perto não some atrás da seta)
	_desenhar_pontos(c)


## Árvores (pontinhos verde-escuros) e bichos no minimapa: os que atacam em
## vermelho e os mansos em verde.
func _desenhar_pontos(c: Vector2) -> void:
	var eu := jogador.global_position
	var base := Planeta.base_local(eu.normalized())
	var escala := RAIO_MINIMAPA * 2.0 / ALCANCE_MINIMAPA
	var raio := ALCANCE_MINIMAPA / 2.0
	for arvore in jogador.planeta.arvores_em_volta(eu, raio):
		var d := arvore - eu
		var p := c + Vector2(d.dot(base.x), d.dot(base.z)) * escala
		if p.distance_to(c) < RAIO_MINIMAPA - 3.0:
			_por_cima.draw_circle(p, 3.6, Color("0e140e"))
			_por_cima.draw_circle(p, 2.6, Color("34472d"))
	if jogador.fauna == null:
		return
	for ser in jogador.fauna.seres:
		if not is_instance_valid(ser) or not ser.vivo:
			continue
		var d := ser.global_position - eu
		var p := c + Vector2(d.dot(base.x), d.dot(base.z)) * escala
		if p.distance_to(c) > RAIO_MINIMAPA - 4.0:
			continue
		var cor := Color("e0322a") if ser.agressivo else Color("4fd35a")
		_por_cima.draw_circle(p, 4.0, Color.BLACK)
		_por_cima.draw_circle(p, 3.0, cor)


## A barra de itens (também usada pelo inventário aberto, no mesmo lugar).
## `sob_indice` é o espaço sob o mouse (-1 para nenhum).
func desenhar_barra(c: CanvasItem, sob_indice := -1) -> void:
	var m := _moldura_da_barra()
	Estilo.moldura(c, m)
	for i in Inventario.NA_BARRA:
		var r := retangulo_do_espaco(i)
		Estilo.espaco(c, r, i == sob_indice)
		Estilo.pilha(c, jogador.inventario.em(i), r)
		Estilo.texto(c, r.position + Vector2(4, 15), str((i + 1) % 10), 13, Estilo.TEXTO_APAGADO)
	# marcas das mãos: dourada com E (esquerda) e azul com D (direita); no
	# mesmo espaço, a azul fica por dentro da dourada
	var e := retangulo_do_espaco(jogador.espaco)
	var d := retangulo_do_espaco(jogador.espaco_direito)
	c.draw_rect(e.grow(2), Estilo.MAO_ESQUERDA, false, 3.0)
	c.draw_rect(d.grow(-2 if jogador.espaco == jogador.espaco_direito else 2), Estilo.MAO_DIREITA, false, 3.0)
	_letra(c, Vector2(e.position.x, e.position.y - 6), "E", Estilo.MAO_ESQUERDA)
	_letra(c, Vector2(d.end.x - 11, d.position.y - 6), "D", Estilo.MAO_DIREITA)


## Os dois losangos das habilidades ativas (Q e R), à esquerda da barra.
## Recarregando, o losango escurece de baixo para cima e mostra os segundos.
func _desenhar_atalhos() -> void:
	var m := _moldura_da_barra()
	for k in 2:
		var meio := Vector2(m.position.x - 44.0 - (1 - k) * 66.0, m.get_center().y)
		var id: String = jogador.atalhos[k]
		var recarga := float(jogador.recargas.get(id, 0.0)) if not id.is_empty() else 0.0
		var pronta := not id.is_empty() and recarga <= 0.0
		Estilo.losango(self, meio, 30, Estilo.FUNDO, Estilo.FURIA_LUZ if pronta else Estilo.BORDA, 3.0)
		if not id.is_empty():
			Habilidades.desenhar_icone(self, id, meio, 1.3, Estilo.FURIA_LUZ if pronta else Estilo.TEXTO_APAGADO, Estilo.FUNDO)
			if recarga > 0.0:
				var total := float(Habilidades.ARVORE[id].get("recarga", 1.0))
				# a parte que falta recarregar, como uma sombra que desce
				_sombra_do_losango(meio, 27.0, 1.0 - recarga / total)
				var seg := str(ceili(recarga))
				Estilo.texto(self, meio + Vector2(-Estilo.largura(seg, 18) / 2.0, 7), seg, 18, Estilo.TEXTO)
		var tecla := "Q" if k == 0 else "R"
		Estilo.texto(self, meio + Vector2(-Estilo.largura(tecla, 15) / 2.0, -36), tecla, 15, Estilo.FURIA_LUZ if pronta else Estilo.TEXTO_APAGADO)


## Escurece o losango de cima até a altura que já recarregou (`feito`, 0 a 1:
## a parte de baixo, já recarregada, fica clara).
func _sombra_do_losango(meio: Vector2, raio: float, feito: float) -> void:
	var linha := meio.y + raio - feito * raio * 2.0  # acima disto: escuro
	var pts := PackedVector2Array()
	var cantos := [meio + Vector2(0, -raio), meio + Vector2(raio, 0), meio + Vector2(0, raio), meio + Vector2(-raio, 0)]
	for i in 4:
		var a: Vector2 = cantos[i]
		var b: Vector2 = cantos[(i + 1) % 4]
		if a.y <= linha:
			pts.append(a)
		if (a.y - linha) * (b.y - linha) < 0.0:
			pts.append(a.lerp(b, (linha - a.y) / (b.y - a.y)))
	if pts.size() >= 3:
		draw_colored_polygon(pts, Color(0, 0, 0, 0.65))


func _letra(c: CanvasItem, pos: Vector2, s: String, cor: Color) -> void:
	c.draw_string_outline(ThemeDB.fallback_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
	c.draw_string(ThemeDB.fallback_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cor)
