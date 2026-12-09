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
##
## Processamento: não há limite fixo de bichos. Cada ser tem um nível de
## detalhe pela distância (Ser.Nivel): perto pensa todo quadro, com física;
## no meio pensa umas 5 vezes por segundo, andando rente ao relevo; longe,
## menos ainda e sem animar. Os passos de quem está longe dividem um
## orçamento de tempo por quadro. A lotação (quantos bichos podem existir)
## sobe enquanto o computador aguenta e desce quando o quadro pesa: num
## computador forte cabem 500, num fraco 60.

const ORCAMENTO_MS := 2.0  ## tempo por quadro para os passos de quem está longe
const INTERVALO_MEDIO := 0.2  ## segundos entre os passos de quem está no meio
const INTERVALO_LONGE := 0.6
const PERTO_MAXIMO := 45.0  ## metros: até aqui, física e todo quadro
const PERTO_MINIMO := 18.0  ## quando pesa, o "perto" encolhe até aqui
const MEDIO := 90.0  ## metros: até aqui, o meio
const LOTACAO_INICIAL := 48.0
const LOTACAO_MINIMA := 16.0
const PARTE_MANSA := 0.4  ## dos que nascem sozinhos: 40% da lotação mansos, o resto agressivos

const PORCOS_DISTANCIA := Vector2(35.0, 75.0)  ## de quão perto a quão longe nascem
const BIOMAS_DE_PORCO := [GeradorDoPlaneta.Bioma.CAMPO, GeradorDoPlaneta.Bioma.FLORESTA, GeradorDoPlaneta.Bioma.SAVANA]
const ESQUELETOS_DISTANCIA := Vector2(25.0, 40.0)
const BANDO_DE_ESQUELETOS := Vector2i(2, 4)
const CHANCE_DE_ARANHA := 0.3  ## das vezes que nascem agressivos, uma aranha sozinha
const CHANCE_DE_TROLL := 0.2  ## das vezes que nascem agressivos na superfície, um troll sozinho
const INTERVALO_DE_ESQUELETOS := Vector2(25.0, 45.0)  ## segundos entre um bando e outro
const DISTANCIA_DE_SUMIR := 140.0  ## longe assim, o bicho sai (o manso fica guardado)
const DISTANCIA_DE_VOLTAR := 100.0  ## o guardado volta quando o jogador chega a essa distância

var planeta: Planeta
var jogador: Jogador
var ceu: Ceu
var seres: Array[Ser] = []
var ligada := true  ## o modo dev pode desligar o nascimento
var iluminacao: Iluminacao
var perigo: Perigo  ## dificuldade da região (nível dos bichos) e a noite vermelha

var _conta := 0.0
var lotacao := LOTACAO_INICIAL  ## quantos bichos o computador aguenta agora (medido)
var raio_perto := PERTO_MAXIMO
var _vez := 0  ## de onde começa a rodada dos passos de quem está longe
var _niveis_em := 0.0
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
func luz_em(ponto: Vector3, com_fontes := true) -> float:
	return iluminacao.luz_em(ponto, com_fontes) if iluminacao != null else 1.0


func _physics_process(delta: float) -> void:
	_empurrar()
	# gravidade de quem ficou parado neste quadro (e prepara o próximo)
	for ser in seres:
		if is_instance_valid(ser) and ser.nivel == Ser.Nivel.PERTO:
			ser.cair(delta)
			ser.andou = false
	_passos_de_longe(delta)
	for ser in seres:
		if is_instance_valid(ser) and ser.preso > 0.0:
			ser.preso = maxf(ser.preso - delta, 0.0)
	_niveis_em -= delta
	if _niveis_em <= 0.0:
		_niveis_em = 0.5
		_escolher_niveis()
	_conta -= delta
	if _conta > 0.0:
		return
	_conta = 2.0
	_medir_o_computador()
	_tirar_os_longe()
	if not ligada:
		return
	_trazer_os_guardados()
	if seres.size() < int(lotacao) and _contar_mansos() < int(lotacao * PARTE_MANSA) and randf() < 0.35:
		_nascer_porcos()
	# o esqueleto na luz do sol desmonta e vira crânio; no escuro, levanta
	# (a aranha, no sol, se enrola no casulo; no escuro sai). Tocha e
	# fogueira não contam: só o sol (pedido dele).
	for ser in seres:
		if ser.vivo and ser.has_method("desmoronar") and not ser.da_horda:
			var luz := luz_em(ser.global_position, false)
			if luz > CLARO:
				ser.call("desmoronar")
			elif luz < ESCURO:
				ser.call("levantar")
	_proximo_bando -= 2.0
	if _proximo_bando <= 0.0 and seres.size() < int(lotacao) and _contar_agressivos() < int(lotacao * (1.0 - PARTE_MANSA)):
		# quanto mais perigosa a região, mais rápido vem o próximo bando
		_proximo_bando = randf_range(INTERVALO_DE_ESQUELETOS.x, INTERVALO_DE_ESQUELETOS.y) / (1.0 + 0.12 * _perigo_aqui())
		_nascer_esqueletos()


