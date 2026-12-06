extends Control
## Tela do jogo. O mundo 3D é desenhado numa tela pequena (metade da resolução)
## e ampliado sem borrar, o que dá o pixel grande em tudo e deixa o jogo leve.
## A interface fica por cima, em resolução cheia.

const MUNDO := preload("res://cenas/mundo.tscn")
const SHADER_ATMOSFERA := preload("res://shaders/atmosfera.gdshader")
const REDUCAO := 2  ## 1280x720 de janela = 640x360 de mundo

var _mundo: Node3D
var _hud: Hud
var _depurador: DepuradorDeAtmosfera
var _gradacao := ShaderMaterial.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var moldura := SubViewportContainer.new()
	moldura.name = "TelaDoMundo"
	moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	moldura.stretch = true
	moldura.stretch_shrink = REDUCAO
	moldura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a gradação de cor do período do dia vale para a imagem inteira do mundo
	_gradacao.shader = SHADER_ATMOSFERA
	moldura.material = _gradacao
	add_child(moldura)
	var tela := SubViewport.new()
	tela.name = "Tela"
	tela.handle_input_locally = false
	moldura.add_child(tela)
	_mundo = MUNDO.instantiate()
	tela.add_child(_mundo)
	_hud = Hud.new()
	_hud.name = "Hud"
	add_child(_hud)
	_hud.preparar(_mundo.jogador, _mundo.criar_mapa())
	# as ferramentas de depuração só existem no modo dev, escolhido no menu
	if Sessao.modo_dev:
		_depurador = DepuradorDeAtmosfera.new()
		_depurador.name = "DepuradorDeAtmosfera"
		add_child(_depurador)
		_depurador.preparar(_mundo.ceu)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	var atmosfera: PeriodoDoDia = _mundo.ceu.atual
	_gradacao.set_shader_parameter("tinta", atmosfera.tinta)
	_gradacao.set_shader_parameter("saturacao", atmosfera.saturacao)
	_gradacao.set_shader_parameter("contraste", atmosfera.contraste)
	_gradacao.set_shader_parameter("brilho", atmosfera.brilho)
	_hud.aplicar_atmosfera(atmosfera)


func _input(evento: InputEvent) -> void:
	var preso := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if evento is InputEventMouseMotion and preso:
		_mundo.jogador.olhar(evento.relative)
	elif evento is InputEventMouseButton and evento.pressed and not preso and not (_depurador != null and _depurador.aberto):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://cenas/menu.tscn")
