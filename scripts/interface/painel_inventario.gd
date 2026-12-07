class_name PainelInventario
extends Control
## O inventário que abre no TAB, no jeito do Minecraft: em cima o equipamento
## (cabeça, tronco, pernas, mãos e dois acessórios) e a criação; no meio a
## bolsa (20 espaços); embaixo a própria barra de itens, no mesmo lugar dela.
##
##   clique         pega a pilha inteira (fica presa no mouse); outro clique
##                  larga ali (junta pilhas iguais, troca com item diferente)
##   arrastar       também funciona: aperta num lugar e solta em outro
##   botão direito  pega metade; segurando uma pilha, larga uma de cada vez
##   Shift+clique   (ou duplo clique) manda direto: barra <-> bolsa, veste o
##                  que é de vestir, tira o que está vestido
##   clicar fora    com uma pilha presa, joga ela no chão
##
## Criação: põe os itens nos espaços de criação (3; o 4º só perto de uma
## bancada de trabalho construída), em qualquer ordem e quantidade. Se bater
## com uma receita (Receitas), o resultado aparece. Clicar no resultado ou no
## botão Criar cria uma vez; Shift+clique no resultado cria o máximo que der.
## Se os itens servirem para mais de uma receita, as setinhas em cima do
## resultado escolhem qual. Fechar o painel devolve o que estiver na criação.

signal soltar_no_chao(id: String, quantidade: int)

const PASTA := "res://arte/hud/"
const TAM := Hud.ESPACO
const PASSO := Hud.ESPACO + Hud.VAO
const BOLSA_COLUNAS := 10
const BORDA := 14.0
const ROTULO := 22.0
const ALTO_DE_CIMA := TAM * 3.0 + Hud.VAO * 2.0
## lugar de equipamento -> (coluna, linha) e desenho que marca o lugar vazio
const EQUIP := {
	"cabeca": [0, 0, "equip_cabeca"],
	"tronco": [0, 1, "equip_tronco"],
	"pernas": [0, 2, "equip_pernas"],
	"maos": [1, 0, "equip_maos"],
	"acessorio_1": [1, 1, "equip_anel"],
	"acessorio_2": [1, 2, "equip_brinco"],
}

var aberto := false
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
	if hud != null:
		hud.barra_visivel = not sim
	mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


# --- onde fica cada coisa -------------------------------------------------

func _painel() -> Rect2:
	var barra := hud._moldura_da_barra()
	var alto := BORDA + ROTULO + ALTO_DE_CIMA + BORDA + ROTULO + TAM * 2.0 + Hud.VAO + BORDA
	return Rect2(Vector2(barra.position.x, barra.position.y - alto - 6.0), Vector2(barra.size.x, alto))


func _topo_de_cima() -> Vector2:
	return _painel().position + Vector2(Hud.MARGEM, BORDA + ROTULO)


func _topo_da_bolsa() -> Vector2:
	return _topo_de_cima() + Vector2(0, ALTO_DE_CIMA + BORDA + ROTULO)


## Perto de uma bancada construída a criação tem 4 espaços.
func _na_bancada_de_trabalho() -> bool:
	return hud != null and hud.jogador != null and Construcao.bancada_perto(get_tree(), hud.jogador.global_position)


func _espacos_de_criacao() -> Array:
	return Inventario.BANCADA if _na_bancada_de_trabalho() else Inventario.BANCADA.slice(0, 3)


func _canto_da_criacao() -> Vector2:
	return _topo_de_cima() + Vector2(PASSO * 4.6, (ALTO_DE_CIMA - (TAM * 2.0 + Hud.VAO)) / 2.0)


func _retangulo_do_resultado() -> Rect2:
	var grade := _canto_da_criacao()
	return Rect2(grade + Vector2(PASSO * 2.0 + 64.0, (TAM + Hud.VAO) / 2.0 - 6.0), Vector2(TAM, TAM))


