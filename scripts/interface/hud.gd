class_name Hud
extends Control
## O que fica na frente da tela durante o jogo: as duas mãos, a barra de vida,
## a barra de fôlego, os dez espaços de itens e o minimapa.
## As peças vêm de arte/hud/; os números abaixo são medidas dessas imagens.

const PASTA := "res://arte/hud/"
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const SHADER_MINIMAPA := preload("res://shaders/minimapa.gdshader")
const SHADER_ATMOSFERA := preload("res://shaders/atmosfera.gdshader")
const ESCALA_MAOS := 2.0  ## as mãos usam o mesmo pixel grande do mundo
const MIOLO_VIDA := Rect2(44, 39, 333, 33)  ## parte vazia da moldura de vida
const MIOLO_FOLEGO := Rect2(18, 5, 171, 8)  ## parte azul da barra de fôlego
const ESPACOS_X := [31, 68, 106, 143, 178, 213, 248, 283, 320, 357]  ## início de cada espaço
const ESPACO := Rect2(0, 22, 34, 36)  ## tamanho de um espaço (o x vem da lista acima)
const MIOLO_MINIMAPA := Rect2(16, 13, 119, 119)
const ALCANCE_MINIMAPA := 80.0  ## metros de mundo que cabem no minimapa
const CAMINHO_DO_GOLPE := Vector2(190, -45)  ## para onde a mão anda no golpe, em pixels da tela

var jogador: Jogador
var espaco_escolhido := 0

var _mao_esquerda: TextureRect
var _mao_direita: TextureRect
var _vida: ColorRect
var _folego_vazio: ColorRect
var _marca: Panel
var _seta: TextureRect
var _material_mapa: ShaderMaterial
var _mapa: MapaLocal
var _textura_parada: Texture2D
var _material_maos := ShaderMaterial.new()


## Liga o HUD ao jogador e ao mapa do terreno em volta dele.
func preparar(o_jogador: Jogador, mapa: MapaLocal) -> void:
	jogador = o_jogador
	_mapa = mapa
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_criar_maos()
	_criar_barras()
	_criar_minimapa(mapa)


func _process(_delta: float) -> void:
	if jogador == null:
		return
	# as mãos balançam com o passo
	var balanco := jogador.balanco()
	var golpe := jogador.golpe
	if golpe.ativo:
		# no golpe a mão esquerda troca pelos quadros da animação, com o canto
		# da manga preso no canto da tela, e anda para o meio da tela
		_trocar_textura(_mao_esquerda, golpe.textura())
		var canto := Vector2(-14.0, size.y + 16.0)  # o mesmo canto de baixo da mão parada
		_mao_esquerda.position = canto - golpe.ancora() * ESCALA_MAOS + CAMINHO_DO_GOLPE * golpe.avanco()
	else:
		_trocar_textura(_mao_esquerda, _textura_parada)
		_mao_esquerda.position = _base_mao(_mao_esquerda, true) + Vector2(balanco.x, balanco.y) * 9.0
	_mao_direita.position = _base_mao(_mao_direita, false) + Vector2(-balanco.x, balanco.y) * 9.0

	_vida.size.x = MIOLO_VIDA.size.x * clampf(jogador.vida / jogador.vida_max, 0.0, 1.0)
	var falta := 1.0 - clampf(jogador.folego / jogador.folego_max, 0.0, 1.0)
	_folego_vazio.size.x = MIOLO_FOLEGO.size.x * falta
	_folego_vazio.position.x = MIOLO_FOLEGO.end.x - _folego_vazio.size.x

	_material_mapa.set_shader_parameter("centro", _mapa.atualizar(jogador.global_position))
	_seta.rotation = jogador.rumo()


func _unhandled_key_input(evento: InputEvent) -> void:
	# teclas 1 a 9 e 0 escolhem o espaço de itens
	if evento.pressed and not evento.echo and evento.physical_keycode >= KEY_0 and evento.physical_keycode <= KEY_9:
		var numero: int = evento.physical_keycode - KEY_0
		espaco_escolhido = 9 if numero == 0 else numero - 1
		_marca.position.x = ESPACOS_X[espaco_escolhido] - 1


func _criar_maos() -> void:
	_mao_esquerda = _figura(self, "mao_esquerda", ESCALA_MAOS)
	_mao_direita = _figura(self, "mao_direita", ESCALA_MAOS)
	_textura_parada = _mao_esquerda.texture
	# as mãos fazem parte do mundo: recebem a luz e a gradação do período do dia
	_material_maos.shader = SHADER_ATMOSFERA
	_mao_esquerda.material = _material_maos
	_mao_direita.material = _material_maos


