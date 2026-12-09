extends Control
## Tela do jogo. O mundo 3D é desenhado numa tela pequena (metade da resolução)
## e ampliado sem borrar, o que dá o pixel grande em tudo e deixa o jogo leve.
## A interface fica por cima, em resolução cheia.

const MUNDO := preload("res://cenas/mundo.tscn")
const SHADER_ATMOSFERA := preload("res://shaders/atmosfera.gdshader")
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const REDUCAO_LEVE := 2  ## resolução leve: 1280x720 de janela = 640x360 de mundo
const SALVAR_A_CADA := 60.0  ## segundos

var _mundo: Node3D
var _hud: Hud
var _arvore: ArvoreDeHabilidades  ## tecla T
var _carregamento: TelaDeCarregamento
var _criacao: PainelCriacao  ## criação ligando materiais (C; e a bancada)
var _livro: PainelLivro  ## livro guia de receitas (livrinho no canto da criação)
var _pausa: PainelPausa  ## a tela do Esc (o jogo para)
var _assar: PainelAssar  ## fogueira e fornalha
var _depurador: DepuradorDeAtmosfera
var _depurador_do_planeta: DepuradorDoPlaneta
var _gradacao := ShaderMaterial.new()
var _moldura: SubViewportContainer
var _aviso: Label
var _inventario: PainelInventario
var _ate_salvar := SALVAR_A_CADA


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var moldura := SubViewportContainer.new()
	moldura.name = "TelaDoMundo"
	moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	moldura.stretch = true
	_moldura = moldura
	aplicar_resolucao()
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
	_mundo.pronto.connect(_ao_ficar_pronto)
	_mundo.jogador.morreu.connect(_ao_morrer)

	_hud = Hud.new()
	_hud.name = "Hud"
	_hud.visible = false
	add_child(_hud)
	_hud.preparar(_mundo.jogador, _mundo.mapa_local)
	_inventario = PainelInventario.new()
	_inventario.name = "Inventario"
	add_child(_inventario)
	_inventario.preparar(_mundo.jogador.inventario, _hud)
	_inventario.soltar_no_chao.connect(_soltar_no_chao)
	_mundo.jogador.abrir_bancada.connect(_abrir_bancada)
	_criacao = PainelCriacao.new()
	_criacao.name = "Criacao"
	add_child(_criacao)
	_criacao.hud = _hud
	_criacao.preparar(_mundo.jogador.inventario)
	_criacao.soltar_no_chao.connect(_soltar_no_chao)
	_livro = PainelLivro.new()
	_livro.name = "Livro"
	_criacao.abrir_livro.connect(func() -> void: _livro.abrir())
	_assar = PainelAssar.new()
	_assar.name = "Assar"
	_assar.hud = _hud
	add_child(_assar)
	_assar.preparar(_mundo.jogador.inventario)
	_assar.soltar_no_chao.connect(_soltar_no_chao)
	_mundo.jogador.abrir_assador.connect(func(c: Construcao) -> void:
		if not _painel_aberto():
			_assar.abrir(c))
	_arvore = ArvoreDeHabilidades.new()
	_arvore.name = "ArvoreDeHabilidades"
	add_child(_arvore)
	add_child(_livro)  # por cima da criação
	_pausa = PainelPausa.new()
	_pausa.name = "Pausa"
	add_child(_pausa)
	_pausa.continuar.connect(_continuar)
	_pausa.resolucao_mudou.connect(aplicar_resolucao)
	_pausa.salvar.connect(func() -> void:
		if not _mundo.carregando:
			Salvamento.salvar(_mundo)
			_pausa.avisar("Mundo salvo"))
	_pausa.carregar.connect(func(nome: String) -> void:
		if not _mundo.carregando:
			Salvamento.salvar(_mundo)
		Sessao.mundo = nome
		Sessao.carregar = true
		get_tree().paused = false
		get_tree().change_scene_to_file("res://cenas/jogo.tscn"))
	_pausa.sair.connect(func() -> void:
		if not _mundo.carregando:
			Salvamento.salvar(_mundo)
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://cenas/menu.tscn"))
	_arvore.preparar(_mundo.jogador)
	# as ferramentas de depuração só existem no modo dev, escolhido no menu
	if Sessao.modo_dev:
		_depurador = DepuradorDeAtmosfera.new()
		_depurador.name = "DepuradorDeAtmosfera"
		add_child(_depurador)
		_depurador.preparar(_mundo.ceu)
		_depurador_do_planeta = DepuradorDoPlaneta.new()
		_depurador_do_planeta.name = "DepuradorDoPlaneta"
		add_child(_depurador_do_planeta)
		_depurador_do_planeta.preparar(_mundo)

	_carregamento = TelaDeCarregamento.new()
	_carregamento.name = "TelaDeCarregamento"
	add_child(_carregamento)
	_carregamento.preparar(_mundo)
	_aviso = Label.new()
	_aviso.visible = false
	_aviso.text = ""
	_aviso.add_theme_font_override("font", FONTE)
	_aviso.add_theme_font_size_override("font_size", 34)
	_aviso.add_theme_color_override("font_color", Color("f3e3bd"))
	_aviso.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_aviso)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _ao_ficar_pronto() -> void:
	_carregamento.queue_free()
	_aviso.visible = false
	_hud.visible = true


