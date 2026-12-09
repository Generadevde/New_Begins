class_name Golpe
extends Node
## Golpes do jogador. Cada golpe é uma linha da tabela GOLPES: os quadros da
## animação e quanto dura cada um, em que quadro o golpe pega, dano, alcance e
## quanto fôlego gasta. Aqui fica só a lógica (quando pega e em quê); quem
## mexe os braços é Maos, que lê `avanco()` e `estilo()`.
##
## Para algo poder levar golpe (bicho, pessoa, objeto), basta ser um Node3D no
## grupo "atingivel", com `raio_do_corpo` e a função
## `receber_golpe(dano: float, de_onde: Vector3)`. As árvores em pé levam o
## golpe pelo planeta (vida, tombar) e, caídas, viram ArvoreCaida. O golpe acerta o que estiver
## à frente do jogador, num leque de ANGULO_DO_GOLPE graus, sem precisar mirar
## para baixo nos bichos baixos.

signal acertou(o_que: String, ponto: Vector3)

const GOLPES := {
	"soco": {
		"duracoes": [0.04, 0.04, 0.05, 0.05, 0.05, 0.09, 0.06, 0.08],
		"impacto": 5,  ## quadro (contando do zero) em que o golpe pega
		"dano": 5.0,
		"alcance": 1.9,  ## metros a partir dos olhos
		"folego": 6.0,
		## quanto a mão anda para o meio da tela em cada quadro (0 a 1)
		"avanco": [0.0, 0.05, 0.15, 0.3, 0.7, 1.0, 0.55, 0.15],
		"cava": {"solo": 0.5},  ## a mão vazia cava terra, devagar (ver Itens: "cava")
	},
}
## Golpe com arma na mão: o tempo todo do golpe é a recarga da arma (Itens),
## repartido nestes pedaços; pega no IMPACTO_DA_ARMA.
const DUREZA := {"solo": 1.0, "pedra": 2.0}  ## trabalho para tirar um bloco
const PARTES_DA_ARMA := [0.15, 0.15, 0.12, 0.1, 0.2, 0.28]
const AVANCO_DA_ARMA := [0.0, 0.35, 0.8, 1.0, 0.6, 0.25]
const IMPACTO_DA_ARMA := 3
const FOLEGO_DA_ARMA := 6.0

const ANGULO_DO_GOLPE := 50.0
const PARADA_NO_IMPACTO := 0.06  ## segundos que a mão "segura" quando acerta algo

var _bloco_batido := Subsolo.NENHUM  ## o bloco que está sendo cavado
var _trabalho := 0.0  ## quanto já foi batido nele
var _rachadura: Rachadura  ## o desenho das rachaduras no bloco batido
var jogador: Jogador
var ativo := false
var nome := ""
var quadro := 0
var cansado := false  ## golpe dado sem fôlego: mais lento e mais fraco

var _tempo := 0.0
var _pegou := false
var _proximo := ""  ## golpe pedido enquanto o atual terminava
var _proximo_dados := {}
var _atual := {}


## A linha de golpe de uma arma, montada com os números dela em Itens.
static func dados_da_arma(id: String) -> Dictionary:
	var arma: Dictionary = Itens.dados(id)["arma"]
	var recarga := float(arma["recarga"])
	var duracoes := []
	for parte: float in PARTES_DA_ARMA:
		duracoes.append(parte * recarga)
	return {"arma": id, "duracoes": duracoes, "impacto": IMPACTO_DA_ARMA, "dano": arma["dano"],
		"alcance": arma["alcance"], "folego": FOLEGO_DA_ARMA, "avanco": AVANCO_DA_ARMA,
		"estilo": arma.get("golpe", "estocada"), "bonus_madeira": arma.get("bonus_madeira", 1.0),
		"cava": Itens.dados(id).get("cava", {}), "ara": Itens.dados(id).get("ara", false)}


## Animação do golpe com arma ("estocada" ou "diagonal").
func estilo() -> String:
	return String(_atual.get("estilo", "estocada"))