## O nível de detalhe de cada ser, pela distância ao jogador.
func _escolher_niveis() -> void:
	var j := jogador.global_position
	for ser in seres:
		if not is_instance_valid(ser):
			continue
		var d := ser.global_position.distance_to(j)
		var novo := Ser.Nivel.PERTO
		# quem está brigando (ou perseguindo) com o jogador fica sempre perto
		if d > raio_perto and not (ser.agressivo and d < raio_perto + 15.0):
			novo = Ser.Nivel.MEDIO if d < MEDIO else Ser.Nivel.LONGE
		ser.mudar_nivel(novo)


## Os passos de quem está no meio e longe: cada um quando chega a vez dele,
## dentro do orçamento de tempo do quadro (o que não couber fica para o
## próximo, com o tempo acumulado).
func _passos_de_longe(delta: float) -> void:
	var n := seres.size()
	if n == 0:
		return
	for ser in seres:
		if ser.nivel != Ser.Nivel.PERTO:
			ser.acumulado += delta
	var inicio := Time.get_ticks_usec()
	var limite := int(ORCAMENTO_MS * 1000.0)
	var lista := seres.duplicate()  # um passo pode tirar alguém da lista
	for k in n:
		var ser: Ser = lista[(_vez + k) % n]
		if not is_instance_valid(ser) or ser.nivel == Ser.Nivel.PERTO:
			continue
		var intervalo := INTERVALO_MEDIO if ser.nivel == Ser.Nivel.MEDIO else INTERVALO_LONGE
		if ser.acumulado < intervalo:
			continue
		ser.passo()
		if Time.get_ticks_usec() - inicio > limite:
			_vez = (_vez + k + 1) % n
			return
	_vez = (_vez + 1) % n


## Mede se o computador está aguentando e ajusta a lotação e o "perto".
## Pesou (menos de 50 quadros por segundo ou física passando de 10 ms):
## baixa; folgado: sobe aos poucos, sem teto.
func _medir_o_computador() -> void:
	var fps := Engine.get_frames_per_second()
	var fisica := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	if fps < 50.0 or fisica > 10.0:
		lotacao = maxf(LOTACAO_MINIMA, lotacao * 0.85)
		raio_perto = maxf(PERTO_MINIMO, raio_perto - 4.0)
		# passou muito da lotação: os mais longe vão embora (mansos ficam guardados)
		var sobra := seres.size() - int(lotacao * 1.25)
		if sobra > 0:
			var por_distancia := seres.filter(func(x: Ser) -> bool: return not x.da_horda and not x.da_vila)
			por_distancia.sort_custom(func(a: Ser, b: Ser) -> bool:
				return a.global_position.distance_squared_to(jogador.global_position) > b.global_position.distance_squared_to(jogador.global_position))
			for k in mini(sobra, por_distancia.size()):
				_mandar_embora(por_distancia[k])
	elif fps >= 57.0 and fisica < 6.0:
		if seres.size() >= int(lotacao) - 2:
			lotacao += 4.0  # só sobe quando está quase cheio (mede de verdade)
		raio_perto = minf(PERTO_MAXIMO, raio_perto + 2.0)


func _mandar_embora(ser: Ser) -> void:
	if not is_instance_valid(ser):
		return
	if ser.vivo and not ser.agressivo:
		_guardados.append(ser.para_guardar())
	seres.erase(ser)
	ser.queue_free()


