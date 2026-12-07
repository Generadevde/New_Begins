class_name Fauna
extends Node3D
## Cuida dos seres vivos em volta do jogador: faz nascer os bichos, tira do
## mundo quem ficou longe, empurra um ser para fora do outro e larga os itens
## que eles deixam.
##
## Luz manda em quem nasce (Iluminacao): os agressivos (esqueletos) nascem no
## escuro (de noite, dentro da mata fechada, longe das tochas) e os mansos
## (porcos) onde tem luz.
## O esqueleto que fica na luz desmonta e vira crânio; no escuro, levanta.
##
## Os seres só existem perto do jogador (onde o chão e as plantas estão
## carregados); longe dele não são simulados nem salvos.

const MANSOS_MAXIMO := 12  ## bichos mansos que nascem sozinhos por perto (a reprodução não tem limite)

const PORCOS_DISTANCIA := Vector2(35.0, 75.0)  ## de quão perto a quão longe nascem
const BIOMAS_DE_PORCO := [GeradorDoPlaneta.Bioma.CAMPO, GeradorDoPlaneta.Bioma.FLORESTA, GeradorDoPlaneta.Bioma.SAVANA]
const ESQUELETOS_MAXIMO := 8
const ESQUELETOS_DISTANCIA := Vector2(25.0, 40.0)
const BANDO_DE_ESQUELETOS := Vector2i(2, 4)
const INTERVALO_DE_ESQUELETOS := Vector2(25.0, 45.0)  ## segundos entre um bando e outro
const DISTANCIA_DE_SUMIR := 140.0  ## longe assim, o bicho sai (o manso fica guardado)
const DISTANCIA_DE_VOLTAR := 100.0  ## o guardado volta quando o jogador chega a essa distância

var planeta: Planeta
var jogador: Jogador
var ceu: Ceu
var seres: Array[Ser] = []
var ligada := true  ## o modo dev pode desligar o nascimento
var iluminacao: Iluminacao

var _conta := 0.0
var _proximo_bando := 8.0
var _itens: Node3D
## Os bichos mansos que saíram de perto do jogador: ficam guardados (onde
## estavam, com vida, fome, idade...) e voltam quando ele chega perto. Vão
## também no salvamento. Longe do jogador o tempo deles não corre.
var _guardados: Array = []
var _ninhos: Node3D  ## os ninhos das galinhas (ficam no mundo mesmo longe)


func preparar(o_planeta: Planeta, o_jogador: Jogador, o_ceu: Ceu) -> void:
	# roda depois dos bichos no quadro de física (para aplicar a gravidade de quem ficou parado)
	process_physics_priority = 10
	planeta = o_planeta
	jogador = o_jogador
	ceu = o_ceu
	_itens = Node3D.new()
	_itens.name = "ItensNoChao"
	add_child(_itens)


## Abaixo disso é escuro (nascem esqueletos; esqueleto levanta).
const ESCURO := 0.3
## Acima disso é claro (nascem porcos; esqueleto desmonta).
const CLARO := 0.45


## Quanta luz tem num ponto, de 0 a 1 (ver Iluminacao).
func luz_em(ponto: Vector3) -> float:
	return iluminacao.luz_em(ponto) if iluminacao != null else 1.0


func _physics_process(delta: float) -> void:
	_empurrar()
	# gravidade de quem ficou parado neste quadro (e prepara o próximo)
	for ser in seres:
		if is_instance_valid(ser):
			ser.cair(delta)
			ser.andou = false
	_conta -= delta
	if _conta > 0.0:
		return
	_conta = 2.0
	_tirar_os_longe()
	if not ligada:
		return
	_trazer_os_guardados()
	if _contar_mansos() < MANSOS_MAXIMO and randf() < 0.35:
		_nascer_porcos()
	# o esqueleto na luz desmonta e vira crânio; no escuro, levanta
	for ser in seres:
		if ser is Esqueleto and ser.vivo:
			var luz := luz_em(ser.global_position)
			if luz > CLARO:
				(ser as Esqueleto).desmoronar()
			elif luz < ESCURO:
				(ser as Esqueleto).levantar()
	_proximo_bando -= 2.0
	if _proximo_bando <= 0.0 and _contar(Esqueleto) < ESQUELETOS_MAXIMO:
		_proximo_bando = randf_range(INTERVALO_DE_ESQUELETOS.x, INTERVALO_DE_ESQUELETOS.y)
		_nascer_esqueletos()


## Faz nascer um ser de uma espécie num ponto (usado também pelo modo dev).
func nascer(especie: GDScript, direcao: Vector3) -> Ser:
	var ser: Ser = especie.new()
	ser.planeta = planeta
	ser.fauna = self
	add_child(ser)
	ser.colocar(direcao, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)))
	seres.append(ser)
	ser.tree_exited.connect(func() -> void: seres.erase(ser))
	return ser