## Começa o golpe (o soco da tabela, ou o de uma arma com os dados dela). Se
## outro estiver no fim, guarda o pedido para logo depois.
func comecar(qual: String, dados_da_vez := {}) -> void:
	if ativo:
		if quadro >= _atual["impacto"]:
			_proximo = qual
			_proximo_dados = dados_da_vez
		return
	var dados: Dictionary = dados_da_vez if not dados_da_vez.is_empty() else GOLPES[qual]
	_atual = dados
	cansado = jogador.folego < float(dados["folego"])
	jogador.folego = maxf(jogador.folego - float(dados["folego"]), 0.0)
	nome = qual
	ativo = true
	Sons.tocar("balanco", jogador.global_position + jogador.cima() * 1.4, -8.0 + 2.0 * float(dados.get("dano", 5.0) > 8.0), 0.12)
	quadro = 0
	_tempo = 0.0
	_pegou = false


## Golpe com arma (a mão continua fechada na arma).
func com_arma() -> bool:
	return ativo and _atual.has("arma")


## Quanto a mão está avançada para o meio da tela agora (0 a 1), suave entre
## um pedaço e o seguinte.
func avanco() -> float:
	if not ativo:
		return 0.0
	var lista: Array = _atual["avanco"]
	if not _atual.has("arma"):
		return float(lista[quadro])
	var duracao := float(_atual["duracoes"][quadro])
	var t := clampf(_tempo / maxf(duracao, 0.001), 0.0, 1.0)
	var seguinte := float(lista[mini(quadro + 1, lista.size() - 1)]) if quadro + 1 < lista.size() else 0.0
	return lerpf(float(lista[quadro]), seguinte, t)


func _process(delta: float) -> void:
	# parou de bater: o bloco "sara" e a rachadura some
	if _rachadura != null and is_instance_valid(_rachadura) and _rachadura.esqueceu(delta):
		_bloco_batido = Subsolo.NENHUM
		_trabalho = 0.0
	if not ativo:
		return
	var dados: Dictionary = _atual
	_tempo += delta
	var duracao := float(dados["duracoes"][quadro]) * (1.5 if cansado else 1.0)
	if _tempo < duracao:
		return
	_tempo -= duracao
	quadro += 1
	if quadro == int(dados["impacto"]) and not _pegou:
		_pegou = true
		var pegou := _acertar(dados)
		if pegou:
			_tempo -= PARADA_NO_IMPACTO
			# a arma ou ferramenta gasta a cada golpe que pega
			if dados.has("espaco") and jogador.inventario.item(int(dados["espaco"])) == String(dados.get("arma", "")):
				jogador.gastar_ferramenta(int(dados["espaco"]))
	if quadro >= dados["duracoes"].size():
		ativo = false
		quadro = 0
		if not _proximo.is_empty():
			var seguinte := _proximo
			var seguinte_dados := _proximo_dados
			_proximo = ""
			_proximo_dados = {}
			comecar(seguinte, seguinte_dados)


## O ser está na altura do jogador (nem numa caverna embaixo, nem no alto)?
static func mesma_altura(j: Node3D, ser: Node3D) -> bool:
	var cima := j.global_position.normalized()
	var alto := (ser.global_position - j.global_position).dot(cima)
	var altura := float(ser.get("altura_do_corpo")) if ser.get("altura_do_corpo") != null else 1.0
	var tam := float(ser.get("tamanho")) if ser.get("tamanho") != null else 1.0
	return alto < Jogador.ALTURA_DO_CORPO + 0.6 and alto > -altura * tam - 0.6
## Dá para acertar o ser daqui? (nada sólido entre o olho e o corpo dele;
## basta ver a cabeça ou o meio do corpo)
func _ve(olho: Vector3, ser: Ser) -> bool:
	var espaco := jogador.get_world_3d().direct_space_state
	var cima := ser.cima()
	var alto := ser.altura_do_corpo
	for parte: float in [0.5, 0.85]:
		var alvo := ser.global_position + cima * alto * parte
		var pergunta := PhysicsRayQueryParameters3D.create(olho, alvo, Jogador.CAMADA_DO_MUNDO)
		pergunta.exclude = [jogador.get_rid()]
		if espaco.intersect_ray(pergunta).is_empty():
			return true
	return false


