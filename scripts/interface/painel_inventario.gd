class_name PainelInventario
extends Control
## O inventário que abre no TAB, no meio da tela: em cima o equipamento,
## como um boneco (cabeça, tronco, pernas e pés no meio; mãos de um lado e os
## acessórios do outro) e, ao lado, a ficha do jogador (vida, resistência,
## nível e o que cada coisa vestida dá); no meio a bolsa (20 espaços);
## embaixo a barra de itens, que sobe junto com o painel. A criação fica só
## na tecla C (e na bancada), com o livro de receitas.
##
##   clique         pega a pilha inteira (fica presa no mouse); outro clique
##                  larga ali (junta pilhas iguais, troca com item diferente)
##   arrastar       também funciona: aperta num lugar e solta em outro
##   botão direito  pega metade; segurando uma pilha, larga uma de cada vez
##   Shift+clique   (ou duplo clique) manda direto: barra <-> bolsa, veste o
##                  que é de vestir, tira o que está vestido
##   clicar fora    com uma pilha presa, joga ela no chão

signal soltar_no_chao(id: String, quantidade: int, uso: int)

const PASTA := "res://arte/hud/"
const TAM := Hud.ESPACO
const PASSO := Hud.ESPACO + Hud.VAO
const BOLSA_COLUNAS := 10
const BORDA := 14.0
const ROTULO := 22.0
const ALTO_DE_CIMA := TAM * 4.0 + Hud.VAO * 3.0
## lugar de equipamento -> (coluna, linha) e desenho que marca o lugar vazio
const EQUIP := {
	"cabeca": [1, 0, "equip_cabeca"],
	"tronco": [1, 1, "equip_tronco"],
	"pernas": [1, 2, "equip_pernas"],
	"pes": [1, 3, "equip_pes"],
	"maos": [0, 1, "equip_maos"],
	"acessorio_1": [2, 1, "equip_anel"],
	"acessorio_2": [2, 2, "equip_brinco"],
}

var aberto := false
var na_bancada := false  ## aberto pela bancada de trabalho (4 espaços)
var inventario: Inventario
var hud: Hud

var _marcas := {}
var _escolha := 0  ## qual das receitas possíveis (setinhas do resultado)
var _segurando: Variant = null  ## pilha presa no mouse
var _origem: Variant = null  ## de onde ela saiu
var _apertou_em: Variant = null  ## lugar onde o botão foi apertado (para arrastar)


func preparar(o_inventario: Inventario, o_hud: Hud) -> void:
	inventario = o_inventario
	hud = o_hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lugar: String in EQUIP:
		_marcas[lugar] = load(PASTA + EQUIP[lugar][2] + ".png")
	inventario.mudou.connect(queue_redraw)
	_mostrar(false)


func alternar() -> void:
	na_bancada = false
	_mostrar(not aberto)


## Abre a criação da bancada de trabalho (botão direito nela).
func abrir_na_bancada() -> void:
	na_bancada = true
	_mostrar(true)


func _mostrar(sim: bool) -> void:
	if not sim and _segurando != null:
		_devolver(_segurando)
		_segurando = null
	if not sim:
		for lugar: String in Inventario.BANCADA:
			if inventario.em(lugar) != null:
				_mover_para(lugar, Inventario.NA_BARRA, Inventario.ESPACOS)
				if inventario.em(lugar) != null:
					_mover_para(lugar, 0, Inventario.NA_BARRA)
				var sobra: Variant = inventario.em(lugar)
				if sobra != null:
					inventario.por(lugar, null)
					soltar_no_chao.emit(sobra["id"], sobra["quantidade"], int(sobra.get("uso", 0)))
	if sim != aberto:
		Sons.tocar("ui_abrir" if sim else "ui_fechar")
	aberto = sim
	visible = sim
	if not sim:
		na_bancada = false
	if hud != null:
		hud.barra_visivel = not sim
		hud.barra_em = Vector2(-1, -1)
		if sim:
			var p := _painel()
			hud.barra_em = Vector2(p.position.x, p.end.y + 6.0)
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


# --- onde fica cada coisa -------------------------------------------------

## O painel fica no meio da tela, com a barra de itens logo embaixo dele.
func _painel() -> Rect2:
	var barra := hud.tamanho_da_barra()
	var alto := BORDA + ROTULO + ALTO_DE_CIMA + BORDA + ROTULO + TAM * 2.0 + Hud.VAO + BORDA
	var tudo := alto + 6.0 + barra.y
	return Rect2(Vector2(round((size.x - barra.x) / 2.0), round((size.y - tudo) / 2.0)), Vector2(barra.x, alto))


func _topo_de_cima() -> Vector2:
	return _painel().position + Vector2(Hud.MARGEM, BORDA + ROTULO)