func _contar_agressivos() -> int:
	var n := 0
	for ser in seres:
		if ser.vivo and ser.agressivo:
			n += 1
	return n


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
func soltar_item(id: String, ponto: Vector3, quantidade := 1, uso := 0) -> ItemNoChao:
	var item := _criar_item(id, ponto, quantidade)
	item.uso = uso
	var cima := ponto.normalized()
	var lado := Planeta.base_local(cima).x.rotated(cima, randf() * TAU) * randf_range(0.6, 1.8)
	item.lancar(lado)
	return item


## Põe de volta um item que estava no chão quando o jogo foi salvo.
func repor_item(id: String, ponto: Vector3, quantidade: int, restante: float, uso := 0) -> void:
	var item := _criar_item(id, ponto, quantidade)
	item.uso = uso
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
			nascer(especie, perto).subir_para(_perigo_em(perto))


func _nascer_esqueletos() -> void:
	# às vezes, no lugar do bando, uma aranha gigante sozinha
	var aranha := randf() < CHANCE_DE_ARANHA
	# metade das vezes tenta primeiro dentro de uma caverna (sempre escuro)
	if randf() < 0.5 and _nascer_na_caverna(aranha):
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
	var nivel := _perigo_em(centro)
	if aranha:
		nascer(Aranha, centro).subir_para(nivel)
		return
	if randf() < CHANCE_DE_TROLL:
		nascer(Troll, centro).subir_para(nivel)
		return
	for i in randi_range(BANDO_DE_ESQUELETOS.x, BANDO_DE_ESQUELETOS.y) + nivel / 4:
		var base := Planeta.base_local(centro)
		var perto := (centro * planeta.raio + base.x * randf_range(-3, 3) + base.z * randf_range(-3, 3)).normalized()
		if planeta.gerador.altitude(perto) > 0.5:
			nascer(Esqueleto, perto).subir_para(nivel)


## Procura um chão de caverna escuro perto do jogador e faz nascer um bando
## lá. Devolve true se conseguiu.
func _nascer_na_caverna(aranha := false) -> bool:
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
		var nivel := _perigo_em(direcao)
		for i in (1 if aranha else randi_range(BANDO_DE_ESQUELETOS.x, BANDO_DE_ESQUELETOS.y) + nivel / 4):
			var ser: Ser = nascer(Aranha if aranha else Esqueleto, direcao)
			ser.subir_para(nivel)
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


func _perigo_em(direcao: Vector3) -> int:
	return perigo.perigo_em(direcao) if perigo != null else 0


func _perigo_aqui() -> int:
	return _perigo_em(jogador.global_position)


## Uma onda da horda da noite vermelha: chega de um lado só, de longe, já
## atrás do jogador. A onda inteira é da mesma espécie.
func trazer_horda(especie: GDScript, quantos: int, nivel: int, distancia: Vector2) -> void:
	var cima := jogador.cima()
	var rumo := jogador.frente.rotated(cima, randf() * TAU)
	var centro := (jogador.global_position + rumo * randf_range(distancia.x, distancia.y)).normalized()
	for tentativa in 6:
		if planeta.gerador.relevo_e_agua(centro).y == -INF and planeta.gerador.altitude(centro) > 0.5:
			break
		rumo = rumo.rotated(cima, 1.0)
		centro = (jogador.global_position + rumo * randf_range(distancia.x, distancia.y)).normalized()
	var base := Planeta.base_local(centro)
	# a corneta da horda: dá para ouvir de que lado ela vem
	Sons.tocar("horda_chega", centro * (planeta.raio + planeta.gerador.altitude(centro) + 6.0), 8.0, 0.03, 500.0)
	Sons.musica.luta()
	for i in quantos:
		var perto := (centro * planeta.raio + base.x * randf_range(-5, 5) + base.z * randf_range(-5, 5)).normalized()
		var ser := nascer(especie, perto)
		ser.da_horda = true
		ser.subir_para(nivel)


## A onda da noite vermelha sai de portais (pedido dele): de 1 a 7, de 3 a 7 m,
## no chão ou no ar, de 64 a 220 m do jogador para qualquer lado; os bichos
## da onda se dividem entre eles e saem de 1 a 4 por segundo de cada um.
## Sem aviso: nada de corneta.
const PORTAIS := Vector2i(1, 7)
const TAMANHO_DO_PORTAL := Vector2(3.0, 7.0)
const DISTANCIA_DO_PORTAL := Vector2(64.0, 220.0)
const SAIDA_DO_PORTAL := Vector2(1.0, 4.0)  ## bichos por segundo
const CHANCE_NO_AR := 0.35
const ALTURA_NO_AR := Vector2(4.0, 14.0)


