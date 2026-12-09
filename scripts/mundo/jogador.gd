class_name Jogador
extends CharacterBody3D
## Jogador em primeira pessoa, andando sobre o planeta.
## WASD ou setas andam, Shift corre (gasta fôlego), Espaço pula, o mouse olha.
## Botão esquerdo do mouse: com a mão vazia dá um soco; segurando comida, come.
## A mão segura o item do espaço escolhido na barra (teclas 1 a 0 ou a roda).
##
## "Para baixo" é sempre o centro do planeta. O jogador guarda para onde está
## virado (`frente`) e a cada passo reajusta esse rumo à curvatura do chão.
## Anda com física de verdade (corpo em cápsula): pisa no chão em voxel, entra
## em buraco e caverna, bate em parede de túnel, em árvore caída e em
## construção. Se por algum motivo cair por baixo do chão de onde ainda não
## há colisão, volta para a superfície.

const VEL_ANDAR := 4.0
const VEL_CORRER := 7.5
const VEL_NADAR := 3.6
const PULO := 6.6  ## pula pouco mais de um bloco (1 m)
const GRAVIDADE := 18.0
const SENSIBILIDADE := 0.0025
const ALTURA_DOS_OLHOS := 1.62
const CORPO_NA_AGUA := 1.3  ## quanto do corpo fica abaixo da água ao nadar
const PROTECAO_AO_RENASCER := 3.0  ## segundos sem levar dano depois de renascer
const RAIO_DO_CORPO := 0.32
const ALTURA_DO_CORPO := 1.75
const CAMADA_DO_MUNDO := 1  ## chão, troncos, construções
const CAMADA_DOS_CORPOS := 2  ## jogador e bichos

var planeta: Planeta
var vida := 100.0
var vida_max := 100.0
const VIDA_BASE := 100.0
var resistencia := 0.0  ## fração do dano que a armadura segura (0,1 = 10%)
var folego := 100.0
var folego_max := 100.0
## Fome (pedido dele): a barra cheia esvazia em um dia de jogo. Comida enche
## a barra e cura. Com a barra quase cheia (FOME_FARTO) a vida volta 1 por
## segundo; vazia, a vida cai 1 por segundo.
const FOME_MAX := 100.0
const FOME_FARTO := 0.8  ## parte da barra a partir da qual o corpo se regenera
const VIDA_POR_SEGUNDO := 1.0
var fome := FOME_MAX

## Fúria (0 a FURIA_MAX): enche no meio da briga (batendo em alguém, levando
## golpe) e, longe dela, vai baixando devagar. Vai ter serventia depois.
const FURIA_MAX := 100.0
const FURIA_AO_ACERTAR := 4.0
const FURIA_AO_APANHAR := 2.0
const FURIA_NO_CONFRONTO := 0.5  ## por segundo, enquanto a briga dura
const CONFRONTO := 4.0  ## segundos depois do último golpe em que ainda é briga
const FURIA_BAIXA := 2.0  ## por segundo, fora da briga (devagar: é épica)
var furia := 0.0
var _desde_a_briga := 999.0

## Nível: matar bichos e monstros dá experiência (a vida máxima deles); cada
## nível dá 1 ponto de habilidade (árvore no T).
var nivel := 1
var experiencia := 0.0
var pontos := 0
var habilidades: Array = ["raiz"]
var atalhos: Array = ["", ""]  ## habilidades ativas no Q e no R (arrastadas da árvore)
var recargas := {}  ## habilidade ativa -> segundos que faltam para usar de novo

## Investida fatal (ativa): avança rápido; o primeiro bicho que bater leva o
## dobro do dano da mão e é empurrado.
const INVESTIDA_METROS := 4.5
const INVESTIDA_TEMPO := 0.22
const INVESTIDA_EMPURRAO := 2.6  ## metros (2 a 3 blocos)
var _investida := 0.0  ## segundos que faltam do avanço
var _rumo_da_investida := Vector3.ZERO
signal subiu_de_nivel(nivel: int)
var frente := Vector3.FORWARD  ## para onde o corpo está virado, rente ao chão
var nadando := false
var no_chao := true
signal abrir_bancada(de_pedra: bool)  ## clicou numa bancada de trabalho (a de pedra faz ferro)
signal abrir_assador(construcao: Construcao)  ## clicou numa fogueira ou fornalha
signal ferido(dano: float)
signal morreu
signal quebrou_ferramenta(id: String)

var vivo := true
var protegido := 0.0  ## segundos de invencibilidade que ainda restam
var preso := 0.0  ## segundos preso na teia: não anda nem pula, mas olha e bate
var nivel_da_agua := -INF  ## a água onde o jogador está (metros, ou -INF)
var _conta_da_agua := 0.0
var inventario := Inventario.new()
## Cada mão tem o seu espaço da barra e segura o item dele. As duas podem
## estar no mesmo espaço. Item de duas mãos ("duas_maos" em Itens) puxa a
## outra mão para o mesmo espaço; quando a mão sai dele, a outra volta.
var espaco := 0  ## espaço da mão esquerda
var espaco_direito := 1  ## espaço da mão direita
var fauna: Fauna
var golpe: Golpe  ## golpes da mão esquerda
var golpe_direito: Golpe  ## golpes da mão direita
var arco: Arco  ## puxar e soltar a corda, com o arco na mão
var _volta := {}  ## mão -> espaço para onde volta quando o item de duas mãos sai
## Quem sabe construir (o mundo liga): recebe o tipo e devolve true se construiu.
var construir: Callable
var por_bloco: Callable  ## (id do item) -> bool: põe um bloco dele onde se mira (Mundo)
var pressa := 1.0  ## multiplica a velocidade (ferramenta do modo dev para cruzar o planeta)

