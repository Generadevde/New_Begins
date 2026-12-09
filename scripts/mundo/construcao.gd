class_name Construcao
extends Node3D
## Coisa que o jogador constrói segurando o item e clicando (campo "constroi"
## em Itens): a bancada de trabalho primitiva (botão direito nela abre a
## criação de 4 espaços), a tocha (fica fincada iluminando, FonteDeLuz) e as
## peças de casa: piso, parede, teto e telhado, de madeira e de pedra.
## A cerca e a porteira ocupam um bloco da grade do chão: a cerca liga
## sozinha com as cercas, porteiras e blocos ao lado; a porteira abre e fecha
## com o clique da mão livre.
##
## As peças encaixam numa grade (lado L, altura H): a primeira peça cria a
## grade, alinhada para onde o jogador olha; as outras, perto dela, usam a
## mesma grade e caem certinho no quadrado, na beirada (parede) ou em cima.
## Antes de pôr, aparece a prévia transparente (Previa): verde pode, vermelha
## não pode (já tem peça ali).
##
## Tudo que é construído é sólido (corpo físico) e tapa a luz. Batendo, a
## construção vai perdendo vida e, quando acaba, desmonta e devolve o item.

const L := 2.5  ## lado da grade das peças
const H := 2.5  ## altura de uma parede (um andar)
const CAMADA_FINA := 4  ## corpo que só o golpe acerta (tocha): não tapa luz nem esbarra