## O jogador desmaiou: a tela avisa e, depois de um tempo, ele acorda no
## ponto de partida do mundo, com a vida cheia e as mãos vazias. Os itens
## ficaram no chão onde ele caiu (quem cuida disso é o mundo).
func _ao_morrer() -> void:
	if _inventario.aberto:
		_inventario.alternar()
	_aviso.text = "Você desmaiou..."
	_aviso.visible = true
	await get_tree().create_timer(3.0).timeout
	_mundo.jogador.renascer(_mundo.ponto_inicial)
	_aviso.visible = false


func _process(delta: float) -> void:
	var atmosfera: PeriodoDoDia = _mundo.ceu.atual
	_gradacao.set_shader_parameter("tinta", atmosfera.tinta)
	_gradacao.set_shader_parameter("saturacao", atmosfera.saturacao)
	_gradacao.set_shader_parameter("luzes_quentes", atmosfera.luzes_quentes)
	_gradacao.set_shader_parameter("contraste", atmosfera.contraste)
	_gradacao.set_shader_parameter("brilho", atmosfera.brilho)
	_raios_de_sol()
	# com algum painel de depuração aberto, o mouse fica solto para clicar nele
	var solto := _painel_aberto()
	if solto != (Input.mouse_mode == Input.MOUSE_MODE_VISIBLE):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if solto else Input.MOUSE_MODE_CAPTURED
	# segurando o botão, a mão que quebra continua batendo
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _mundo.carregando and not _mundo.modo_construcao.arrastando():
		for mao: String in _segurando:
			if _segurando[mao]:
				_mundo.jogador.segurar(mao)
	if not _mundo.carregando:
		_ate_salvar -= delta
		if _ate_salvar <= 0.0:
			_ate_salvar = SALVAR_A_CADA
			Salvamento.salvar(_mundo)


var _segurando := {"esquerda": false, "direita": false}  ## botões apertados agora


func _input(evento: InputEvent) -> void:
	var preso := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	# livro aberto: ele cuida das teclas (vira página, Esc/C fecham só ele)
	if _livro != null and _livro.aberto and evento is InputEventKey:
		return
	if evento is InputEventMouseButton and evento.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_segurando["esquerda" if evento.button_index == MOUSE_BUTTON_LEFT else "direita"] = evento.pressed and preso
		if not evento.pressed and not _mundo.carregando:
			_mundo.jogador.soltar_botao("esquerda" if evento.button_index == MOUSE_BUTTON_LEFT else "direita")
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_TAB:
		if _assar.aberto:
			_assar.fechar()
		elif not _mundo.carregando and _mundo.jogador.vivo and not _arvore.aberto and not _criacao.aberto:
			_inventario.alternar()
		get_viewport().set_input_as_handled()
		return
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_T:
		if not _mundo.carregando and _mundo.jogador.vivo and not _inventario.aberto and not _criacao.aberto:
			_arvore.alternar()
		get_viewport().set_input_as_handled()
		return
	if _arvore.aberto and evento.is_action_pressed("ui_cancel"):
		_arvore.alternar()
		get_viewport().set_input_as_handled()
		return
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_C:
		if _criacao.aberto:
			_criacao.fechar()
		elif not _mundo.carregando and _mundo.jogador.vivo and not _inventario.aberto and not _arvore.aberto:
			_criacao.abrir(false)
		get_viewport().set_input_as_handled()
		return
	if _assar.aberto and (evento.is_action_pressed("ui_cancel") or (evento is InputEventKey and evento.pressed and evento.keycode == KEY_TAB)):
		_assar.fechar()
		get_viewport().set_input_as_handled()
		return
	if _criacao.aberto and evento.is_action_pressed("ui_cancel"):
		_criacao.fechar()
		get_viewport().set_input_as_handled()
		return
	var modo: ModoConstrucao = _mundo.modo_construcao
	if evento is InputEventKey and evento.pressed and not evento.echo and preso and not _mundo.carregando:
		if evento.physical_keycode == KEY_B:
			modo.alternar()
			get_viewport().set_input_as_handled()
			return
		# R: no modo construção gira o plano; fora dele, a habilidade do atalho R
		if evento.physical_keycode == KEY_R and modo.ligado:
			modo.girar()
			get_viewport().set_input_as_handled()
			return
		if evento.physical_keycode == KEY_E:
			_mundo.jogador.pegar_com_e()
			get_viewport().set_input_as_handled()
			return
		if evento.physical_keycode in [KEY_Q, KEY_R]:
			_mundo.jogador.usar_atalho(0 if evento.physical_keycode == KEY_Q else 1)
			get_viewport().set_input_as_handled()
			return
	# modo construção: o botão esquerdo arrasta o plano; o direito cancela
	if modo.ligado and evento is InputEventMouseButton and preso and not _mundo.carregando:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			if evento.pressed:
				modo.comecar_arrasto()
				if not modo.arrastando():
					_mundo.jogador.clicar("esquerda")
			else:
				modo.soltar()
			return
		if evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed and modo.arrastando():
			modo.cancelar()
			return
	if evento is InputEventMouseMotion and preso and not _mundo.carregando:
		_mundo.jogador.olhar(evento.relative)
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT and preso and not _mundo.carregando:
		_mundo.jogador.clicar("esquerda")
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT and preso and not _mundo.carregando:
		_mundo.jogador.clicar("direita")
	elif evento is InputEventMouseButton and evento.pressed and preso and evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var passo := 1 if evento.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		# roda: mão esquerda; Ctrl + roda: mão direita
		var mao := "direita" if evento.ctrl_pressed else "esquerda"
		_mundo.jogador.escolher_espaco(mao, posmod(_mundo.jogador.espaco_da(mao) + passo, Inventario.NA_BARRA))
	elif evento.is_action_pressed("ui_cancel") and not _painel_aberto():
		# Esc: a tela de pausa (salvar, carregar, opções, sair)
		_pausa.mundo_atual = Sessao.mundo
		_pausa.abrir()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
		get_viewport().set_input_as_handled()