func _acertar(dados: Dictionary) -> bool:
	var camera := jogador.get_viewport().get_camera_3d()
	var origem := camera.global_position
	var frente := -camera.global_basis.z
	var alcance := float(dados["alcance"])
	var dano := float(dados["dano"]) * (0.5 if cansado else 1.0)
	if nome == "soco":
		dano *= jogador.forca_do_soco()

	# primeiro os seres: o mais perto dentro do leque à frente do jogador
	var cima := jogador.cima()
	var rumo := frente - cima * frente.dot(cima)
	rumo = rumo.normalized() if rumo.length_squared() > 0.0001 else jogador.frente
	var melhor: Node3D = null
	var mais_perto := INF
	for ser: Node3D in jogador.get_tree().get_nodes_in_group("atingivel"):
		var fora := ser.global_position - jogador.global_position
		if not mesma_altura(jogador, ser):
			continue
		fora -= cima * fora.dot(cima)
		var d := fora.length() - float(ser.get("raio_do_corpo"))
		if d < alcance and d < mais_perto and rad_to_deg(rumo.angle_to(fora)) < ANGULO_DO_GOLPE:
			# parede, bloco ou construção no meio: o golpe não passa
			if ser is Ser and not _ve(origem, ser as Ser):
				continue
			mais_perto = d
			melhor = ser
	var madeira := float(dados.get("bonus_madeira", 1.0))
	if melhor != null:
		# árvore caída é madeira: o machado tira mais
		if melhor is Ser:
			Sons.tocar("acerto_osso" if melhor is Esqueleto else "acerto", melhor.global_position + cima * 0.8, -1.0)
			Sons.musica.luta()
			jogador.bater_em(melhor as Ser, dano)  # fúria e, se matou, experiência
		else:
			Sons.tocar("machado" if madeira > 1.0 else "bater_madeira", melhor.global_position, -2.0)
			melhor.receber_golpe(dano * (madeira if melhor is ArvoreCaida else 1.0), jogador.global_position)
		jogador.tremer(1.0)
		acertou.emit("ser", melhor.global_position)
		return true

	# depois os arbustos (quebram e soltam resina)
	var planta := jogador.planeta.quebravel_na_mira(origem, frente, alcance)
	if not planta.is_empty():
		Sons.tocar("bater_folha", planta["ponto"], -3.0)
		jogador.planeta.bater_na_planta(planta["chave"], planta["tipo"], planta["ponto"], dano)
		Lascas.soltar(jogador.planeta, planta["ponto"], -frente, Lascas.FOLHA, 7, 2.2, 0.05)
		jogador.tremer(0.7)
		acertou.emit("planta", planta["ponto"])
		return true

	# depois o chão, pelo corpo de colisão do terreno
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem + frente * alcance, Jogador.CAMADA_DO_MUNDO | Construcao.CAMADA_FINA)
	var achou := jogador.get_world_3d().direct_space_state.intersect_ray(pergunta)
	var distancia := alcance
	var o_que := ""
	var ponto := Vector3.ZERO
	var arvore: Array = []
	if not achou.is_empty():
		distancia = origem.distance_to(achou["position"])
		ponto = achou["position"]
		o_que = "chao"

	# as árvores não têm corpo de colisão: o tronco é conferido pela conta
	for tronco: Array in jogador.planeta.troncos_perto(origem):
		var base: Vector3 = tronco[0]
		var raio: float = tronco[1] + 0.15
		var passo := 0.0
		while passo < distancia:
			var p := origem + frente * passo
			var fora := p - base
			var altura := fora.dot(cima)
			if altura > 0.0 and altura < 6.0 and (fora - cima * altura).length() < raio:
				distancia = passo
				o_que = "arvore"
				ponto = p
				arvore = tronco
				break
			passo += 0.1

	if o_que.is_empty():
		return false
	var construcao := Construcao.de(achou.get("collider")) if arvore.is_empty() and not achou.is_empty() else null
	if construcao != null:
		# construção apanha e, sem vida, desmonta e devolve o item
		Sons.tocar("bater_madeira" if construcao.de_madeira() else "bater_pedra", ponto, -2.0)
		construcao.receber_golpe(dano * (madeira if construcao.de_madeira() else 1.0))
		Lascas.soltar(jogador.planeta, ponto, achou["normal"], Lascas.MADEIRA if construcao.de_madeira() else Lascas.PEDRA, 6)
		jogador.tremer(0.8)
		acertou.emit("construcao", ponto)
		return true
	if not arvore.is_empty():
		Sons.tocar("machado" if madeira > 1.0 else "bater_madeira", ponto, -1.0)
		jogador.planeta.bater_na_arvore(arvore[2], arvore[0], dano * madeira, jogador.global_position)
		Lascas.soltar(jogador.planeta, ponto, -frente, Lascas.MADEIRA, 8, 3.0)
	elif jogador.planeta.subsolo.is_ancestor_of(achou["collider"]):
		_cavar(dados, ponto, achou["normal"])
	jogador.tremer(0.5 if o_que == "chao" else 1.0)
	acertou.emit(o_que, ponto)
	return true