func _topo_da_bolsa() -> Vector2:
	return _topo_de_cima() + Vector2(0, ALTO_DE_CIMA + BORDA + ROTULO)


func _retangulo(lugar: Variant) -> Rect2:
	if lugar is int:
		if lugar < Inventario.NA_BARRA:
			return hud.retangulo_do_espaco(lugar)
		var k: int = lugar - Inventario.NA_BARRA
		return Rect2(_topo_da_bolsa() + Vector2(k % BOLSA_COLUNAS, k / BOLSA_COLUNAS) * PASSO, Vector2(TAM, TAM))
	var e: Array = EQUIP[lugar]
	return Rect2(_topo_de_cima() + Vector2(e[0], e[1]) * PASSO, Vector2(TAM, TAM))


func _lugar_em(ponto: Vector2) -> Variant:
	for i in Inventario.ESPACOS:
		if _retangulo(i).has_point(ponto):
			return i
	for lugar: String in EQUIP:
		if _retangulo(lugar).has_point(ponto):
			return lugar
	return null


func _dentro(ponto: Vector2) -> bool:
	return _painel().grow(4).has_point(ponto) or hud._moldura_da_barra().grow(4).has_point(ponto)


# --- mouse ----------------------------------------------------------------

func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		queue_redraw()
		return
	if not evento is InputEventMouseButton:
		return
	var botao := evento as InputEventMouseButton
	if botao.button_index != MOUSE_BUTTON_LEFT and botao.button_index != MOUSE_BUTTON_RIGHT:
		return
	accept_event()
	var direito := botao.button_index == MOUSE_BUTTON_RIGHT
	var ponto := botao.position
	var lugar: Variant = _lugar_em(ponto)
	queue_redraw()
	if not botao.pressed:
		# arrastar: soltou em outro lugar que não o do aperto
		if not direito and _segurando != null and _apertou_em != null and lugar != null and not _mesmo_lugar(lugar, _apertou_em):
			_largar_tudo(lugar)
		_apertou_em = null
		return
	_apertou_em = lugar
	if lugar == null:
		# clicou fora com uma pilha presa: vai para o chão
		if _segurando != null and not _dentro(ponto):
			soltar_no_chao.emit(_segurando["id"], _segurando["quantidade"], int(_segurando.get("uso", 0)))
			_segurando = null
		return
	if not direito and (botao.shift_pressed or botao.double_click):
		if _segurando != null and botao.double_click and _mesmo_lugar(lugar, _origem):
			_devolver(_segurando)
			_segurando = null
		if _segurando == null:
			_atalho(lugar)
		return
	if _segurando == null:
		if inventario.em(lugar) != null:
			_pegar(lugar, direito)
	elif direito:
		_largar_um(lugar)
	else:
		_largar_tudo(lugar)


func _pegar(lugar: Variant, metade: bool) -> void:
	var e: Dictionary = inventario.em(lugar)
	Sons.tocar("ui_arrastar", null, -2.0, 0.12)
	var quanto: int = e["quantidade"]
	if metade and quanto > 1:
		quanto = ceili(quanto / 2.0)
	_segurando = e.duplicate()
	_segurando["quantidade"] = quanto
	_origem = lugar
	if quanto >= e["quantidade"]:
		inventario.por(lugar, null)
	else:
		var fica: Dictionary = e.duplicate()
		fica["quantidade"] = e["quantidade"] - quanto
		inventario.por(lugar, fica)


## Larga a pilha presa no lugar: junta com igual, troca com diferente.
func _largar_tudo(destino: Variant) -> void:
	var pilha: Dictionary = _segurando
	if not inventario.aceita(destino, pilha["id"]):
		Sons.tocar("ui_erro", null, -4.0)
		return
	Sons.tocar("ui_soltar", null, -2.0, 0.1)
	var la: Variant = inventario.em(destino)
	if la == null or la["id"] == pilha["id"]:
		_segurando = inventario.juntar(destino, pilha)
		return
	# item diferente: troca, e o que estava lá fica preso no mouse
	inventario.por(destino, pilha)
	_segurando = la
	_origem = destino


## Botão direito com uma pilha presa: larga uma só.
func _largar_um(destino: Variant) -> void:
	var pilha: Dictionary = _segurando
	if not inventario.aceita(destino, pilha["id"]):
		return
	var la: Variant = inventario.em(destino)
	if la != null and la["id"] != pilha["id"]:
		return
	var resto: Variant = inventario.juntar(destino, {"id": pilha["id"], "quantidade": 1})
	if resto != null:
		return
	pilha["quantidade"] -= 1
	_segurando = null if pilha["quantidade"] <= 0 else pilha


