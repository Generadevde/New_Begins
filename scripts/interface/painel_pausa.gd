class_name PainelPausa
extends Control
## A tela do Esc: o jogo para e aparecem Continuar, Salvar, Carregar, Opções
## e Sair (para o menu, salvando antes). Carregar mostra os mundos salvos
## (clique abre; o x do lado apaga, com confirmação). Opções: volumes e tela
## cheia.

signal continuar
signal salvar
signal carregar(nome: String)
signal sair
signal resolucao_mudou

const LARGURA := 420.0
const ALTO_BOTAO := 52.0
const VAO := 10.0

var aberto := false
var mundo_atual := ""
var _tela := "inicio"  ## "inicio", "carregar" ou "opcoes"
var _mouse := Vector2.ZERO
var _aviso := ""
var _aviso_tempo := 0.0
var _mundos: Array = []
var _apagar := ""  ## mundo esperando a confirmação de apagar
var _arrastando := ""  ## barra de volume sendo arrastada


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func abrir() -> void:
	aberto = true
	visible = true
	_tela = "inicio"
	_apagar = ""
	mouse_filter = Control.MOUSE_FILTER_STOP
	Sons.tocar("ui_abrir")
	queue_redraw()


func fechar() -> void:
	aberto = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Sons.tocar("ui_fechar")


func avisar(texto: String) -> void:
	_aviso = texto
	_aviso_tempo = 2.5


# --- botões de cada tela -----------------------------------------------------

## [rótulo, ação, ligado] de cada botão da tela de agora.
func _botoes() -> Array:
	match _tela:
		"carregar":
			var lista := []
			for m: Dictionary in _mundos.slice(0, 7):
				var nome: String = m["nome"]
				var atual := nome == mundo_atual
				lista.append(["%s  ·  dia %d%s" % [nome, int(m["dias"]) + 1, "  (este)" if atual else ""], "abrir:" + nome, not atual])
			lista.append(["Voltar", "voltar", true])
			return lista
		"opcoes":
			var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			return [["Tela cheia: " + ("sim" if cheia else "não"), "tela_cheia", true],
				["Resolução: " + ("leve (PC fraco)" if Sessao.resolucao_leve() else "cheia"), "resolucao", true], ["Voltar", "voltar", true]]
		_:
			return [["Continuar", "continuar", true], ["Salvar", "salvar", true], ["Carregar", "carregar", true],
				["Opções", "opcoes", true], ["Sair para o menu", "sair", true]]


const VOLUMES := [["Música", "Musica"], ["Efeitos", "Efeitos"], ["Ambiente", "Ambiente"], ["Interface", "Interface"]]


func _painel() -> Rect2:
	var n := _botoes().size()
	var alto := 96.0 + n * (ALTO_BOTAO + VAO) + 24.0
	if _tela == "opcoes":
		alto += VOLUMES.size() * 46.0 + 10.0
	return Rect2((size - Vector2(LARGURA, alto)) / 2.0, Vector2(LARGURA, alto))


func _rect_do_botao(k: int) -> Rect2:
	var p := _painel()
	var y := p.position.y + 86.0 + k * (ALTO_BOTAO + VAO)
	if _tela == "opcoes" and k > 0:
		y += VOLUMES.size() * 46.0 + 10.0
	return Rect2(Vector2(p.position.x + 30.0, y), Vector2(LARGURA - 60.0, ALTO_BOTAO))


func _rect_apagar(k: int) -> Rect2:
	var r := _rect_do_botao(k)
	return Rect2(Vector2(r.end.x - 40.0, r.position.y + 10.0), Vector2(32, 32))


func _barra(k: int) -> Rect2:
	var r := _rect_do_botao(0)
	return Rect2(Vector2(r.position.x + 120.0, r.end.y + 22.0 + k * 46.0), Vector2(r.size.x - 130.0, 14))


# --- entrada -----------------------------------------------------------------

func _gui_input(evento: InputEvent) -> void:
	if not aberto:
		return
	if evento is InputEventMouseMotion:
		_mouse = evento.position
		if not _arrastando.is_empty():
			_mexer_volume(evento.position)
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if not evento.pressed:
			_arrastando = ""
		else:
			_clique(evento.position)
	accept_event()


func _unhandled_key_input(evento: InputEvent) -> void:
	if aberto and evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_ESCAPE:
		if _tela != "inicio":
			_tela = "inicio"
		else:
			continuar.emit()
		get_viewport().set_input_as_handled()