var _camera: Camera3D
var _olhar := 0.0
var _passo := 0.0
var _balanco := 0.0  ## quanto a câmera balança agora (sobe e desce suave)
var _pouso := 0.0  ## afundada da câmera ao cair no chão
var _ultima_queda := 0.0  ## velocidade de queda logo antes de tocar o chão
var _cansado := false
var _velocidade := Vector3.ZERO  ## velocidade rente ao chão
var _arremesso := Vector3.ZERO  ## tranco de explosão (some devagar)
var na_lava := false  ## a Lava põe: anda bem mais devagar
var _queda := 0.0  ## velocidade para cima (positiva) ou para baixo
var _pulou := false  ## segurando espaço: pula uma vez só
var _tremor := 0.0


func _ready() -> void:
	add_to_group("jogador")
	# corpo: cápsula em pé, dos pés até a cabeça
	var forma := CollisionShape3D.new()
	forma.name = "Corpo"
	var capsula := CapsuleShape3D.new()
	capsula.radius = RAIO_DO_CORPO
	capsula.height = ALTURA_DO_CORPO
	forma.shape = capsula
	forma.position.y = ALTURA_DO_CORPO / 2.0
	add_child(forma)
	collision_layer = CAMADA_DOS_CORPOS
	collision_mask = CAMADA_DO_MUNDO
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.45
	floor_stop_on_slope = true
	max_slides = 6
	_camera = Camera3D.new()
	_camera.position.y = ALTURA_DOS_OLHOS
	_camera.fov = 75.0
	_camera.near = 0.1
	_camera.far = 6000.0
	add_child(_camera)
	_camera.current = true
	_camera.near = 0.05
	var maos := Maos.new()
	maos.name = "Maos"
	_camera.add_child(maos)
	maos.preparar(self)
	golpe = Golpe.new()
	golpe.name = "Golpe"
	golpe.jogador = self
	add_child(golpe)
	golpe_direito = Golpe.new()
	golpe_direito.name = "GolpeDireito"
	golpe_direito.jogador = self
	add_child(golpe_direito)
	arco = Arco.new()
	arco.name = "Arco"
	arco.jogador = self
	add_child(arco)
	inventario.mudou.connect(func() -> void:
		_puxar_outra_mao("esquerda")
		_puxar_outra_mao("direita")
		_vestir())


## Põe o jogador de pé num ponto do planeta. `direcao` aponta do centro para lá.
func colocar(direcao: Vector3, rumo := Vector3.ZERO) -> void:
	var cima_aqui := direcao.normalized()
	if rumo.length_squared() < 0.001:
		rumo = Planeta.base_local(cima_aqui).z * -1.0  # olhando para o norte
	frente = (rumo - cima_aqui * rumo.dot(cima_aqui)).normalized()
	var relevo := planeta.gerador.relevo_e_agua(cima_aqui)
	var altura := planeta.raio + maxf(Subsolo.topo_em_blocos(relevo.x), (relevo.y if relevo.y > -INF else -INF) - CORPO_NA_AGUA) + 0.05
	_velocidade = Vector3.ZERO
	_queda = 0.0
	velocity = Vector3.ZERO
	_orientar(cima_aqui * altura)


## Espaço da barra de uma mão ("esquerda" ou "direita").
func espaco_da(mao: String) -> int:
	return espaco if mao == "esquerda" else espaco_direito


func golpe_da(mao: String) -> Golpe:
	return golpe if mao == "esquerda" else golpe_direito


## Troca o espaço de uma mão (roda do mouse, teclas de número).
func escolher_espaco(mao: String, i: int) -> void:
	var outra := "direita" if mao == "esquerda" else "esquerda"
	var antes := espaco_da(mao)
	# a mão saiu de um item de duas mãos: a outra volta para onde estava
	if antes != i and _duas_maos(antes) and espaco_da(outra) == antes and _volta.has(outra):
		_por_espaco(outra, _volta[outra])
		_volta.erase(outra)
	_por_espaco(mao, i)
	_puxar_outra_mao(mao)


func _puxar_outra_mao(mao: String) -> void:
	var outra := "direita" if mao == "esquerda" else "esquerda"
	var i := espaco_da(mao)
	if _duas_maos(i) and espaco_da(outra) != i:
		_volta[outra] = espaco_da(outra)
		_por_espaco(outra, i)


func _duas_maos(i: int) -> bool:
	var id := inventario.item(i)
	return not id.is_empty() and Itens.dados(id).get("duas_maos", false)


func _por_espaco(mao: String, i: int) -> void:
	if mao == "esquerda":
		espaco = i
	else:
		espaco_direito = i


## O id do item numa mão, ou "" com a mão vazia.
func item_na_mao(mao := "esquerda") -> String:
	return inventario.item(espaco_da(mao))


const ALCANCE_DE_PEGAR := 2.6  ## metros dos olhos até a pedra para pegar com o clique


## Clique de uma mão (botão esquerdo = mão esquerda, direito = direita),
## no modo livre de construir:
## - mirando em fogueira, fornalha, bancada, porteira, ninho ou pedra solta,
##   qualquer mão mexe nela (abre, pega);
## - a mão com peça de construção, semente ou comida usa (constrói, planta,
##   come); se não dá para usar ali, bate;
## - senão ataca e quebra: com a arma ou ferramenta dessa mão, ou soco
##   (com material na mão, soco também).
func clicar(mao: String) -> void:
	if not vivo:
		return
	# qualquer mão abre a fogueira, a bancada, a porteira etc. com o clique
	# (fora do modo B, onde o clique é para construir)
	if not construindo() and not ser_na_frente() and _interagir():
		return
	if _de_usar(item_na_mao(mao)):
		# com bloco ou outra coisa na mão, mirando num bicho, bate nele (soco)
		if ser_na_frente():
			golpe_da(mao).comecar("soco")
		else:
			golpear(mao)
		return
	golpear(mao)


