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
## machado desce de cima à direita para baixo à esquerda; com uma, a picareta
## desce na frente). Itens de duas mãos: a mão direita
## segura perto do fim do cabo e a esquerda mais acima.

const OMBRO := Vector3(0.32, -0.6, 0.12)  ## ombro direito; o esquerdo é espelhado
const DESCANSO := Vector3(0.25, -0.27, -0.47)  ## punho direito parado
const SOCO := Vector3(0.04, -0.13, -0.78)  ## aonde o punho direito chega no soco
const ESTOCADA := Vector3(-0.08, 0.06, -0.42)  ## quanto o punho anda na estocada de uma mão
const BALANCO := Vector2(0.016, 0.022)  ## metros que a mão balança com o passo

var jogador: Jogador

var _bracos := {}  ## "esquerda"/"direita" -> {"raiz", "aberta", "fechada"}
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


func _sem_sombra(no: Node) -> void:
	if no is GeometryInstance3D:
		(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for filho in no.get_children():
		_sem_sombra(filho)


func _process(_delta: float) -> void:
	if jogador == null:
		return
	# protegido depois de renascer: os braços piscam
	visible = not (jogador.protegido > 0.0 and fmod(jogador.protegido, 0.3) < 0.15)
	var balanco := jogador.balanco()
	var id_e := jogador.item_na_mao("esquerda")
	var id_d := jogador.item_na_mao("direita")
	if not id_e.is_empty() and jogador.espaco == jogador.espaco_direito and Itens.dados(id_e).get("duas_maos", false):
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


## Pega (ou troca) o modelo do item que a mão segura.
func _item(mao: String, id: String) -> Node3D:
	var atual: Array = _itens[mao]
	if atual[0] != id:
		if atual[1] != null:
			(atual[1] as Node3D).queue_free()
		var novo: Node3D = null
		if not id.is_empty():
			novo = Modelo.cena(Itens.modelo(id))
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
		_itens[mao] = [id, novo]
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
		# machado: em pé sobre o ombro direito; desce cortando para a esquerda
		direita = Vector3(0.3, -0.42, -0.5).lerp(Vector3(-0.04, -0.33, -0.62), a)
		cabo = Vector3(-0.28, 0.75, -0.6).normalized().slerp(Vector3(-0.5, -0.3, -1.0).normalized(), a)
		# o gume olha meio para longe de quem segura e meio para a esquerda (vê-se a lâmina)
		gume = ((direita + cabo * 0.8).normalized() + Vector3(-0.9, 0.0, 0.0)).normalized().lerp(Vector3(-0.3, -1.0, 0.0), a * a).normalized()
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
