class_name Hud
extends Control
## O que fica na frente da tela durante o jogo: as duas mãos (e o item que a
## mão esquerda segura), a barra de vida, a barra de fôlego, os dez espaços de
## itens, o minimapa e o clarão vermelho quando o jogador apanha.
## As peças vêm de arte/hud/; os números abaixo são medidas dessas imagens.

const PASTA := "res://arte/hud/"
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const SHADER_MINIMAPA := preload("res://shaders/minimapa.gdshader")
const SHADER_ATMOSFERA := preload("res://shaders/atmosfera.gdshader")
const ESCALA_MAOS := 2.0  ## as mãos usam o mesmo pixel grande do mundo
const MIOLO_VIDA := Rect2(44, 39, 333, 13)  ## parte vazia da moldura de vida
const MIOLO_FOLEGO := Rect2(18, 5, 386, 5)  ## parte azul da barra de fôlego
const ESPACOS_X := [31, 68, 106, 143, 178, 213, 248, 283, 320, 357]  ## início de cada espaço
const ESPACO := Rect2(0, 22, 34, 36)  ## tamanho de um espaço (o x vem da lista acima)
const MIOLO_MINIMAPA := Rect2(16, 13, 119, 119)
const ALCANCE_MINIMAPA := 80.0  ## metros de mundo que cabem no minimapa
const CAMINHO_DO_GOLPE := Vector2(190, -45)  ## para onde a mão anda no golpe, em pixels da tela
## onde fica o "túnel" do punho fechado (onde o item passa), em pixels da arte
const PEGA_ESQUERDA := Vector2(112, 52)
const PEGA_DIREITA := Vector2(30, 40)
## a mão esquerda fechada tem folga à esquerda (a manga comprida vai para o
## canto da tela): o desenho começa esta quantidade de pixels antes
const FOLGA_ESQUERDA := 90.0
## golpe com arma: quanto a mão anda (esquerda; a direita é espelhada) e quanto a arma gira
const CAMINHO_DA_ARMA := Vector2(140, 10)
const GIRO_DA_ARMA := 75.0
## estocada (faca): quanto a mão vai para a frente (esquerda; a direita espelha)
const ESTOCADA := Vector2(120, -110)

var jogador: Jogador

var _mao_esquerda: TextureRect
var _mao_direita: TextureRect
var _vida: ColorRect
var _folego_vazio: ColorRect
var _marca: Panel  ## espaço da mão esquerda (dourado, E)
var _marca_direita: Panel  ## espaço da mão direita (azul, D)
var _seta: TextureRect
var _material_mapa: ShaderMaterial
var _mapa: MapaLocal
var _textura_parada: Texture2D
var _textura_parada_direita: Texture2D
var _textura_segurando: Texture2D
var _textura_segurando_direita: Texture2D
var _material_maos := ShaderMaterial.new()
var _icones: Array[TextureRect] = []
var _contas: Array[Label] = []
var _na_mao: TextureRect
var _na_mao_direita: TextureRect
var _clarao: ColorRect
var _barra_de_itens: TextureRect


## Liga o HUD ao jogador e ao mapa do terreno em volta dele.
func preparar(o_jogador: Jogador, mapa: MapaLocal) -> void:
	jogador = o_jogador
	_mapa = mapa
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_criar_maos()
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
	# protegido depois de renascer: as mãos piscam
	var piscando := jogador.protegido > 0.0 and fmod(jogador.protegido, 0.3) < 0.15
	_mao_esquerda.self_modulate.a = 0.35 if piscando else 1.0
	_mao_direita.self_modulate.a = 0.35 if piscando else 1.0
	_marca.position.x = ESPACOS_X[jogador.espaco] - 1
	_marca_direita.position.x = ESPACOS_X[jogador.espaco_direito] + 1
	# as mãos balançam com o passo
	var balanco := jogador.balanco()
	var golpe := jogador.golpe
	var golpe_d := jogador.golpe_direito
	var id_e := jogador.item_na_mao("esquerda")
	var id_d := jogador.item_na_mao("direita")
	if not id_e.is_empty() and jogador.espaco == jogador.espaco_direito and Itens.dados(id_e).get("duas_maos", false):
		_duas_maos(id_e, golpe, balanco)
	else:
		_mao_sozinha(true, golpe, id_e, balanco)
		_mao_sozinha(false, golpe_d, id_d, balanco)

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