## modelo, grupo, item devolvido ao desmontar, vida, corpo (caixa: tamanho e
## meio; "inclina" gira a caixa em x) e encaixe ("" = solto no chão).
const TIPOS := {
	"bancada": {"modelo": "res://modelos/itens/bancada.glb", "grupo": "bancada", "item": "bancada", "vida": 30.0,
		"caixa": [Vector3(1.24, 0.95, 0.64), Vector3(0, 0.475, 0)]},
	# bancada de pedra (de ferreiro): faz tudo da de madeira e as coisas de ferro
	"bancada_pedra": {"modelo": "res://modelos/itens/bancada_pedra.glb", "grupo": "bancada", "grupo_2": "bancada_pedra", "item": "bancada_pedra", "vida": 120.0,
		"caixa": [Vector3(1.32, 1.1, 0.7), Vector3(0, 0.55, 0)]},
	# tocha fincada no chão: a chama fica a "chama" metros do chão
	"tocha": {"modelo": "res://modelos/itens/tocha.glb", "grupo": "tocha", "item": "tocha", "vida": 1.0, "fina": true,
		"erguer": 0.3, "escala": 1.4, "chama": 1.2, "luz": {"raio": 22.0, "forca": 1.0},
		"caixa": [Vector3(0.2, 1.3, 0.2), Vector3(0, 0.65, 0)]},
	"piso_madeira": {"modelo": "res://modelos/pecas/piso_madeira.glb", "grupo": "peca", "item": "piso_madeira", "vida": 40.0, "madeira": true,
		"encaixe": "piso", "caixa": [Vector3(L, 0.22, L), Vector3(0, -0.11, 0)]},
	"parede_madeira": {"modelo": "res://modelos/pecas/parede_madeira.glb", "grupo": "peca", "item": "parede_madeira", "vida": 40.0, "madeira": true,
		"encaixe": "parede", "caixa": [Vector3(L, H, 0.18), Vector3(0, H / 2.0, 0)]},
	"teto_madeira": {"modelo": "res://modelos/pecas/teto_madeira.glb", "grupo": "peca", "item": "teto_madeira", "vida": 40.0, "madeira": true,
		"encaixe": "piso", "caixa": [Vector3(L, 0.14, L), Vector3(0, -0.07, 0)]},
	"telhado_madeira": {"modelo": "res://modelos/pecas/telhado_madeira.glb", "grupo": "peca", "item": "telhado_madeira", "vida": 40.0, "madeira": true,
		"encaixe": "telhado", "caixa": [Vector3(L, 0.12, 2.8), Vector3(0, H / 4.0, 0)], "inclina": 0.4636},
	# peças do tamanho de um bloco: ficam numa célula de ar da grade de blocos
	"cerca_madeira": {"modelo": "res://modelos/pecas/cerca_poste.glb", "previa": "res://modelos/pecas/cerca.glb", "grupo": "peca_bloco",
		"item": "cerca_madeira", "vida": 25.0, "madeira": true, "encaixe": "bloco",
		"liga": {"braco": "res://modelos/pecas/cerca_braco.glb", "alto": 1.5, "grosso": 0.12, "poste": 0.2}},
	# muro de pedra: como a cerca, mas de pedra (liga com muro, cerca e bloco)
	"muro_pedra": {"modelo": "res://modelos/pecas/muro_poste.glb", "previa": "res://modelos/pecas/muro.glb", "grupo": "peca_bloco",
		"item": "muro_pedra", "vida": 120.0, "encaixe": "bloco",
		"liga": {"braco": "res://modelos/pecas/muro_braco.glb", "alto": 1.33, "grosso": 0.34, "poste": 0.46}},
	# espinhos: armadilha no chão de um bloco; machuca quem entra e quebra depois de 3
	"espinhos": {"modelo": "res://modelos/pecas/espinhos.glb", "grupo": "peca_bloco", "item": "espinhos", "vida": 15.0, "madeira": true,
		"encaixe": "bloco", "espinhos": {"dano": 10.0, "usos": 3}},
	# fornalha: um bloco de pedra que assa (25% mais rápido) queimando combustível
	"fornalha": {"modelo": "res://modelos/pecas/fornalha.glb", "grupo": "peca_bloco", "item": "fornalha", "vida": 150.0, "encaixe": "bloco",
		"fogo": "res://modelos/pecas/fornalha_fogo.glb", "assa": {"velocidade": 1.0 / 0.75, "combustivel": true}},
	# --- lavoura (Co 0.26.0): plantadas na terra arada; crescem com água (rio,
	# lago ou represa a até 3 blocos, ou chuva). Madura, colher dá o fruto e 2
	# sementes. Abóbora e melancia são rama: madura, solta o fruto num bloco
	# vizinho, um de cada vez.
	"milho": {"modelo": "res://modelos/flora/milho_0.glb", "grupo": "cultura", "item": "semente_milho", "vida": 1.0, "fina": true, "precisa_arado": true,
		"caixa": [Vector3(0.5, 1.4, 0.5), Vector3(0, 0.7, 0)],
		"cultura": {"horas": 72.0, "estagios": ["res://modelos/flora/milho_0.glb", "res://modelos/flora/milho_1.glb", "res://modelos/flora/milho_2.glb", "res://modelos/flora/milho_3.glb"], "colhe": "milho", "quantos": Vector2i(1, 2), "semente": "semente_milho"}},
	"trigo": {"modelo": "res://modelos/flora/trigo_0.glb", "grupo": "cultura", "item": "semente_trigo", "vida": 1.0, "fina": true, "precisa_arado": true,
		"caixa": [Vector3(0.6, 0.8, 0.6), Vector3(0, 0.4, 0)],
		"cultura": {"horas": 48.0, "estagios": ["res://modelos/flora/trigo_0.glb", "res://modelos/flora/trigo_1.glb", "res://modelos/flora/trigo_2.glb", "res://modelos/flora/trigo_3.glb"], "colhe": "trigo", "quantos": Vector2i(1, 1), "semente": "semente_trigo"}},
	"abobora": {"modelo": "res://modelos/flora/rama_abobora_0.glb", "grupo": "cultura", "item": "semente_abobora", "vida": 1.0, "fina": true, "precisa_arado": true,
		"caixa": [Vector3(0.7, 0.5, 0.7), Vector3(0, 0.25, 0)],
		"cultura": {"horas": 72.0, "estagios": ["res://modelos/flora/rama_abobora_0.glb", "res://modelos/flora/rama_abobora_1.glb", "res://modelos/flora/rama_abobora_2.glb", "res://modelos/flora/rama_abobora_3.glb"], "rama": "abobora_fruto", "semente": "semente_abobora"}},
	"melancia": {"modelo": "res://modelos/flora/rama_melancia_0.glb", "grupo": "cultura", "item": "semente_melancia", "vida": 1.0, "fina": true, "precisa_arado": true,
		"caixa": [Vector3(0.7, 0.5, 0.7), Vector3(0, 0.25, 0)],
		"cultura": {"horas": 72.0, "estagios": ["res://modelos/flora/rama_melancia_0.glb", "res://modelos/flora/rama_melancia_1.glb", "res://modelos/flora/rama_melancia_2.glb", "res://modelos/flora/rama_melancia_3.glb"], "rama": "melancia_fruto", "semente": "semente_melancia"}},
	"abobora_fruto": {"modelo": "res://modelos/flora/abobora_fruto.glb", "grupo": "fruto", "item": "", "vida": 3.0, "fina": true,
		"caixa": [Vector3(0.8, 0.6, 0.8), Vector3(0, 0.3, 0)], "fruto": {"solta": "abobora", "semente": "semente_abobora"}},
	"melancia_fruto": {"modelo": "res://modelos/flora/melancia_fruto.glb", "grupo": "fruto", "item": "", "vida": 3.0, "fina": true,
		"caixa": [Vector3(0.8, 0.55, 0.8), Vector3(0, 0.28, 0)], "fruto": {"solta": "melancia", "semente": "semente_melancia"}},
	# muda: plantada na terra; com água (chuva ou rio/lago perto) cresce até
	# virar árvore em uns 3 dias; sem água por um dia e meio, seca
	"muda": {"modelo": "res://modelos/flora/muda.glb", "grupo": "muda", "item": "muda", "vida": 3.0, "fina": true,
		"precisa_terra": true, "caixa": [Vector3(0.3, 0.6, 0.3), Vector3(0, 0.3, 0)]},
	# pólvora (Ex 0.28.0): montinho no chão; pega fogo, e muita junta explode (ver Fogo)
	"polvora": {"modelo": "res://modelos/pecas/polvora_chao.glb", "grupo": "polvora", "item": "polvora", "vida": 1.0, "fina": true,
		"caixa": [Vector3(0.5, 0.12, 0.5), Vector3(0, 0.06, 0)]},
	# fogueira: solta no chão, ilumina e assa por um dia e uma noite; depois desmancha
	"fogueira": {"modelo": "res://modelos/pecas/fogueira.glb", "grupo": "fogueira", "item": "", "vida": 10.0,
		"luz": {"raio": 18.0, "forca": 1.0}, "chama": 0.5, "caixa": [Vector3(0.9, 0.3, 0.9), Vector3(0, 0.15, 0)],
		"fogo": "res://modelos/pecas/fogueira_chama.glb", "assa": {"velocidade": 1.0, "vida": 900.0}},
	# porta: parede de madeira com a porta no meio (encaixa na grade das paredes)
	"porta_madeira": {"modelo": "res://modelos/pecas/porta.glb", "grupo": "peca", "item": "porta_madeira", "vida": 40.0, "madeira": true,
		"encaixe": "parede", "porta": true, "caixa": [Vector3(L, H, 0.18), Vector3(0, H / 2.0, 0)]},
	"porteira_madeira": {"modelo": "res://modelos/pecas/porteira.glb", "previa": "res://modelos/pecas/porteira_inteira.glb", "grupo": "peca_bloco",
		"item": "porteira_madeira", "vida": 30.0, "madeira": true, "encaixe": "bloco", "porteira": true},
	"piso_pedra": {"modelo": "res://modelos/pecas/piso_pedra.glb", "grupo": "peca", "item": "piso_pedra", "vida": 80.0,
		"encaixe": "piso", "caixa": [Vector3(L, 0.25, L), Vector3(0, -0.125, 0)]},
	"parede_pedra": {"modelo": "res://modelos/pecas/parede_pedra.glb", "grupo": "peca", "item": "parede_pedra", "vida": 80.0,
		"encaixe": "parede", "caixa": [Vector3(L, H, 0.24), Vector3(0, H / 2.0, 0)]},
	"teto_pedra": {"modelo": "res://modelos/pecas/teto_pedra.glb", "grupo": "peca", "item": "teto_pedra", "vida": 80.0,
		"encaixe": "piso", "caixa": [Vector3(L, 0.16, L), Vector3(0, -0.08, 0)]},
	"telhado_pedra": {"modelo": "res://modelos/pecas/telhado_pedra.glb", "grupo": "peca", "item": "telhado_pedra", "vida": 80.0,
		"encaixe": "telhado", "caixa": [Vector3(L, 0.12, 2.8), Vector3(0, H / 4.0, 0)], "inclina": 0.4636},
}
const ALCANCE_DA_BANCADA := 3.5  ## metros: perto assim, a criação usa a bancada
const ALCANCE_DE_USAR := 4.6  ## metros do olho até a bancada para clicar nela

const ALTURA_DA_CERCA := 1.5  ## corpo alto: bicho não pula e o jogador também não
const ABRIR := 0.35  ## segundos para a porteira abrir ou fechar
const ARMACAO := "res://modelos/pecas/cerca_braco.glb"
const FOLHA := "res://modelos/pecas/porteira_folha.glb"
const DOBRADICA := -0.35  ## x da dobradiça da porteira
const PORTA_LARG := 1.0  ## vão da porta (na parede de L)
const PORTA_ALTO := 2.05

## As peças de bloco por bloco (Vector4i -> Construcao) e o chão em blocos.
static var por_bloco := {}
static var subsolo: Subsolo

