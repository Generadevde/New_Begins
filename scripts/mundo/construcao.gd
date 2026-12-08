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
		"item": "cerca_madeira", "vida": 25.0, "madeira": true, "encaixe": "bloco", "cerca": true},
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

## As peças de bloco por bloco (Vector4i -> Construcao) e o chão em blocos.
static var por_bloco := {}
static var subsolo: Subsolo

var tipo := ""
var vida := 1.0
var bloco := Subsolo.NENHUM  ## a célula da grade de blocos (cerca, porteira)
var aberta := false  ## porteira
var _bracos: Node3D  ## os lances da cerca, um para cada vizinho
var _folha: Node3D  ## a folha da porteira (gira na dobradiça)
var grade := Transform3D.IDENTITY  ## a grade das peças em que esta encaixou
var fauna: Fauna  ## para devolver o item ao desmontar (o mundo liga)


## Põe a construção no lugar dado (de Construcao.lugar).
func preparar(o_tipo: String, lugar: Transform3D, a_grade := Transform3D.IDENTITY, extra := {}) -> void:
	tipo = o_tipo
	grade = a_grade
	var dados: Dictionary = TIPOS[tipo]
	vida = dados.get("vida", 10.0)
	add_to_group(dados["grupo"])
	add_to_group("construcao")
	if dados.get("encaixe", "") == "bloco":
		_preparar_no_bloco(dados, lugar, extra)
		return
	var visual := Modelo.cena(dados["modelo"])
	visual.position.y = float(dados.get("erguer", 0.0)) * float(dados.get("escala", 1.0))
	visual.scale = Vector3.ONE * float(dados.get("escala", 1.0))
	add_child(visual)
	# corpo sólido (a tocha é "fina": só o golpe acerta)
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = CAMADA_FINA if dados.get("fina", false) else Jogador.CAMADA_DO_MUNDO
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = dados["caixa"][0]
	forma.shape = caixa
	forma.position = dados["caixa"][1]
	if dados.has("inclina"):
		forma.rotation.x = dados["inclina"]
	corpo.add_child(forma)
	add_child(corpo)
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
	global_transform = lugar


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
	if dados.get("cerca", false):
		_caixa(corpo, Vector3(0.2, ALTURA_DA_CERCA, 0.2), Vector3(0, ALTURA_DA_CERCA / 2.0, 0))
		_bracos = Node3D.new()
		_bracos.name = "Bracos"
		add_child(_bracos)
		ajustar()
		_avisar_vizinhos()
	elif dados.get("porteira", false):
		for x in [-0.43, 0.43]:
			_caixa(corpo, Vector3(0.17, ALTURA_DA_CERCA + 0.1, 0.17), Vector3(x, (ALTURA_DA_CERCA + 0.1) / 2.0, 0))
		_folha = Node3D.new()
		_folha.name = "Folha"
		_folha.position.x = DOBRADICA
		add_child(_folha)
		_folha.add_child(Modelo.cena(FOLHA))
		var corpo_folha := StaticBody3D.new()
		corpo_folha.collision_layer = Jogador.CAMADA_DO_MUNDO
		_folha.add_child(corpo_folha)
		_caixa(corpo_folha, Vector3(0.7, ALTURA_DA_CERCA - 0.15, 0.1), Vector3(0.38, (ALTURA_DA_CERCA - 0.15) / 2.0 + 0.05, 0))
		aberta = extra.get("aberta", false)
		_folha.rotation.y = float(extra.get("giro_da_folha", 0.0))
		_avisar_vizinhos()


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
		var braco := Modelo.cena(ARMACAO)
		braco.rotation.y = giro
		_bracos.add_child(braco)
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(0.5, ALTURA_DA_CERCA, 0.12)
		forma.shape = caixa
		forma.rotation.y = giro
		forma.position = Vector3(cos(giro) * 0.25, ALTURA_DA_CERCA / 2.0, -sin(giro) * 0.25)
		forma.set_meta("braco", true)
		corpo.add_child(forma)


func _liga_com(viz: Vector4i) -> bool:
	var outra: Construcao = por_bloco.get(viz)
	if outra != null and is_instance_valid(outra):
		if TIPOS[outra.tipo].get("cerca", false):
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
	var alvo := 0.0
	if aberta:
		var lado := to_local(de_onde).z
		alvo = PI / 2.0 if lado > 0.0 else -PI / 2.0
	var t := create_tween()
	t.tween_property(_folha, "rotation:y", alvo, ABRIR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A porteira para onde o jogador olha, ao alcance (ou nula).
static func porteira_na_mira(no: Node3D, origem: Vector3, frente: Vector3) -> Construcao:
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem + frente * ALCANCE_DE_USAR, Jogador.CAMADA_DO_MUNDO)
	var achou := no.get_world_3d().direct_space_state.intersect_ray(pergunta)
	if achou.is_empty():
		return null
	var c := de(achou["collider"])
	if c != null and TIPOS[c.tipo].get("porteira", false):
		return c
	return null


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
func receber_golpe(dano: float) -> void:
	vida -= dano
	if vida > 0.0:
		return
	var item: String = TIPOS[tipo].get("item", "")
	if not item.is_empty() and fauna != null:
		fauna.soltar_item(item, global_position + global_basis.y * 0.6, 1)
	queue_free()


func de_madeira() -> bool:
	return TIPOS[tipo].get("madeira", false)


func para_salvar() -> Dictionary:
	var d := {"tipo": tipo, "lugar": _numeros(global_transform), "grade": _numeros(grade)}
	if bloco != Subsolo.NENHUM:
		d["bloco"] = [bloco.x, bloco.y, bloco.z, bloco.w]
	if _folha != null:
		d["aberta"] = aberta
		d["giro_da_folha"] = _folha.rotation.y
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
		return {"lugar": t, "grade": Transform3D.IDENTITY, "valido": normal.dot(cima) > 0.5}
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
