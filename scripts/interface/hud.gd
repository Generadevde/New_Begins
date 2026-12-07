class_name Hud
extends Control
## O que fica na frente da tela durante o jogo: a barra de vida, a barra de
## fôlego, os dez espaços de itens, o minimapa e o clarão vermelho quando o
## jogador apanha. As mãos são 3D, no mundo (ver Maos).
## As peças vêm de arte/hud/; os números abaixo são medidas dessas imagens.

const PASTA := "res://arte/hud/"
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const SHADER_MINIMAPA := preload("res://shaders/minimapa.gdshader")
const MIOLO_VIDA := Rect2(44, 39, 333, 13)  ## parte vazia da moldura de vida
const MIOLO_FOLEGO := Rect2(18, 5, 386, 5)  ## parte azul da barra de fôlego
const ESPACOS_X := [31, 68, 106, 143, 178, 213, 248, 283, 320, 357]  ## início de cada espaço
const ESPACO := Rect2(0, 22, 34, 36)  ## tamanho de um espaço (o x vem da lista acima)
const MIOLO_MINIMAPA := Rect2(16, 13, 119, 119)
const ALCANCE_MINIMAPA := 80.0  ## metros de mundo que cabem no minimapa

var jogador: Jogador

var _vida: ColorRect
var _folego_vazio: ColorRect
var _marca: Panel  ## espaço da mão esquerda (dourado, E)
var _marca_direita: Panel  ## espaço da mão direita (azul, D)
var _seta: TextureRect
var _material_mapa: ShaderMaterial
var _mapa: MapaLocal
var _icones: Array[TextureRect] = []
var _contas: Array[Label] = []
var _clarao: ColorRect
var _barra_de_itens: TextureRect


## Liga o HUD ao jogador e ao mapa do terreno em volta dele.
func preparar(o_jogador: Jogador, mapa: MapaLocal) -> void:
	jogador = o_jogador
	_mapa = mapa
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_criar_barras()
	_criar_minimapa(mapa)
	_clarao = ColorRect.new()
	_clarao.name = "Clarao"
	_clarao.color = Color(0.75, 0.02, 0.02, 0.0)
	_clarao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clarao)
	jogador.inventario.mudou.connect(_mostrar_itens)
	jogador.ferido.connect(func(_dano: float) -> void: _clarao.color.a = 0.35)
	_mostrar_itens()


func _process(delta: float) -> void:
	if jogador == null:
		return
	_clarao.color.a = move_toward(_clarao.color.a, 0.0, delta * 0.8)
	_vida.size.x = MIOLO_VIDA.size.x * clampf(jogador.vida / jogador.vida_max, 0.0, 1.0)
	var falta := 1.0 - clampf(jogador.folego / jogador.folego_max, 0.0, 1.0)
	_folego_vazio.size.x = MIOLO_FOLEGO.size.x * falta
	_folego_vazio.position.x = MIOLO_FOLEGO.end.x - _folego_vazio.size.x

	_material_mapa.set_shader_parameter("centro", _mapa.atualizar(jogador.global_position))
	_seta.rotation = jogador.rumo()


func _unhandled_key_input(evento: InputEvent) -> void:
	# teclas 1 a 9 e 0 escolhem o espaço da mão esquerda; com Ctrl, da direita
	if evento.pressed and not evento.echo and evento.physical_keycode >= KEY_0 and evento.physical_keycode <= KEY_9:
		var numero: int = evento.physical_keycode - KEY_0
		var mao := "direita" if evento.ctrl_pressed else "esquerda"
		jogador.escolher_espaco(mao, 9 if numero == 0 else numero - 1)


## Põe na barra o ícone e a quantidade de cada espaço.
func _mostrar_itens() -> void:
	for i in _icones.size():
		var id := jogador.inventario.item(i)
		_icones[i].texture = null if id.is_empty() else Itens.icone(id)
		var n := jogador.inventario.quantidade(i)
		_contas[i].text = str(n) if n > 1 else ""


