class_name Maos
extends Node3D
## Os dois braços em primeira pessoa, em 3D, presos à câmera. Cada mão fica
## aberta quando está vazia e fecha no item que segura (ou no soco). O item é
## o mesmo modelo 3D que aparece no chão.
##
## Tudo aqui está nos eixos da câmera: x para a direita, y para cima e -z para
## a frente. O punho fica num ponto e o antebraço aponta para o ombro, que fica
## embaixo, fora da tela.
##
## Golpes (lidos do Golpe de cada mão): soco (o punho vai para o meio da
## tela), estocada (a ponta vai para a frente) e diagonal (com duas mãos, o
## machado, segurado na diagonal, ergue por cima do ombro e desce cortando de
## cima à direita para baixo à esquerda; com uma, a picareta desce na frente) e
## cavada (pá com duas mãos: finca a lâmina para a frente e para baixo). Itens de duas mãos: a mão direita
## segura perto do fim do cabo e a esquerda mais acima.

const OMBRO := Vector3(0.32, -0.6, 0.12)  ## ombro direito; o esquerdo é espelhado
const DESCANSO := Vector3(0.25, -0.27, -0.47)  ## punho direito parado
const SOCO := Vector3(0.04, -0.13, -0.78)  ## aonde o punho direito chega no soco
const ESTOCADA := Vector3(-0.08, 0.06, -0.42)  ## quanto o punho anda na estocada de uma mão
const BALANCO := Vector2(0.016, 0.022)  ## metros que a mão balança com o passo
## Machado (duas mãos): [punho direito, direção do cabo] parado, erguido e no
## fim do corte. ERGUER é a parte do avanço do golpe gasta erguendo.
const MACHADO_DESCANSO := [Vector3(0.1, -0.44, -0.42), Vector3(0.62, 0.7, -0.3)]
const MACHADO_ERGUIDO := [Vector3(0.3, -0.32, -0.52), Vector3(0.45, 0.8, 0.3)]
const MACHADO_CORTE := [Vector3(0.06, -0.32, -0.5), Vector3(-0.7, 0.0, -0.6)]
const ERGUER := 0.45

var jogador: Jogador

var _bracos := {}  ## "esquerda"/"direita" -> {"raiz", "aberta", "fechada"}
# arco: a corda é desenhada aqui (vai até a mão que puxa) e a flecha encaixada
var _corda: MeshInstance3D
var _malha_da_corda: ImmediateMesh
var _flecha_na_corda: Node3D
const ESCALA_DO_ARCO := 0.55
const ESCALA_DA_FLECHA := 0.8
var _itens := {}  ## mão -> [id, Node3D]


func preparar(o_jogador: Jogador) -> void:
	jogador = o_jogador
	for mao in ["esquerda", "direita"]:
		var raiz := Modelo.cena("res://modelos/braco_%s.glb" % ("esquerdo" if mao == "esquerda" else "direito"))
		raiz.name = "Braco" + mao.capitalize()
		add_child(raiz)
		var partes := {"raiz": raiz}
		for nome in ["aberta", "fechada"]:
			partes[nome] = raiz.find_child(nome, true, false)
		_sem_sombra(raiz)
		_bracos[mao] = partes
		_itens[mao] = ["", null]
	_malha_da_corda = ImmediateMesh.new()
	_corda = MeshInstance3D.new()
	_corda.mesh = _malha_da_corda
	var fio := StandardMaterial3D.new()
	fio.roughness = 0.9
	fio.cull_mode = BaseMaterial3D.CULL_DISABLED
	fio.albedo_color = Color("8a826f")
	_corda.material_override = fio
	add_child(_corda)
	_flecha_na_corda = Modelo.cena(Itens.modelo("flecha"))
	add_child(_flecha_na_corda)
	_sem_sombra(_corda)
	_sem_sombra(_flecha_na_corda)
	_corda.visible = false
	_flecha_na_corda.visible = false


## Camada de desenho dos braços e do que eles seguram: a luz da tocha na mão
## não pega neles (de tão perto, deixava a mão branca); uma luz fraca só
## deles faz esse papel.
const CAMADA_DAS_MAOS := 1 << 9