func _retangulo_do_botao() -> Rect2:
	var r := _retangulo_do_resultado()
	return Rect2(Vector2(r.get_center().x - 55.0, r.end.y + 12.0), Vector2(110, 32))


func _setinhas() -> Array[Rect2]:
	var r := _retangulo_do_resultado()
	var y := r.position.y - 30.0
	return [Rect2(Vector2(r.position.x - 4, y), Vector2(22, 24)), Rect2(Vector2(r.end.x - 18, y), Vector2(22, 24))]


func _retangulo(lugar: Variant) -> Rect2:
	if lugar is int:
		if lugar < Inventario.NA_BARRA:
			return hud.retangulo_do_espaco(lugar)
		var k: int = lugar - Inventario.NA_BARRA
		return Rect2(_topo_da_bolsa() + Vector2(k % BOLSA_COLUNAS, k / BOLSA_COLUNAS) * PASSO, Vector2(TAM, TAM))
	if String(lugar).begins_with("bancada_"):
		var k := Inventario.BANCADA.find(lugar)
		return Rect2(_canto_da_criacao() + Vector2(k % 2, k / 2) * PASSO, Vector2(TAM, TAM))
	var e: Array = EQUIP[lugar]
	return Rect2(_topo_de_cima() + Vector2(e[0], e[1]) * PASSO, Vector2(TAM, TAM))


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


func _dentro(ponto: Vector2) -> bool:
	return _painel().grow(4).has_point(ponto) or hud._moldura_da_barra().grow(4).has_point(ponto)


# --- criação --------------------------------------------------------------

## O que está nos espaços de criação, somado por item.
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


## Gasta o que a receita pede e põe o resultado na bolsa (ou no chão, se não
## couber).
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
	# criação: resultado, botão e setinhas
	if not direito and _segurando == null:
		if _retangulo_do_resultado().has_point(ponto) or _retangulo_do_botao().has_point(ponto):
			if botao.shift_pressed and _retangulo_do_resultado().has_point(ponto):
				for _i in 64:
					if not criar():
						break
			else:
				criar()
			return
		if _receitas().size() > 1:
			var setas := _setinhas()
			for k in 2:
				if setas[k].has_point(ponto):
					_escolha += -1 if k == 0 else 1
					return
	if lugar == null:
		# clicou fora com uma pilha presa: vai para o chão
		if _segurando != null and not _dentro(ponto):
			soltar_no_chao.emit(_segurando["id"], _segurando["quantidade"])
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
	var quanto: int = e["quantidade"]
	if metade and quanto > 1:
		quanto = ceili(quanto / 2.0)
	_segurando = {"id": e["id"], "quantidade": quanto}
	_origem = lugar
	if quanto >= e["quantidade"]:
		inventario.por(lugar, null)
	else:
		inventario.por(lugar, {"id": e["id"], "quantidade": e["quantidade"] - quanto})


## Larga a pilha presa no lugar: junta com igual, troca com diferente.
func _largar_tudo(destino: Variant) -> void:
	var pilha: Dictionary = _segurando
	if not inventario.aceita(destino, pilha["id"]):
		return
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
			soltar_no_chao.emit(resto["id"], resto["quantidade"])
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
	var mouse := get_local_mouse_position()
	var sob: Variant = _lugar_em(mouse)
	var p := _painel()
	Estilo.moldura(self, p)
	var cima := _topo_de_cima()
	Estilo.texto(self, cima + Vector2(0, -7), "Equipamento", 16)
	Estilo.texto(self, _canto_da_criacao() + Vector2(0, -7 - (ALTO_DE_CIMA - (TAM * 2.0 + Hud.VAO)) / 2.0), "Criação", 16)
	Estilo.texto(self, _topo_da_bolsa() + Vector2(0, -7), "Bolsa", 16)
	# linha que separa a parte de cima da bolsa
	var y := _topo_da_bolsa().y - ROTULO - BORDA / 2.0
	draw_line(Vector2(p.position.x + 10, y), Vector2(p.end.x - 10, y), Estilo.BORDA_ESCURA, 2.0)
	draw_line(Vector2(p.position.x + 10, y + 2), Vector2(p.end.x - 10, y + 2), Estilo.BORDA, 1.0)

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
	_desenhar_criacao(sob, mouse)
	hud.desenhar_barra(self, sob if sob is int and sob < Inventario.NA_BARRA else -1)
	if _segurando != null:
		Estilo.pilha(self, _segurando, Rect2(mouse - Vector2(TAM, TAM) / 2.0, Vector2(TAM, TAM)))