## Botão seguro: a mão que bate e quebra emenda um golpe no outro (não põe
## bloco, não come e não mexe em nada; isso é só no clique). Com qualquer
## item na mão (semente, comida, peça, material) também bate e quebra; só
## logo depois de usar o item (plantou, comeu) espera um pouco, para não
## sair quebrando o que acabou de pôr.
func segurar(mao: String) -> void:
	if not vivo:
		return
	if _de_usar(item_na_mao(mao)):
		if golpe_da(mao).ativo:
			return
		if construindo() and not ser_na_frente():
			return  # no modo B, segurar não quebra a obra
		if Time.get_ticks_msec() - int(_usou_em.get(mao, -100000)) < ESPERA_DEPOIS_DE_USAR:
			return
		golpe_da(mao).comecar("soco")
		return
	var id := item_na_mao(mao)
	if not id.is_empty() and Itens.dados(id).has("arco"):
		return  # o arco puxa no clique e atira ao soltar
	if not id.is_empty() and Itens.dados(id).get("acende", false):
		return  # o isqueiro risca só no clique
	var qual := golpe_da(mao)
	if not id.is_empty() and Itens.dados(id).get("duas_maos", false):
		qual = golpe
	if qual.ativo:
		return
	# a mão livre mirando bancada, porteira etc. não sai batendo nelas
	var quem_mexe := "esquerda" if _de_usar(item_na_mao("direita")) else "direita"
	if mao == quem_mexe and _algo_para_mexer():
		return
	golpear(mao)


## Tem algo na mira em que a mão livre mexe (e não bate)?
func _algo_para_mexer() -> bool:
	if bancada_na_mira() != null:
		return true
	if Construcao.porteira_na_mira(self, _camera.global_position, -_camera.global_basis.z) != null:
		return true
	if Construcao.assador_na_mira(self, _camera.global_position, -_camera.global_basis.z) != null:
		return true
	var ninho := _ninho_na_mira()
	return ninho != null and ninho.ovos > 0


## Tem bicho ou monstro à frente, ao alcance de um soco (o mesmo leque do
## golpe)?
func ser_na_frente() -> bool:
	var alcance := float(Golpe.GOLPES["soco"]["alcance"])
	var cima_aqui := cima()
	var olhar := -_camera.global_basis.z
	var rumo := olhar - cima_aqui * olhar.dot(cima_aqui)
	rumo = rumo.normalized() if rumo.length_squared() > 0.0001 else frente
	for ser: Node3D in get_tree().get_nodes_in_group("atingivel"):
		if not ser is Ser:
			continue
		var fora := ser.global_position - global_position
		if not Golpe.mesma_altura(self, ser):
			continue
		fora -= cima_aqui * fora.dot(cima_aqui)
		var d := fora.length() - float(ser.get("raio_do_corpo"))
		if d < alcance and rad_to_deg(rumo.angle_to(fora)) < Golpe.ANGULO_DO_GOLPE:
			return true
	return false


## O item é de usar (bloco, peça, comida), e não de bater? O bloco só é de
## pôr no modo construção (B); fora dele, a mão com bloco bate e quebra como
## a mão vazia (pedido dele: coletando terra, o clique tem que continuar
## quebrando).
func _de_usar(id: String) -> bool:
	if id.is_empty():
		return false
	var dados := Itens.dados(id)
	if dados.get("bloco", false):
		return construindo()
	return dados.has("constroi") or float(dados.get("cura", 0.0)) > 0.0


## O modo construção (B) está ligado?
func construindo() -> bool:
	var mundo := get_parent() as Mundo
	return mundo != null and mundo.modo_construcao != null and mundo.modo_construcao.ligado


## Mexe no que estiver na mira. Devolve true se mexeu em algo.
func _interagir() -> bool:
	var tocha := Construcao.tocha_apagada_na_mira(self, _camera.global_position, -_camera.global_basis.z)
	if tocha != null:
		tocha.acender()
		return true
	var bancada := bancada_na_mira()
	if bancada != null:
		abrir_bancada.emit(bancada.is_in_group("bancada_pedra"))
		return true
	var porteira := Construcao.porteira_na_mira(self, _camera.global_position, -_camera.global_basis.z)
	if porteira != null:
		porteira.abrir_ou_fechar(global_position)
		return true
	var fogo := Construcao.assador_na_mira(self, _camera.global_position, -_camera.global_basis.z)
	if fogo != null:
		abrir_assador.emit(fogo)
		return true
	var ninho := _ninho_na_mira()
	if ninho != null and ninho.ovos > 0:
		if inventario.adicionar("ovo", 1) == 0:
			ninho.tirar_ovo()
		return true
	var alvo := planeta.pegavel_na_mira(_camera.global_position, -_camera.global_basis.z, ALCANCE_DE_PEGAR)
	if not alvo.is_empty():
		if inventario.adicionar(alvo["item"], 1) == 0:
			planeta.tirar(alvo["chave"])
		return true
	return false


const ALCANCE_DO_E := 3.6  ## metros dos olhos: a tecla E pega o que estiver na mira até aqui


## O que a tecla E pegaria agora: {"tipo": "item"|"pedra"|"ovo", "nome", ...} ou {}.
## Mira mais folgada que a do clique (fácil de acertar as pedrinhas).
func pegavel_na_frente() -> Dictionary:
	var olho := _camera.global_position
	var olhar := -_camera.global_basis.z
	var melhor := {}
	var nota := INF
	for no: Node in get_tree().get_nodes_in_group("item_no_chao"):
		var item := no as ItemNoChao
		if item == null or item.quantidade <= 0:
			continue
		var ate := item.global_position + item.global_position.normalized() * 0.15 - olho
		var d := ate.length()
		var ang := rad_to_deg(olhar.angle_to(ate))
		if d <= ALCANCE_DO_E and ang < 28.0 and ang + d * 2.0 < nota:
			nota = ang + d * 2.0
			melhor = {"tipo": "item", "no": item, "nome": Itens.dados(item.id).get("nome", item.id)}
	var alvo := planeta.pegavel_na_mira(olho, olhar, ALCANCE_DO_E, 28.0)
	if not alvo.is_empty():
		var ate2: Vector3 = alvo["ponto"] - olho
		var n2 := rad_to_deg(olhar.angle_to(ate2)) + ate2.length() * 2.0
		if n2 < nota:
			nota = n2
			melhor = {"tipo": "pedra", "alvo": alvo, "nome": Itens.dados(alvo["item"]).get("nome", "")}
	var ninho := _ninho_na_mira()
	if ninho != null and ninho.ovos > 0 and melhor.is_empty():
		melhor = {"tipo": "ovo", "ninho": ninho, "nome": "Ovo"}
	return melhor