func _sem_sombra(no: Node) -> void:
	if no is GeometryInstance3D:
		(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(no as GeometryInstance3D).layers = CAMADA_DAS_MAOS
	for filho in no.get_children():
		_sem_sombra(filho)


## Tocha na mão debaixo de chuva: apaga (e acende sozinha de novo quando
## sai da chuva — o jogador sopra a brasa debaixo do teto).
var _chuva_na_tocha := 0.0
var _tocha_apagada := false


func _tocha_e_chuva(delta: float) -> void:
	var clima := get_tree().get_first_node_in_group("clima") as Clima
	if clima == null:
		return
	var molhando := clima.chuva_aqui > 0.2 and not clima.sob_teto and not clima.neve_aqui
	_chuva_na_tocha = clampf(_chuva_na_tocha + (delta * clima.chuva_aqui if molhando else -delta * 0.7), 0.0, 4.0)
	_tocha_apagada = _chuva_na_tocha >= 3.0 or (_tocha_apagada and _chuva_na_tocha > 1.0)
	for mao: String in _itens:
		var no: Node3D = _itens[mao][1]
		if no == null or not is_instance_valid(no) or no.get_node_or_null("Luz") == null:
			continue
		if bool(no.get_meta("apagada", false)) == _tocha_apagada:
			continue
		no.set_meta("apagada", _tocha_apagada)
		for filho in no.get_children():
			if filho is FonteDeLuz or filho.name == "LuzDaMao":
				(filho as Node3D).visible = not _tocha_apagada
				if filho is FonteDeLuz:
					if _tocha_apagada:
						filho.remove_from_group(FonteDeLuz.GRUPO)
					else:
						filho.add_to_group(FonteDeLuz.GRUPO)
			elif filho.name == "Apagada":
				(filho as Node3D).visible = _tocha_apagada
			else:
				(filho as Node3D).visible = not _tocha_apagada
		if _tocha_apagada and no.get_node_or_null("Apagada") == null:
			var ap := Modelo.cena("res://modelos/itens/tocha_apagada.glb")
			ap.name = "Apagada"
			_sem_sombra(ap)
			no.add_child(ap)


func _process(_delta: float) -> void:
	_tocha_e_chuva(_delta)
	if jogador == null:
		return
	# protegido depois de renascer: os braços piscam
	visible = not (jogador.protegido > 0.0 and fmod(jogador.protegido, 0.3) < 0.15)
	var balanco := jogador.balanco()
	var id_e := jogador.item_na_mao("esquerda")
	var id_d := jogador.item_na_mao("direita")
	var com_arco := not id_e.is_empty() and jogador.espaco == jogador.espaco_direito and Itens.dados(id_e).has("arco")
	_corda.visible = com_arco
	_flecha_na_corda.visible = com_arco and jogador.arco.puxando
	if com_arco:
		_arco(id_e, balanco)
	elif not id_e.is_empty() and jogador.espaco == jogador.espaco_direito and Itens.dados(id_e).get("duas_maos", false):
		_duas_maos(id_e, jogador.golpe, balanco)
	else:
		_mao_sozinha("esquerda", jogador.golpe, id_e, balanco)
		_mao_sozinha("direita", jogador.golpe_direito, id_d, balanco)


## Espelha um ponto da mão direita para a esquerda.
static func _lado(v: Vector3, mao: String) -> Vector3:
	return Vector3(-v.x, v.y, v.z) if mao == "esquerda" else v


## Põe o punho no ponto, com o antebraço apontando para o ombro e o "em pé" do
## punho (por onde passa o cabo) virado para `cima`.
func _por_braco(mao: String, punho: Vector3, cima: Vector3, fechada: bool) -> void:
	var partes: Dictionary = _bracos[mao]
	var raiz: Node3D = partes["raiz"]
	var ombro := _lado(OMBRO, mao)
	var para_fora := (punho - ombro).normalized()
	raiz.transform = Transform3D(Basis.looking_at(para_fora, cima), punho)
	(partes["aberta"] as Node3D).visible = not fechada
	(partes["fechada"] as Node3D).visible = fechada


## Pega (ou troca) o modelo do item que a mão segura (`caminho`: outro
## modelo no lugar do do item, como o arco sem corda).
func _item(mao: String, id: String, caminho := "") -> Node3D:
	var atual: Array = _itens[mao]
	var chave := id + caminho
	if atual[0] != chave:
		if atual[1] != null:
			(atual[1] as Node3D).queue_free()
		var novo: Node3D = null
		if not id.is_empty():
			novo = Modelo.cena(caminho if not caminho.is_empty() else Itens.modelo(id))
			_sem_sombra(novo)
			add_child(novo)
			# item que ilumina (tocha): a luz vai junto, na ponta
			var luz_do_item: Dictionary = Itens.dados(id).get("luz", {})
			if not luz_do_item.is_empty():
				var luz := FonteDeLuz.new()
				luz.name = "Luz"
				luz.position = Vector3(0, 0.5, 0)
				novo.add_child(luz)
				luz.preparar(luz_do_item["raio"], luz_do_item["forca"])
				luz.light_cull_mask = 0xFFFFF & ~CAMADA_DAS_MAOS
				var luz_da_mao := OmniLight3D.new()
				luz_da_mao.name = "LuzDaMao"
				luz_da_mao.position = Vector3(0, 0.5, 0)
				luz_da_mao.light_color = Color("ffa04a")
				luz_da_mao.light_energy = 0.35
				luz_da_mao.omni_range = 1.4
				luz_da_mao.light_cull_mask = CAMADA_DAS_MAOS
				novo.add_child(luz_da_mao)
		_itens[mao] = [chave, novo]
	return _itens[mao][1]


## Uma mão com o seu próprio item (ou vazia).
func _mao_sozinha(mao: String, golpe: Golpe, id: String, balanco: Vector2) -> void:
	var lado := -1.0 if mao == "esquerda" else 1.0
	var punho := _lado(DESCANSO, mao) + Vector3(balanco.x * BALANCO.x * lado, -balanco.y * BALANCO.y, 0.0)
	var cima := Vector3(-0.25 * lado, 1.0, 0.0).normalized()
	var inclina := 0.0  # o item deita para a frente (estocada)
	var a := golpe.avanco()
	if golpe.com_arma() and golpe.estilo() == "diagonal":
		# golpe de cima para baixo com uma mão (picareta): ergue e desce na frente
		punho += Vector3(-0.08 * lado, -0.06, -0.28) * a
		inclina = 2.1 * a - 0.5 * (1.0 - a) * float(a > 0.0)
	elif golpe.com_arma():
		# estocada de uma mão: o punho vai para a frente e a ponta aponta para lá
		punho += _lado(ESTOCADA, mao) * a
		inclina = 1.25 * a
	elif golpe.ativo:
		# soco: o punho vai para o meio da tela, um pouco virado
		punho = punho.lerp(_lado(SOCO, mao), a)
		cima = cima.lerp(Vector3(0.6 * lado, 1.0, 0.0).normalized(), a).normalized()
	var segura := not id.is_empty()
	if not segura and not golpe.ativo:
		# mão vazia e parada: relaxada, a palma virada para baixo
		cima = Vector3(-lado, 0.45, 0.0).normalized()
		punho += Vector3(0.0, -0.03, 0.02)
	_por_braco(mao, punho, cima, segura or golpe.ativo)
	var item := _item(mao, id if not (golpe.ativo and not golpe.com_arma()) else "")
	if item != null:
		var jeito := Itens.jeito_na_mao(id)
		var giro: Vector3 = jeito.get("giro", Vector3(-20, 0, 0))
		var raiz: Node3D = _bracos[mao]["raiz"]
		var base := raiz.transform.basis * Basis.from_euler(giro * PI / 180.0)
		# inclina para a frente em volta do eixo de lado do punho
		base = Basis(raiz.transform.basis.x, -inclina) * base
		item.transform = Transform3D(base.scaled(Vector3.ONE * float(jeito.get("escala", 1.0))), raiz.transform.origin + raiz.transform.basis * (jeito.get("desvio", Vector3.ZERO) as Vector3))


## Arco: a mão esquerda segura o arco em pé na frente; a direita puxa a
## corda (com a flecha encaixada) até perto do rosto. Puxando, o arco sobe
## para a mira. Depois de soltar, a mão direita recua e volta.
func _arco(id: String, balanco: Vector2) -> void:
	var arco := jogador.arco
	var p := arco.puxada if arco.puxando else 0.0
	var bal := Vector3(balanco.x * BALANCO.x, -balanco.y * BALANCO.y, 0.0) * (1.0 - 0.7 * p)
	var mira := smoothstep(0.0, 1.0, minf(p * 5.0, 1.0)) if arco.puxando else 0.0
	var pega := Vector3(-0.2, -0.24, -0.5).lerp(Vector3(-0.06, -0.15, -0.6), mira) + bal
	# um tremidinho com a corda toda puxada (o braço cansa)
	if p >= 1.0:
		var t := Time.get_ticks_msec() * 0.001
		pega += Vector3(sin(t * 23.0), sin(t * 17.0 + 1.0), 0.0) * 0.0025
	var cima_arco := Vector3(0.45, 1.0, 0.15).normalized().slerp(Vector3(-0.4, 1.0, 0.05).normalized(), mira)
	var z := Vector3(0, 0, 1)
	z = (z - cima_arco * z.dot(cima_arco)).normalized()
	var x := cima_arco.cross(z).normalized()
	var b := Basis(x, cima_arco, z)
	_por_braco("esquerda", pega, cima_arco, true)
	var item := _item("esquerda", id, "res://modelos/itens/arco_sem_corda.glb")
	item.transform = Transform3D(b.scaled(Vector3.ONE * ESCALA_DO_ARCO), pega)
	# a corda: das pontas até o ponto puxado
	var s := ESCALA_DO_ARCO
	var topo := pega + b * Vector3(0, 0.6 * s, 0.1 * s)
	var baixo := pega + b * Vector3(0, -0.6 * s, 0.1 * s)
	var encaixe := pega + b * Vector3(0, 0, 0.1 * s)
	var rosto := Vector3(0.02, -0.15, -0.27)
	var puxado := encaixe.lerp(rosto, p * 0.92)
	# depois de soltar, a corda ainda vibra um pouco
	puxado += b.x * sin(arco.solta * 40.0) * 0.012 * arco.solta
	_desenhar_corda([topo, puxado, baixo])
	# a mão direita: na corda quando puxa; recua ao soltar; senão descansa
	var direita: Vector3
	var cima_d := Vector3(-0.35, 1.0, 0.1).normalized()
	if arco.puxando:
		direita = puxado + Vector3(0.022, -0.02, 0.03)
	elif arco.solta > 0.0:
		direita = rosto + Vector3(0.04, 0.01, 0.015) * arco.solta + Vector3(0.022, -0.02, 0.0)
	else:
		direita = DESCANSO + Vector3(balanco.x * BALANCO.x, -balanco.y * BALANCO.y, 0.0)
		cima_d = Vector3(-0.25, 1.0, 0.0).normalized()
	_por_braco("direita", direita, cima_d, arco.puxando or arco.solta > 0.0)
	_item("direita", "")
	if arco.puxando:
		var d := (pega - puxado).normalized()
		var fx := d.cross(Vector3.UP).normalized()
		_flecha_na_corda.transform = Transform3D(Basis(fx, d, fx.cross(d)).scaled(Vector3.ONE * ESCALA_DA_FLECHA), puxado + d * 0.33 * ESCALA_DA_FLECHA)


## A corda do arco: tirinhas finas entre os pontos, viradas para a câmera.
func _desenhar_corda(pontos: Array) -> void:
	_malha_da_corda.clear_surfaces()
	_malha_da_corda.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var largura := 0.0024
	for k in pontos.size() - 1:
		var a: Vector3 = pontos[k]
		var c: Vector3 = pontos[k + 1]
		var lado := (c - a).cross(a).normalized() * largura
		for v: Vector3 in [a - lado, a + lado, c + lado, a - lado, c + lado, c - lado]:
			_malha_da_corda.surface_add_vertex(v)
	_malha_da_corda.surface_end()


## Arma de duas mãos: o item fica no punho direito e a mão esquerda segura
## mais acima no cabo. O golpe mexe as duas juntas.
func _duas_maos(id: String, golpe: Golpe, balanco: Vector2) -> void:
	var jeito := Itens.jeito_na_mao(id)
	var a := golpe.avanco() if golpe.com_arma() else 0.0
	var estilo := golpe.estilo() if golpe.com_arma() else String(Itens.dados(id)["arma"].get("golpe", "estocada"))
	var bal := Vector3(balanco.x * BALANCO.x, -balanco.y * BALANCO.y, 0.0)
	var direita: Vector3
	var cabo: Vector3  # do punho direito para a ponta
	var gume: Vector3  # para onde o gume (ou a ponta chata) vira
	if estilo == "diagonal":
		# machado: segurado na diagonal, à direita (a cabeça fora da mira).
		# No golpe ergue para trás por cima do ombro e desce cortando em
		# diagonal, da direita em cima para a esquerda embaixo, passando pela
		# mira; depois volta.
		var pos_descanso := MACHADO_DESCANSO[0] as Vector3
		var cabo_descanso := (MACHADO_DESCANSO[1] as Vector3).normalized()
		var pos_erguido := MACHADO_ERGUIDO[0] as Vector3
		var cabo_erguido := (MACHADO_ERGUIDO[1] as Vector3).normalized()
		var pos_corte := MACHADO_CORTE[0] as Vector3
		var cabo_corte := (MACHADO_CORTE[1] as Vector3).normalized()
		var antes_do_impacto := golpe.com_arma() and golpe.quadro < Golpe.IMPACTO_DA_ARMA
		if antes_do_impacto and a < ERGUER:
			var t := smoothstep(0.0, 1.0, a / ERGUER)
			direita = pos_descanso.lerp(pos_erguido, t)
			cabo = cabo_descanso.slerp(cabo_erguido, t)
		elif antes_do_impacto:
			var t := (a - ERGUER) / (1.0 - ERGUER)
			t = t * t  # desce acelerando
			direita = pos_erguido.lerp(pos_corte, t)
			cabo = cabo_erguido.slerp(cabo_corte, t)
		else:
			direita = pos_descanso.lerp(pos_corte, a)
			cabo = cabo_descanso.slerp(cabo_corte, a)
		# o gume aponta para onde o corte vai (no plano do golpe)
		var eixo := cabo_erguido.cross(cabo_corte).normalized()
		gume = eixo.cross(cabo).normalized()
	elif estilo == "cavada":
		# pá: o cabo desce na diagonal, a lâmina na frente, embaixo; o golpe
		# finca a lâmina para a frente e para baixo e volta
		cabo = Vector3(-0.2, -0.2, -0.96).normalized()
		direita = Vector3(0.17, -0.2, -0.22) + cabo * 0.28 * a
		gume = Vector3(0.0, 1.0, 0.0)  # a lâmina deitada, de concha para cima
	else:
		# lança: deitada apontando para o meio da tela; vai para a frente ao longo dela
		cabo = Vector3(-0.14, 0.1, -1.0).normalized()
		direita = Vector3(0.22, -0.3, -0.22) + cabo * 0.45 * a
		gume = Vector3(0.0, 1.0, 0.0)
	direita += bal
	var entre := float(jeito.get("entre_maos", 0.35))
	var esquerda := direita + cabo * entre
	_por_braco("direita", direita, cabo, true)
	_por_braco("esquerda", esquerda, cabo, true)
	# um modelo só, no punho direito
	_item("esquerda", "")
	var item := _item("direita", id)
	var z := -(gume - cabo * gume.dot(cabo)).normalized()
	var x := cabo.cross(z).normalized()
	var base := Basis(x, cabo, z)
	item.transform = Transform3D(base.scaled(Vector3.ONE * float(jeito.get("escala", 1.0))), direita)