func _criar_barras() -> void:
	# a barra de itens fica presa ao meio de baixo da tela
	var coluna := Control.new()
	coluna.name = "Barras"
	coluna.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coluna)

	var itens := _figura(coluna, "barra_de_itens", 1.0)
	itens.position = Vector2(-itens.size.x / 2.0, -itens.size.y - 6.0)
	_barra_de_itens = itens
	for i in ESPACOS_X.size():
		var numero := Label.new()
		numero.text = str((i + 1) % 10)
		numero.add_theme_font_override("font", FONTE)
		numero.add_theme_font_size_override("font_size", 15)
		numero.add_theme_color_override("font_color", Color("f3e3bd"))
		numero.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		numero.position = Vector2(ESPACOS_X[i] + 3, ESPACO.position.y + 17)
		itens.add_child(numero)
	for i in ESPACOS_X.size():
		var icone := TextureRect.new()
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.position = Vector2(ESPACOS_X[i] + 2, ESPACO.position.y + 3)
		icone.size = ESPACO.size - Vector2(4, 6)
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		itens.add_child(icone)
		_icones.append(icone)
		var conta := Label.new()
		conta.add_theme_font_override("font", FONTE)
		conta.add_theme_font_size_override("font_size", 13)
		conta.add_theme_color_override("font_color", Color.WHITE)
		conta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		conta.position = Vector2(ESPACOS_X[i], ESPACO.position.y + 18)
		conta.size = Vector2(ESPACO.size.x - 2, 18)
		itens.add_child(conta)
		_contas.append(conta)
	# marcas das mãos: dourada com E (esquerda) e azul com D (direita). No
	# mesmo espaço, a azul fica por dentro da dourada e as letras não se tapam.
	_marca = _criar_marca(itens, Color("ffd76a"), "E", 0.0, false)
	_marca_direita = _criar_marca(itens, Color("5aa9ff"), "D", 2.0, true)

	# vida e fôlego ficam no canto de cima, à esquerda (ali vai nascer o
	# quadro com o rosto do personagem)
	var status := Control.new()
	status.name = "Status"
	status.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	status.position = Vector2(16, 14)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status)
	var textura_moldura: Texture2D = load(PASTA + "moldura_vida_fina.png")
	var folego := _figura(status, "barra_folego", 1.0)
	folego.position = Vector2((textura_moldura.get_width() - folego.size.x) / 2.0, textura_moldura.get_height() + 2.0)
	_folego_vazio = ColorRect.new()
	_folego_vazio.color = Color("0d1626")
	_folego_vazio.position = MIOLO_FOLEGO.position
	_folego_vazio.size = Vector2(0, MIOLO_FOLEGO.size.y)
	folego.add_child(_folego_vazio)

	# vida: fundo escuro, enchimento vermelho e a moldura por cima
	var caixa := Control.new()
	caixa.size = textura_moldura.get_size()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(caixa)
	var fundo := ColorRect.new()
	fundo.color = Color("1c1210")
	fundo.position = MIOLO_VIDA.position
	fundo.size = MIOLO_VIDA.size
	caixa.add_child(fundo)
	_vida = ColorRect.new()
	_vida.color = Color("c4261f")
	_vida.position = MIOLO_VIDA.position
	_vida.size = MIOLO_VIDA.size
	_vida.clip_contents = true
	caixa.add_child(_vida)
	var brilho := ColorRect.new()
	brilho.color = Color("ee6a55")
	brilho.position = Vector2(0, 2)
	brilho.size = Vector2(MIOLO_VIDA.size.x, 3)
	_vida.add_child(brilho)
	var sombra := ColorRect.new()
	sombra.color = Color("8c1717")
	sombra.position = Vector2(0, MIOLO_VIDA.size.y - 4)
	sombra.size = Vector2(MIOLO_VIDA.size.x, 4)
	_vida.add_child(sombra)
	_figura(caixa, "moldura_vida_fina", 1.0)


func _criar_minimapa(mapa: MapaLocal) -> void:
	var canto := Control.new()
	canto.name = "Minimapa"
	canto.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	canto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canto)
	var textura_moldura: Texture2D = load(PASTA + "minimapa_moldura.png")
	var caixa := Control.new()
	caixa.size = textura_moldura.get_size()
	caixa.position = Vector2(-caixa.size.x - 12.0, 12.0)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canto.add_child(caixa)

	_material_mapa = ShaderMaterial.new()
	_material_mapa.shader = SHADER_MINIMAPA
	_material_mapa.set_shader_parameter("mapa", mapa.textura)
	_material_mapa.set_shader_parameter("alcance", ALCANCE_MINIMAPA / mapa.extensao)
	var mapa_redondo := ColorRect.new()
	mapa_redondo.material = _material_mapa
	mapa_redondo.position = MIOLO_MINIMAPA.position
	mapa_redondo.size = MIOLO_MINIMAPA.size
	mapa_redondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(mapa_redondo)
	_figura(caixa, "minimapa_moldura", 1.0)
	_seta = _figura(caixa, "minimapa_seta", 1.0)
	_seta.pivot_offset = _seta.size / 2.0
	_seta.position = MIOLO_MINIMAPA.get_center() - _seta.size / 2.0


func _criar_marca(pai: Control, cor: Color, letra: String, recuo: float, direita: bool) -> Panel:
	var marca := Panel.new()
	var borda := StyleBoxFlat.new()
	borda.bg_color = Color(cor.r, cor.g, cor.b, 0.06)
	borda.border_color = cor
	borda.set_border_width_all(2)
	marca.add_theme_stylebox_override("panel", borda)
	marca.position = Vector2(ESPACOS_X[0] - 1 + recuo, ESPACO.position.y + recuo)
	marca.size = ESPACO.size - Vector2(recuo, recuo) * 2.0
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(marca)
	var rotulo := Label.new()
	rotulo.text = letra
	# letra simples (a fonte enfeitada deixa o E pequeno parecido com C)
	rotulo.add_theme_font_size_override("font_size", 12)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	rotulo.add_theme_constant_override("outline_size", 4)
	rotulo.position = Vector2(marca.size.x - 9.0 if direita else 2.0, -15.0 - recuo)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.add_child(rotulo)
	return marca


## Onde fica, na tela, o espaço i da barra de itens (o painel do inventário usa).
func retangulo_do_espaco(i: int) -> Rect2:
	var canto := _barra_de_itens.get_global_rect().position
	return Rect2(canto + Vector2(ESPACOS_X[i], ESPACO.position.y), ESPACO.size)


## O alto da coluna de barras, na tela (o painel do inventário fica acima).
func topo_das_barras() -> float:
	var topo := INF
	for filho in _barra_de_itens.get_parent().get_children():
		if filho is Control:
			topo = minf(topo, (filho as Control).get_global_rect().position.y)
	return topo


func _figura(pai: Control, nome: String, escala: float) -> TextureRect:
	var figura := TextureRect.new()
	figura.name = nome.capitalize().replace(" ", "")
	figura.texture = load(PASTA + nome + ".png")
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.size = figura.texture.get_size() * escala
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(figura)
	return figura
