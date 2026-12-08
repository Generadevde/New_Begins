class_name DepuradorDoPlaneta
extends Control
## Painel de depuração do planeta (modo dev, tecla F10).
## A tecla V liga e desliga a pressa: o jogador anda 25 vezes mais rápido,
## para cruzar o planeta e conferir as emendas sem levar horas.
## B faz nascer um porco e N um bando de esqueletos, 6 m à frente.
## Mostra a semente, onde o jogador está, os pedaços carregados por nível de
## detalhe, o tempo de geração, a memória e o desempenho, e os mapas do
## planeta inteiro: relevo, temperatura, umidade e biomas.

const LARGURA_DO_MAPA := 384
const TIPOS := ["relevo", "temperatura", "umidade", "biomas"]
const PRESSA := 25.0

var mundo: Node
var aberto := false

var _painel: PanelContainer
var _texto: Label
var _mapa: TextureRect
var _marca: ColorRect
var _mapas := {}
var _pedindo := ""
var _trava := Mutex.new()
var _chegou: Array = []
var _espera := 0.0
var _niveis: CheckButton


func preparar(o_mundo: Node) -> void:
	mundo = o_mundo
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel = PanelContainer.new()
	_painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_painel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_painel.position.x -= 12
	_painel.visible = false
	add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	_painel.add_child(coluna)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 13)
	coluna.add_child(_texto)
	var linha := HBoxContainer.new()
	coluna.add_child(linha)
	for tipo: String in TIPOS:
		var botao := Button.new()
		botao.text = tipo.capitalize()
		botao.focus_mode = Control.FOCUS_NONE
		botao.pressed.connect(_mostrar_mapa.bind(tipo))
		linha.add_child(botao)
	_mapa = TextureRect.new()
	_mapa.custom_minimum_size = Vector2(LARGURA_DO_MAPA, LARGURA_DO_MAPA / 2.0)
	_mapa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mapa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coluna.add_child(_mapa)
	_marca = ColorRect.new()
	_marca.color = Color("ff2a2a")
	_marca.size = Vector2(5, 5)
	_mapa.add_child(_marca)
	_niveis = CheckButton.new()
	_niveis.text = "Pintar pedaços pelo nível de detalhe"
	_niveis.focus_mode = Control.FOCUS_NONE
	_niveis.toggled.connect(func(ligado: bool) -> void: mundo.planeta.mostrar_niveis(ligado))
	coluna.add_child(_niveis)


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.pressed and not evento.echo and evento.physical_keycode in [KEY_J, KEY_N]:
		var jogador: Jogador = mundo.jogador
		var quantos := 1 if evento.physical_keycode == KEY_J else randi_range(2, 4)
		for i in quantos:
			var lado := jogador.frente.cross(jogador.cima()) * (i - quantos / 2.0) * 1.5
			var onde := (jogador.global_position + jogador.frente * 6.0 + lado).normalized()
			mundo.fauna.nascer(Porco if evento.physical_keycode == KEY_J else Esqueleto, onde)
	elif evento.pressed and not evento.echo and evento.physical_keycode == KEY_V:
		mundo.jogador.pressa = PRESSA if mundo.jogador.pressa <= 1.0 else 1.0
	elif evento.pressed and not evento.echo and evento.physical_keycode == KEY_F10:
		aberto = not aberto
		_painel.visible = aberto
		if aberto and _mapa.texture == null:
			_mostrar_mapa("biomas")


func _process(delta: float) -> void:
	_trava.lock()
	var chegou: Array = _chegou
	_chegou = []
	_trava.unlock()
	if not chegou.is_empty():
		_mapas[chegou[0]] = ImageTexture.create_from_image(chegou[1])
		if _pedindo == chegou[0]:
			_mapa.texture = _mapas[chegou[0]]
		_pedindo = ""
	if not aberto:
		return
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.5
	_texto.text = texto_de_estado()
	var direcao: Vector3 = mundo.jogador.cima()
	var longitude := atan2(direcao.z, direcao.x)
	var latitude := asin(clampf(direcao.y, -1.0, 1.0))
	_marca.position = Vector2((longitude + PI) / TAU, 0.5 - latitude / PI) * _mapa.size - _marca.size / 2.0


func _exit_tree() -> void:
	# espera o mapa que ainda estiver sendo desenhado fora da linha principal
	while not _pedindo.is_empty():
		_trava.lock()
		if not _chegou.is_empty():
			_pedindo = ""
		_trava.unlock()
		OS.delay_msec(1)


## O texto do painel. Fica separado para poder ser conferido em teste.
func texto_de_estado() -> String:
	var planeta: Planeta = mundo.planeta
	var gerador := planeta.gerador
	var jogador: Jogador = mundo.jogador
	var direcao := jogador.cima()
	var alt := gerador.altitude(direcao)
	var temp := gerador.temperatura(direcao, alt)
	var umid := gerador.umidade(direcao)
	var visiveis := 0
	var niveis := ""
	for i in planeta.por_nivel.size():
		visiveis += planeta.por_nivel[i]
		niveis += "  N%d: %d" % [i, planeta.por_nivel[i]]
	var linhas := [
		"Semente: %d   (gerador v%d, raio %d m)" % [gerador.semente, GeradorDoPlaneta.VERSAO, int(gerador.raio)],
		"Lugar: lat %.1f°  lon %.1f°  altitude %.1f m" % [rad_to_deg(asin(clampf(direcao.y, -1.0, 1.0))), rad_to_deg(atan2(direcao.z, direcao.x)), alt],
		"Bioma: %s   temperatura %.2f   umidade %.2f" % [GeradorDoPlaneta.NOMES[gerador.bioma(alt, temp, umid)], temp, umid],
		"Pedaços visíveis: %d" % visiveis,
		niveis.strip_edges(),
		"Na memória: %d   na fila: %d" % [planeta.pedacos_na_memoria, planeta.na_fila],
		"Geração: %.1f ms por pedaço (média)   %d malhas feitas" % [planeta.tempo_medio_ms, planeta.malhas_geradas],
		"FPS: %d   CPU: %.1f ms de processo, %.1f ms de física" % [Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0],
		"GPU: %d desenhos, %d mil triângulos, %.0f MB de vídeo" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0],
		"Memória: %.0f MB" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"Seres em volta: %d (lotação %d, perto %d m)   vida do jogador: %d" % [mundo.fauna.seres.size(), int(mundo.fauna.lotacao), int(mundo.fauna.raio_perto), jogador.vida],
		"V: pressa %s   B: porco   N: esqueletos   F10: fechar" % ("LIGADA" if jogador.pressa > 1.0 else "desligada"),
	]
	return "\n".join(linhas)


func _mostrar_mapa(tipo: String) -> void:
	if _mapas.has(tipo):
		_mapa.texture = _mapas[tipo]
	elif _pedindo.is_empty():
		_pedindo = tipo
		WorkerThreadPool.add_task(_desenhar_mapa.bind(tipo))


## Roda fora da linha principal.
func _desenhar_mapa(tipo: String) -> void:
	var imagem: Image = mundo.planeta.gerador.mapa(tipo, LARGURA_DO_MAPA)
	_trava.lock()
	_chegou = [tipo, imagem]
	_trava.unlock()