## Tecla E: pega o item, a pedra ou o ovo na mira.
func pegar_com_e() -> void:
	if not vivo:
		return
	var p := pegavel_na_frente()
	match String(p.get("tipo", "")):
		"item":
			(p["no"] as ItemNoChao).pegar_agora()
		"pedra":
			var alvo: Dictionary = p["alvo"]
			if inventario.adicionar(alvo["item"], 1) == 0:
				planeta.tirar(alvo["chave"])
				Sons.tocar("pegar_item", alvo["ponto"], -6.0, 0.15)
		"ovo":
			if inventario.adicionar("ovo", 1) == 0:
				(p["ninho"] as Ninho).tirar_ovo()


## O ninho de galinha para onde o jogador está olhando, ao alcance (ou nulo).
func _ninho_na_mira() -> Ninho:
	var olho := _camera.global_position
	var olhar := -_camera.global_basis.z
	for n: Ninho in get_tree().get_nodes_in_group(Ninho.GRUPO):
		var ate := n.global_position - olho
		if ate.length() <= ALCANCE_DE_PEGAR + 0.6 and olhar.angle_to(ate) < deg_to_rad(18.0):
			return n
	return null


## A bancada de trabalho para onde o jogador está olhando, ao alcance (ou nula).
func bancada_na_mira() -> Node3D:
	var olho := _camera.global_position
	var olhar := -_camera.global_basis.z
	for b: Node3D in get_tree().get_nodes_in_group("bancada"):
		var ate := b.global_position + b.global_basis.y * 0.7 - olho
		if ate.length() <= Construcao.ALCANCE_DE_USAR and olhar.angle_to(ate) < deg_to_rad(30.0):
			return b
	return null


## Soltou o botão do mouse: com o arco puxado, atira.
func soltar_botao(_mao: String) -> void:
	if arco != null and arco.puxando:
		arco.soltar()


const ESPERA_DEPOIS_DE_USAR := 450  ## ms: segurando o botão depois de usar um item, só então começa a bater
var _usou_em := {}  ## mão -> quando usou o item dela pela última vez (ms)


## Mão vazia dá soco com aquele braço; com comida na mão, come; com semente
## ou peça, põe. Se o item não tem uso agora (vida cheia, lugar errado para
## plantar) ou não é de usar (material), bate e quebra como a mão vazia.
func golpear(mao := "esquerda") -> void:
	if not vivo:
		return
	var id := item_na_mao(mao)
	if id.is_empty():
		golpe_da(mao).comecar("soco")
		return
	var dados := Itens.dados(id)
	if dados.has("arco"):
		arco.puxar(espaco_da(mao))
		return
	if dados.has("arma"):
		# arma de duas mãos: os dois botões usam o mesmo golpe (o da esquerda)
		var qual := golpe if dados.get("duas_maos", false) else golpe_da(mao)
		var arma := Golpe.dados_da_arma(id)
		arma["espaco"] = espaco_da(mao)
		qual.comecar(id, arma)
		return
	if dados.get("acende", false):
		if ser_na_frente():
			golpe_da(mao).comecar("soco")
		else:
			_acender_na_mira(mao)
		return
	if dados.has("constroi"):
		if construir != null and construir.call(dados["constroi"]):
			inventario.gastar(espaco_da(mao))
			_usou_em[mao] = Time.get_ticks_msec()
		elif not construindo():
			golpe_da(mao).comecar("soco")  # não deu para pôr aqui: bate
		return
	if dados.get("bloco", false):
		if not construindo():
			golpe_da(mao).comecar("soco")  # fora do B, quebra (não põe)
			return
		if por_bloco != null and por_bloco.call(id):
			inventario.gastar(espaco_da(mao))
			_usou_em[mao] = Time.get_ticks_msec()
		return
	var cura: float = dados.get("cura", 0.0)
	if cura > 0.0 and (vida < vida_max or fome < FOME_MAX - 1.0):
		vida = minf(vida + cura, vida_max)
		fome = minf(fome + sacia(id), FOME_MAX)
		Sons.tocar("comer", global_position + cima() * 1.5, -4.0)
		inventario.gastar(espaco_da(mao))
		_usou_em[mao] = Time.get_ticks_msec()
		return
	# material, ou comida com a vida cheia: bate e quebra
	golpe_da(mao).comecar("soco")


# --- fúria, nível e habilidades ------------------------------------------

func entrar_na_briga(furia_ganha: float) -> void:
	var antes := furia
	furia = minf(furia + furia_ganha, FURIA_MAX)
	if antes < FURIA_MAX and furia >= FURIA_MAX:
		Sons.tocar("furia_cheia", null, -4.0, 0.0)
	_desde_a_briga = 0.0


func _cuidar_da_furia(delta: float) -> void:
	_desde_a_briga += delta
	if _desde_a_briga < CONFRONTO:
		furia = minf(furia + FURIA_NO_CONFRONTO * delta, FURIA_MAX)
	else:
		furia = maxf(furia - FURIA_BAIXA * delta, 0.0)