var tipo := ""
var vida := 1.0
var bloco := Subsolo.NENHUM  ## a célula da grade de blocos (cerca, porteira)
var aberta := false  ## porteira
var _bracos: Node3D  ## os lances da cerca, um para cada vizinho
var _folha: Node3D  ## a folha da porteira ou da porta (gira na dobradiça)
var assador: Assador  ## fogueira e fornalha
var _fogo: Node3D  ## as chamas (tremem; apagam sem fogo)
var _usos := 0  ## espinhos: quantas vezes ainda machucam
var _faiscas: Array[Faiscas] = []
## Tocha fincada: a chuva apaga (tocha no tempo, sem teto em cima). Acende de
## novo com o botão de usar.
var apagada := false
var _visual: Node3D
var _luz_da_tocha: FonteDeLuz
var _na_chuva := 0.0
var _conferir_chuva := 0.0
const CHUVA_PARA_APAGAR := 4.0  ## segundos na chuva até a tocha apagar
const CHUVA_NA_FOGUEIRA := 12.0  ## a fogueira no tempo gasta tantas vezes mais rápido na chuva forte
var _luz_da_fornalha: FonteDeLuz
var grade := Transform3D.IDENTITY  ## a grade das peças em que esta encaixou
var fauna: Fauna  ## para devolver o item ao desmontar (o mundo liga)