func _criar_maos() -> void:
	_mao_esquerda = _figura(self, "mao_esquerda", ESCALA_MAOS)
	_mao_direita = _figura(self, "mao_direita", ESCALA_MAOS)
	_textura_parada = _mao_esquerda.texture
	_textura_parada_direita = _mao_direita.texture
	_na_mao = TextureRect.new()
	_na_mao.name = "NaMao"
	_na_mao.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_na_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_na_mao.material = _material_maos
	add_child(_na_mao)
	_na_mao_direita = TextureRect.new()
	_na_mao_direita.name = "NaMaoDireita"
	_na_mao_direita.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_na_mao_direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_na_mao_direita.material = _material_maos
	add_child(_na_mao_direita)
	# as mãos fazem parte do mundo: recebem a luz e a gradação do período do dia
	_material_maos.shader = SHADER_ATMOSFERA
	_mao_esquerda.material = _material_maos
	_mao_direita.material = _material_maos
	_textura_segurando = load(PASTA + "mao_esquerda_segurando_longa.png")
	_textura_segurando_direita = load(PASTA + "mao_direita_segurando_longa.png")
	# o item fica atrás da mão
	move_child(_na_mao, _mao_esquerda.get_index())
	move_child(_na_mao_direita, _mao_direita.get_index())


## Põe o item no punho: tamanho, ângulo e ponto de pega vêm de Itens
## ("na_mao"); na mão direita tudo fica espelhado.
func _segurar(figura: TextureRect, id: String, socando: bool, mao: TextureRect, pega: Vector2, direita: bool, giro := 0.0, encolhe := 1.0) -> void:
	figura.visible = not id.is_empty() and not socando
	if not figura.visible:
		return
	var jeito := Itens.jeito_na_mao(id)
	var textura := Itens.imagem_na_mao(id)
	_trocar_textura(figura, textura)
	figura.size = textura.get_size() * float(jeito["escala"]) * encolhe
	var ponto: Vector2 = jeito["pega"]
	if direita:
		ponto.x = 1.0 - ponto.x
	figura.pivot_offset = figura.size * ponto
	figura.flip_h = direita
	figura.z_index = 1 if jeito.get("frente", false) else 0
	# no golpe com arma ela gira
	var angulo := float(jeito["angulo"]) + giro
	figura.rotation = deg_to_rad(angulo * (-1.0 if direita else 1.0))
	figura.position = mao.position + pega * ESCALA_MAOS - figura.pivot_offset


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
## Canto da mão parada. Conta pelo tamanho da mão aberta: a mão fechada tem
## a manga comprida (para subir no golpe sem aparecer o corte), e o resto
## dela fica para fora da tela.
func _base_mao(_mao: TextureRect, esquerda: bool) -> Vector2:
	var aberta := (_textura_parada if esquerda else _textura_parada_direita).get_size() * ESCALA_MAOS
	var x := -14.0 if esquerda else size.x - aberta.x + 14.0
	return Vector2(x, size.y - aberta.y + 16.0)