func _mesmo_lugar(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


## Volta a pilha para onde saiu; o que não couber vai para outro espaço e,
## sem espaço, para o chão.
func _devolver(pilha: Dictionary) -> void:
	var resto: Variant = inventario.juntar(_origem, pilha) if _origem != null and inventario.aceita(_origem, pilha["id"]) else pilha
	while resto != null:
		var i := inventario.espaco_livre(resto["id"])
		if i < 0:
			soltar_no_chao.emit(resto["id"], resto["quantidade"], int(resto.get("uso", 0)))
			return
		resto = inventario.juntar(i, resto)


## Shift+clique (ou duplo clique).
func _atalho(lugar: Variant) -> void:
	var e: Variant = inventario.em(lugar)
	if e == null:
		return
	var equipa: String = Itens.dados(e["id"]).get("equipa", "")
	if lugar is String:
		_mover_para(lugar, Inventario.NA_BARRA, Inventario.ESPACOS)
		if inventario.em(lugar) != null:
			_mover_para(lugar, 0, Inventario.NA_BARRA)
		return
	if not equipa.is_empty():
		var alvo := equipa
		if equipa == "acessorio":
			alvo = "acessorio_2" if inventario.em("acessorio_1") != null and inventario.em("acessorio_2") == null else "acessorio_1"
		var antes: Variant = inventario.em(alvo)
		var veste: Dictionary = e.duplicate()
		veste["quantidade"] = 1
		inventario.por(alvo, veste)
		inventario.por(lugar, null if e["quantidade"] <= 1 else {"id": e["id"], "quantidade": e["quantidade"] - 1})
		if antes != null:
			_origem = lugar
			_devolver(antes)
		return
	if lugar < Inventario.NA_BARRA:
		_mover_para(lugar, Inventario.NA_BARRA, Inventario.ESPACOS)
	else:
		_mover_para(lugar, 0, Inventario.NA_BARRA)


## Leva o que está no lugar para os espaços de "de" a "ate", o quanto couber.
func _mover_para(lugar: Variant, de: int, ate: int) -> void:
	var pilha: Variant = inventario.em(lugar)
	inventario.por(lugar, null)
	while pilha != null:
		var i := inventario.espaco_livre(pilha["id"], de, ate)
		if i < 0:
			break
		pilha = inventario.juntar(i, pilha)
	if pilha != null:
		inventario.juntar(lugar, pilha)


# --- desenho --------------------------------------------------------------

func _draw() -> void:
	if not aberto:
		return
	var mouse := get_local_mouse_position()
	var sob: Variant = _lugar_em(mouse)
	var p := _painel()
	Estilo.moldura(self, p)
	var cima := _topo_de_cima()
	Estilo.texto(self, cima + Vector2(0, -7), "Equipamento", 16)
	Estilo.texto(self, Vector2(_canto_da_ficha().x, cima.y - 7), "Ficha", 16)
	Estilo.texto(self, _topo_da_bolsa() + Vector2(0, -7), "Bolsa", 16)
	# linha que separa a parte de cima da bolsa
	var y := _topo_da_bolsa().y - ROTULO - BORDA / 2.0
	draw_line(Vector2(p.position.x + 10, y), Vector2(p.end.x - 10, y), Estilo.BORDA_ESCURA, 2.0)
	draw_line(Vector2(p.position.x + 10, y + 2), Vector2(p.end.x - 10, y + 2), Estilo.BORDA, 1.0)

	_desenhar_boneco()
	for lugar: String in EQUIP:
		var r := _retangulo(lugar)
		Estilo.espaco(self, r, _mesmo_lugar(sob, lugar))
		if inventario.em(lugar) == null:
			draw_texture_rect(_marcas[lugar], r.grow(-r.size.x * 0.2), false, Color(1, 1, 1, 0.22))
		Estilo.pilha(self, inventario.em(lugar), r)
	for i in range(Inventario.NA_BARRA, Inventario.ESPACOS):
		var r := _retangulo(i)
		Estilo.espaco(self, r, _mesmo_lugar(sob, i))
		Estilo.pilha(self, inventario.em(i), r)
	_desenhar_ficha()
	hud.desenhar_barra(self, sob if sob is int and sob < Inventario.NA_BARRA else -1)
	if _segurando != null:
		Estilo.pilha(self, _segurando, Rect2(mouse - Vector2(TAM, TAM) / 2.0, Vector2(TAM, TAM)))
	elif sob != null and inventario.em(sob) != null:
		_desenhar_nome(inventario.em(sob), mouse)


## O nome do item sob o mouse (e a durabilidade, se gasta).
func _desenhar_nome(e: Dictionary, mouse: Vector2) -> void:
	var texto: String = Itens.dados(e["id"]).get("nome", e["id"])
	var dura := Itens.dura(e["id"])
	if dura > 0:
		texto += "  (%d/%d)" % [dura - int(e.get("uso", 0)), dura]
	var w := Estilo.largura(texto, 15) + 18.0
	var r := Rect2(mouse + Vector2(16, 14), Vector2(w, 28))
	Estilo.moldura(self, r, 0.95)
	Estilo.texto(self, r.position + Vector2(9, 20), texto, 15)


func _canto_da_ficha() -> Vector2:
	return _topo_de_cima() + Vector2(PASSO * 3.0 + 40.0, 0)


## Ao lado do boneco: vida, resistência, nível e o que está vestido.
func _desenhar_ficha() -> void:
	var c := _canto_da_ficha()
	var largura := _painel().end.x - Hud.MARGEM - c.x
	var caixa := Rect2(c, Vector2(largura, ALTO_DE_CIMA))
	draw_rect(caixa, Color(Estilo.ESPACO_FUNDO, 0.6))
	draw_rect(caixa, Estilo.BORDA, false, 1.0)
	var j: Jogador = hud.jogador if hud != null else null
	if j == null:
		return
	var x := c.x + 18.0
	var y := c.y + 30.0
	Estilo.texto(self, Vector2(x, y), "Vida", 17)
	var barra := Rect2(Vector2(x + 110, y - 14), Vector2(minf(largura - 230.0, 240.0), 16))
	Estilo.barra(self, barra, j.vida / j.vida_max, Estilo.VIDA, Estilo.VIDA_LUZ)
	var vida := "%d / %d" % [roundi(j.vida), roundi(j.vida_max)]
	Estilo.texto(self, Vector2(barra.end.x + 10, y), vida, 15, Estilo.TEXTO_APAGADO)
	y += 32.0
	Estilo.texto(self, Vector2(x, y), "Resistência", 17)
	Estilo.texto(self, Vector2(x + 110, y), "%d%%" % roundi(j.resistencia * 100.0), 17, Estilo.DESTAQUE)
	y += 30.0
	Estilo.texto(self, Vector2(x, y), "Nível", 17)
	Estilo.texto(self, Vector2(x + 110, y), str(j.nivel), 17, Estilo.DESTAQUE)
	y += 30.0
	var bonus := []
	var dano := Habilidades.efeito(j.habilidades, "dano")
	if dano > 0.0:
		bonus.append("+%d%% de dano" % roundi(dano * 100.0))
	var rapidez := Habilidades.efeito(j.habilidades, "velocidade")
	if rapidez > 0.0:
		bonus.append("+%d%% de velocidade" % roundi(rapidez * 100.0))
	if not bonus.is_empty():
		Estilo.texto(self, Vector2(x, y), "Habilidades: " + ", ".join(bonus), 14, Estilo.TEXTO_APAGADO)
		y += 26.0
	# as peças vestidas
	for lugar: String in ["cabeca", "tronco", "pernas", "pes"]:
		var e: Variant = inventario.em(lugar)
		if e == null:
			continue
		var arm: Dictionary = Itens.dados(e["id"]).get("armadura", {})
		var linha := "%s: +%d de vida, %d%%" % [Itens.dados(e["id"])["nome"], roundi(float(arm.get("vida", 0.0))), roundi(float(arm.get("resistencia", 0.0)) * 100.0)]
		Estilo.texto(self, Vector2(x, y), linha, 13, Estilo.TEXTO_APAGADO)
		y += 20.0
	var dica := "C: criação e livro de receitas  ·  Shift+clique: manda direto"
	Estilo.texto(self, Vector2(x, caixa.end.y - 12), dica, 13, Estilo.TEXTO_APAGADO)


## Um boneco bem apagado atrás dos espaços do equipamento.
func _desenhar_boneco() -> void:
	var meio := _retangulo("tronco").get_center()
	var cor := Color(Estilo.BORDA_CLARA, 0.12)
	draw_circle(_retangulo("cabeca").get_center(), TAM * 0.62, cor)
	draw_rect(Rect2(meio - Vector2(TAM * 0.75, TAM * 0.6), Vector2(TAM * 1.5, TAM * 1.4)), cor)
	draw_line(meio + Vector2(-TAM * 0.75, -TAM * 0.4), _retangulo("maos").get_center(), cor, TAM * 0.35)
	draw_line(meio + Vector2(TAM * 0.75, -TAM * 0.4), _retangulo("acessorio_1").get_center(), cor, TAM * 0.35)
	for lado in [-1.0, 1.0]:
		draw_line(_retangulo("pernas").get_center() + Vector2(lado * TAM * 0.3, -TAM * 0.3), _retangulo("pes").get_center() + Vector2(lado * TAM * 0.3, 0), cor, TAM * 0.4)
