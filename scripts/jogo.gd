extends Control
## Tela do jogo. O mundo 3D é desenhado numa tela pequena (metade da resolução)
## e ampliado sem borrar, o que dá o pixel grande em tudo e deixa o jogo leve.
## A interface fica por cima, em resolução cheia.

const MUNDO := preload("res://cenas/mundo.tscn")
const REDUCAO := 2  ## 1280x720 de janela = 640x360 de mundo

var _mundo: Node3D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var moldura := SubViewportContainer.new()
	moldura.name = "TelaDoMundo"
	moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	moldura.stretch = true
	moldura.stretch_shrink = REDUCAO
	moldura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moldura)
	var tela := SubViewport.new()
	tela.name = "Tela"
	tela.handle_input_locally = false
	moldura.add_child(tela)
	_mundo = MUNDO.instantiate()
	tela.add_child(_mundo)
	var hud := Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.preparar(_mundo.jogador, _mundo.criar_mapa())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(evento: InputEvent) -> void:
	var preso := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if evento is InputEventMouseMotion and preso:
		_mundo.jogador.olhar(evento.relative)
	elif evento is InputEventMouseButton and evento.pressed and not preso:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://cenas/menu.tscn")