## Experiência que falta juntar para passar do nível `n` para o seguinte.
static func experiencia_do_nivel(n: int) -> float:
	return roundf(120.0 * pow(1.15, n - 1))  # muitos níveis: cresce devagar


func ganhar_experiencia(quanto: float) -> void:
	experiencia += quanto
	while experiencia >= experiencia_do_nivel(nivel):
		experiencia -= experiencia_do_nivel(nivel)
		nivel += 1
		pontos += 1
		Sons.tocar("subir_nivel")
		subiu_de_nivel.emit(nivel)


func pode_aprender(id: String) -> bool:
	var h: Dictionary = Habilidades.ARVORE.get(id, {})
	return not h.is_empty() and not id in habilidades and habilidades.has(h["pai"]) and pontos >= int(h["custo"])


func aprender(id: String) -> bool:
	if not pode_aprender(id):
		return false
	pontos -= int(Habilidades.ARVORE[id]["custo"])
	habilidades.append(id)
	return true


## Usa a habilidade ativa do atalho (0 = Q, 1 = R).
func usar_atalho(k: int) -> void:
	var id: String = atalhos[k]
	if not vivo or id.is_empty() or not id in habilidades:
		return
	if float(recargas.get(id, 0.0)) > 0.0:
		return
	match id:
		"investida_fatal":
			_rumo_da_investida = frente
			_investida = INVESTIDA_TEMPO
			Sons.tocar("investida", global_position, 0.0)
			tremer(0.6)
			var t := create_tween()
			t.tween_property(_camera, "fov", 88.0, 0.08)
			t.tween_property(_camera, "fov", 75.0, 0.35).set_trans(Tween.TRANS_SINE)
	recargas[id] = float(Habilidades.ARVORE[id].get("recarga", 0.0))


## Põe a habilidade ativa num atalho (tirando do outro, se estava lá).
func por_no_atalho(id: String, k: int) -> void:
	if not Habilidades.ativa(id) or not id in habilidades:
		return
	for i in atalhos.size():
		if atalhos[i] == id:
			atalhos[i] = ""
	atalhos[k] = id


func _cuidar_das_recargas(delta: float) -> void:
	for id: String in recargas.keys():
		recargas[id] = maxf(float(recargas[id]) - delta, 0.0)


## O dano de um golpe da mão agora (a arma que estiver numa mão, a esquerda
## primeiro; senão o soco).
func dano_da_mao() -> float:
	for mao in ["esquerda", "direita"]:
		var id := item_na_mao(mao)
		if not id.is_empty() and Itens.dados(id).has("arma"):
			return float(Golpe.dados_da_arma(id)["dano"])
	return float(Golpe.GOLPES["soco"]["dano"]) * forca_do_soco()


## Durante a investida: o primeiro bicho que encostar leva o golpe.
func _investir(delta: float) -> void:
	_investida -= delta
	var cima_aqui := cima()
	for ser: Node3D in get_tree().get_nodes_in_group("atingivel"):
		if not ser is Ser or not (ser as Ser).vivo:
			continue
		var fora := ser.global_position - global_position
		fora -= cima_aqui * fora.dot(cima_aqui)
		if fora.length() < float(ser.get("raio_do_corpo")) + RAIO_DO_CORPO + 0.5 and fora.dot(_rumo_da_investida) > 0.0:
			_investida = 0.0
			bater_em(ser as Ser, dano_da_mao() * 2.0)
			Empurrao.em(ser as Ser, fora if fora.length_squared() > 0.01 else _rumo_da_investida, INVESTIDA_EMPURRAO)
			tremer(1.6)
			return


## Um golpe do jogador num bicho: dano, fúria e, se matou, experiência.
func bater_em(ser: Ser, dano: float) -> void:
	var estava_vivo := ser.vivo
	Ser.golpe_do_jogador = true
	ser.receber_golpe(dano * (1.0 + Habilidades.efeito(habilidades, "dano")), global_position)
	Ser.golpe_do_jogador = false
	entrar_na_briga(FURIA_AO_ACERTAR)
	if estava_vivo and not ser.vivo:
		ganhar_experiencia(ser.vida_max)


## Quanto o soco (mão livre) bate a mais pelas habilidades (1.0 = normal).
func forca_do_soco() -> float:
	return 1.0 + Habilidades.efeito(habilidades, "soco")


func progresso_para_salvar() -> Dictionary:
	return {"nivel": nivel, "experiencia": experiencia, "pontos": pontos, "habilidades": habilidades, "furia": furia,
		"atalhos": atalhos, "recargas": recargas}


func carregar_progresso(d: Dictionary) -> void:
	nivel = int(d.get("nivel", 1))
	experiencia = float(d.get("experiencia", 0.0))
	pontos = int(d.get("pontos", 0))
	habilidades = Array(d.get("habilidades", ["raiz"]))
	if not "raiz" in habilidades:
		habilidades.append("raiz")
	furia = float(d.get("furia", 0.0))
	atalhos = Array(d.get("atalhos", ["", ""]))
	recargas = d.get("recargas", {})


## A armadura vestida: soma a vida e a resistência das peças.
func _vestir() -> void:
	var a_mais := 0.0
	var segura := 0.0
	for lugar: String in Inventario.EQUIPAMENTO:
		var e: Variant = inventario.em(lugar)
		if e != null:
			var arm: Dictionary = Itens.dados(e["id"]).get("armadura", {})
			a_mais += float(arm.get("vida", 0.0))
			segura += float(arm.get("resistencia", 0.0))
	var antes := vida_max
	vida_max = VIDA_BASE + a_mais
	resistencia = clampf(segura, 0.0, 0.8)
	if vida_max > antes and vivo:
		vida += vida_max - antes  # vestir dá a vida da peça
	vida = minf(vida, vida_max)


