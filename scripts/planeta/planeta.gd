class_name Planeta
extends Node3D
## O planeta: decide quais pedaços existem e em que nível de detalhe, encomenda
## as malhas fora da linha principal e mostra o que já ficou pronto.
##
## Separação das responsabilidades:
##   GeradorDoPlaneta  dados (relevo, temperatura, umidade, biomas)
##   Pedaco            geometria de um pedaço e a vegetação dele
##   Planeta           gerência: carregar, descarregar, níveis de detalhe
##   Salvamento        o que fica guardado em disco

const FATOR_DE_DETALHE := 1.6  ## um pedaço se divide quando o jogador chega a menos de (lado x fator)
const TAREFAS_AO_MESMO_TEMPO := 4
const MALHAS_POR_QUADRO := 3  ## quantas malhas prontas entram por quadro, para não engasgar
const TEMPO_DE_GUARDA := 12.0  ## segundos que um pedaço fora de uso fica guardado antes de sair da memória
const MAXIMO_NA_MEMORIA := 700  ## acima disso os pedaços fora de uso saem mais depressa
const ALCANCE_DA_COLISAO := 90.0

var gerador: GeradorDoPlaneta
var foco := Vector3.ZERO  ## onde está a câmera
var raio: float:
	get:
		return gerador.raio

# números para o painel de depuração
var por_nivel := PackedInt32Array()  ## quantos pedaços visíveis em cada nível
var pedacos_na_memoria := 0
var malhas_geradas := 0
var tempo_medio_ms := 0.0
var na_fila := 0

## Plantas comidas: chave -> true. Somem de vez. Vai para o salvamento.
var comidas := {}
## Árvores derrubadas e pedras pegas: chave -> true. Somem de vez. Vai para o salvamento.
var tirados := {}
## Vida das árvores que já levaram golpe (só enquanto o jogo roda).
var vida_das_arvores := {}
var vida_das_plantas := {}  ## o mesmo para os arbustos
var fauna: Fauna  ## para as árvores caídas soltarem madeira (o mundo liga)
var subsolo: Subsolo  ## o chão em voxels perto do jogador (cavernas, cavar)
var dia_do_mundo := 0.0  ## dias desde o começo (o Mundo põe): a idade das árvores
var _dia_visto := -1

var _raizes: Array[Pedaco] = []
var _material: ShaderMaterial
var _fila: Array[Pedaco] = []
var _em_andamento := 0
var _resultados: Array = []
var _trava := Mutex.new()
var _agora := 0.0
var _espera := 0.0
var _limpeza := 0.0
var _perto: Array[Pedaco] = []  ## pedaços finos perto do jogador
var _cores_de_nivel: Array[StandardMaterial3D] = []
var _mostrando_niveis := false
var _reservadas := {}  ## plantas que algum bicho já escolheu para comer
var _finos := {}  ## pedaços do nível mais fino carregados, pela chave


func preparar(semente: int) -> void:
	add_to_group("planeta")
	gerador = GeradorDoPlaneta.new(semente)
	_criar_material()
	_criar_mar()
	subsolo = Subsolo.new()
	subsolo.name = "Subsolo"
	add_child(subsolo)
	subsolo.preparar(self)
	por_nivel.resize(Pedaco.NIVEL_MAXIMO + 1)
	for face in 6:
		var raiz := Pedaco.criar(face, 0, 0, 0, gerador)
		add_child(raiz)
		_raizes.append(raiz)


func _process(delta: float) -> void:
	_agora += delta
	_receber_malhas()
	_despachar()
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.12
		_perto.clear()
		por_nivel.fill(0)
		for raiz in _raizes:
			_percorrer(raiz)
		# os mais próximos do jogador ficam no fim da fila, que é de onde ela anda
		_fila.sort_custom(func(a: Pedaco, b: Pedaco) -> bool: return a.centro.distance_squared_to(foco) > b.centro.distance_squared_to(foco))
		subsolo.atualizar(_perto, foco)
	# a idade das árvores muda de quarto em quarto de dia
	var quarto := floori(dia_do_mundo * 4.0)
	if quarto != _dia_visto:
		_dia_visto = quarto
		for p: Pedaco in _finos.values():
			if is_instance_valid(p) and p.pronto:
				p.atualizar_idades(dia_do_mundo)
	_cuidar_das_arvores(delta)
	_limpeza -= delta
	if _limpeza <= 0.0:
		_limpeza = 2.0
		# os rios das regiões em volta, antes de o jogador chegar nelas
		gerador.rios.preparar_em_volta(foco)
		pedacos_na_memoria = 0
		for raiz in _raizes:
			_limpar(raiz)