## Uma mão com o seu próprio item (ou vazia).
func _mao_sozinha(esquerda: bool, golpe: Golpe, id: String, balanco: Vector2) -> void:
	var mao := _mao_esquerda if esquerda else _mao_direita
	var figura := _na_mao if esquerda else _na_mao_direita
	var pega := PEGA_ESQUERDA if esquerda else PEGA_DIREITA
	# mão esquerda fechada: o desenho tem a folga da manga à esquerda
	var folga := Vector2(FOLGA_ESQUERDA * ESCALA_MAOS, 0.0) if esquerda else Vector2.ZERO
	var lado := 1.0 if esquerda else -1.0  # a direita anda espelhada
	var giro := 0.0
	var encolhe := 1.0
	if golpe.com_arma():
		var a := golpe.avanco()
		_trocar_textura(mao, _textura_segurando if esquerda else _textura_segurando_direita)
		mao.flip_h = false
		if golpe.estilo() == "diagonal":
			mao.position = _base_mao(mao, esquerda) - folga + Vector2(CAMINHO_DA_ARMA.x * lado, CAMINHO_DA_ARMA.y) * a
			giro = GIRO_DA_ARMA * a
		else:
			# estocada: a mão vai para a frente e a ponta aponta para onde se olha
			mao.position = _base_mao(mao, esquerda) - folga + Vector2(ESTOCADA.x * lado, ESTOCADA.y) * a
			giro = -float(Itens.jeito_na_mao(id)["angulo"]) * a
			encolhe = 1.0 - 0.25 * a
	elif golpe.ativo:
		# soco: a mão troca pelos quadros da animação, com o canto da manga
		# preso no canto da tela, e anda para o meio da tela (a direita espelha)
		_trocar_textura(mao, golpe.textura())
		mao.flip_h = not esquerda
		if esquerda:
			var canto := Vector2(-14.0, size.y + 16.0)
			mao.position = canto - golpe.ancora() * ESCALA_MAOS + CAMINHO_DO_GOLPE * golpe.avanco()
		else:
			var canto_d := Vector2(size.x + 14.0, size.y + 16.0)
			var ancora := Vector2(mao.size.x / ESCALA_MAOS - golpe.ancora().x, golpe.ancora().y)
			mao.position = canto_d - ancora * ESCALA_MAOS + Vector2(-CAMINHO_DO_GOLPE.x, CAMINHO_DO_GOLPE.y) * golpe.avanco()
	else:
		var segura := not id.is_empty()
		if esquerda:
			_trocar_textura(mao, _textura_segurando if segura else _textura_parada)
		else:
			_trocar_textura(mao, _textura_segurando_direita if segura else _textura_parada_direita)
		mao.flip_h = false
		mao.position = _base_mao(mao, esquerda) + Vector2(balanco.x * lado, balanco.y) * 9.0
		if segura:
			mao.position -= folga
	# o item fica preso no punho fechado
	var fechada := golpe.com_arma() or (not golpe.ativo and not id.is_empty())
	if fechada and esquerda:
		pega += Vector2(FOLGA_ESQUERDA, 0.0)
	_segurar(figura, id, golpe.ativo and not golpe.com_arma(), mao, pega, not esquerda, giro, encolhe)


## Arma de duas mãos (as duas no mesmo espaço): a mão direita segura perto
## do fim do cabo, a esquerda mais acima; o golpe mexe as duas juntas.
func _duas_maos(id: String, golpe: Golpe, balanco: Vector2) -> void:
	var jeito := Itens.jeito_na_mao(id)
	var a := golpe.avanco() if golpe.com_arma() else 0.0
	var estilo := golpe.estilo() if golpe.com_arma() else ""
	var angulo := float(jeito["angulo"])
	var desloca := Vector2(balanco.x, balanco.y) * 9.0
	var encolhe := 1.0
	if estilo == "diagonal":
		# o machado desce em diagonal, de cima à direita para baixo à esquerda
		angulo -= 60.0 * a
		desloca += Vector2(-200.0, 90.0) * a
	var r := deg_to_rad(angulo)
	var cabo := Vector2(sin(r), -cos(r))  # do fim do cabo para a ponta
	if estilo == "estocada":
		# a lança, deitada apontando para o meio da tela, é empurrada ao longo
		# dela mesma, e fica menor porque vai para longe
		desloca += cabo * 190.0 * a
		encolhe = 1.0 - 0.3 * a
	var direita := Vector2(size.x * 0.74, size.y * 0.86) + desloca
	var esquerda := direita + cabo * float(jeito.get("entre_maos", 150.0)) * encolhe
	_trocar_textura(_mao_direita, _textura_segurando_direita)
	_mao_direita.flip_h = false
	_mao_direita.position = direita - PEGA_DIREITA * ESCALA_MAOS
	_trocar_textura(_mao_esquerda, _textura_segurando)
	_mao_esquerda.flip_h = false
	_mao_esquerda.position = esquerda - (PEGA_ESQUERDA + Vector2(FOLGA_ESQUERDA, 0.0)) * ESCALA_MAOS
	# um desenho só, atrás das duas mãos (o _na_mao fica antes delas)
	_na_mao_direita.visible = false
	var textura := Itens.imagem_na_mao(id)
	_trocar_textura(_na_mao, textura)
	_na_mao.visible = true
	_na_mao.size = textura.get_size() * float(jeito["escala"]) * encolhe
	_na_mao.pivot_offset = _na_mao.size * (jeito["pega"] as Vector2)
	_na_mao.flip_h = false
	_na_mao.z_index = 0
	_na_mao.rotation = r
	_na_mao.position = direita - _na_mao.pivot_offset


func _trocar_textura(mao: TextureRect, textura: Texture2D) -> void:
	if mao.texture != textura:
		mao.texture = textura
		mao.size = textura.get_size() * ESCALA_MAOS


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