## Aplica nas mãos a atmosfera do momento. O resto do HUD não muda de cor.
func aplicar_atmosfera(atmosfera: PeriodoDoDia) -> void:
	var luz := atmosfera.cor_ambiente * atmosfera.energia_ambiente + atmosfera.cor_da_luz * atmosfera.energia_da_luz * 0.55
	_material_maos.set_shader_parameter("luz", Color(minf(luz.r, 1.0), minf(luz.g, 1.0), minf(luz.b, 1.0)))
	_material_maos.set_shader_parameter("tinta", atmosfera.tinta)
	_material_maos.set_shader_parameter("saturacao", atmosfera.saturacao)
	_material_maos.set_shader_parameter("contraste", atmosfera.contraste)
	_material_maos.set_shader_parameter("brilho", atmosfera.brilho)


## Lugar de descanso da mão: encostada no canto de baixo, um pouco para fora
## da tela, para a borda da imagem nunca aparecer quando ela balança.
func _base_mao(mao: TextureRect, esquerda: bool) -> Vector2:
	var x := -14.0 if esquerda else size.x - mao.size.x + 14.0
	return Vector2(x, size.y - mao.size.y + 16.0)


func _trocar_textura(mao: TextureRect, textura: Texture2D) -> void:
	if mao.texture != textura:
		mao.texture = textura
		mao.size = textura.get_size() * ESCALA_MAOS


func _criar_barras() -> void:
	# tudo fica numa coluna presa ao meio de baixo da tela
	var coluna := Control.new()
	coluna.name = "Barras"
	coluna.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coluna)

	var itens := _figura(coluna, "barra_de_itens", 1.0)
	itens.position = Vector2(-itens.size.x / 2.0, -itens.size.y - 6.0)
	for i in ESPACOS_X.size():
		var numero := Label.new()
		numero.text = str((i + 1) % 10)
		numero.add_theme_font_override("font", FONTE)
		numero.add_theme_font_size_override("font_size", 15)
		numero.add_theme_color_override("font_color", Color("f3e3bd"))
		numero.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		numero.position = Vector2(ESPACOS_X[i] + 3, ESPACO.position.y + 17)
		itens.add_child(numero)
	_marca = Panel.new()
	var borda := StyleBoxFlat.new()
	borda.bg_color = Color(1, 0.85, 0.4, 0.08)
	borda.border_color = Color("ffd76a")
	borda.set_border_width_all(2)
	_marca.add_theme_stylebox_override("panel", borda)
	_marca.position = Vector2(ESPACOS_X[0] - 1, ESPACO.position.y)
	_marca.size = ESPACO.size
	_marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	itens.add_child(_marca)

	var folego := _figura(coluna, "barra_azul", 1.0)
	folego.position = Vector2(-folego.size.x / 2.0, itens.position.y - folego.size.y - 3.0)
	_folego_vazio = ColorRect.new()
	_folego_vazio.color = Color("0d1626")
	_folego_vazio.position = MIOLO_FOLEGO.position
	_folego_vazio.size = Vector2(0, MIOLO_FOLEGO.size.y)
	folego.add_child(_folego_vazio)

	# vida: fundo escuro, enchimento vermelho e a moldura por cima
	var textura_moldura: Texture2D = load(PASTA + "moldura_vida.png")
	var caixa := Control.new()
	caixa.size = textura_moldura.get_size()
	caixa.position = Vector2(-caixa.size.x / 2.0, folego.position.y - caixa.size.y - 2.0)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(caixa)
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
	brilho.position = Vector2(0, 4)
	brilho.size = Vector2(MIOLO_VIDA.size.x, 6)
	_vida.add_child(brilho)
	var sombra := ColorRect.new()
	sombra.color = Color("8c1717")
	sombra.position = Vector2(0, MIOLO_VIDA.size.y - 9)
	sombra.size = Vector2(MIOLO_VIDA.size.x, 9)
	_vida.add_child(sombra)
	_figura(caixa, "moldura_vida", 1.0)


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


func _figura(pai: Control, nome: String, escala: float) -> TextureRect:
	var figura := TextureRect.new()
	figura.name = nome.capitalize().replace(" ", "")
	figura.texture = load(PASTA + nome + ".png")
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.size = figura.texture.get_size() * escala
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(figura)
	return figura