## Ao sair do mundo, espera as contas que ainda estão rodando fora da linha
## principal, para nenhuma delas terminar depois que o planeta já não existe.
func _exit_tree() -> void:
	while _em_andamento > 0:
		_trava.lock()
		_em_andamento -= _resultados.size()
		_resultados.clear()
		_trava.unlock()
		OS.delay_msec(1)


## A planta comestível mais perto do ponto que ninguém comeu nem escolheu.
## Só procura nos pedaços carregados. Devolve {"chave", "ponto"} ou {}.
func comida_mais_perto(ponto: Vector3, alcance: float) -> Dictionary:
	var melhor := alcance * alcance
	var achou := {}
	for p in _perto:
		if p.centro.distance_squared_to(ponto) > (alcance + p.tamanho) * (alcance + p.tamanho):
			continue
		for chave: String in p.comiveis:
			if comidas.has(chave) or _reservadas.has(chave):
				continue
			var onde: Vector3 = p.comiveis[chave][2]
			var d := onde.distance_squared_to(ponto)
			if d < melhor:
				melhor = d
				achou = {"chave": chave, "ponto": onde}
	return achou


func comida_existe(chave: String) -> bool:
	return not comidas.has(chave)


func reservar(chave: String, sim: bool) -> void:
	if sim:
		_reservadas[chave] = true
	else:
		_reservadas.erase(chave)


## Um bicho comeu a planta: ela some de vez.
func comer(chave: String) -> void:
	_reservadas.erase(chave)
	comidas[chave] = true
	_mostrar_planta(chave, false)



func _mostrar_planta(chave: String, sim: bool) -> void:
	var partes := chave.split("/")
	var p: Pedaco = _finos.get("%s/%s/%s" % [partes[0], partes[1], partes[2]])
	if p != null and is_instance_valid(p):
		p.mostrar_planta(partes[3], int(partes[4]), sim)


## Altitude do chão (em metros acima do mar) embaixo do ponto dado.
func altitude_em(ponto: Vector3) -> float:
	return gerador.altitude(ponto.normalized())


## O nível da água no ponto (mar, lago, rio), ou -INF.
func agua_em(ponto: Vector3) -> float:
	var av := subsolo.agua_viva if subsolo != null else null
	if av != null and not av.colunas.is_empty():
		var id := subsolo.id_de(ponto)
		if av.colunas.has(Vector3i(id.x, id.y, id.z)):
			return av.nivel_em(ponto)
	return gerador.agua_em(ponto.normalized())


## Diz se o chão em volta do ponto já está no nível mais fino e pronto.
func area_pronta(ponto: Vector3) -> bool:
	var achou := false
	for p in _perto:
		if p.pronto and p.visivel() and p.centro.distance_to(ponto) < p.tamanho:
			achou = true
	# e o chão em voxel de onde ele está já ficou pronto
	return achou and subsolo.voxelado(Subsolo.chave_fina(ponto.normalized()))


## Árvores em pé perto do ponto: [posição, raio do tronco, chave da árvore].
## A muda do mundo não tem tronco; a jovem tem metade.
func troncos_perto(ponto: Vector3) -> Array:
	var lista := []
	for p in _perto:
		if p.centro.distance_squared_to(ponto) > 10000.0:
			continue
		for i in p.troncos.size():
			if p.troncos[i].distance_squared_to(ponto) < 36.0:
				var chave := "%s/%s" % [p.chave, p.troncos_id[i]]
				if not tirados.has(chave):
					var e := _estagio_do_tronco(p, i)
					if e == Flora.Estagio.MUDA:
						continue
					lista.append([p.troncos[i], p.raios_dos_troncos[i] * (Flora.JOVEM if e == Flora.Estagio.JOVEM else 1.0), chave])
	return lista


func _estagio_do_tronco(p: Pedaco, i: int) -> int:
	var partes := p.troncos_id[i].split("/")
	return p.estagio_de(partes[0], int(partes[1]))


