extends Control
## Menu inicial: paisagem ao fundo e a placa com os botões.
## As peças vêm de arte/menu/ e o texto é escrito pelo jogo.

const PASTA := "res://arte/menu/"
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const COR_TEXTO := Color("f3e3bd")
const COR_APAGADO := Color("8d8271")
const ESCALA_PLACA := 1.2
const TAMANHO_BOTAO := Vector2(343, 76)

var _botoes: VBoxContainer
var _opcoes: VBoxContainer
var _novo_mundo: VBoxContainer
var _mundos: VBoxContainer
var _semente: LineEdit
var _nome: LineEdit
var _atualizador := Atualizador.new()
var _botao_atualizar: TextureButton


func _ready() -> void:
	Sons.musica.no_menu = true
	tree_exiting.connect(func() -> void: Sons.musica.no_menu = false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var fundo := TextureRect.new()
	fundo.name = "Fundo"
	fundo.texture = load(PASTA + "fundo.png")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var textura_placa: Texture2D = load(PASTA + "placa.png")
	var placa := TextureRect.new()
	placa.name = "Placa"
	placa.texture = textura_placa
	placa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	placa.custom_minimum_size = textura_placa.get_size() * ESCALA_PLACA
	centro.add_child(placa)

	_botoes = _coluna(placa)
	_botao(_botoes, "Novo Mundo", "icone_novo_mundo", _mostrar.bind("novo")).grab_focus()
	_botao(_botoes, "Carregar Mundo", "icone_carregar", _mostrar.bind("mundos") if Salvamento.algum() else Callable())
	_botao(_botoes, "Opções", "icone_opcoes", _mostrar.bind("opcoes"))
	_botao_atualizar = _botao(_botoes, "Atualizar", "icone_atualizar", _atualizador.atualizar)
	_botao(_botoes, "Sair", "icone_sair", get_tree().quit)

	_opcoes = _coluna(placa)
	_opcoes.visible = false
	_botao(_opcoes, _texto_tela_cheia(), "icone_opcoes", _alternar_tela_cheia)
	for par in [["Música", "Musica"], ["Efeitos", "Efeitos"], ["Ambiente", "Ambiente"], ["Interface", "Interface"]]:
		_volume(par[0], par[1])
	_botao(_opcoes, "Voltar", "icone_sair", _mostrar.bind("inicio"))

	# antes de entrar no mundo: começar, ou ligar o modo dev primeiro
	_novo_mundo = _coluna(placa)
	_novo_mundo.visible = false
	_botao(_novo_mundo, "Começar", "icone_novo_mundo", _comecar)
	_nome = _campo(_novo_mundo, "Nome", Salvamento.nome_livre(), "nome do mundo")
	_criar_campo_da_semente()
	_botao(_novo_mundo, _texto_modo_dev(), "icone_opcoes", _alternar_modo_dev)
	_botao(_novo_mundo, "Voltar", "icone_sair", _mostrar.bind("inicio"))

	# os mundos salvos (os 5 jogados por último)
	_mundos = _coluna(placa)
	_mundos.visible = false
	for m: Dictionary in Salvamento.lista().slice(0, 5):
		var nome: String = m["nome"]
		var b := _botao(_mundos, "%s  ·  dia %d" % [nome, int(m["dias"]) + 1], "icone_carregar", _carregar.bind(nome))
		(b.get_node("Texto") as Label).add_theme_font_size_override("font_size", 22)
	_botao(_mundos, "Voltar", "icone_sair", _mostrar.bind("inicio"))

	add_child(_atualizador)
	_atualizador.estado.connect(_ao_mudar_estado)
	_atualizador.terminou.connect(_ao_terminar_atualizacao)
	# "NewBegins.x86_64 -- --atualizar" atualiza direto, sem clicar
	if "--atualizar" in OS.get_cmdline_user_args():
		_atualizador.atualizar()

	var versao := Label.new()
	versao.text = Atualizador.versao_com_pilar()
	versao.add_theme_font_override("font", FONTE)
	versao.add_theme_font_size_override("font_size", 20)
	versao.add_theme_color_override("font_color", COR_TEXTO)
	versao.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	versao.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	add_child(versao)


## Coluna de botões posta sobre a área de pedra da placa.
func _coluna(placa: Control) -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	coluna.position = Vector2(345 - TAMANHO_BOTAO.x / 2.0, 128)
	placa.add_child(coluna)
	return coluna


func _botao(coluna: VBoxContainer, texto: String, icone: String, acao: Callable) -> TextureButton:
	var botao := TextureButton.new()
	botao.texture_normal = load(PASTA + "botao.png")
	botao.texture_hover = load(PASTA + "botao_selecionado.png")
	botao.texture_focused = load(PASTA + "botao_selecionado.png")
	botao.ignore_texture_size = true
	botao.stretch_mode = TextureButton.STRETCH_SCALE
	botao.custom_minimum_size = TAMANHO_BOTAO
	coluna.add_child(botao)

	var figura := TextureRect.new()
	figura.texture = load(PASTA + icone + ".png")
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.position = Vector2(34, 15)
	figura.size = Vector2(46, 46)
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(figura)

	var rotulo := Label.new()
	rotulo.name = "Texto"
	rotulo.text = texto
	rotulo.add_theme_font_override("font", FONTE)
	rotulo.add_theme_font_size_override("font_size", 30)
	rotulo.add_theme_color_override("font_color", COR_TEXTO)
	rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	rotulo.add_theme_constant_override("shadow_offset_y", 2)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.position = Vector2(84, 0)
	rotulo.size = Vector2(TAMANHO_BOTAO.x - 110, TAMANHO_BOTAO.y - 4)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(rotulo)

	if acao.is_valid():
		botao.pressed.connect(func() -> void: Sons.tocar("ui_clique"))
		botao.mouse_entered.connect(func() -> void: Sons.tocar("ui_passar", null, -6.0, 0.05))
		botao.pressed.connect(acao)
	else:
		# ainda não funciona: fica apagado e sem clique
		botao.disabled = true
		botao.focus_mode = Control.FOCUS_NONE
		botao.texture_hover = null
		rotulo.add_theme_color_override("font_color", COR_APAGADO)
		figura.modulate = Color(0.55, 0.55, 0.55)
	return botao


func _ao_mudar_estado(texto: String) -> void:
	print("Atualizador: ", texto)
	(_botao_atualizar.get_node("Texto") as Label).text = texto


func _ao_terminar_atualizacao(atualizou: bool) -> void:
	if atualizou:
		return
	if "--atualizar" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	await get_tree().create_timer(3.0).timeout
	(_botao_atualizar.get_node("Texto") as Label).text = "Atualizar"


func _comecar() -> void:
	Sessao.carregar = false
	Sessao.definir_semente(_semente.text)
	var nome := _nome.text.strip_edges()
	if nome.is_empty() or Salvamento.existe(nome):
		nome = Salvamento.nome_livre() if nome.is_empty() else Salvamento.nome_livre(nome)
	Sessao.mundo = nome
	get_tree().change_scene_to_file("res://cenas/jogo.tscn")


func _carregar(nome: String) -> void:
	Sessao.carregar = true
	Sessao.mundo = nome
	get_tree().change_scene_to_file("res://cenas/jogo.tscn")


## Campo para digitar a semente do mundo, com a mesma cara de um botão.
## Vazio = o jogo sorteia.
## Uma barra de volume (na placa de um botão): nome à esquerda, barra à direita.
func _volume(texto: String, barramento: String) -> void:
	var fundo := TextureRect.new()
	fundo.texture = load(PASTA + "botao.png")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.custom_minimum_size = TAMANHO_BOTAO * Vector2(1.0, 0.72)
	_opcoes.add_child(fundo)
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_override("font", FONTE)
	rotulo.add_theme_font_size_override("font_size", 20)
	rotulo.add_theme_color_override("font_color", COR_TEXTO)
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.position = Vector2(34, 0)
	rotulo.size = Vector2(120, fundo.custom_minimum_size.y)
	fundo.add_child(rotulo)
	var barra := HSlider.new()
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.step = 0.05
	barra.value = float(Sons.volumes.get(barramento, 0.8))
	barra.focus_mode = Control.FOCUS_NONE
	barra.position = Vector2(160, fundo.custom_minimum_size.y * 0.5 - 12)
	barra.size = Vector2(TAMANHO_BOTAO.x - 200, 24)
	barra.value_changed.connect(func(v: float) -> void:
		Sons.por_volume(barramento, v)
		Sons.tocar("ui_passar" if barramento != "Musica" else "ui_clique", null, -4.0, 0.0))
	fundo.add_child(barra)


func _criar_campo_da_semente() -> void:
	var fundo := TextureRect.new()
	fundo.texture = load(PASTA + "botao.png")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.custom_minimum_size = TAMANHO_BOTAO
	_novo_mundo.add_child(fundo)
	_semente = LineEdit.new()
	_semente.placeholder_text = "vazio = sorteio"
	_semente.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_semente.flat = true
	_semente.max_length = 18
	_semente.add_theme_font_override("font", FONTE)
	_semente.add_theme_font_size_override("font_size", 22)
	_semente.add_theme_color_override("font_color", COR_TEXTO)
	_semente.add_theme_color_override("font_placeholder_color", COR_APAGADO)
	_semente.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_semente.position = Vector2(128, 14)
	_semente.size = Vector2(TAMANHO_BOTAO.x - 160, TAMANHO_BOTAO.y - 30)
	var rotulo := Label.new()
	rotulo.text = "Semente"
	rotulo.add_theme_font_override("font", FONTE)
	rotulo.add_theme_font_size_override("font_size", 22)
	rotulo.add_theme_color_override("font_color", COR_TEXTO)
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.position = Vector2(38, 0)
	rotulo.size = Vector2(90, TAMANHO_BOTAO.y - 4)
	fundo.add_child(rotulo)
	_semente.text_submitted.connect(func(_texto: String) -> void: _comecar())
	fundo.add_child(_semente)


## Campo de texto com a cara de um botão (rótulo à esquerda).
func _campo(coluna: VBoxContainer, titulo: String, valor: String, vazio: String) -> LineEdit:
	var fundo := TextureRect.new()
	fundo.texture = load(PASTA + "botao.png")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.custom_minimum_size = TAMANHO_BOTAO
	coluna.add_child(fundo)
	var campo := LineEdit.new()
	campo.text = valor
	campo.placeholder_text = vazio
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.flat = true
	campo.max_length = 24
	campo.add_theme_font_override("font", FONTE)
	campo.add_theme_font_size_override("font_size", 22)
	campo.add_theme_color_override("font_color", COR_TEXTO)
	campo.add_theme_color_override("font_placeholder_color", COR_APAGADO)
	campo.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	campo.position = Vector2(128, 14)
	campo.size = Vector2(TAMANHO_BOTAO.x - 160, TAMANHO_BOTAO.y - 30)
	var rotulo := Label.new()
	rotulo.text = titulo
	rotulo.add_theme_font_override("font", FONTE)
	rotulo.add_theme_font_size_override("font_size", 22)
	rotulo.add_theme_color_override("font_color", COR_TEXTO)
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.position = Vector2(38, 0)
	rotulo.size = Vector2(90, TAMANHO_BOTAO.y - 4)
	fundo.add_child(rotulo)
	fundo.add_child(campo)
	return campo


## Troca a coluna de botões que aparece na placa: "inicio", "opcoes", "novo" ou "mundos".
func _mostrar(qual: String) -> void:
	var colunas := {"inicio": _botoes, "opcoes": _opcoes, "novo": _novo_mundo, "mundos": _mundos}
	for nome in colunas:
		colunas[nome].visible = nome == qual
	(colunas[qual].get_child(0) as Control).grab_focus()


func _alternar_modo_dev() -> void:
	Sessao.modo_dev = not Sessao.modo_dev
	(_novo_mundo.get_child(3).get_node("Texto") as Label).text = _texto_modo_dev()


func _texto_modo_dev() -> String:
	return "Modo dev: sim" if Sessao.modo_dev else "Modo dev: não"


func _alternar_tela_cheia() -> void:
	var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)
	(_opcoes.get_child(0).get_node("Texto") as Label).text = _texto_tela_cheia()


func _texto_tela_cheia() -> String:
	var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	return "Tela cheia: sim" if cheia else "Tela cheia: não"
