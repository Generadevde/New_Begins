class_name PainelInventario
extends Control
## O inventário que abre no TAB, num painel só: à esquerda os 6 lugares de
## equipamento (cabeça, tronco, pernas, mãos e dois acessórios), no meio os 20
## espaços da bolsa, à direita a criação (3 espaços, o resultado e o botão
## Criar). A barra de itens de baixo também vale enquanto ele está aberto.
##
##   arrastar       leva o item de um lugar para outro (junta pilhas iguais,
##                  troca de lugar com um item diferente)
##   Shift+arrastar leva só metade da pilha
##   duplo clique   equipa o que é de vestir; o resto pula entre a barra e a
##                  bolsa; o que está equipado volta para a bolsa
##   soltar fora    joga o item no chão
##
## Se os itens servirem para mais de uma receita, aparecem setinhas dos dois
## lados do resultado para escolher qual criar.
##
## Criação: põe os itens nos 3 espaços (4 perto de uma bancada de trabalho
## construída), em qualquer ordem e quantidade. Se
## bater com uma receita (Receitas), o resultado aparece e o botão Criar
## acende; senão o botão fica apagado e nada acontece. Fechar o painel devolve
## à bolsa o que estiver nos 3 espaços.

signal soltar_no_chao(id: String, quantidade: int)

const PASTA := "res://arte/hud/"
const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")
const ESCALA := 2.0
const ESPACO := Vector2(34, 36)  ## tamanho de um espaço na arte, antes da escala
const BOLSA_INICIO := Vector2(153, 41)  ## canto do primeiro espaço da bolsa no painel
const BOLSA_PASSO := Vector2(38, 40)
const BOLSA_COLUNAS := 5
const EQUIP_INICIO := Vector2(37, 53)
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

## criação, na arte do painel antes da escala. Com 3 espaços eles ficam em
## fila; perto de uma bancada são 4, em 2 por 2, e o resto desce um pouco.
const CRIACAO_3 := {
	"espacos": [Vector2(368, 54), Vector2(405, 54), Vector2(442, 54)],
	"seta": Vector2(422, 95), "resultado": Vector2(405, 114), "botao": Vector2(377, 160),
}
const CRIACAO_4 := {
	"espacos": [Vector2(386, 44), Vector2(424, 44), Vector2(386, 82), Vector2(424, 82)],
	"seta": Vector2(422, 121), "resultado": Vector2(405, 136), "botao": Vector2(377, 175),
}

var aberto := false
var inventario: Inventario
var hud: Hud

var _painel: Texture2D
var _textura_botao: Texture2D
var _fundo_espaco: Texture2D
var _marcas := {}
var _escolha := 0  ## qual das receitas possíveis (setinhas do resultado)
var _segurando: Variant = null  ## pilha presa no mouse
var _origem: Variant = null  ## de onde ela saiu


func preparar(o_inventario: Inventario, o_hud: Hud) -> void:
	inventario = o_inventario
	hud = o_hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel = load(PASTA + "inventario.png")
	_fundo_espaco = load(PASTA + "espaco.png")
	_textura_botao = load(PASTA + "aba.png")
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
	if not sim:
		for lugar: String in Inventario.BANCADA:
			if inventario.em(lugar) != null:
				_mover_para(lugar, Inventario.NA_BARRA, Inventario.ESPACOS)
				if inventario.em(lugar) != null:
					_mover_para(lugar, 0, Inventario.NA_BARRA)
				var sobra: Variant = inventario.em(lugar)
				if sobra != null:
					inventario.por(lugar, null)
					soltar_no_chao.emit(sobra["id"], sobra["quantidade"])
	aberto = sim
	visible = sim
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


# --- onde fica cada coisa -------------------------------------------------

func _canto_do_painel() -> Vector2:
	var tamanho := _painel.get_size() * ESCALA
	var base := hud.topo_das_barras() if hud else size.y
	return Vector2(round((size.x - tamanho.x) / 2.0), round(base - tamanho.y - 8.0))


## Perto de uma bancada construída a criação tem 4 espaços.
func _na_bancada_de_trabalho() -> bool:
	return hud != null and hud.jogador != null and Construcao.bancada_perto(get_tree(), hud.jogador.global_position)