func abrir_portais(especie: GDScript, quantos: int, nivel: int) -> void:
	var n := mini(randi_range(PORTAIS.x, PORTAIS.y), quantos)
	# divide a onda entre os portais (cada um com pelo menos 1)
	var partes := []
	for k in n:
		partes.append(1)
	for k in quantos - n:
		partes[randi() % n] += 1
	var cima := jogador.cima()
	for k in n:
		var centro := Vector3.ZERO
		for tentativa in 8:
			var rumo := Planeta.base_local(cima).x.rotated(cima, randf() * TAU)
			centro = (jogador.global_position + rumo * randf_range(DISTANCIA_DO_PORTAL.x, DISTANCIA_DO_PORTAL.y)).normalized()
			if planeta.gerador.relevo_e_agua(centro).y == -INF and planeta.gerador.altitude(centro) > 0.5:
				break
		var chao := planeta.raio + Subsolo.topo_em_blocos(planeta.gerador.altitude(centro))
		var no_ar := randf() < CHANCE_NO_AR
		var pos := centro * (chao + (randf_range(ALTURA_NO_AR.x, ALTURA_NO_AR.y) if no_ar else 0.0))
		var portal := Portal.new()
		portal.fauna = self
		portal.especie = especie
		portal.restantes = partes[k]
		portal.nivel = nivel
		portal.por_segundo = randf_range(SAIDA_DO_PORTAL.x, SAIDA_DO_PORTAL.y)
		get_parent().add_child(portal)
		# virado para o jogador (a boca dá para ele)
		var para := jogador.global_position - pos
		para -= centro * para.dot(centro)
		var z := para.normalized() if para.length() > 0.1 else Planeta.base_local(centro).z
		portal.global_transform = Transform3D(Basis(centro.cross(z).normalized(), centro, z), pos)
		portal.scale = Vector3.ONE * randf_range(TAMANHO_DO_PORTAL.x, TAMANHO_DO_PORTAL.y) / Portal.ALTURA


## Amanheceu: quem sobrou da horda vai embora (afunda e some), menos uma
## parte (`fica`, de 0 a 1), que continua por ali como bicho comum.
func dispersar_horda(fica: float) -> void:
	for ser in seres.duplicate():
		if is_instance_valid(ser) and ser.vivo and ser.da_horda:
			ser.da_horda = false
			if randf() < fica:
				continue
			ser.vivo = false
			ser.remove_from_group("atingivel")
			ser.call("_sumir", randf_range(0.2, 3.0))


func _tirar_os_longe() -> void:
	for ser in seres.duplicate():
		if ser.global_position.distance_to(jogador.global_position) > DISTANCIA_DE_SUMIR and not ser.da_horda and not ser.da_vila:
			_mandar_embora(ser)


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
		if ser.vivo and not ser.agressivo and not ser.da_vila:
			lista.append(ser.para_guardar())
	return lista


## Do salvamento: todos ficam guardados e voltam quando o jogador chega perto.
func carregar(lista: Array) -> void:
	_guardados = lista.duplicate()


## Um ser não entra no outro (só os de perto; os de longe não se esbarram).
## Uma grade de 2 m separa quem pode estar encostado, para não comparar
## todos com todos.
func _empurrar() -> void:
	var grade := {}
	for ser in seres:
		if not ser.vivo or ser.nivel != Ser.Nivel.PERTO:
			continue
		var p := ser.global_position
		var c := Vector3i(floori(p.x / 2.0), floori(p.y / 2.0), floori(p.z / 2.0))
		if not grade.has(c):
			grade[c] = []
		grade[c].append(ser)
	for c: Vector3i in grade:
		for a: Ser in grade[c]:
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var vizinha: Vector3i = c + Vector3i(dx, dy, dz)
						if not grade.has(vizinha):
							continue
						for b: Ser in grade[vizinha]:
							if b.get_instance_id() <= a.get_instance_id():
								continue
							var fora := a.global_position - b.global_position
							var folga := a.raio_do_corpo + b.raio_do_corpo - fora.length()
							if folga > 0.0 and fora.length() > 0.001:
								var cima := a.cima()
								fora = (fora - cima * fora.dot(cima)).normalized() * folga * 0.5
								a.global_position += fora
								b.global_position -= fora