## Gasta a ferramenta ou arma de um espaço (um golpe que pegou, um tiro).
func gastar_ferramenta(lugar: Variant, quanto := 1) -> void:
	var id := ""
	var e: Variant = inventario.em(lugar)
	if e != null:
		id = e["id"]
	if inventario.desgastar(lugar, quanto):
		Sons.tocar("quebrar_ferramenta", global_position + cima() * 1.4, -2.0)
		quebrou_ferramenta.emit(id)


## Dano vindo de monstros, quedas etc. A armadura segura uma parte.
func receber_dano(dano: float, de_onde: Vector3) -> void:
	if not vivo or protegido > 0.0:
		return
	dano *= 1.0 - resistencia
	vida = maxf(vida - dano, 0.0)
	if dano >= 1.0 and _camera != null:
		# o número do dano que levou aparece na frente dos olhos, um pouco de lado
		NumeroDeDano.mostrar(self, _camera.global_position - _camera.global_basis.z * 1.2 + _camera.global_basis.x * randf_range(-0.35, 0.35) - _camera.global_basis.y * 0.15,
			dano, NumeroDeDano.NO_JOGADOR)
	if dano >= 1.0:
		Sons.tocar("dor", global_position, -2.0)
	Sons.musica.luta()
	entrar_na_briga(FURIA_AO_APANHAR)
	tremer(1.4)
	# o golpe empurra um pouco para trás
	var fora := global_position - de_onde
	fora -= cima() * fora.dot(cima())
	if fora.length_squared() > 0.0001:
		_velocidade += fora.normalized() * 4.0
	ferido.emit(dano)
	if vida <= 0.0:
		vivo = false
		Sons.tocar("morte")
		morreu.emit()


## Volta à vida no ponto dado, com a vida cheia e alguns segundos sem levar dano.
func renascer(direcao: Vector3) -> void:
	vida = vida_max
	folego = folego_max
	fome = FOME_MAX
	vivo = true
	protegido = PROTECAO_AO_RENASCER
	colocar(direcao)


const ALCANCE_DO_ISQUEIRO := 4.0

## Isqueiro: risca e põe fogo no que estiver na mira (árvore, madeira,
## pólvora, capim) ou no chão. Cada riscada gasta 1 de durabilidade.
func _acender_na_mira(mao: String) -> void:
	var fogo := Fogo.do_mundo(get_tree())
	if fogo == null:
		return
	var olho := _camera.global_position
	var olhar := -_camera.global_basis.z
	var pergunta := PhysicsRayQueryParameters3D.create(olho, olho + olhar * ALCANCE_DO_ISQUEIRO, CAMADA_DO_MUNDO | Construcao.CAMADA_FINA)
	pergunta.exclude = [get_rid()]
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	var ponto := Vector3.INF
	if not achou.is_empty():
		ponto = (achou["position"] as Vector3) + (achou["normal"] as Vector3) * 0.15
	else:
		var planta := planeta.quebravel_na_mira(olho, olhar, ALCANCE_DO_ISQUEIRO)
		if not planta.is_empty():
			ponto = planta["ponto"]
	if ponto == Vector3.INF:
		return
	Sons.tocar("fogo_acender", ponto, -4.0, 0.2)
	Lascas.soltar(get_parent(), ponto, ponto.normalized(), [Color("ffd060"), Color("ff8a20")], 6, 1.8, 0.03)
	fogo.acender(ponto, 0.6)
	inventario.desgastar(espaco_da(mao))


## Joga o jogador longe (explosão): sobe e é lançado para o lado.
func arremessar(v: Vector3) -> void:
	var c := cima()
	_queda = maxf(_queda, v.dot(c))
	_arremesso += v - c * v.dot(c)


## Sacode a câmera de leve (impacto de golpe). 1 = tranco normal.
func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca)


## Para onde é "para cima" onde o jogador está.
func cima() -> Vector3:
	return global_position.normalized()


## Gira o olhar. Recebe o movimento do mouse em pixels.
func olhar(relativo: Vector2) -> void:
	frente = frente.rotated(cima(), -relativo.x * SENSIBILIDADE).normalized()
	_olhar = clampf(_olhar - relativo.y * SENSIBILIDADE, -1.4, 1.4)
	_camera.rotation.x = _olhar


## Balanço leve da câmera: sobe e desce a cada passo, vai um pouco de lado a
## cada dois passos e inclina de leve; cresce e some aos poucos (sem tranco
## ao parar) e afunda um pouco ao cair no chão.
func _balancar(delta: float, estava_no_chao: bool) -> void:
	var andando := _velocidade.length()
	var alvo := 0.0
	if no_chao and andando > 0.5:
		_passo += delta * andando * 1.9
		alvo = minf(andando / VEL_ANDAR, 1.6)
	_balanco = lerpf(_balanco, alvo, 1.0 - exp(-delta * 6.0))
	if no_chao and not estava_no_chao and _ultima_queda < -4.0:
		_pouso = clampf(-_ultima_queda * 0.012, 0.0, 0.12)
	_pouso = lerpf(_pouso, 0.0, 1.0 - exp(-delta * 7.0))
	_sons_do_corpo(estava_no_chao)
	_camera.position.y = ALTURA_DOS_OLHOS - absf(cos(_passo)) * 0.045 * _balanco + 0.02 * _balanco - _pouso
	_camera.position.x = sin(_passo) * 0.03 * _balanco
	_camera.rotation.z = sin(_passo) * 0.006 * _balanco
	_tremor = move_toward(_tremor, 0.0, delta * 6.0)
	_camera.h_offset = randf_range(-1.0, 1.0) * 0.03 * _tremor
	_camera.v_offset = randf_range(-1.0, 1.0) * 0.03 * _tremor


var _ultimo_passo := 0
var _estava_nadando := false
var _remada := 0.0


