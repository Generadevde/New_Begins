class_name PainelInventario
extends Control
## O inventário que abre no TAB: à esquerda os 6 lugares de equipamento
## (cabeça, tronco, pernas, mãos e dois acessórios), à direita os 20 espaços
## da bolsa. A barra de itens de baixo também vale enquanto ele está aberto.
##
##   arrastar       leva o item de um lugar para outro (junta pilhas iguais,
##                  troca de lugar com um item diferente)
##   Shift+arrastar leva só metade da pilha
##   duplo clique   equipa o que é de vestir; o resto pula entre a barra e a
##                  bolsa; o que está equipado volta para a bolsa
##   soltar fora    joga o item no chão
##
## Em cima do painel ficam as abas: Inventário e Criação (as receitas da
## criação ainda não existem).

signal soltar_no_chao(id: String, quantidade: int)

const PASTA := "res://arte/hud/"
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const ESCALA := 2.0
const ESPACO := Vector2(34, 36)  ## tamanho de um espaço na arte, antes da escala
const BOLSA_INICIO := Vector2(155, 41)  ## canto do primeiro espaço da bolsa no painel
const BOLSA_PASSO := Vector2(38, 40)
const BOLSA_COLUNAS := 5
const EQUIP_INICIO := Vector2(37, 54)
const EQUIP_PASSO := Vector2(48, 48)
## lugar de equipamento -> (coluna, linha) e desenho que marca o lugar vazio
const EQUIP := {
	"cabeca": [0, 0, "equip_cabeca"],
	"tronco": [0, 1, "equip_tronco"],
	"pernas": [0, 2, "equip_pernas"],
	"maos": [1, 0, "equip_maos"],
	"acessorio_1": [1, 1, "equip_anel"],
	"acessorio_2": [1, 2, "equip_brinco"],
}

const ABAS := [["inventario", "Inventário"], ["criacao", "Criação"]]
const ABA_INICIO := Vector2(26, -21)  ## canto da primeira aba no painel (acima dele)
const ABA_PASSO := 94.0

var aberto := false
var aba := "inventario"
var inventario: Inventario
var hud: Hud

var _painel: Texture2D
var _textura_aba: Texture2D
var _fundo_espaco: Texture2D
var _marcas := {}
var _segurando: Variant = null  ## pilha presa no mouse
var _origem: Variant = null  ## de onde ela saiu


func preparar(o_inventario: Inventario, o_hud: Hud) -> void:
	inventario = o_inventario
	hud = o_hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel = load(PASTA + "inventario.png")
	_fundo_espaco = load(PASTA + "espaco.png")
	_textura_aba = load(PASTA + "aba.png")
	for lugar: String in EQUIP:
		_marcas[lugar] = load(PASTA + EQUIP[lugar][2] + ".png")
	inventario.mudou.connect(queue_redraw)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mostrar(false)


func alternar() -> void:
	_mostrar(not aberto)


func _mostrar(sim: bool) -> void:
	if not sim and _segurando != null:
		_devolver(_segurando)
		_segurando = null
	aberto = sim
	visible = sim
	if sim:
		aba = "inventario"
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


# --- onde fica cada coisa -------------------------------------------------

func _canto_do_painel() -> Vector2:
	var tamanho := _painel.get_size() * ESCALA
	var base := hud.topo_das_barras() if hud else size.y
	return Vector2(round((size.x - tamanho.x) / 2.0), round(base - tamanho.y - 8.0))


func _retangulo_da_aba(i: int) -> Rect2:
	var p := ABA_INICIO + Vector2(i * ABA_PASSO, 0)
	return Rect2(_canto_do_painel() + p * ESCALA, _textura_aba.get_size() * ESCALA)


func _retangulo(lugar: Variant) -> Rect2:
	var canto := _canto_do_painel()
	if lugar is int:
		if lugar < Inventario.NA_BARRA:
			return hud.retangulo_do_espaco(lugar)
		var k: int = lugar - Inventario.NA_BARRA
		var p := BOLSA_INICIO + Vector2(k % BOLSA_COLUNAS, k / BOLSA_COLUNAS) * BOLSA_PASSO
		return Rect2(canto + p * ESCALA, ESPACO * ESCALA)
	var e: Array = EQUIP[lugar]
	var q := EQUIP_INICIO + Vector2(e[0], e[1]) * EQUIP_PASSO
	return Rect2(canto + q * ESCALA, ESPACO * ESCALA)