func _criacao() -> Dictionary:
	return CRIACAO_4 if _na_bancada_de_trabalho() else CRIACAO_3


func _espacos_de_criacao() -> Array:
	return Inventario.BANCADA if _na_bancada_de_trabalho() else Inventario.BANCADA.slice(0, 3)


func _retangulo_do_botao() -> Rect2:
	return Rect2(_canto_do_painel() + _criacao()["botao"] * ESCALA, _textura_botao.get_size() * ESCALA)


func _retangulo_do_resultado() -> Rect2:
	return Rect2(_canto_do_painel() + _criacao()["resultado"] * ESCALA, ESPACO * ESCALA)


func _retangulo(lugar: Variant) -> Rect2:
	var canto := _canto_do_painel()
	if lugar is int:
		if lugar < Inventario.NA_BARRA:
			return hud.retangulo_do_espaco(lugar)
		var k: int = lugar - Inventario.NA_BARRA
		var p := BOLSA_INICIO + Vector2(k % BOLSA_COLUNAS, k / BOLSA_COLUNAS) * BOLSA_PASSO
		return Rect2(canto + p * ESCALA, ESPACO * ESCALA)
	if String(lugar).begins_with("bancada_"):
		var lista: Array = _criacao()["espacos"]
		var k := mini(Inventario.BANCADA.find(lugar), lista.size() - 1)
		return Rect2(canto + lista[k] * ESCALA, ESPACO * ESCALA)
	var e: Array = EQUIP[lugar]
	var q := EQUIP_INICIO + Vector2(e[0], e[1]) * EQUIP_PASSO
	return Rect2(canto + q * ESCALA, ESPACO * ESCALA)


func _lugar_em(ponto: Vector2) -> Variant:
	for i in Inventario.ESPACOS:
		if _retangulo(i).has_point(ponto):
			return i
	for lugar: String in EQUIP:
		if _retangulo(lugar).has_point(ponto):
			return lugar
	for lugar: String in _espacos_de_criacao():
		if _retangulo(lugar).has_point(ponto):
			return lugar
	return null


func _dentro_do_painel(ponto: Vector2) -> bool:
	return Rect2(_canto_do_painel(), _painel.get_size() * ESCALA).has_point(ponto)


# --- criação --------------------------------------------------------------

## O que está nos 3 espaços de criação, somado por item.
func _na_bancada() -> Dictionary:
	var soma := {}
	for lugar: String in Inventario.BANCADA:
		var e: Variant = inventario.em(lugar)
		if e != null:
			soma[e["id"]] = int(soma.get(e["id"], 0)) + int(e["quantidade"])
	return soma


func _receitas() -> Array[Dictionary]:
	return Receitas.todas(_na_bancada(), _na_bancada_de_trabalho())


func _receita() -> Dictionary:
	var lista := _receitas()
	if lista.is_empty():
		return {}
	return lista[posmod(_escolha, lista.size())]


func _setinhas() -> Array[Rect2]:
	var r := _retangulo_do_resultado()
	var tam := Vector2(26, r.size.y)
	return [Rect2(r.position - Vector2(tam.x + 6, 0), tam), Rect2(Vector2(r.end.x + 6, r.position.y), tam)]


## Botão Criar: gasta o que a receita pede e põe o resultado na bolsa (ou no
## chão, se não couber).
func criar() -> bool:
	var receita := _receita()
	if receita.is_empty():
		return false
	var entra: Dictionary = receita["entra"]
	for id: String in entra:
		var falta: int = entra[id]
		for lugar: String in Inventario.BANCADA:
			var e: Variant = inventario.em(lugar)
			if falta <= 0 or e == null or e["id"] != id:
				continue
			var tira := mini(falta, int(e["quantidade"]))
			falta -= tira
			inventario.por(lugar, null if tira >= int(e["quantidade"]) else {"id": id, "quantidade": int(e["quantidade"]) - tira})
	var sai: Dictionary = receita["sai"]
	var sobra := inventario.adicionar(sai["id"], int(sai.get("quantidade", 1)))
	if sobra > 0:
		soltar_no_chao.emit(sai["id"], sobra)
	return true