## Passos (no ritmo do balanço da câmera: cada pé que bate é um som, do chão
## que está embaixo), pulo, pouso, entrar na água, nadar, ouvir abafado
## debaixo d'água.
func _sons_do_corpo(estava_no_chao: bool) -> void:
	var pe := global_position
	if nadando:
		_remada += _velocidade.length() * get_physics_process_delta_time()
		if _remada > 1.6:
			_remada = 0.0
			Sons.tocar("nadar", pe, -4.0)
	elif no_chao:
		var batida := int(floor((_passo - PI / 2.0) / PI))
		if batida != _ultimo_passo and _velocidade.length() > 0.5:
			Sons.tocar("passo_" + _chao_sob_os_pes(), pe, -7.0 + 3.0 * minf(_velocidade.length() / VEL_CORRER, 1.0), 0.1, 25.0)
		_ultimo_passo = batida
	if nadando and not _estava_nadando and _ultima_queda < -2.5:
		Sons.tocar("respingo", pe, 0.0)
	_estava_nadando = nadando
	if no_chao and not estava_no_chao and not nadando:
		if _ultima_queda < -6.0:
			Sons.tocar("aterrissar", pe, -2.0 + minf(-_ultima_queda - 6.0, 6.0))
		elif _ultima_queda < -2.0:
			Sons.tocar("passo_" + _chao_sob_os_pes(), pe, -4.0)
	if _pulou and not _som_do_pulo:
		Sons.tocar("pulo", pe, -6.0)
	_som_do_pulo = _pulou
	# a cabeça debaixo d'água: tudo abafado
	var olhos := _camera.global_position.length() - planeta.raio
	Sons.abafar(1.0 if nivel_da_agua > -INF and olhos < nivel_da_agua else 0.0, _dentro_de_casa())


var _som_do_pulo := false


func _dentro_de_casa() -> float:
	var clima := get_tree().get_first_node_in_group("clima") as Clima
	return 0.6 if clima != null and clima.sob_teto else 0.0


## O que tem embaixo do pé: grama, terra, areia, pedra, madeira, neve.
func _chao_sob_os_pes() -> String:
	var cima_aqui := cima()
	var pergunta := PhysicsRayQueryParameters3D.create(global_position + cima_aqui * 0.3, global_position - cima_aqui * 0.8, CAMADA_DO_MUNDO)
	pergunta.exclude = [get_rid()]
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if not achou.is_empty():
		var c := Construcao.de(achou.get("collider"))
		if c != null:
			return "pedra" if c.tipo in ["muro", "parede", "fornalha"] else "madeira"
	var sub := planeta.subsolo
	var m := sub.material_do_bloco(sub.id_de(global_position - cima_aqui * 0.4))
	match m:
		Subsolo.Mat.TERRA, Subsolo.Mat.ARGILA, Subsolo.Mat.ARADO:
			return "terra"
		Subsolo.Mat.AREIA:
			return "areia"
		Subsolo.Mat.PEDRA, Subsolo.Mat.CARVAO, Subsolo.Mat.FERRO, Subsolo.Mat.ENXOFRE, Subsolo.Mat.SILEX:
			return "pedra"
	var clima := get_tree().get_first_node_in_group("clima") as Clima
	if clima != null and clima.neve_no_chao > 0.4 and clima.neve_aqui:
		return "neve"
	var alt := planeta.gerador.altitude(cima_aqui)
	var bio := planeta.gerador.bioma(alt, planeta.gerador.temperatura(cima_aqui, alt), planeta.gerador.umidade(cima_aqui))
	match bio:
		GeradorDoPlaneta.Bioma.NEVE:
			return "neve"
		GeradorDoPlaneta.Bioma.DESERTO, GeradorDoPlaneta.Bioma.PRAIA:
			return "areia"
		GeradorDoPlaneta.Bioma.MONTANHA:
			return "pedra"
	return "grama"


## Rumo do jogador em radianos: 0 = norte, crescendo no sentido do relógio.
func rumo() -> float:
	var base := Planeta.base_local(cima())
	return atan2(frente.dot(base.x), frente.dot(-base.z))


func _cuidar_da_fome(delta: float) -> void:
	fome = maxf(fome - FOME_MAX / Ceu.DURACAO_DO_DIA * delta, 0.0)
	if fome >= FOME_MAX * FOME_FARTO:
		vida = minf(vida + VIDA_POR_SEGUNDO * delta, vida_max)
	elif fome <= 0.0:
		vida = maxf(vida - VIDA_POR_SEGUNDO * delta, 0.0)
		if vida <= 0.0:
			vivo = false
			Sons.tocar("morte")
			morreu.emit()


## Quanto a comida enche da barra de fome.
static func sacia(id: String) -> float:
	var d := Itens.dados(id)
	return float(d.get("sacia", float(d.get("cura", 0.0)) * 1.5))


## Altitude dos pés do jogador em relação ao mar.
func altitude() -> float:
	return global_position.length() - planeta.raio