## Troncos de árvore (ainda em pé) a até `raio` metros do ponto, para o minimapa.
func arvores_em_volta(ponto: Vector3, raio: float) -> PackedVector3Array:
	var lista := PackedVector3Array()
	for p in _perto:
		if p.centro.distance_to(ponto) > raio + p.tamanho:
			continue
		for i in p.troncos.size():
			if p.troncos[i].distance_squared_to(ponto) < raio * raio and not tirados.has("%s/%s" % [p.chave, p.troncos_id[i]]):
				lista.append(p.troncos[i])
	return lista


## Copas das árvores (em pé) perto do ponto: [centro, raio] de cada uma, para
## a sombra que elas fazem (Iluminacao).
func copas_perto(ponto: Vector3, raio: float) -> Array:
	var lista := []
	for p: Pedaco in _finos.values():
		if not is_instance_valid(p) or p.centro.distance_to(ponto) > raio + p.tamanho:
			continue
		for i in p.troncos.size():
			if p.troncos[i].distance_squared_to(ponto) > raio * raio:
				continue
			var id: String = p.troncos_id[i]
			if tirados.has("%s/%s" % [p.chave, id]):
				continue
			var partes := id.split("/")
			var e := p.estagio_de(partes[0], int(partes[1]))
			if e == Flora.Estagio.MUDA or e == Flora.Estagio.SECA:
				continue  # sem folha, não faz sombra
			var lugar := p.lugar_da_planta(partes[0], int(partes[1]))
			var alto: float = Flora.TIPOS[partes[0]]["altura"] * lugar.basis.get_scale().y * (Flora.JOVEM if e == Flora.Estagio.JOVEM else 1.0)
			lista.append([lugar.origin + lugar.basis.y.normalized() * alto * 0.68, alto * 0.3])
	return lista


## A coisa para pegar (pedra) para onde o jogador está olhando, até o alcance.
## Devolve {"chave", "ponto", "item"} ou {}.
func pegavel_na_mira(origem: Vector3, frente: Vector3, alcance: float, angulo := 22.0) -> Dictionary:
	var achou := {}
	var melhor := INF
	for p in _perto:
		if p.centro.distance_squared_to(origem) > (alcance + p.tamanho) * (alcance + p.tamanho):
			continue
		for chave: String in p.pegaveis:
			if tirados.has(chave):
				continue
			var onde: Vector3 = p.pegaveis[chave][2] + onde_normal(p.pegaveis[chave][2]) * 0.2
			var para := onde - origem
			var d := para.length()
			if d > alcance or d < 0.01:
				continue
			var ang := rad_to_deg(frente.angle_to(para))
			if ang < angulo and ang + d * 2.0 < melhor:
				melhor = ang + d * 2.0
				achou = {"chave": chave, "ponto": onde, "item": Flora.PEGAVEIS[p.pegaveis[chave][0]]}
	return achou


## O arbusto (planta que quebra) mais à frente do jogador, até o alcance.
## Devolve {"chave", "ponto", "tipo"} ou {}.
func quebravel_na_mira(origem: Vector3, frente: Vector3, alcance: float, angulo := 30.0) -> Dictionary:
	var achou := {}
	var melhor := INF
	for p in _perto:
		if p.centro.distance_squared_to(origem) > (alcance + p.tamanho) * (alcance + p.tamanho):
			continue
		for chave: String in p.quebraveis:
			if tirados.has(chave):
				continue
			var onde: Vector3 = p.quebraveis[chave][2] + onde_normal(p.quebraveis[chave][2]) * 0.5
			var para := onde - origem
			var d := para.length()
			if d > alcance + 0.6 or d < 0.01:
				continue
			var ang := rad_to_deg(frente.angle_to(para))
			if ang < angulo and ang + d * 2.0 < melhor:
				melhor = ang + d * 2.0
				achou = {"chave": chave, "ponto": onde, "tipo": p.quebraveis[chave][0]}
	return achou


# --- frutas e mudas das árvores adultas (Ex 0.28.0) -----------------------------

const CONFERIR_ARVORES := 20.0  ## segundos entre uma olhada e outra
const ARVORES_PERTO := 60.0  ## só as árvores perto do jogador soltam coisas
const FRUTAS_POR_DIA := 1.0  ## a árvore de fruta adulta solta ~1 fruta por dia (2 a cada 2 dias)
const MUDAS_POR_DIA := 0.08  ## chance por dia de uma árvore adulta soltar uma muda em volta
var _conferir_arvores := CONFERIR_ARVORES