func _continuar() -> void:
	_pausa.fechar()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Resolução cheia (normal, sem pixel) ou leve (metade, para PC fraco).
func aplicar_resolucao() -> void:
	var leve := Sessao.resolucao_leve()
	_moldura.stretch_shrink = REDUCAO_LEVE if leve else 1
	_moldura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## Raios de sol e brilho: onde o sol está na tela e quanto ele irradia (forte
## com o sol baixo, de manhã cedo e no fim da tarde; some com o céu fechado e
## debaixo de teto ou na caverna).
func _raios_de_sol() -> void:
	var ceu: Ceu = _mundo.ceu
	var cam := _mundo.get_viewport().get_camera_3d()
	if cam == null or ceu == null:
		return
	var alt: float = ceu.get("_para_o_sol").y
	var baixo := smoothstep(-0.06, 0.04, alt) * (1.0 - smoothstep(0.3, 0.75, alt))
	var de_manha := ceu.hora < 12.0
	var forca := baixo * (1.0 if de_manha else 0.8) + 0.12 * smoothstep(0.3, 0.6, alt)
	forca *= 1.0 + 0.6 * ceu.vitoria - 0.5 * ceu.tensao
	forca *= 1.0 - 0.55 * ceu.neblina_da_manha  # na neblina a luz espalha, não faz raio
	forca *= 1.0 - minf(float(ceu.get("coberto")) * 1.3, 1.0)
	if _mundo.clima != null:
		forca *= 1.0 - minf(_mundo.clima.chuva_aqui * 1.5, 1.0)
		if _mundo.clima.sob_teto:
			forca = 0.0
	var ponto := cam.global_position + ceu.direcao_do_sol() * 3000.0
	var na_tela := Vector2(0.5, -0.5)
	if cam.is_position_behind(ponto):
		forca = 0.0
	else:
		var tam := Vector2(_mundo.get_viewport().get_visible_rect().size)
		na_tela = cam.unproject_position(ponto) / tam
		# fora da tela os raios vão sumindo
		var fora := maxf(maxf(-na_tela.x, na_tela.x - 1.0), maxf(-na_tela.y, na_tela.y - 1.0))
		forca *= 1.0 - smoothstep(0.0, 0.6, fora)
	_gradacao.set_shader_parameter("sol_na_tela", na_tela)
	_gradacao.set_shader_parameter("raios", forca)
	_gradacao.set_shader_parameter("cor_dos_raios", Color(1.0, 0.82, 0.55) if de_manha else Color(1.0, 0.55, 0.32))
	var noite := 1.0 - ceu.luz_do_dia()
	_gradacao.set_shader_parameter("brilho_em_volta", 0.45 + 0.35 * baixo + 0.35 * noite)


func _painel_aberto() -> bool:
	return (_pausa != null and _pausa.aberto) or (_livro != null and _livro.aberto) or _inventario.aberto or _arvore.aberto or _criacao.aberto or _assar.aberto or (_depurador != null and _depurador.aberto) or (_depurador_do_planeta != null and _depurador_do_planeta.aberto)


## Item jogado para fora do inventário: cai no chão um pouco à frente.
func _soltar_no_chao(id: String, quantidade: int, uso := 0) -> void:
	var j: Jogador = _mundo.jogador
	var cima := j.global_position.normalized()
	_mundo.fauna.soltar_item(id, j.global_position + j.frente * 1.2 + cima * 0.8, quantidade, uso)


## Botão direito na bancada: abre o inventário com a criação da bancada.
## Clique na bancada: a criação nova, na mesa (a antiga, de espaços, segue no
## TAB até ele aprovar a nova).
func _abrir_bancada(de_pedra := false) -> void:
	if _inventario.aberto or _criacao.aberto or _arvore.aberto:
		return
	_criacao.abrir(true, de_pedra)