func _physics_process(delta: float) -> void:
	protegido = maxf(protegido - delta, 0.0)
	if planeta == null or not vivo:
		return
	_cuidar_da_furia(delta)
	_cuidar_das_recargas(delta)
	_cuidar_da_fome(delta)
	_conta_da_agua -= delta
	if _conta_da_agua <= 0.0:
		_conta_da_agua = 0.15
		nivel_da_agua = planeta.agua_em(global_position) if planeta != null else -INF
	var cima_aqui := cima()
	frente = (frente - cima_aqui * frente.dot(cima_aqui)).normalized()
	var direita := frente.cross(cima_aqui)
	var direcao := direita * (_tecla(KEY_D, KEY_RIGHT) - _tecla(KEY_A, KEY_LEFT)) + frente * (_tecla(KEY_W, KEY_UP) - _tecla(KEY_S, KEY_DOWN))
	if preso > 0.0:
		preso = maxf(preso - delta, 0.0)
		direcao = Vector3.ZERO
		_investida = 0.0
	if direcao != Vector3.ZERO:
		direcao = direcao.normalized()

	# correr gasta fôlego; sem fôlego, só volta a correr depois de recuperar um pouco
	if _cansado and folego > folego_max * 0.25:
		_cansado = false
	var correndo := Input.is_physical_key_pressed(KEY_SHIFT) and direcao != Vector3.ZERO and not _cansado and not nadando
	if correndo:
		folego = maxf(folego - 20.0 * delta, 0.0)
		_cansado = folego <= 0.0
	else:
		folego = minf(folego + 14.0 * delta, folego_max)
	var rapidez := (VEL_NADAR if nadando else (VEL_CORRER if correndo else VEL_ANDAR)) * pressa * (1.0 + Habilidades.efeito(habilidades, "velocidade"))
	if na_lava:
		rapidez *= 0.4
	_velocidade = _velocidade - cima_aqui * _velocidade.dot(cima_aqui)
	_velocidade = _velocidade.move_toward(direcao * rapidez, 40.0 * pressa * delta)
	if _investida > 0.0:
		# investida: avança reto e rápido, e quem estiver na frente apanha
		_velocidade = _rumo_da_investida * (INVESTIDA_METROS / INVESTIDA_TEMPO)
		_investir(delta)
		if _investida <= 0.0:
			_velocidade = _rumo_da_investida * VEL_CORRER

	# empurrões que não são física: troncos em pé e os bichos
	var empurrao := Vector3.ZERO
	for tronco: Array in planeta.troncos_perto(global_position):
		var afastamento: Vector3 = global_position - tronco[0]
		var alto_t := afastamento.dot(cima_aqui)
		if alto_t < -1.0 or alto_t > 7.0:
			continue  # numa caverna embaixo da árvore (ou bem em cima) não esbarra
		afastamento -= cima_aqui * alto_t
		var folga: float = tronco[1] + 0.35 - afastamento.length()
		if folga > 0.0 and afastamento.length() > 0.001:
			empurrao += afastamento.normalized() * folga
	if fauna != null:
		for ser in fauna.seres:
			if not ser.vivo:
				continue
			var longe := global_position - ser.global_position
			# só esbarra na mesma altura (bicho na caverna embaixo, invisível, empurrava)
			var alto := -longe.dot(cima_aqui)
			if alto > ALTURA_DO_CORPO or alto < -ser.altura_do_corpo * ser.tamanho:
				continue
			longe -= cima_aqui * longe.dot(cima_aqui)
			var sobra := ser.raio_do_corpo + 0.3 - longe.length()
			if sobra > 0.0 and longe.length() > 0.001:
				empurrao += longe.normalized() * sobra

	# água: mar, lagos, rios e riachos (na caverna embaixo da terra não tem)
	var alt_dos_pes := global_position.length() - planeta.raio
	var nivel := nivel_da_agua
	nadando = nivel > -INF and alt_dos_pes < nivel - CORPO_NA_AGUA + 0.25 and alt_dos_pes > nivel - 8.0
	if nadando:
		# boia: puxa de leve para a linha d'água
		_queda = move_toward(_queda, clampf((nivel - CORPO_NA_AGUA - alt_dos_pes) * 3.0, -2.0, 2.0), GRAVIDADE * delta)
	else:
		_queda -= GRAVIDADE * delta
	if is_on_floor() and _queda < 0.0:
		_queda = -0.5
	if Input.is_physical_key_pressed(KEY_SPACE) and (is_on_floor() or nadando) and not _pulou and preso <= 0.0:
		_queda = PULO * (0.6 if nadando else 1.0)
		_pulou = true
	if not Input.is_physical_key_pressed(KEY_SPACE):
		_pulou = false

	up_direction = cima_aqui
	_ultima_queda = _queda if not no_chao else 0.0
	_arremesso = _arremesso.move_toward(Vector3.ZERO, (14.0 if is_on_floor() else 3.0) * delta)
	velocity = _velocidade + _arremesso + cima_aqui * _queda + empurrao / maxf(delta, 0.001) * 0.5
	move_and_slide()
	if not nadando and Degrau.da_para_pular(self, _velocidade, delta):
		_queda = PULO  # auto-pulo: degrau de um bloco
	if is_on_ceiling() and _queda > 0.0:
		_queda = 0.0
	var estava_no_chao := no_chao
	no_chao = is_on_floor() or nadando
	# nunca cai para fora do mundo: abaixo do chão onde não há voxel, volta para cima
	var nova_cima := global_position.normalized()
	var chao := planeta.gerador.altitude(nova_cima)
	var alt := global_position.length() - planeta.raio
	var no_voxel := planeta.subsolo.tem_chao_em(global_position)
	if (not no_voxel and alt < chao - 1.5) or alt < chao - Subsolo.FUNDO - 6.0:
		_queda = 0.0
		alt = maxf(Subsolo.topo_em_blocos(chao), -CORPO_NA_AGUA) + 0.1
	_orientar(nova_cima * (planeta.raio + alt))

	_balancar(delta, estava_no_chao)


## Quanto as mãos devem balançar agora: x de um lado para o outro, y para baixo.
## Vai de -1 a 1 andando e fica em zero parado.
func balanco() -> Vector2:
	var andando := minf(_velocidade.length() / VEL_ANDAR, 1.5)
	if not no_chao:
		andando = 0.0
	return Vector2(cos(_passo * 0.5), absf(sin(_passo * 0.5))) * andando


## Põe o jogador no ponto dado, de pé em relação ao centro do planeta.
func _orientar(ponto: Vector3) -> void:
	var cima_aqui := ponto.normalized()
	frente = (frente - cima_aqui * frente.dot(cima_aqui)).normalized()
	global_transform = Transform3D(Basis(frente.cross(cima_aqui), cima_aqui, -frente), ponto)


func _tecla(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