## Larga um item no chão, jogado para um lado qualquer.
func soltar_item(id: String, ponto: Vector3, quantidade := 1) -> void:
	var item := _criar_item(id, ponto, quantidade)
	var cima := ponto.normalized()
	var lado := Planeta.base_local(cima).x.rotated(cima, randf() * TAU) * randf_range(0.6, 1.8)
	item.lancar(lado)


## Põe de volta um item que estava no chão quando o jogo foi salvo.
func repor_item(id: String, ponto: Vector3, quantidade: int, restante: float) -> void:
	var item := _criar_item(id, ponto, quantidade)
	item.restante = restante
	item.pousar()


## Os itens largados no chão agora: lista de ItemNoChao.
func itens_no_chao() -> Array:
	return _itens.get_children()


func _criar_item(id: String, ponto: Vector3, quantidade: int) -> ItemNoChao:
	var item := ItemNoChao.new()
	item.id = id
	item.quantidade = quantidade
	item.jogador = jogador
	item.planeta = planeta
	_itens.add_child(item)
	item.global_position = ponto
	return item


## Javalis vivos por perto (fêmeas, machos e leitões).
func _contar_mansos() -> int:
	var n := 0
	for ser in seres:
		if ser.vivo and ser is Porco:
			n += 1
	return n


func _contar(especie: GDScript) -> int:
	var n := 0
	for ser in seres:
		if ser.vivo and ser.get_script() == especie:
			n += 1
	return n


func _nascer_porcos() -> void:
	var centro := _ponto_em_volta(PORCOS_DISTANCIA, false)
	if centro == Vector3.ZERO:
		return
	# só onde tem luz
	if luz_em(centro * (planeta.raio + planeta.gerador.altitude(centro))) < CLARO:
		return
	var gerador := planeta.gerador
	var alt := gerador.altitude(centro)
	if not gerador.bioma(alt, gerador.temperatura(centro, alt), gerador.umidade(centro)) in BIOMAS_DE_PORCO:
		return
	# bando de um grupo (javalis, bovinos ou galináceos): um macho e 2 a 3 fêmeas
	var grupo: Array = _grupos_mansos().pick_random()
	var bando: Array[GDScript] = [grupo[0]]
	for i in randi_range(2, 3):
		bando.append(grupo[1])
	for especie in bando:
		var base := Planeta.base_local(centro)
		var perto := (centro * planeta.raio + base.x * randf_range(-4, 4) + base.z * randf_range(-4, 4)).normalized()
		if gerador.altitude(perto) > 1.0:
			nascer(especie, perto)


func _nascer_esqueletos() -> void:
	# metade das vezes tenta primeiro dentro de uma caverna (sempre escuro)
	if randf() < 0.5 and _nascer_na_caverna():
		return
	# senão, na superfície, num lugar escuro
	var centro := Vector3.ZERO
	for tentativa in 8:
		var ponto := _ponto_em_volta(ESQUELETOS_DISTANCIA, true)
		if ponto != Vector3.ZERO and luz_em(ponto * (planeta.raio + planeta.gerador.altitude(ponto))) < ESCURO:
			centro = ponto
			break
	if centro == Vector3.ZERO:
		_proximo_bando = 6.0  # não achou escuro agora; tenta de novo logo
		return
	for i in randi_range(BANDO_DE_ESQUELETOS.x, BANDO_DE_ESQUELETOS.y):
		var base := Planeta.base_local(centro)
		var perto := (centro * planeta.raio + base.x * randf_range(-3, 3) + base.z * randf_range(-3, 3)).normalized()
		if planeta.gerador.altitude(perto) > 0.5:
			nascer(Esqueleto, perto)


## Procura um chão de caverna escuro perto do jogador e faz nascer um bando
## lá. Devolve true se conseguiu.
func _nascer_na_caverna() -> bool:
	var espaco := get_world_3d().direct_space_state
	var cima_j := jogador.cima()
	for tentativa in 14:
		var rumo := jogador.frente.rotated(cima_j, randf() * TAU)
		var direcao := (jogador.global_position + rumo * randf_range(12.0, 45.0)).normalized()
		var alt := planeta.gerador.altitude(direcao)
		if alt < 3.0 or not planeta.subsolo.voxelado(Subsolo.chave_fina(direcao)):
			continue
		var ponto := direcao * (planeta.raio + alt - randf_range(6.0, Subsolo.FUNDO - 6.0))
		if planeta.subsolo.densidade(ponto) > -0.5:
			continue  # maciço: não é caverna
		var pergunta := PhysicsRayQueryParameters3D.create(ponto, ponto - direcao * 10.0, Jogador.CAMADA_DO_MUNDO)
		var achou := espaco.intersect_ray(pergunta)
		if achou.is_empty():
			continue
		var chao: Vector3 = achou["position"]
		if luz_em(chao) >= ESCURO:
			continue
		var base := Planeta.base_local(direcao)
		for i in randi_range(BANDO_DE_ESQUELETOS.x, BANDO_DE_ESQUELETOS.y):
			var ser: Ser = nascer(Esqueleto, direcao)
			ser.colocar_em(chao + direcao * 0.3 + base.x * randf_range(-1.0, 1.0) + base.z * randf_range(-1.0, 1.0))
		return true
	return false


