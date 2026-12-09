class_name DepuradorDeAtmosfera
extends Control
## Ferramenta de depuração da atmosfera: muda a hora na hora, para comparar
## como o mesmo lugar fica em cada período. Só existe no modo dev.
##
## F1 manhã · F2 dia · F3 entardecer · F4 noite
## [ e ]  voltam e avançam meia hora
## P      para ou solta o relógio
## T      (segurar) acelera o tempo
## F9     abre o painel com o controle deslizante da hora
## (o painel do planeta fica em F10)

const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const ATALHOS := {KEY_F1: 6.5, KEY_F2: 12.0, KEY_F3: 17.5, KEY_F4: 0.0}

var ceu: Ceu
var aberto := false

var _painel: PanelContainer
var _texto: Label
var _deslizante: HSlider
var _parar: CheckButton
var _aviso := 0.0


func preparar(o_ceu: Ceu) -> void:
	ceu = o_ceu
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_texto = Label.new()
	_texto.add_theme_font_override("font", FONTE)
	_texto.add_theme_font_size_override("font_size", 22)
	_texto.add_theme_color_override("font_color", Color("f3e3bd"))
	_texto.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_texto.position = Vector2(14, 10)
	_texto.visible = false
	add_child(_texto)
	var selo := Label.new()
	selo.text = "MODO DEV"
	selo.add_theme_font_override("font", FONTE)
	selo.add_theme_font_size_override("font_size", 14)
	selo.add_theme_color_override("font_color", Color("ffd76a"))
	selo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	selo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 8)
	add_child(selo)

	_painel = PanelContainer.new()
	_painel.position = Vector2(14, 44)
	_painel.visible = false
	add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	_painel.add_child(coluna)
	_deslizante = HSlider.new()
	_deslizante.min_value = 0.0
	_deslizante.max_value = 24.0
	_deslizante.step = 0.05
	_deslizante.custom_minimum_size = Vector2(360, 24)
	_deslizante.value_changed.connect(_ao_arrastar)
	coluna.add_child(_deslizante)
	var linha := HBoxContainer.new()
	coluna.add_child(linha)
	for periodo in [["Manhã", 6.5], ["Dia", 12.0], ["Entardecer", 17.5], ["Noite", 0.0]]:
		var botao := Button.new()
		botao.text = periodo[0]
		botao.focus_mode = Control.FOCUS_NONE
		botao.pressed.connect(_pular.bind(periodo[1]))
		linha.add_child(botao)
	# o tempo (clima): forçar aqui, chamar furacão e tsunami
	var tempo := HBoxContainer.new()
	coluna.add_child(tempo)
	for coisa in [["Natural", -1.0], ["Chuva", 0.6], ["Tempestade", 1.0], ["Neve", 0.7], ["Furacão", -2.0], ["Tsunami", -3.0], ["Arco-íris", -4.0]]:
		var b := Button.new()
		b.text = coisa[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_tempo.bind(coisa[0], coisa[1]))
		tempo.add_child(b)
	_parar = CheckButton.new()
	_parar.text = "Relógio parado"
	_parar.focus_mode = Control.FOCUS_NONE
	_parar.toggled.connect(func(ligado: bool) -> void: ceu.parado = ligado)
	coluna.add_child(_parar)
	var ajuda := Label.new()
	ajuda.text = "F1 a F4: períodos   [ ]: meia hora   P: parar   Y: acelerar   F9: fechar"
	ajuda.add_theme_font_size_override("font_size", 12)
	coluna.add_child(ajuda)


func _process(delta: float) -> void:
	ceu.acelerado = Input.is_physical_key_pressed(KEY_Y)
	_aviso = maxf(_aviso - delta, 0.0)
	_texto.visible = aberto or _aviso > 0.0
	if _texto.visible:
		_texto.text = "%s  %s%s" % [ceu.hora_em_texto(), ceu.atual.nome, "  (parado)" if ceu.parado else ""]
	if aberto:
		_deslizante.set_value_no_signal(ceu.hora)
		_parar.set_pressed_no_signal(ceu.parado)


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento.pressed or evento.echo:
		return
	var tecla: Key = evento.physical_keycode
	if ATALHOS.has(tecla):
		_pular(ATALHOS[tecla])
	elif tecla == KEY_BRACKETLEFT:
		_pular(ceu.hora - 0.5)
	elif tecla == KEY_BRACKETRIGHT:
		_pular(ceu.hora + 0.5)
	elif tecla == KEY_P:
		ceu.parado = not ceu.parado
		_aviso = 2.5
	elif tecla == KEY_F9:
		aberto = not aberto
		_painel.visible = aberto


func _tempo(nome: String, valor: float) -> void:
	var clima := ceu.clima
	if clima == null:
		return
	match nome:
		"Furacão":
			clima.chamar_furacao()
		"Tsunami":
			if clima.chamar_tsunami() == null:
				_texto.text = "Sem mar perto para o tsunami"
				_aviso = 2.5
		"Arco-íris":
			clima.forcar(-1.0)
			clima.set("_choveu", 1.0)
		"Neve":
			clima.forcar(valor, true)
		_:
			clima.forcar(valor)


func _pular(hora: float) -> void:
	ceu.ir_para(hora)
	_aviso = 2.5


func _ao_arrastar(valor: float) -> void:
	ceu.ir_para(valor)