func _cuidar_das_arvores(delta: float) -> void:
	_conferir_arvores -= delta
	if _conferir_arvores > 0.0:
		return
	_conferir_arvores = CONFERIR_ARVORES
	var dias := CONFERIR_ARVORES / Ceu.DURACAO_DO_DIA
	for p in _perto:
		if not is_instance_valid(p) or p.centro.distance_to(foco) > ARVORES_PERTO + p.tamanho:
			continue
		for i in p.troncos.size():
			var base := p.troncos[i]
			if base.distance_to(foco) > ARVORES_PERTO:
				continue
			var id := p.troncos_id[i]
			if tirados.has("%s/%s" % [p.chave, id]):
				continue
			var partes := id.split("/")
			if p.estagio_de(partes[0], int(partes[1])) != Flora.Estagio.ADULTA:
				continue
			if Flora.FRUTA.has(partes[0]) and randf() < FRUTAS_POR_DIA * dias:
				soltar_fruta(partes[0], base)
			if randf() < MUDAS_POR_DIA * dias:
				soltar_muda(partes[0], base)


## A árvore de fruta adulta deixa cair uma fruta embaixo dela (no máximo 3 no chão).
func soltar_fruta(tipo: String, base: Vector3) -> void:
	if fauna == null:
		return
	var fruta: String = Flora.FRUTA[tipo]
	var no_chao := 0
	for item: Node3D in get_tree().get_nodes_in_group("item_no_chao"):
		if item.global_position.distance_to(base) < 4.5:
			no_chao += 1
	if no_chao >= 3:
		return
	var b := base_local(base.normalized())
	var ang := randf() * TAU
	var onde := base + (b.x * cos(ang) + b.z * sin(ang)) * randf_range(1.0, 2.8) + base.normalized() * 2.5
	fauna.soltar_item(fruta, onde, 1)


## A árvore adulta solta uma muda dela no chão em volta (terra ou grama livre).
func soltar_muda(tipo: String, base: Vector3) -> void:
	var mundo := get_parent() as Mundo
	if mundo == null:
		return
	var cima := base.normalized()
	var b := base_local(cima)
	for _tentativa in 4:
		var ang := randf() * TAU
		var d := (base + (b.x * cos(ang) + b.z * sin(ang)) * randf_range(3.0, 9.0)).normalized()
		var relevo := gerador.relevo_e_agua(d)
		if relevo.y > -INF or relevo.x < 1.0:
			continue
		var onde := d * (raio + Subsolo.topo_em_blocos(relevo.x))
		var chao := subsolo.id_de(onde - d * 0.3)
		if not subsolo.macico(chao) or subsolo.macico(subsolo.vizinho(chao, Subsolo.LADOS[4])):
			continue
		if not subsolo.material_do_bloco(chao) in [Subsolo.Mat.SUPERFICIE, Subsolo.Mat.TERRA]:
			continue
		onde = subsolo.centro(chao) + subsolo.centro(chao).normalized() * Subsolo.LADO * 0.5
		var livre := true
		for t: Array in troncos_perto(onde):
			if (t[0] as Vector3).distance_to(onde) < 3.0:
				livre = false
				break
		for c: Node3D in get_tree().get_nodes_in_group("construcao"):
			if c.global_position.distance_to(onde) < 2.5:
				livre = false
				break
		if not livre:
			continue
		var cima2 := onde.normalized()
		mundo.call("_por_construcao", "muda", Transform3D(base_local(cima2).rotated(cima2, randf() * TAU), onde), Transform3D.IDENTITY, {"especie": tipo, "do_mundo": true})
		return


## Plantas baixas que queimam (capim, mato, flores, samambaia, tronco caído)
## a até `raio` metros do ponto: [chave, tipo, posição].
const QUEIMAM := ["capim", "flores", "flores_campo", "arbusto", "samambaia", "tronco_caido"]
func plantas_que_queimam(ponto: Vector3, raio: float) -> Array:
	var lista := []
	for p in _perto:
		if p.centro.distance_to(ponto) > raio + p.tamanho:
			continue
		for tipo: String in QUEIMAM:
			for i in p.quantas_plantas(tipo):
				var chave := "%s/%s/%d" % [p.chave, tipo, i]
				if tirados.has(chave) or comidas.has(chave):
					continue
				var lugar := p.lugar_da_planta(tipo, i)
				if lugar.origin.distance_to(ponto) <= raio:
					lista.append([chave, tipo, lugar.origin])
	return lista