func _clique(ponto: Vector2) -> void:
	if _tela == "opcoes":
		for k in VOLUMES.size():
			if _barra(k).grow(8).has_point(ponto):
				_arrastando = VOLUMES[k][1]
				_mexer_volume(ponto)
				return
	var botoes := _botoes()
	for k in botoes.size():
		var b: Array = botoes[k]
		if _tela == "carregar" and String(b[1]).begins_with("abrir:") and _rect_apagar(k).has_point(ponto):
			var nome := String(b[1]).substr(6)
			if _apagar == nome:
				Salvamento.apagar(nome)
				_mundos = Salvamento.lista()
				_apagar = ""
				avisar("Mundo \"%s\" apagado" % nome)
			else:
				_apagar = nome
				avisar("Clique no x de novo para apagar \"%s\"" % nome)
			Sons.tocar("ui_clique")
			return
		if not _rect_do_botao(k).has_point(ponto) or not b[2]:
			continue
		Sons.tocar("ui_clique")
		_apagar = ""
		var acao: String = b[1]
		match acao:
			"continuar":
				continuar.emit()
			"salvar":
				salvar.emit()
			"carregar":
				_mundos = Salvamento.lista()
				_tela = "carregar"
			"opcoes":
				_tela = "opcoes"
			"sair":
				sair.emit()
			"voltar":
				_tela = "inicio"
			"resolucao":
				Sessao.por_resolucao_leve(not Sessao.resolucao_leve())
				resolucao_mudou.emit()
			"tela_cheia":
				var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)
			_:
				if acao.begins_with("abrir:"):
					carregar.emit(acao.substr(6))
		return


func _mexer_volume(ponto: Vector2) -> void:
	for k in VOLUMES.size():
		if VOLUMES[k][1] == _arrastando:
			var r := _barra(k)
			Sons.por_volume(_arrastando, clampf((ponto.x - r.position.x) / r.size.x, 0.0, 1.0))


func _process(delta: float) -> void:
	_aviso_tempo = maxf(_aviso_tempo - delta, 0.0)
	if aberto or _aviso_tempo > 0.0:
		queue_redraw()


# --- desenho -----------------------------------------------------------------

func _draw() -> void:
	if not aberto:
		if _aviso_tempo > 0.0:
			_desenhar_aviso()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.7))
	var p := _painel()
	Estilo.moldura(self, p, 0.97)
	var titulo := {"inicio": "Pausa", "carregar": "Carregar mundo", "opcoes": "Opções"}[_tela] as String
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(titulo, 30) / 2.0, p.position.y + 46), titulo, 30)
	if _tela == "inicio" and not mundo_atual.is_empty():
		var sub := "Mundo: " + mundo_atual
		Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(sub, 14) / 2.0, p.position.y + 70), sub, 14, Estilo.TEXTO_APAGADO)
	var botoes := _botoes()
	for k in botoes.size():
		var b: Array = botoes[k]
		var r := _rect_do_botao(k)
		var sob: bool = r.has_point(_mouse) and b[2]
		Estilo.espaco(self, r, sob)
		if sob:
			draw_rect(r.grow(1), Estilo.DESTAQUE, false, 2.0)
		var tam := 20 if _tela != "carregar" else 17
		var cor := Estilo.TEXTO if b[2] else Estilo.TEXTO_APAGADO
		Estilo.texto(self, Vector2(r.get_center().x - Estilo.largura(b[0], tam) / 2.0, r.get_center().y + tam * 0.35), b[0], tam, Estilo.DESTAQUE if sob else cor)
		if _tela == "carregar" and String(b[1]).begins_with("abrir:"):
			var x := _rect_apagar(k)
			var confirma := _apagar == String(b[1]).substr(6)
			var cx := x.get_center()
			var cor_x := Color("c0443a") if (x.has_point(_mouse) or confirma) else Estilo.TEXTO_APAGADO
			draw_line(cx + Vector2(-6, -6), cx + Vector2(6, 6), cor_x, 2.5)
			draw_line(cx + Vector2(6, -6), cx + Vector2(-6, 6), cor_x, 2.5)
	if _tela == "carregar" and _mundos.is_empty():
		Estilo.texto(self, Vector2(p.position.x + 40, p.position.y + 80), "Nenhum mundo salvo.", 16, Estilo.TEXTO_APAGADO)
	if _tela == "opcoes":
		for k in VOLUMES.size():
			var r := _barra(k)
			Estilo.texto(self, Vector2(_rect_do_botao(0).position.x, r.end.y), VOLUMES[k][0], 17)
			var v := float(Sons.volumes.get(VOLUMES[k][1], 0.8))
			Estilo.barra(self, r.grow(3), v, Estilo.FURIA, Estilo.FURIA_LUZ)
	var dica := "Esc volta ao jogo" if _tela == "inicio" else "Esc volta"
	Estilo.texto(self, Vector2(p.get_center().x - Estilo.largura(dica, 13) / 2.0, p.end.y - 10), dica, 13, Estilo.TEXTO_APAGADO)
	if _aviso_tempo > 0.0:
		_desenhar_aviso()


func _desenhar_aviso() -> void:
	var w := Estilo.largura(_aviso, 18) + 40.0
	var r := Rect2(Vector2((size.x - w) / 2.0, 90), Vector2(w, 40))
	var a := minf(_aviso_tempo, 1.0)
	Estilo.moldura(self, r, 0.9 * a)
	Estilo.texto(self, Vector2(r.position.x + 20, r.position.y + 27), _aviso, 18, Color(Estilo.DESTAQUE, a))