func _lugar_em(ponto: Vector2) -> Variant:
	var ate := Inventario.ESPACOS if aba == "inventario" else Inventario.NA_BARRA
	for i in ate:
		if _retangulo(i).has_point(ponto):
			return i
	if aba != "inventario":
		return null
	for lugar: String in EQUIP:
		if _retangulo(lugar).has_point(ponto):
			return lugar
	return null


func _dentro_do_painel(ponto: Vector2) -> bool:
	if Rect2(_canto_do_painel(), _painel.get_size() * ESCALA).has_point(ponto):
		return true
	for i in ABAS.size():
		if _retangulo_da_aba(i).has_point(ponto):
			return true
	return false


# --- mouse ----------------------------------------------------------------

func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		queue_redraw()
		return
	if not (evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	# clique numa aba troca de aba
	if evento.pressed and _segurando == null:
		for i in ABAS.size():
			if _retangulo_da_aba(i).has_point(evento.position):
				aba = ABAS[i][0]
				queue_redraw()
				return
	var lugar: Variant = _lugar_em(evento.position)
	if evento.pressed:
		if evento.double_click:
			if _segurando != null:
				_devolver(_segurando)
				_segurando = null
			if lugar != null:
				_atalho(lugar)
		elif lugar != null and inventario.em(lugar) != null:
			_pegar(lugar, evento.shift_pressed)
	elif _segurando != null:
		_largar(lugar, evento.position)
	queue_redraw()


func _pegar(lugar: Variant, metade: bool) -> void:
	var e: Dictionary = inventario.em(lugar)
	var quanto: int = e["quantidade"]
	if metade and quanto > 1:
		quanto = ceili(quanto / 2.0)
	_segurando = {"id": e["id"], "quantidade": quanto}
	_origem = lugar
	if quanto >= e["quantidade"]:
		inventario.por(lugar, null)
	else:
		inventario.por(lugar, {"id": e["id"], "quantidade": e["quantidade"] - quanto})


func _largar(destino: Variant, ponto: Vector2) -> void:
	var pilha: Dictionary = _segurando
	_segurando = null
	if destino == null:
		if not _dentro_do_painel(ponto) and not _sobre_a_barra(ponto):
			soltar_no_chao.emit(pilha["id"], pilha["quantidade"])
		else:
			_devolver(pilha)
		return
	if _mesmo_lugar(destino, _origem) or not inventario.aceita(destino, pilha["id"]):
		_devolver(pilha)
		return
	var la: Variant = inventario.em(destino)
	if la == null or la["id"] == pilha["id"]:
		var resto: Variant = inventario.juntar(destino, pilha)
		if resto != null:
			_devolver(resto)
		return
	# item diferente: troca de lugar, se a pilha saiu inteira e o outro cabe lá
	if inventario.em(_origem) == null and inventario.aceita(_origem, la["id"]):
		inventario.por(destino, pilha)
		inventario.por(_origem, la)
	else:
		_devolver(pilha)


func _mesmo_lugar(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


func _sobre_a_barra(ponto: Vector2) -> bool:
	var r := hud.retangulo_do_espaco(0).merge(hud.retangulo_do_espaco(Inventario.NA_BARRA - 1))
	return r.grow(12).has_point(ponto)


## Volta a pilha para onde saiu; o que não couber vai para outro espaço e,
## sem espaço, para o chão.
func _devolver(pilha: Dictionary) -> void:
	var resto: Variant = inventario.juntar(_origem, pilha) if _origem != null and inventario.aceita(_origem, pilha["id"]) else pilha
	while resto != null:
		var i := inventario.espaco_livre(resto["id"])
		if i < 0:
			soltar_no_chao.emit(resto["id"], resto["quantidade"])
			return
		resto = inventario.juntar(i, resto)


## Duplo clique.
func _atalho(lugar: Variant) -> void:
	var e: Variant = inventario.em(lugar)
	if e == null:
		return
	var equipa: String = Itens.dados(e["id"]).get("equipa", "")
	if lugar is String:
		_mover_para(lugar, Inventario.NA_BARRA, Inventario.ESPACOS)
		return
	if not equipa.is_empty():
		var alvo := equipa
		if equipa == "acessorio":
			alvo = "acessorio_2" if inventario.em("acessorio_1") != null and inventario.em("acessorio_2") == null else "acessorio_1"
		var antes: Variant = inventario.em(alvo)
		inventario.por(alvo, {"id": e["id"], "quantidade": 1})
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
	var canto := _canto_do_painel()
	# abas: a escolhida fica clara e encostada no painel; a outra, mais escura
	for i in ABAS.size():
		var r := _retangulo_da_aba(i)
		var ativa: bool = ABAS[i][0] == aba
		if not ativa:
			r.position.y += 4.0
		draw_texture_rect(_textura_aba, r, false, Color.WHITE if ativa else Color(0.6, 0.55, 0.5))
		var texto: String = ABAS[i][1]
		var tam := 20
		var largura := FONTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var pos := r.position + Vector2((r.size.x - largura) / 2.0, r.size.y / 2.0 + 7.0)
		draw_string(FONTE, pos + Vector2(1, 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.9))
		draw_string(FONTE, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("f3e3bd") if ativa else Color("a89a80"))
	draw_texture_rect(_painel, Rect2(canto, _painel.get_size() * ESCALA), false)
	var mouse := get_local_mouse_position()
	var sob: Variant = _lugar_em(mouse)
	if aba == "criacao":
		var aviso := "Nenhuma receita ainda"
		var lt := FONTE.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var meio := canto + _painel.get_size() * ESCALA / 2.0
		draw_string(FONTE, meio - Vector2(lt / 2.0, -8.0), aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.95, 0.89, 0.74, 0.45))
		if sob != null:
			draw_rect(_retangulo(sob).grow(-1), Color("ffd76a"), false, 2.0)
		if _segurando != null:
			_desenhar_pilha(_segurando, Rect2(mouse - ESPACO * ESCALA / 2.0, ESPACO * ESCALA), true)
		return
	for i in range(Inventario.NA_BARRA, Inventario.ESPACOS):
		draw_texture_rect(_fundo_espaco, _retangulo(i), false)
	for lugar: String in EQUIP:
		var r := _retangulo(lugar)
		draw_texture_rect(_fundo_espaco, r, false)
		if inventario.em(lugar) == null:
			_desenhar_no_meio(_marcas[lugar], r, Color(1, 1, 1, 0.35))
	for i in range(Inventario.NA_BARRA, Inventario.ESPACOS):
		_desenhar_pilha(inventario.em(i), _retangulo(i), true)
	for lugar: String in EQUIP:
		_desenhar_pilha(inventario.em(lugar), _retangulo(lugar), true)
	if sob != null:
		var r := _retangulo(sob)
		draw_rect(r.grow(-1), Color("ffd76a"), false, 2.0)
	if _segurando != null:
		var t := Rect2(mouse - ESPACO * ESCALA / 2.0, ESPACO * ESCALA)
		_desenhar_pilha(_segurando, t, true)


func _desenhar_pilha(pilha: Variant, r: Rect2, conta: bool) -> void:
	if pilha == null:
		return
	_desenhar_no_meio(Itens.icone(pilha["id"]), r.grow(-4.0 * ESCALA), Color.WHITE)
	if conta and pilha["quantidade"] > 1:
		var texto := str(pilha["quantidade"])
		var tam := 22
		var largura := FONTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var pos := r.end - Vector2(largura + 5, 6)
		draw_string(FONTE, pos + Vector2(2, 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.BLACK)
		draw_string(FONTE, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)


## Desenha a figura inteira dentro do retângulo, sem deformar, no meio.
func _desenhar_no_meio(t: Texture2D, r: Rect2, cor: Color) -> void:
	var s := t.get_size()
	var fator := floorf(minf(r.size.x / s.x, r.size.y / s.y) * 2.0) / 2.0
	fator = maxf(fator, 0.5)
	var tam := s * fator
	draw_texture_rect(t, Rect2(r.position + (r.size - tam) / 2.0, tam), false, cor)