## Golpe num arbusto: perde vida e, quando acaba, some de vez e solta o que
## Flora.QUEBRAVEIS diz.
func bater_na_planta(chave: String, tipo: String, ponto: Vector3, dano: float) -> void:
	var regra: Dictionary = Flora.QUEBRAVEIS[tipo]
	var vida: float = vida_das_plantas.get(chave, regra["vida"]) - dano
	if vida > 0.0:
		vida_das_plantas[chave] = vida
		return
	vida_das_plantas.erase(chave)
	tirados[chave] = true
	_mostrar_planta(chave, false)
	if regra.has("sementes"):
		comidas[chave] = true  # os bichos não vêm mais comer ela
	if fauna != null:
		var faixa: Vector2i = regra["quantidade"]
		for _i in randi_range(faixa.x, faixa.y):
			fauna.soltar_item(regra["solta"], ponto + onde_normal(ponto) * 0.4, 1)
		# cada semente tem a sua chance (uma por graminha, no máximo)
		var sementes: Dictionary = regra.get("sementes", {})
		var sorte := randf()
		for semente: String in sementes:
			sorte -= float(sementes[semente])
			if sorte < 0.0:
				fauna.soltar_item(semente, ponto + onde_normal(ponto) * 0.3, 1)
				break


func onde_normal(ponto: Vector3) -> Vector3:
	return ponto.normalized()


## O jogador pegou a coisa do chão: ela some de vez.
func tirar(chave: String) -> void:
	tirados[chave] = true
	_mostrar_planta(chave, false)


## Golpe numa árvore em pé. Quando a vida chega em Flora.ARVORE_TOMBA, ela
## some do lugar e vira uma ArvoreCaida, que continua levando golpes.
func bater_na_arvore(chave: String, base: Vector3, dano: float, de_onde: Vector3) -> void:
	var vida: float = vida_das_arvores.get(chave, Flora.ARVORE_VIDA) - dano
	vida_das_arvores[chave] = vida
	if vida > Flora.ARVORE_TOMBA:
		return
	vida_das_arvores.erase(chave)
	tirados[chave] = true
	var partes := chave.split("/")
	var lugar := Transform3D()
	var tipo := partes[3]
	var p: Pedaco = _finos.get("%s/%s/%s" % [partes[0], partes[1], partes[2]])
	if p != null and is_instance_valid(p):
		lugar = p.lugar_da_planta(partes[3], int(partes[4]))
		# a jovem cai pequena; a seca cai seca
		match p.estagio_de(partes[3], int(partes[4])):
			Flora.Estagio.JOVEM:
				lugar.basis = lugar.basis.scaled(Vector3.ONE * Flora.JOVEM)
			Flora.Estagio.SECA:
				tipo = Flora.SECA_DE.get(tipo, tipo)
	_mostrar_planta(chave, false)
	var caida := ArvoreCaida.new()
	caida.name = "ArvoreCaida"
	add_child(caida)
	caida.preparar(self, tipo, base, vida, de_onde, lugar)


## Cava o chão numa bola em volta do ponto (ver Subsolo.cavar). As plantas e
## pedras que estavam ali somem; árvore com o pé no buraco cai.
func cavar(ponto: Vector3, raio: float) -> Dictionary:
	var saiu := subsolo.cavar(ponto, raio)
	_tirar_plantas_em(ponto, raio + 0.6)
	return saiu


## Tira um bloco do chão (ver Subsolo.cavar_bloco). Devolve o material que
## saiu, ou -1.
func cavar_bloco(id: Vector4i) -> int:
	var m := subsolo.cavar_bloco(id)
	if m >= 0:
		_tirar_plantas_em(subsolo.centro(id), 0.8)
	return m


## Tira (sem derrubar) todas as plantas e árvores a até `raio` metros do
## ponto: o lugar de uma vila.
func limpar_area(ponto: Vector3, raio: float) -> void:
	for p: Pedaco in _finos.values():
		if not is_instance_valid(p) or p.centro.distance_to(ponto) > p.tamanho + raio:
			continue
		for tipo: String in Flora.TIPOS:
			for i in p.quantas_plantas(tipo):
				var chave := "%s/%s/%d" % [p.chave, tipo, i]
				if tirados.has(chave):
					continue
				if p.lugar_da_planta(tipo, i).origin.distance_to(ponto) <= raio:
					tirados[chave] = true
					comidas[chave] = true
					p.mostrar_planta(tipo, i, false)