## Sorteia um ponto em terra firme a uma distância do jogador. Com `atras`,
## prefere fora da vista dele. Devolve Vector3.ZERO se não achar.
func _ponto_em_volta(distancia: Vector2, atras: bool) -> Vector3:
	var cima := jogador.cima()
	for tentativa in 12:
		var rumo := jogador.frente.rotated(cima, randf_range(PI * 0.6, PI * 1.4) if atras else randf() * TAU)
		var ponto := (jogador.global_position + rumo * randf_range(distancia.x, distancia.y)).normalized()
		if planeta.gerador.altitude(ponto) > 1.0:
			return ponto
	return Vector3.ZERO


func _tirar_os_longe() -> void:
	for ser in seres.duplicate():
		if ser.global_position.distance_to(jogador.global_position) > DISTANCIA_DE_SUMIR:
			if ser.vivo and not ser.agressivo:
				_guardados.append(ser.para_guardar())
			seres.erase(ser)
			ser.queue_free()


## Os guardados perto do jogador voltam, do jeito que estavam.
func _trazer_os_guardados() -> void:
	for d: Dictionary in _guardados.duplicate():
		var p: Array = d["pos"]
		var ponto := Vector3(p[0], p[1], p[2])
		if ponto.distance_to(jogador.global_position) > DISTANCIA_DE_VOLTAR:
			continue
		_guardados.erase(d)
		var especie := load(String(d["especie"])) as GDScript
		if especie == null:
			continue
		var ser := nascer(especie, ponto.normalized())
		ser.colocar_em(ponto)
		ser.restaurar(d)


## Os grupos de mansos: [macho, fêmea]. Cada bando que nasce é de um grupo.
func _grupos_mansos() -> Array:
	return [[JavaliMacho, Porco], [Boi, Vaca], [Galo, Galinha]]


## Um ninho de galinha novo no ponto (deitado no chão).
func criar_ninho(ponto: Vector3) -> Ninho:
	if _ninhos == null:
		_ninhos = Node3D.new()
		_ninhos.name = "Ninhos"
		add_child(_ninhos)
	var n := Ninho.new()
	_ninhos.add_child(n)
	n.global_transform = Transform3D(Planeta.base_local(ponto.normalized()), ponto)
	return n


## O ninho mais perto do ponto (até 1,5 m), ou nulo.
func ninho_em(ponto: Vector3) -> Ninho:
	if _ninhos == null:
		return null
	for n: Ninho in _ninhos.get_children():
		if n.global_position.distance_to(ponto) < 1.5 and not n.is_queued_for_deletion():
			return n
	return null


func ninhos_para_salvar() -> Array:
	var lista := []
	if _ninhos != null:
		for n: Ninho in _ninhos.get_children():
			if not n.is_queued_for_deletion():
				lista.append(n.para_salvar())
	return lista


func carregar_ninhos(lista: Array) -> void:
	for d: Array in lista:
		var n := criar_ninho(Vector3(d[0], d[1], d[2]))
		n.ovos = int(d[3])


## Para o salvamento: os mansos vivos por perto e os guardados.
func para_salvar() -> Array:
	var lista := _guardados.duplicate()
	for ser in seres:
		if ser.vivo and not ser.agressivo:
			lista.append(ser.para_guardar())
	return lista


## Do salvamento: todos ficam guardados e voltam quando o jogador chega perto.
func carregar(lista: Array) -> void:
	_guardados = lista.duplicate()


## Um ser não entra no outro, e o jogador não atravessa os bichos.
func _empurrar() -> void:
	for i in seres.size():
		var a := seres[i]
		if not a.vivo:
			continue
		for j in range(i + 1, seres.size()):
			var b := seres[j]
			if not b.vivo:
				continue
			var fora := a.global_position - b.global_position
			var folga := a.raio_do_corpo + b.raio_do_corpo - fora.length()
			if folga > 0.0 and fora.length() > 0.001:
				var cima := a.cima()
				fora = (fora - cima * fora.dot(cima)).normalized() * folga * 0.5
				a.global_position += fora
				b.global_position -= fora
