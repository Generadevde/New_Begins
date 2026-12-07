class_name Construcao
extends Node3D
## Coisa que o jogador constrói segurando o item e clicando (campo "constroi"
## em Itens): a bancada de trabalho primitiva (botão direito nela abre a
## criação de 4 espaços), a tocha (fica fincada iluminando, FonteDeLuz) e as
## peças de casa: piso, parede, teto e telhado, de madeira e de pedra.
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

var tipo := ""
var vida := 1.0
var grade := Transform3D.IDENTITY  ## a grade das peças em que esta encaixou
var fauna: Fauna  ## para devolver o item ao desmontar (o mundo liga)


## Põe a construção no lugar dado (de Construcao.lugar).
func preparar(o_tipo: String, lugar: Transform3D, a_grade := Transform3D.IDENTITY) -> void:
	tipo = o_tipo
	grade = a_grade
	var dados: Dictionary = TIPOS[tipo]
	vida = dados.get("vida", 10.0)
	add_to_group(dados["grupo"])
	add_to_group("construcao")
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
	return {"tipo": tipo, "lugar": _numeros(global_transform), "grade": _numeros(grade)}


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