## O que nasce no chão que sumiu vai junto (a árvore cai).
func _tirar_plantas_em(ponto: Vector3, perto: float) -> void:
	for p: Pedaco in _finos.values():
		if not is_instance_valid(p) or p.centro.distance_to(ponto) > p.tamanho + perto:
			continue
		for tipo: String in Flora.TIPOS:
			var quantos := p.quantas_plantas(tipo)
			for i in quantos:
				var chave := "%s/%s/%d" % [p.chave, tipo, i]
				if tirados.has(chave) or comidas.has(chave):
					continue
				var lugar := p.lugar_da_planta(tipo, i)
				if lugar.origin.distance_to(ponto) > perto:
					continue
				if Flora.TIPOS[tipo]["tronco"] > 0.0:
					bater_na_arvore(chave, lugar.origin, 1000.0, ponto)
				else:
					tirados[chave] = true
					_mostrar_planta(chave, false)


## Eixos do lugar: x aponta para o leste, y para cima e z para o sul.
static func base_local(cima: Vector3) -> Basis:
	var leste := Vector3.UP.cross(cima)
	if leste.length_squared() < 0.0001:
		leste = Vector3.RIGHT  # exatamente no polo não existe leste; escolhe um
	leste = leste.normalized()
	return Basis(leste, cima, leste.cross(cima))


## Liga ou desliga a pintura dos pedaços pela cor do nível de detalhe (depuração).
func mostrar_niveis(sim: bool) -> void:
	_mostrando_niveis = sim
	if _cores_de_nivel.is_empty():
		for i in Pedaco.NIVEL_MAXIMO + 1:
			var cor := StandardMaterial3D.new()
			cor.albedo_color = Color.from_hsv(i / float(Pedaco.NIVEL_MAXIMO + 1) * 0.8, 0.75, 0.9)
			cor.cull_mode = BaseMaterial3D.CULL_DISABLED
			_cores_de_nivel.append(cor)
	for raiz in _raizes:
		_pintar(raiz)


func _pintar(p: Pedaco) -> void:
	var malha := p.get_node_or_null("Malha") as MeshInstance3D
	if malha != null:
		malha.material_override = _cores_de_nivel[p.nivel] if _mostrando_niveis else null
	for filho in p.filhos:
		_pintar(filho)


## Percorre a árvore de pedaços decidindo quem aparece.
## Um pedaço só dá lugar aos quatro filhos quando os quatro já têm malha;
## até lá ele mesmo continua aparecendo, então nunca fica buraco.
func _percorrer(p: Pedaco) -> void:
	p.ultimo_uso = _agora
	if not p.pronto:
		_pedir(p)
	var dividir := p.nivel < Pedaco.NIVEL_MAXIMO and foco.distance_to(p.centro) < p.tamanho * FATOR_DE_DETALHE
	if dividir:
		if p.filhos.is_empty():
			_criar_filhos(p)
		var filhos_prontos := true
		for filho in p.filhos:
			filho.ultimo_uso = _agora
			if not filho.pronto:
				filhos_prontos = false
				_pedir(filho)
		if filhos_prontos:
			p.mostrar(false)
			for filho in p.filhos:
				_percorrer(filho)
			return
	p.mostrar(p.pronto)
	if p.pronto:
		por_nivel[p.nivel] += 1
		if p.nivel == Pedaco.NIVEL_MAXIMO:
			_perto.append(p)
			if not p.tem_colisao() and foco.distance_to(p.centro) < ALCANCE_DA_COLISAO:
				p.garantir_colisao()
	for filho in p.filhos:
		_esconder(filho)


func _esconder(p: Pedaco) -> void:
	p.mostrar(false)
	for filho in p.filhos:
		_esconder(filho)


func _criar_filhos(p: Pedaco) -> void:
	for dy in 2:
		for dx in 2:
			var filho := Pedaco.criar(p.face, p.nivel + 1, p.ix * 2 + dx, p.iy * 2 + dy, gerador)
			add_child(filho)
			p.filhos.append(filho)


func _pedir(p: Pedaco) -> void:
	if not p.pedido:
		p.pedido = true
		_fila.append(p)