# --- mouse ----------------------------------------------------------------

func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		queue_redraw()
		return
	if not (evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if evento.pressed and _segurando == null and _retangulo_do_botao().has_point(evento.position):
		criar()
		queue_redraw()
		return
	if evento.pressed and _segurando == null and _receitas().size() > 1:
		var setas := _setinhas()
		for k in 2:
			if setas[k].has_point(evento.position):
				_escolha += -1 if k == 0 else 1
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
	draw_texture_rect(_painel, Rect2(canto, _painel.get_size() * ESCALA), false)
	var mouse := get_local_mouse_position()
	var sob: Variant = _lugar_em(mouse)
	for i in range(Inventario.NA_BARRA, Inventario.ESPACOS):
		draw_texture_rect(_fundo_espaco, _retangulo(i), false)
	for lugar: String in EQUIP:
		var r := _retangulo(lugar)
		draw_texture_rect(_fundo_espaco, r, false)
		if inventario.em(lugar) == null:
			_desenhar_no_meio(_marcas[lugar], r, Color(1, 1, 1, 0.35))
	for lugar: String in _espacos_de_criacao():
		draw_texture_rect(_fundo_espaco, _retangulo(lugar), false)
	for i in range(Inventario.NA_BARRA, Inventario.ESPACOS):
		_desenhar_pilha(inventario.em(i), _retangulo(i), true)
	for lugar: String in EQUIP:
		_desenhar_pilha(inventario.em(lugar), _retangulo(lugar), true)
	for lugar: String in _espacos_de_criacao():
		_desenhar_pilha(inventario.em(lugar), _retangulo(lugar), true)
	_desenhar_criacao(canto, mouse)
	if sob != null:
		var r := _retangulo(sob)
		draw_rect(r.grow(-1), Color("ffd76a"), false, 2.0)
	if _segurando != null:
		var t := Rect2(mouse - ESPACO * ESCALA / 2.0, ESPACO * ESCALA)
		_desenhar_pilha(_segurando, t, true)


## Seta, espaço do resultado e botão Criar (apagado sem receita).
func _desenhar_criacao(canto: Vector2, mouse: Vector2) -> void:
	var ouro := Color("d9a441")
	var topo: Vector2 = canto + _criacao()["seta"] * ESCALA
	draw_rect(Rect2(topo + Vector2(-2, 0), Vector2(4, 12)), ouro)
	draw_colored_polygon(PackedVector2Array([topo + Vector2(-9, 12), topo + Vector2(9, 12), topo + Vector2(0, 22)]), ouro)
	var resultado := _retangulo_do_resultado()
	draw_texture_rect(_fundo_espaco, resultado, false)
	var receita := _receita()
	if not receita.is_empty():
		var sai: Dictionary = receita["sai"]
		_desenhar_pilha({"id": sai["id"], "quantidade": int(sai.get("quantidade", 1))}, resultado, true)
	# mais de uma receita possível: setinhas para escolher
	if _receitas().size() > 1:
		var setas := _setinhas()
		for k in 2:
			var a := setas[k]
			var sobre_seta := a.has_point(mouse)
			var cor := Color("ffd76a") if sobre_seta else ouro
			var m := a.get_center()
			var d := -1.0 if k == 0 else 1.0
			draw_colored_polygon(PackedVector2Array([m + Vector2(-8 * d, -12), m + Vector2(-8 * d, 12), m + Vector2(9 * d, 0)]), cor)
	var botao := _retangulo_do_botao()
	var pode := not receita.is_empty()
	var sobre := pode and botao.has_point(mouse)
	var tinta := Color.WHITE if pode else Color(0.45, 0.42, 0.4)
	if sobre:
		tinta = Color(1.15, 1.1, 1.0)
	draw_texture_rect(_textura_botao, botao, false, tinta)
	var texto := "Criar"
	var tam := 20
	var largura := FONTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := botao.position + Vector2((botao.size.x - largura) / 2.0, botao.size.y / 2.0 + 7.0)
	draw_string(FONTE, pos + Vector2(1, 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.9))
	draw_string(FONTE, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("f3e3bd") if pode else Color("7d7364"))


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