## O som de cada material de bloco.
static func som_do_mat(m: int) -> String:
	match m:
		Subsolo.Mat.PEDRA, Subsolo.Mat.CARVAO, Subsolo.Mat.FERRO, Subsolo.Mat.ENXOFRE, Subsolo.Mat.SILEX:
			return "pedra"
		Subsolo.Mat.AREIA:
			return "areia"
	return "terra"


## O nó das rachaduras (criado na primeira vez, filho do planeta).
func _rachaduras() -> Rachadura:
	if _rachadura == null or not is_instance_valid(_rachadura):
		_rachadura = Rachadura.new()
		_rachadura.name = "Rachadura"
		jogador.planeta.add_child(_rachadura)
	return _rachadura


## Bateu no chão em blocos: vai rachando o bloco de 1 m que está na mira (as
## rachaduras mostram quanto falta). Cada ferramenta tem a sua força para cada grupo de
## material; quando o trabalho acumulado no bloco passa da dureza, ele sai
## inteiro e vira 1 item. Pá: terra/areia/argila num golpe. Mão vazia: terra
## em 2. Picareta: pedra e carvão em 3.
func _cavar(dados: Dictionary, ponto: Vector3, normal: Vector3) -> void:
	var subsolo := jogador.planeta.subsolo
	var v := subsolo.bloco_na_mira(ponto, normal)
	if v == Subsolo.NENHUM:
		return
	var m := subsolo.material_do_bloco(v)
	# enxada: a terra (ou a grama) com ar em cima vira terra arada
	if dados.get("ara", false):
		var cima := subsolo.centro(v).normalized()
		var livre := not subsolo.macico(subsolo.vizinho(v, Subsolo.LADOS[4]))
		if m in [Subsolo.Mat.SUPERFICIE, Subsolo.Mat.TERRA] and livre and normal.dot(cima) > 0.5:
			if subsolo.trocar_bloco(v, Subsolo.Mat.ARADO):
				Sons.tocar("colocar_terra", ponto, -2.0, 0.15)
				Lascas.soltar(jogador.planeta, ponto, normal, Lascas.cores_do_mat(Subsolo.Mat.TERRA), 10, 2.0, 0.06)
			return
		if m == Subsolo.Mat.ARADO:
			return  # já está arada: a enxada não cava
	var grupo := "pedra" if m in [Subsolo.Mat.PEDRA, Subsolo.Mat.CARVAO, Subsolo.Mat.FERRO, Subsolo.Mat.ENXOFRE, Subsolo.Mat.SILEX] else "solo"
	var forca := float((dados.get("cava", {}) as Dictionary).get(grupo, 0.0))
	var cores := Lascas.cores_do_mat(m)
	if forca <= 0.0:
		# não dá: pedra sem picareta (só faísca uma lasquinha)
		Sons.tocar("bater_" + som_do_mat(m), ponto, -9.0)
		Lascas.soltar(jogador.planeta, ponto, normal, cores, 2, 1.5, 0.04)
		return
	if v != _bloco_batido:
		_bloco_batido = v
		_trabalho = 0.0
	_trabalho += forca
	var dureza := float(DUREZA[grupo])
	if _trabalho < dureza - 0.001:
		Sons.tocar("bater_" + som_do_mat(m), ponto, -3.0)
		Lascas.soltar(jogador.planeta, ponto, normal, cores, 5)
		_rachaduras().mostrar(subsolo, v, _trabalho / dureza)
		return
	_bloco_batido = Subsolo.NENHUM
	_trabalho = 0.0
	_rachaduras().esconder()
	var saiu := jogador.planeta.cavar_bloco(v)
	if saiu < 0:
		return
	Sons.tocar("quebrar_" + som_do_mat(saiu if saiu != Subsolo.Mat.SUPERFICIE else m), subsolo.centro(v), -1.0)
	# o bloco estoura em cubinhos da cor dele
	Lascas.soltar(jogador.planeta, subsolo.centro(v) + normal * 0.35, normal, Lascas.cores_do_mat(saiu if saiu != Subsolo.Mat.SUPERFICIE else m), 16, 3.2, 0.11)
	var item: String = Subsolo.ITEM_DO_MAT[saiu]
	var sobra := jogador.inventario.adicionar(item, 1)
	if sobra > 0 and jogador.fauna != null:
		jogador.fauna.soltar_item(item, jogador.global_position + jogador.cima() * 0.8, sobra)