## Manda calcular os pedaços da fila, os mais próximos do jogador primeiro.
func _despachar() -> void:
	na_fila = _fila.size()
	if _fila.is_empty() or _em_andamento >= TAREFAS_AO_MESMO_TEMPO:
		return
	while _em_andamento < TAREFAS_AO_MESMO_TEMPO and not _fila.is_empty():
		var p: Pedaco = _fila.pop_back()
		if not is_instance_valid(p):
			continue
		_em_andamento += 1
		WorkerThreadPool.add_task(_calcular_fora.bind(p.get_instance_id(), p.face, p.nivel, p.ix, p.iy, p.centro))


## Roda fora da linha principal.
func _calcular_fora(id: int, face: int, nivel: int, ix: int, iy: int, centro: Vector3) -> void:
	var dados := Pedaco.calcular(gerador, face, nivel, ix, iy, centro)
	_trava.lock()
	_resultados.append([id, dados])
	_trava.unlock()


func _receber_malhas() -> void:
	for _i in MALHAS_POR_QUADRO:
		_trava.lock()
		var resultado: Variant = _resultados.pop_front() if not _resultados.is_empty() else null
		_trava.unlock()
		if resultado == null:
			return
		_em_andamento -= 1
		var p := instance_from_id(resultado[0]) as Pedaco
		if p == null:
			continue  # o pedaço saiu da memória enquanto a conta rodava
		p.aplicar(resultado[1], _material)
		p.atualizar_idades(dia_do_mundo)
		if p.nivel == Pedaco.NIVEL_MAXIMO:
			_finos[p.chave] = p
			# plantas já comidas continuam comidas quando o pedaço volta
			for chave: String in p.comiveis:
				if comidas.has(chave):
					p.mostrar_planta(p.comiveis[chave][0], p.comiveis[chave][1], false)
			# pedras pegas e árvores derrubadas continuam fora
			for chave: String in p.pegaveis:
				if tirados.has(chave):
					p.mostrar_planta(p.pegaveis[chave][0], p.pegaveis[chave][1], false)
			for chave: String in p.quebraveis:
				if tirados.has(chave):
					p.mostrar_planta(p.quebraveis[chave][0], p.quebraveis[chave][1], false)
			# o que foi tirado ao cavar (capim, flores...) continua fora
			for tipo: String in Flora.TIPOS:
				for i in p.quantas_plantas(tipo):
					if tirados.has("%s/%s/%d" % [p.chave, tipo, i]):
						p.mostrar_planta(tipo, i, false)
			for i in p.troncos_id.size():
				var chave_da_arvore := "%s/%s" % [p.chave, p.troncos_id[i]]
				if tirados.has(chave_da_arvore):
					var partes := p.troncos_id[i].split("/")
					p.mostrar_planta(partes[0], int(partes[1]), false)
		if _mostrando_niveis:
			_pintar(p)
		malhas_geradas += 1
		tempo_medio_ms = lerpf(tempo_medio_ms, resultado[1]["tempo_ms"], 0.1 if malhas_geradas > 1 else 1.0)


## Tira da memória os filhos que ninguém usa há um tempo. Devolve true se o
## pedaço (com tudo embaixo dele) está parado e pode sair.
func _limpar(p: Pedaco) -> bool:
	pedacos_na_memoria += 1
	var filhos_parados := true
	for filho in p.filhos:
		if not _limpar(filho):
			filhos_parados = false
	if filhos_parados and not p.filhos.is_empty():
		for filho in p.filhos:
			_fila.erase(filho)
			_finos.erase(filho.chave)
			filho.queue_free()
		pedacos_na_memoria -= p.filhos.size()
		p.filhos.clear()
	# com a memória cheia (jogador cruzando o planeta depressa), guarda por menos tempo
	var guarda := TEMPO_DE_GUARDA if pedacos_na_memoria < MAXIMO_NA_MEMORIA else 2.0
	return filhos_parados and _agora - p.ultimo_uso > guarda


func _criar_material() -> void:
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/terreno.gdshader")


func _criar_mar() -> void:
	var esfera := SphereMesh.new()
	# um pouco abaixo do nível do mar: perto do jogador quem desenha o mar é a
	# água low poly dos blocos, por cima desta
	esfera.radius = gerador.raio - 0.25
	esfera.height = (gerador.raio - 0.25) * 2.0
	esfera.radial_segments = 512
	esfera.rings = 256
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/agua.gdshader")
	esfera.material = material
	var mar := MeshInstance3D.new()
	mar.name = "Mar"
	mar.mesh = esfera
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mar)