## Grade de criação, seta, resultado, setinhas de escolha e botão Criar.
func _desenhar_criacao(sob: Variant, mouse: Vector2) -> void:
	var bancada := _na_bancada_de_trabalho()
	for k in Inventario.BANCADA.size():
		var lugar: String = Inventario.BANCADA[k]
		var r := _retangulo(lugar)
		var livre := k < 3 or bancada
		Estilo.espaco(self, r, livre and _mesmo_lugar(sob, lugar))
		if livre:
			Estilo.pilha(self, inventario.em(lugar), r)
		else:
			# o 4º espaço só abre perto de uma bancada de trabalho
			draw_rect(r.grow(-2), Color(0, 0, 0, 0.45))
			draw_texture_rect(Itens.icone("bancada"), r.grow(-r.size.x * 0.22), false, Color(1, 1, 1, 0.18))
	var resultado := _retangulo_do_resultado()
	var meio_y := resultado.get_center().y
	var seta_x := resultado.position.x - 52.0
	var ouro := Estilo.DESTAQUE
	draw_rect(Rect2(Vector2(seta_x, meio_y - 4), Vector2(26, 8)), Estilo.BORDA_CLARA)
	draw_colored_polygon(PackedVector2Array([Vector2(seta_x + 24, meio_y - 12), Vector2(seta_x + 38, meio_y), Vector2(seta_x + 24, meio_y + 12)]), Estilo.BORDA_CLARA)
	var receita := _receita()
	Estilo.espaco(self, resultado, not receita.is_empty() and resultado.has_point(mouse))
	draw_rect(resultado.grow(3), Estilo.BORDA, false, 2.0)
	if not receita.is_empty():
		var sai: Dictionary = receita["sai"]
		Estilo.pilha(self, {"id": sai["id"], "quantidade": int(sai.get("quantidade", 1))}, resultado)
	var lista := _receitas()
	if lista.size() > 1:
		var setas := _setinhas()
		for k in 2:
			var a := setas[k]
			var m := a.get_center()
			var d := -1.0 if k == 0 else 1.0
			var cor := ouro if a.has_point(mouse) else Estilo.BORDA_CLARA
			draw_colored_polygon(PackedVector2Array([m + Vector2(-6 * d, -9), m + Vector2(-6 * d, 9), m + Vector2(7 * d, 0)]), cor)
		var conta := "%d/%d" % [posmod(_escolha, lista.size()) + 1, lista.size()]
		Estilo.texto(self, Vector2(resultado.get_center().x - Estilo.largura(conta, 14) / 2.0, setas[0].get_center().y + 5), conta, 14, Estilo.TEXTO_APAGADO)
	var botao := _retangulo_do_botao()
	var pode := not receita.is_empty()
	Estilo.moldura(self, botao, 1.0)
	if pode and botao.has_point(mouse):
		draw_rect(botao.grow(-3), Color(Estilo.DESTAQUE, 0.18))
	var texto := "Criar"
	Estilo.texto(self, botao.position + Vector2((botao.size.x - Estilo.largura(texto, 18)) / 2.0, 23), texto, 18, Estilo.TEXTO if pode else Estilo.TEXTO_APAGADO)