## Põe a construção no lugar dado (de Construcao.lugar).
func preparar(o_tipo: String, lugar: Transform3D, a_grade := Transform3D.IDENTITY, extra := {}) -> void:
	tipo = o_tipo
	grade = a_grade
	var dados: Dictionary = TIPOS[tipo]
	vida = dados.get("vida", 10.0)
	add_to_group(dados["grupo"])
	if dados.has("grupo_2"):
		add_to_group(dados["grupo_2"])
	add_to_group("construcao")
	if dados.get("encaixe", "") == "bloco":
		_preparar_no_bloco(dados, lugar, extra)
		return
	var visual := Modelo.cena(dados["modelo"])
	visual.position.y = float(dados.get("erguer", 0.0)) * float(dados.get("escala", 1.0))
	visual.scale = Vector3.ONE * float(dados.get("escala", 1.0))
	add_child(visual)
	_visual = visual
	# corpo sólido (a tocha é "fina": só o golpe acerta)
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = CAMADA_FINA if dados.get("fina", false) else Jogador.CAMADA_DO_MUNDO
	if dados.get("porta", false):
		# a parede com o vão: dois lados e a verga; a folha é outro corpo
		var lado := (L - PORTA_LARG) / 2.0
		for x in [-1.0, 1.0]:
			_caixa(corpo, Vector3(lado, H, 0.18), Vector3(x * (PORTA_LARG / 2.0 + lado / 2.0), H / 2.0, 0))
		_caixa(corpo, Vector3(PORTA_LARG, H - PORTA_ALTO, 0.18), Vector3(0, PORTA_ALTO + (H - PORTA_ALTO) / 2.0, 0))
		_por_folha("res://modelos/pecas/porta_folha.glb", -PORTA_LARG / 2.0, Vector3(PORTA_LARG - 0.04, PORTA_ALTO - 0.04, 0.08),
			Vector3(PORTA_LARG / 2.0, PORTA_ALTO / 2.0, 0), extra)
	else:
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = dados["caixa"][0]
		forma.shape = caixa
		forma.position = dados["caixa"][1]
		if dados.has("inclina"):
			forma.rotation.x = dados["inclina"]
		corpo.add_child(forma)
	add_child(corpo)
	_preparar_fogo(dados, extra)
	if dados.has("luz"):
		# a própria tocha não faz sombra (senão tapa a luz dela mesma)
		for no in visual.find_children("*", "GeometryInstance3D", true, false):
			(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var luz := FonteDeLuz.new()
		luz.name = "Luz"
		luz.position.y = dados["chama"]
		add_child(luz)
		luz.preparar(dados["luz"]["raio"], dados["luz"]["forca"])
		luz.gravar_no_chao()
		_luz_da_tocha = luz
		# o fogo crepita (a tocha mais baixinho que a fogueira)
		_som_do_fogo = Sons.laco_em(luz, "amb_fogo", -14.0 if tipo == "tocha" else -4.0, 9.0 if tipo == "tocha" else 18.0)
		_por_faiscas(Vector3(0, float(dados["chama"]) + 0.08, 0), 3.0 if tipo == "tocha" else 7.0, 0.05 if tipo == "tocha" else 0.2)
	global_transform = lugar
	if tipo == "tocha" and bool(extra.get("apagada", false)):
		apagar.call_deferred()
	if dados.has("cultura"):
		var cu: Array = extra.get("cultura", [0.0, 1.0, 0.0])
		crescimento = float(cu[0])
		agua = float(cu[1])
		_ate_o_fruto = float(cu[2])
		_mostrar_cultura.call_deferred()
	if tipo == "muda":
		var mu: Array = extra.get("muda", [0.0, 1.0, false])
		if mu.size() >= 5:
			idade = float(mu[0])
			especie = String(mu[3])
		else:
			# muda de antes do ciclo (0 a 1 em 3 dias): árvore feita vira adulta
			idade = 9.5 if float(mu[0]) >= 1.0 else float(mu[0]) * Flora.CICLO[0]
		especie = String(extra.get("especie", especie))
		agua = float(mu[1])
		seca = bool(mu[2])
		_mostrar_muda.call_deferred()


## A tocha apaga (chuva): sem luz, sem faísca, a ponta preta.
func apagar() -> void:
	if apagada or tipo != "tocha":
		return
	apagada = true
	Sons.tocar("tocha_apagar", global_position + global_basis.y * 1.2, -3.0)
	if _som_do_fogo != null:
		_som_do_fogo.stop()
	_trocar_visual("res://modelos/itens/tocha_apagada.glb")
	if _luz_da_tocha != null:
		_luz_da_tocha.visible = false
		_luz_da_tocha.remove_from_group(FonteDeLuz.GRUPO)
		var subsolo := get_tree().get_first_node_in_group("subsolo")
		if subsolo != null:
			subsolo.tirar_luz(_luz_da_tocha)
	for f in _faiscas:
		f.ligada = false


## Acende a tocha de novo.
func acender() -> void:
	if not apagada:
		return
	apagada = false
	_na_chuva = 0.0
	Sons.tocar("fogo_acender", global_position + global_basis.y * 1.2, -6.0)
	if _som_do_fogo != null:
		_som_do_fogo.play()
	_trocar_visual(TIPOS[tipo]["modelo"])
	if _luz_da_tocha != null:
		_luz_da_tocha.visible = true
		_luz_da_tocha.add_to_group(FonteDeLuz.GRUPO)
		_luz_da_tocha._registrar()
	for f in _faiscas:
		f.ligada = true
	Lascas.soltar(get_parent(), global_position + global_basis.y * 1.2, global_basis.y, [Color(1.0, 0.75, 0.3), Color(1.0, 0.45, 0.15)], 8, 1.5, 0.04)


func _trocar_visual(caminho: String) -> void:
	var dados: Dictionary = TIPOS[tipo]
	var novo := Modelo.cena(caminho)
	if _visual != null:
		novo.transform = _visual.transform
		_visual.queue_free()
	add_child(novo)
	for no in novo.find_children("*", "GeometryInstance3D", true, false):
		(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if dados.has("luz") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual = novo


## A chuva no fogo: tocha no tempo apaga; fogueira no tempo gasta depressa
## (e apaga de vez, como quando acaba). A fornalha é fechada: não apaga.
func _chuva_no_fogo(delta: float) -> void:
	_conferir_chuva -= delta
	if _conferir_chuva <= 0.0:
		_conferir_chuva = 1.0
		var clima := get_tree().get_first_node_in_group("clima") as Clima
		var c := clima.chovendo_em(global_position + global_basis.y * 1.0) if clima != null else 0.0
		_na_chuva = c
	if _na_chuva <= 0.15:
		return
	if tipo == "tocha" and not apagada:
		_conferir_chuva -= 0.0
		_tempo_na_chuva += delta * _na_chuva * 1.5
		if _tempo_na_chuva >= CHUVA_PARA_APAGAR:
			_tempo_na_chuva = 0.0
			apagar()
	elif tipo == "fogueira" and assador != null and assador.vida > 0.0:
		assador.vida = maxf(assador.vida - delta * CHUVA_NA_FOGUEIRA * _na_chuva, 0.0)


var _tempo_na_chuva := 0.0
var _som_do_fogo: AudioStreamPlayer3D

## --- muda ---
## A muda plantada (ou solta por uma árvore adulta) segue o ciclo das árvores
## (Flora.CICLO): muda 3 dias (precisa de água: sem água por um dia e meio,
## seca e morre), jovem 6, adulta 21, depois seca e fica seca. A adulta de
## fruta solta fruta; toda adulta às vezes solta uma muda em volta.
const HORAS_SEM_AGUA := 36.0  ## horas sem água até a muda secar
var crescimento := 0.0  ## lavoura: 0 broto, 1 madura
var idade := 0.0  ## árvore plantada: dias de vida
var especie := "carvalho"  ## que árvore a muda vira
var agua := 1.0  ## 1 = acabou de chover/está do lado da água; 0 = seca
var seca := false  ## a muda morreu sem água
var _conferir_muda := 0.0
var _estagio := -1


func _estagio_da_arvore() -> int:
	return Flora.estagio(idade)


## A muda: bebe a chuva e a água perto, cresce, ou seca.
func _crescer(delta: float) -> void:
	_conferir_muda -= delta
	if _conferir_muda > 0.0 or seca:
		return
	_conferir_muda = 2.0
	var horas := 2.0 * 24.0 / Ceu.DURACAO_DO_DIA  # horas do jogo que passaram
	if _estagio_da_arvore() != Flora.Estagio.MUDA:
		idade += horas / 24.0
		if _estagio_da_arvore() == Flora.Estagio.ADULTA:
			_dar_frutos(horas)
		_mostrar_muda()
		return
	var clima := get_tree().get_first_node_in_group("clima") as Clima
	var molhou := clima != null and clima.chovendo_em(global_position + global_basis.y * 0.5) > 0.1
	if not molhou:
		var planeta := get_tree().get_first_node_in_group("planeta") as Planeta
		if planeta != null:
			for k in 4:
				var lado := global_basis.x.rotated(global_basis.y, k * PI / 2.0) * 3.0
				if planeta.agua_em(global_position + lado - global_basis.y * 0.3) > -INF:
					molhou = true
					break
	if molhou:
		agua = 1.0
	else:
		agua = maxf(agua - horas / HORAS_SEM_AGUA, 0.0)
	if agua > 0.0:
		idade += horas / 24.0
	else:
		seca = true
	_mostrar_muda()


var _ate_a_fruta := 24.0

## Árvore adulta: a de fruta solta uma fruta por dia; toda adulta às vezes
## solta uma muda em volta (o Planeta acha o lugar).
func _dar_frutos(horas: float) -> void:
	var planeta := get_tree().get_first_node_in_group("planeta") as Planeta
	if planeta == null:
		return
	if Flora.FRUTA.has(especie):
		_ate_a_fruta -= horas
		if _ate_a_fruta <= 0.0:
			_ate_a_fruta = 24.0 / Planeta.FRUTAS_POR_DIA
			planeta.soltar_fruta(especie, global_position)
	if randf() < Planeta.MUDAS_POR_DIA * horas / 24.0:
		planeta.soltar_muda(especie, global_position)


# --- lavoura ---
const AGUA_A_BLOCOS := 3  ## água a até tantos blocos molha a terra arada
const HORAS_ENTRE_FRUTOS := 24.0  ## a rama madura solta um fruto a cada tanto
var _ate_o_fruto := 0.0


## Tem água para a planta agora? Chuva, ou água (rio, lago, represa) a até 3
## blocos dela, na altura do chão.
func _tem_agua() -> bool:
	var clima := get_tree().get_first_node_in_group("clima") as Clima
	if clima != null and clima.chovendo_em(global_position + global_basis.y * 0.5) > 0.1:
		return true
	# a água por perto muda pouco: confere de novo só a cada 20 s
	_agua_perto_em -= 2.0
	if _agua_perto_em > 0.0:
		return _agua_perto
	_agua_perto_em = 20.0
	_agua_perto = _procurar_agua()
	return _agua_perto


var _agua_perto := false
var _agua_perto_em := 0.0


func _procurar_agua() -> bool:
	var planeta := get_tree().get_first_node_in_group("planeta") as Planeta
	if planeta == null:
		return false
	var base := global_position - global_basis.y * 0.5
	for dx in range(-AGUA_A_BLOCOS, AGUA_A_BLOCOS + 1):
		for dz in range(-AGUA_A_BLOCOS, AGUA_A_BLOCOS + 1):
			if dx == 0 and dz == 0:
				continue
			var p := base + global_basis.x * dx * Subsolo.LADO + global_basis.z * dz * Subsolo.LADO
			var nivel := planeta.agua_em(p)
			if nivel > -INF and absf(nivel - (p.length() - planeta.raio)) < 1.6:
				return true
	return false


## A planta: com água cresce até madura; sem água para e amarela. A rama
## madura solta frutos.
func _cultivar(delta: float) -> void:
	_conferir_muda -= delta
	if _conferir_muda > 0.0:
		return
	_conferir_muda = 2.0
	var cu: Dictionary = TIPOS[tipo]["cultura"]
	# a terra embaixo deixou de ser arada (cavaram ou puseram bloco): solta a semente
	var sub := get_tree().get_first_node_in_group("subsolo") as Subsolo
	if sub != null:
		var chao := sub.id_de(global_position - global_basis.y * 0.3)
		if not sub.macico(chao) or sub.material_do_bloco(chao) != Subsolo.Mat.ARADO:
			receber_golpe(999.0)
			return
	var horas := 2.0 * 24.0 / Ceu.DURACAO_DO_DIA
	agua = 1.0 if _tem_agua() else 0.0
	if agua > 0.0 and crescimento < 1.0:
		crescimento = minf(crescimento + horas / float(cu["horas"]), 1.0)
	if crescimento >= 1.0 and cu.has("rama") and agua > 0.0:
		_ate_o_fruto -= horas
		if _ate_o_fruto <= 0.0:
			_ate_o_fruto = HORAS_ENTRE_FRUTOS
			_soltar_fruto(String(cu["rama"]), sub)
	_mostrar_cultura()


## A rama madura põe o fruto num bloco do lado (chão de terra, grama ou arado,
## com ar em cima e sem nada lá). Um fruto de cada vez por rama.
func _soltar_fruto(qual: String, sub: Subsolo) -> void:
	if sub == null:
		return
	for f: Node3D in get_tree().get_nodes_in_group("fruto"):
		if f.global_position.distance_to(global_position) < 1.6:
			return  # já tem um fruto dela do lado
	var chao := sub.id_de(global_position - global_basis.y * 0.3)
	var lados := [0, 1, 2, 3]
	lados.shuffle()
	for k: int in lados:
		var viz := sub.vizinho(chao, Subsolo.LADOS[k])
		var acima := sub.vizinho(viz, Subsolo.LADOS[4])
		if not sub.macico(viz) or sub.macico(acima):
			continue
		if not sub.material_do_bloco(viz) in [Subsolo.Mat.SUPERFICIE, Subsolo.Mat.TERRA, Subsolo.Mat.ARADO]:
			continue
		var onde := sub.centro(viz) + sub.centro(viz).normalized() * Subsolo.LADO * 0.5
		var ocupado := false
		for c: Node3D in get_tree().get_nodes_in_group("construcao"):
			if c.global_position.distance_to(onde) < 0.6:
				ocupado = true
				break
		if ocupado:
			continue
		var cima := onde.normalized()
		var lugar := Transform3D(Planeta.base_local(cima).rotated(cima, randf() * TAU), onde)
		var mundo := get_parent().get_parent() as Mundo
		if mundo != null:
			mundo.call("_por_construcao", qual, lugar)
		return


## O visual pela idade: broto, pequena, crescendo, madura. Sem água, amarela.
func _mostrar_cultura() -> void:
	var cu: Dictionary = TIPOS[tipo]["cultura"]
	var estagio := 0 if crescimento < 0.25 else (1 if crescimento < 0.6 else (2 if crescimento < 1.0 else 3))
	if estagio != _estagio:
		_estagio = estagio
		_trocar_visual(String(cu["estagios"][estagio]))
	# sem água: murcha (encolhe e tomba um pouco); com água volta
	var murcha := agua <= 0.0 and crescimento < 1.0
	if _visual != null:
		_visual.scale = Vector3.ONE * (0.85 if murcha else 1.0)
		_visual.rotation.x = 0.22 if murcha else 0.0


## O visual pela idade: muda (crescendo), árvore jovem (crescendo), adulta,
## seca. A muda que morreu sem água fica murcha.
func _mostrar_muda() -> void:
	var e := _estagio_da_arvore()
	var estagio := 4 if seca else e
	var modelo: String = Flora.TIPOS.get(especie, Flora.TIPOS["carvalho"])["modelo"]
	match estagio:
		Flora.Estagio.MUDA:
			if _estagio != estagio:
				_trocar_visual("res://modelos/flora/muda.glb")
			_visual.scale = Vector3.ONE * lerpf(1.0, 2.2, clampf(idade / Flora.CICLO[0], 0.0, 1.0))
		Flora.Estagio.JOVEM:
			if _estagio != estagio:
				_trocar_visual(modelo)
			_visual.scale = Vector3.ONE * lerpf(0.25, 0.6, clampf((idade - Flora.CICLO[0]) / Flora.CICLO[1], 0.0, 1.0))
		Flora.Estagio.ADULTA:
			if _estagio != estagio:
				_trocar_visual(modelo)
			_visual.scale = Vector3.ONE * 0.85
		Flora.Estagio.SECA:
			if _estagio != estagio:
				_trocar_visual(Flora.TIPOS[Flora.SECA_DE.get(especie, "arvore_seca")]["modelo"])
			_visual.scale = Vector3.ONE * 0.85
		4:
			if _estagio != estagio:
				_trocar_visual("res://modelos/flora/muda_seca.glb")
	if estagio == _estagio:
		return
	_estagio = estagio
	for no in _visual.find_children("*", "GeometryInstance3D", true, false):
		(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# árvore crescida tem tronco de verdade (esbarra) e aguenta mais golpe
	if estagio in [Flora.Estagio.JOVEM, Flora.Estagio.ADULTA, Flora.Estagio.SECA]:
		vida = maxf(vida, 30.0 if estagio == Flora.Estagio.JOVEM else 60.0)
		var corpo := get_node_or_null("Corpo") as StaticBody3D
		if corpo != null:
			corpo.collision_layer = Jogador.CAMADA_DO_MUNDO
			for f in corpo.get_children():
				if f is CollisionShape3D:
					var cil := CylinderShape3D.new()
					cil.radius = 0.4
					cil.height = 4.0
					(f as CollisionShape3D).shape = cil
					(f as CollisionShape3D).position = Vector3(0, 2.0, 0)


static func tocha_apagada_na_mira(no: Node3D, origem: Vector3, frente: Vector3) -> Construcao:
	var c := _na_mira(no, origem, frente)
	if c != null and c.tipo == "tocha" and c.apagada:
		return c
	return null


# --- cerca e porteira ---------------------------------------------------------

func _preparar_no_bloco(dados: Dictionary, lugar: Transform3D, extra: Dictionary) -> void:
	var b: Array = extra.get("bloco", [0, 0, 0, 0])
	bloco = Vector4i(b[0], b[1], b[2], b[3])
	por_bloco[bloco] = self
	global_transform = lugar
	add_child(Modelo.cena(dados["modelo"]))
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = Jogador.CAMADA_DO_MUNDO
	add_child(corpo)
	if dados.has("liga"):
		var liga: Dictionary = dados["liga"]
		var poste := float(liga["poste"])
		_caixa(corpo, Vector3(poste, float(liga["alto"]), poste), Vector3(0, float(liga["alto"]) / 2.0, 0))
		_bracos = Node3D.new()
		_bracos.name = "Bracos"
		add_child(_bracos)
		ajustar()
		_avisar_vizinhos()
	elif dados.has("espinhos"):
		# sem corpo sólido: dá para entrar (e se machucar)
		corpo.collision_layer = CAMADA_FINA
		_caixa(corpo, Vector3(0.9, 0.5, 0.9), Vector3(0, 0.25, 0))
		_usos = int(extra.get("usos", dados["espinhos"]["usos"]))
		var area := Area3D.new()
		area.name = "Pontas"
		area.collision_layer = 0
		area.collision_mask = Jogador.CAMADA_DOS_CORPOS
		_caixa_area(area, Vector3(0.85, 0.5, 0.85), Vector3(0, 0.3, 0))
		add_child(area)
		area.body_entered.connect(_ao_pisar)
	elif dados.has("assa"):
		_caixa(corpo, Vector3(0.98, 1.1, 0.98), Vector3(0, 0.55, 0))
		_preparar_fogo(dados, extra)
	elif dados.get("porteira", false):
		for x in [-0.43, 0.43]:
			_caixa(corpo, Vector3(0.17, ALTURA_DA_CERCA + 0.1, 0.17), Vector3(x, (ALTURA_DA_CERCA + 0.1) / 2.0, 0))
		_por_folha(FOLHA, DOBRADICA, Vector3(0.7, ALTURA_DA_CERCA - 0.15, 0.1), Vector3(0.38, (ALTURA_DA_CERCA - 0.15) / 2.0 + 0.05, 0), extra)
		_avisar_vizinhos()


## A folha que gira na dobradiça (porteira e porta), com o corpo dela.
func _por_folha(modelo: String, dobradica: float, tam: Vector3, meio: Vector3, extra: Dictionary) -> void:
	_folha = Node3D.new()
	_folha.name = "Folha"
	_folha.position.x = dobradica
	add_child(_folha)
	_folha.add_child(Modelo.cena(modelo))
	var corpo_folha := StaticBody3D.new()
	corpo_folha.collision_layer = Jogador.CAMADA_DO_MUNDO
	_folha.add_child(corpo_folha)
	_caixa(corpo_folha, tam, meio)
	aberta = extra.get("aberta", false)
	_folha.rotation.y = float(extra.get("giro_da_folha", 0.0))


func _caixa_area(area: Area3D, tam: Vector3, meio: Vector3) -> void:
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tam
	forma.shape = caixa
	forma.position = meio
	area.add_child(forma)


## Alguém entrou nos espinhos: leva o dano; depois de 3, os espinhos quebram.
func _ao_pisar(corpo: Node3D) -> void:
	var d: Dictionary = TIPOS[tipo]["espinhos"]
	if corpo is Jogador:
		(corpo as Jogador).receber_dano(float(d["dano"]), global_position)
	elif corpo is Ser and (corpo as Ser).vivo:
		(corpo as Ser).receber_golpe(float(d["dano"]), global_position)
	else:
		return
	Lascas.soltar(get_parent(), global_position + global_basis.y * 0.3, global_basis.y, Lascas.MADEIRA, 5, 2.0)
	_usos -= 1
	if _usos <= 0:
		queue_free.call_deferred()


func _por_faiscas(onde: Vector3, ritmo: float, espalha: float) -> void:
	var f := Faiscas.new()
	f.ritmo = ritmo
	f.espalha = espalha
	f.position = onde
	add_child(f)
	_faiscas.append(f)


## Fogo e assador (fogueira e fornalha).
func _preparar_fogo(dados: Dictionary, extra: Dictionary) -> void:
	if not dados.has("assa"):
		return
	var a: Dictionary = dados["assa"]
	assador = Assador.new()
	assador.name = "Assador"
	add_to_group("assador")
	assador.velocidade = float(a.get("velocidade", 1.0))
	assador.usa_combustivel = a.get("combustivel", false)
	assador.vida = float(a.get("vida", -1.0))
	assador.vida_total = maxf(assador.vida, 1.0)
	add_child(assador)
	if extra.has("assador"):
		assador.carregar(extra["assador"])
	add_to_group("assador")
	if tipo == "fornalha":
		# faíscas pela chaminé e pela boca (só com fogo)
		_por_faiscas(Vector3(0, 1.62, -0.28), 4.0, 0.08)
		_por_faiscas(Vector3(0, 0.5, 0.45), 2.0, 0.15)
	if dados.has("fogo"):
		_fogo = Modelo.cena(dados["fogo"])
		for no in _fogo.find_children("*", "GeometryInstance3D", true, false):
			(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_fogo)


func _process(_delta: float) -> void:
	if tipo == "tocha" or tipo == "fogueira":
		_chuva_no_fogo(_delta)
	if tipo == "muda":
		_crescer(_delta)
	if TIPOS[tipo].has("cultura"):
		_cultivar(_delta)
	if assador == null:
		if tipo != "tocha" and tipo != "muda" and not TIPOS[tipo].has("cultura"):
			set_process(false)
		return
	var aceso := assador.aceso()
	for f in _faiscas:
		f.ligada = aceso
	if tipo == "fornalha":
		# a fornalha acesa clareia em volta (a luz da boca)
		if aceso and _luz_da_fornalha == null:
			_luz_da_fornalha = FonteDeLuz.new()
			_luz_da_fornalha.name = "Luz"
			_luz_da_fornalha.position = Vector3(0, 0.45, 0.6)
			add_child(_luz_da_fornalha)
			_luz_da_fornalha.preparar(14.0, 0.8)
			_luz_da_fornalha.gravar_no_chao()
		elif not aceso and _luz_da_fornalha != null:
			_luz_da_fornalha.queue_free()
			_luz_da_fornalha = null
	if _fogo != null:
		_fogo.visible = aceso
		if aceso:
			# as chamas tremem
			var t := Time.get_ticks_msec() * 0.001 + get_instance_id() % 100
			_fogo.scale = Vector3(1.0 + 0.06 * sin(t * 7.1), 0.9 + 0.15 * (0.5 + 0.5 * sin(t * 9.3) * sin(t * 4.7)), 1.0 + 0.06 * cos(t * 6.3))
	# a fogueira apagou de vez: desmancha (o que estava nela cai no chão)
	if assador.vida == 0.0:
		if fauna != null:
			for item: Dictionary in assador.conteudo():
				fauna.soltar_item(item["id"], global_position + global_basis.y * 0.5, int(item["quantidade"]))
		Lascas.soltar(get_parent(), global_position + global_basis.y * 0.3, global_basis.y, [Color("3a3836"), Color("1e1814"), Color("6a5a4a")], 12, 2.0)
		queue_free()
		set_process(false)


func _caixa(corpo: StaticBody3D, tam: Vector3, meio: Vector3, giro := 0.0) -> void:
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tam
	forma.shape = caixa
	forma.position = meio
	forma.rotation.y = giro
	corpo.add_child(forma)


## Refaz os lances da cerca: um para cada vizinho do lado que seja cerca,
## porteira alinhada ou bloco maciço.
func ajustar() -> void:
	if _bracos == null or subsolo == null:
		return
	for filho in _bracos.get_children():
		filho.queue_free()
	var corpo := get_node("Corpo") as StaticBody3D
	for forma in corpo.get_children():
		if forma.has_meta("braco"):
			forma.queue_free()
	for k in 4:
		var viz := subsolo.vizinho(bloco, Subsolo.LADOS[k])
		if not _liga_com(viz):
			continue
		var rumo := to_local(subsolo.centro(viz) - global_basis.y * 0.5)
		rumo.y = 0.0
		var giro := atan2(-rumo.z, rumo.x)
		var liga: Dictionary = TIPOS[tipo]["liga"]
		var braco := Modelo.cena(liga["braco"])
		braco.rotation.y = giro
		_bracos.add_child(braco)
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(0.5, float(liga["alto"]), float(liga["grosso"]))
		forma.shape = caixa
		forma.rotation.y = giro
		forma.position = Vector3(cos(giro) * 0.25, float(liga["alto"]) / 2.0, -sin(giro) * 0.25)
		forma.set_meta("braco", true)
		corpo.add_child(forma)


func _liga_com(viz: Vector4i) -> bool:
	var outra: Construcao = por_bloco.get(viz)
	if outra != null and is_instance_valid(outra):
		if TIPOS[outra.tipo].has("liga"):
			return true
		# porteira: só se ela estiver de lado para nós (a cerca encosta no batente)
		var ate := outra.global_position - global_position
		return absf(outra.global_basis.x.normalized().dot(ate.normalized())) > 0.7
	return subsolo.macico(viz)


func _avisar_vizinhos() -> void:
	for k in 4:
		var viz := subsolo.vizinho(bloco, Subsolo.LADOS[k])
		var outra: Construcao = por_bloco.get(viz)
		if outra != null and is_instance_valid(outra) and outra != self:
			outra.ajustar()


## Um bloco mudou: as cercas dos lados se reajustam.
static func ao_mudar_bloco(id: Vector4i) -> void:
	if subsolo == null:
		return
	for k in 4:
		var outra: Construcao = por_bloco.get(subsolo.vizinho(id, Subsolo.LADOS[k]))
		if outra != null and is_instance_valid(outra):
			outra.ajustar()


func _exit_tree() -> void:
	if bloco != Subsolo.NENHUM and por_bloco.get(bloco) == self:
		por_bloco.erase(bloco)
		if subsolo != null and subsolo.is_inside_tree():
			_avisar_vizinhos()


## Abre ou fecha a porteira; abre para o lado de longe de quem `de_onde`.
func abrir_ou_fechar(de_onde := Vector3.ZERO) -> void:
	if _folha == null:
		return
	aberta = not aberta
	Sons.tocar("porta_abrir" if aberta else "porta_fechar", global_position + global_basis.y, -3.0)
	var alvo := 0.0
	if aberta:
		var lado := to_local(de_onde).z
		alvo = PI / 2.0 if lado > 0.0 else -PI / 2.0
	var t := create_tween()
	t.tween_property(_folha, "rotation:y", alvo, ABRIR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A porteira ou porta para onde o jogador olha, ao alcance (ou nula).
static func porteira_na_mira(no: Node3D, origem: Vector3, frente: Vector3) -> Construcao:
	var c := _na_mira(no, origem, frente)
	if c != null and c._folha != null:
		return c
	return null


## A fogueira ou fornalha para onde o jogador olha (ou nula).
static func assador_na_mira(no: Node3D, origem: Vector3, frente: Vector3) -> Construcao:
	var c := _na_mira(no, origem, frente)
	if c != null and c.assador != null:
		return c
	# a fogueira é baixinha: capim, plantas ou a quina do bloco na frente
	# tapavam o raio. Vale mirar perto dela, como na bancada.
	var melhor: Construcao = null
	var menor := deg_to_rad(28.0)
	for a: Node in no.get_tree().get_nodes_in_group("assador"):
		var f := a as Construcao
		if f == null or f.assador == null:
			continue
		var ate := f.global_position + f.global_basis.y * 0.25 - origem
		if ate.length() > ALCANCE_DE_USAR + 0.5:
			continue
		var ang := frente.angle_to(ate)
		if ang < menor:
			menor = ang
			melhor = f
	return melhor


static func _na_mira(no: Node3D, origem: Vector3, frente: Vector3) -> Construcao:
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem + frente * ALCANCE_DE_USAR, Jogador.CAMADA_DO_MUNDO | CAMADA_FINA)
	var achou := no.get_world_3d().direct_space_state.intersect_ray(pergunta)
	if achou.is_empty():
		return null
	return de(achou["collider"])


## Onde vai a cerca ou a porteira na célula `id`: de pé no chão da célula,
## com o lance atravessado na frente de quem olha (`olhar`); `giro` (0 a 3)
## vira de 90 em 90 graus.
static func lugar_no_bloco(id: Vector4i, olhar: Vector3, giro := 0) -> Transform3D:
	var meio := subsolo.centro(id)
	var cima := meio.normalized()
	var cantos := subsolo.cantos(id)
	var di := cantos[1] - cantos[0]
	var dj := cantos[2] - cantos[0]
	di = (di - cima * di.dot(cima)).normalized()
	dj = (dj - cima * dj.dot(cima)).normalized()
	var rente := olhar - cima * olhar.dot(cima)
	var eixo := dj if absf(rente.dot(di)) > absf(rente.dot(dj)) else di
	if giro % 2 == 1:
		eixo = di if eixo == dj else dj
	if giro >= 2:
		eixo = -eixo
	return Transform3D(Basis(eixo, cima, eixo.cross(cima)), meio - cima * Subsolo.LADO * 0.5)


## Levou golpe. Madeira apanha mais do machado. Acabou a vida, desmonta e
## devolve o item.
func receber_golpe(dano: float, devolve := true) -> void:
	vida -= dano
	if vida > 0.0:
		return
	Sons.tocar("quebrar_madeira" if de_madeira() or tipo == "muda" else "quebrar_pedra", global_position + global_basis.y * 0.8, 0.0)
	var item: String = TIPOS[tipo].get("item", "")
	if TIPOS[tipo].has("cultura") or TIPOS[tipo].has("fruto"):
		_colher()
		queue_free()
		return
	if tipo == "muda":
		# árvore plantada dá madeira (e às vezes muda); muda seca não dá nada;
		# queimada (devolve = false) não dá nada
		if fauna != null and not seca and devolve:
			match _estagio_da_arvore():
				Flora.Estagio.ADULTA:
					fauna.soltar_item("madeira", global_position + global_basis.y * 1.0, randi_range(3, 5))
					if randf() < 0.6:
						fauna.soltar_item("muda", global_position + global_basis.y * 1.0, 1)
				Flora.Estagio.JOVEM:
					fauna.soltar_item("madeira", global_position + global_basis.y * 1.0, randi_range(1, 2))
				Flora.Estagio.SECA:
					fauna.soltar_item("madeira", global_position + global_basis.y * 1.0, randi_range(2, 4))
				_:
					fauna.soltar_item("muda", global_position + global_basis.y * 0.4, 1)
		queue_free()
		return
	if devolve and not item.is_empty() and fauna != null:
		fauna.soltar_item(item, global_position + global_basis.y * 0.6, 1)
	if assador != null and fauna != null:
		for coisa: Dictionary in assador.conteudo():
			fauna.soltar_item(coisa["id"], global_position + global_basis.y * 0.6, int(coisa["quantidade"]))
	queue_free()


## Colheita: planta madura dá o fruto (milho: 1 a 2) e 2 sementes; verde
## devolve a semente. O fruto da rama dá o fruto e 2 sementes. A rama madura
## devolve 2 sementes.
func _colher() -> void:
	if fauna == null:
		return
	var onde := global_position + global_basis.y * 0.5
	var dados: Dictionary = TIPOS[tipo]
	if dados.has("fruto"):
		var fr: Dictionary = dados["fruto"]
		fauna.soltar_item(fr["solta"], onde, 1)
		fauna.soltar_item(fr["semente"], onde, 2)
		return
	var cu: Dictionary = dados["cultura"]
	if crescimento < 1.0:
		fauna.soltar_item(cu["semente"], onde, 1)
		return
	if cu.has("colhe"):
		var q: Vector2i = cu["quantos"]
		fauna.soltar_item(cu["colhe"], onde, randi_range(q.x, q.y))
	fauna.soltar_item(cu["semente"], onde, 2)


func de_madeira() -> bool:
	return TIPOS[tipo].get("madeira", false)


func para_salvar() -> Dictionary:
	var d := {"tipo": tipo, "lugar": _numeros(global_transform), "grade": _numeros(grade)}
	if bloco != Subsolo.NENHUM:
		d["bloco"] = [bloco.x, bloco.y, bloco.z, bloco.w]
	if _folha != null:
		d["aberta"] = aberta
		d["giro_da_folha"] = _folha.rotation.y
	if assador != null:
		d["assador"] = assador.para_salvar()
	if TIPOS[tipo].has("espinhos"):
		d["usos"] = _usos
	if apagada:
		d["apagada"] = true
	if tipo == "muda":
		d["muda"] = [idade, agua, seca, especie, 2]
	if TIPOS[tipo].has("cultura"):
		d["cultura"] = [crescimento, agua, _ate_o_fruto]
	return d


static func _numeros(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
		t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]


static func transform_de(n: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), Vector3(n[6], n[7], n[8])), Vector3(n[9], n[10], n[11]))


## Construção dona de um corpo de colisão (ou nula).
static func de(no: Object) -> Construcao:
	var atual := no as Node
	while atual != null:
		if atual is Construcao:
			return atual
		atual = atual.get_parent()
	return null


## Tem uma bancada construída perto do ponto?
static func bancada_perto(arvore: SceneTree, ponto: Vector3) -> bool:
	for b: Node3D in arvore.get_nodes_in_group("bancada"):
		if b.global_position.distance_to(ponto) <= ALCANCE_DA_BANCADA:
			return true
	return false


# --- onde pôr ----------------------------------------------------------------

## Onde a construção vai ficar se o jogador clicar agora: mira em `ponto`
## (com a normal da superfície), olhando para `olhar`.
## Devolve {"lugar": Transform3D, "grade": Transform3D, "valido": bool}.
static func lugar(o_tipo: String, arvore: SceneTree, ponto: Vector3, normal: Vector3, olhar: Vector3) -> Dictionary:
	var dados: Dictionary = TIPOS[o_tipo]
	var cima := ponto.normalized()
	var rente := olhar - cima * olhar.dot(cima)
	rente = rente.normalized() if rente.length_squared() > 0.0001 else Planeta.base_local(cima).z
	var encaixe: String = dados.get("encaixe", "")
	if encaixe.is_empty():
		# solto no chão, de frente para quem constrói
		var de_frente := -rente
		var t := Transform3D(Basis(cima.cross(de_frente).normalized(), cima, de_frente), ponto)
		var valido := normal.dot(cima) > 0.5
		if valido and dados.get("precisa_arado", false):
			# semente: só na terra arada, no meio do bloco, um pé por bloco
			var sub2 := arvore.get_first_node_in_group("subsolo") as Subsolo
			valido = false
			if sub2 != null:
				var chao := sub2.id_de(ponto - cima * 0.3)
				if sub2.macico(chao) and sub2.material_do_bloco(chao) == Subsolo.Mat.ARADO and not sub2.macico(sub2.vizinho(chao, Subsolo.LADOS[4])):
					var meio := sub2.centro(chao) + sub2.centro(chao).normalized() * Subsolo.LADO * 0.5
					t = Transform3D(Basis(meio.normalized().cross(de_frente).normalized(), meio.normalized(), de_frente).orthonormalized(), meio)
					valido = true
					for c: Node3D in arvore.get_nodes_in_group("construcao"):
						if c.global_position.distance_to(meio) < 0.5:
							valido = false
							break
		if valido and dados.get("precisa_terra", false):
			# muda: só pega na terra (grama ou terra)
			var sub := arvore.get_first_node_in_group("subsolo") as Subsolo
			if sub != null:
				var m := sub.material_do_bloco(sub.id_de(ponto - cima * 0.3))
				valido = m == Subsolo.Mat.SUPERFICIE or m == Subsolo.Mat.TERRA
		return {"lugar": t, "grade": Transform3D.IDENTITY, "valido": valido}
	var ref := _peca_perto(arvore, ponto, 7.0)
	var grade_da_vez: Transform3D
	if ref != null:
		grade_da_vez = ref.grade
	else:
		# a primeira peça cria a grade; piso começa um pouco acima do chão
		var origem := ponto + cima * (0.2 if encaixe == "piso" else 0.0)
		grade_da_vez = Transform3D(Basis(rente.cross(cima).normalized(), cima, -rente), origem)
	var local := grade_da_vez.affine_inverse() * (ponto + normal * 0.05)
	var t_local := Transform3D.IDENTITY
	match encaixe:
		"piso":
			var y := roundf(local.y / H) * H if ref != null else 0.0
			t_local.origin = Vector3(roundf(local.x / L) * L, y, roundf(local.z / L) * L)
		"parede":
			if ref == null:
				t_local.origin = Vector3.ZERO
			else:
				var fx := local.x / L
				var fz := local.z / L
				var ci := roundf(fx)
				var ck := roundf(fz)
				var nivel := floorf((local.y + 0.4) / H) * H
				if absf(fx - ci) > absf(fz - ck):
					t_local = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3((ci + signf(fx - ci) * 0.5) * L, nivel, ck * L))
				else:
					t_local.origin = Vector3(ci * L, nivel, (ck + signf(fz - ck) * 0.5) * L)
		"telhado":
			var y := roundf(local.y / H) * H if ref != null else 0.0
			# sobe para longe de quem constrói (para o lado em que ele olha)
			var lo := grade_da_vez.basis.inverse() * rente
			var giro := 0.0
			if absf(lo.x) > absf(lo.z):
				giro = -PI / 2.0 if lo.x > 0.0 else PI / 2.0
			else:
				giro = 0.0 if lo.z < 0.0 else PI
			t_local = Transform3D(Basis(Vector3.UP, giro), Vector3(roundf(local.x / L) * L, y, roundf(local.z / L) * L))
	var t := grade_da_vez * t_local
	# não pode duas peças do mesmo encaixe no mesmo lugar
	var valido := true
	for p: Construcao in arvore.get_nodes_in_group("peca"):
		if TIPOS[p.tipo].get("encaixe", "") == encaixe and p.global_position.distance_to(t.origin) < 0.3:
			valido = false
	return {"lugar": t, "grade": grade_da_vez, "valido": valido}


static func _peca_perto(arvore: SceneTree, ponto: Vector3, raio: float) -> Construcao:
	var melhor: Construcao = null
	var perto := raio
	for p: Construcao in arvore.get_nodes_in_group("peca"):
		var d := p.global_position.distance_to(ponto)
		if d < perto:
			perto = d
			melhor = p
	return melhor
