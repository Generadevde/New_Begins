class_name Coelhano
extends Ser
## Coelhano (Ex 0.28.0): povo consciente, meio coelho, meio gente. Vive nas
## vilas da mata (Vilas). Macho e fêmea; três ofícios, que mudam a roupa:
##   fazendeiro: planta e colhe na roça em volta do laguinho da vila e larga a
##               comida na praça para os outros; luta de machado;
##   construtor: quando nasce alguém e falta casa, corta árvore, traz a
##               madeira e levanta a casa nova (os construtores juntos); foge
##               da briga;
##   protetor:   ronda a vila de lança e enfrenta os monstros.
## Todos têm fome e uma bolsa (pegam e comem o que acharem). Bem alimentados,
## macho e fêmea se juntam; 9 dias depois nasce um filhote (50% cada sexo,
## 1/3 cada ofício); a mãe só tem outro 5 dias depois. Neutros: só brigam
## com o jogador se ele bater em alguém da vila.

const VIDA := 40.0
const VIDA_FILHOTE := 18.0
const VELOCIDADE := 2.3
const CORRENDO := 3.6
const ATAQUE := {"fazendeiro": 5.0, "protetor": 8.0, "construtor": 0.0}
const ARMA := {"fazendeiro": "machado_de_pedra", "protetor": "lanca", "construtor": ""}
const ALCANCE_DO_GOLPE := {"fazendeiro": 1.8, "protetor": 2.4, "construtor": 1.5}
const QUADRO_DO_GOLPE := 5
const DESCANSO := 0.9
const VE_MONSTRO := {"fazendeiro": 10.0, "protetor": 18.0, "construtor": 10.0}
const FOME_POR_DIA := 70.0  ## da barra (0 a 100) que gasta num dia
const COM_FOME := 45.0  ## abaixo disso vai comer
const BEM_ALIMENTADO := 60.0  ## acima disso pensa em ter filhote
const GESTACAO := 9.0  ## dias
const ENTRE_FILHOTES := 5.0  ## dias depois do parto
const CRESCE := 6.0  ## dias de filhote (minha escolha)
const POPULACAO_MAXIMA := 12
const COMIDAS := ["milho", "milho_assado", "trigo", "pao", "abobora", "abobora_assada", "melancia", "maca", "laranja"]

enum Tarefa { NADA, ANDAR, FUGIR, LUTAR, COMER, PEGAR, DORMIR, COLHER, PLANTAR, LEVAR_COMIDA, CORTAR, CONSTRUIR, RONDAR, NAMORAR, SEGUIR }

var vilas: Vilas
var chave_da_vila := ""
var sexo := "macho"
var oficio := "fazendeiro"
var nascimento := 0.0  ## dia do mundo em que nasceu
var fome := 80.0
var bolsa := {}  ## id do item -> quantidade
var casa := 0  ## índice da casa na vila
var gravida_ate := -1.0  ## dia do parto (-1 = não está)
var pronta_em := 0.0  ## dia a partir do qual pode ter filhote de novo
var mae: Coelhano

var tarefa := Tarefa.NADA
var _alvo: Variant = null  ## ponto (Vector3), Node3D ou chave (String)
var _pensar := 0.0
var _trabalho := 0.0
var _bateu := false
var _descanso := 0.0
var _atacando := false
var _sem_comer := 0.0
var _par: Coelhano


func _ready() -> void:
	super()
	da_vila = true
	raio_do_corpo = 0.35
	altura_do_corpo = 1.55
	giro_maximo = 6.0
	agressivo = false
	visual = CorpoDoSer.new()
	visual.name = "Visual"
	add_child(visual)
	visual.preparar(self, {
		"modelo": "res://modelos/seres/coelhano_%s_%s.glb" % [sexo, oficio],
		"poses": "esqueleto",
		"animacoes": {
			"parado": {"fps": 6.0},
			"andar": {"fps": 9.0},
			"atacar": {"fps": 12.0, "quadros": 9, "repete": false},
			"dano": {"fps": 12.0, "quadros": 5, "repete": false},
			"morrer": {"fps": 10.0, "quadros": 12, "repete": false},
		},
	})
	visual.tocar("parado")
	visual.terminou.connect(_ao_terminar_animacao)
	_ajustar_tamanho()
	if not ARMA[oficio].is_empty() and not filhote():
		segurar_arma.call_deferred(ARMA[oficio], 0.0)


func filhote() -> bool:
	return _dia() - nascimento < CRESCE


func _dia() -> float:
	return vilas.dia() if vilas != null else 0.0


func _ajustar_tamanho() -> void:
	var t := 0.6 if filhote() else 1.0
	tamanho = t
	vida_max = VIDA_FILHOTE if filhote() else VIDA
	vida = minf(vida if vida > 0.0 else vida_max, vida_max)
	if visual != null:
		visual.scale = Vector3.ONE * t
	altura_do_corpo = 1.55 * t
	raio_do_corpo = 0.35 * t


func onde_vai_a_arma() -> Array:
	return ["antebraco_d", Transform3D(Basis.from_euler(Vector3(deg_to_rad(78.0), 0.0, 0.0)), Vector3(0.01, -0.3, 0.05))]


func sons() -> Dictionary:
	return {"voz": "pintinho", "voz_a_cada": Vector2(8.0, 20.0), "dor": "porco_dor", "morte": "porco_dor", "tom": 1.4 if filhote() else 1.15}


func _vila() -> Dictionary:
	return vilas.vila(chave_da_vila) if vilas != null else {}


# --- o dia a dia ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not vivo or vilas == null:
		return
	_descanso = maxf(_descanso - delta, 0.0)
	fome = maxf(fome - FOME_POR_DIA / Ceu.DURACAO_DO_DIA * delta, 0.0)
	if fome <= 0.0:
		_sem_comer += delta
		if _sem_comer > 5.0:
			_sem_comer = 0.0
			receber_golpe(1.0, global_position)
	# o filhote cresce
	if tamanho < 1.0 and not filhote():
		_ajustar_tamanho()
		if not ARMA[oficio].is_empty():
			segurar_arma(ARMA[oficio], 0.0)
	# parto
	if sexo == "femea" and gravida_ate > 0.0 and _dia() >= gravida_ate:
		gravida_ate = -1.0
		pronta_em = _dia() + ENTRE_FILHOTES
		vilas.nascer_filhote(self)
	_pensar -= delta
	if _pensar <= 0.0 and not _atacando:
		_pensar = 0.5
		_escolher_tarefa()
	_fazer_tarefa(delta)


## O que fazer agora, do mais urgente ao de sempre.
func _escolher_tarefa() -> void:
	var v := _vila()
	if v.is_empty():
		return
	var centro: Vector3 = vilas.centro_da_vila(v)
	# 1) perigo
	var monstro := _monstro_perto(centro)
	if monstro != null:
		if oficio == "construtor" or filhote():
			_mudar(Tarefa.FUGIR, monstro)
		else:
			_mudar(Tarefa.LUTAR, monstro)
		return
	if tarefa == Tarefa.FUGIR or tarefa == Tarefa.LUTAR:
		tarefa = Tarefa.NADA
	# 2) fome
	if fome < COM_FOME:
		var comida := _comida_na_bolsa()
		if not comida.is_empty():
			_mudar(Tarefa.COMER, comida)
			return
		var item := _comida_no_chao(centro)
		if item != null:
			_mudar(Tarefa.PEGAR, item)
			return
	# 3) filhote segue a mãe
	if filhote():
		if mae != null and is_instance_valid(mae) and mae.vivo:
			_mudar(Tarefa.SEGUIR, mae)
		else:
			_mudar(Tarefa.ANDAR, vilas.ponto_perto(centro, 6.0))
		return
	# 4) noite: dorme em casa (o protetor continua rondando)
	var hora := vilas.hora()
	if (hora > 20.5 or hora < 5.0) and oficio != "protetor":
		_mudar(Tarefa.DORMIR, vilas.dentro_da_casa(v, casa))
		return
	# 5) filhote novo
	if _quer_namorar(v):
		return
	# 6) o ofício
	match oficio:
		"fazendeiro":
			_tarefa_do_fazendeiro(v, centro)
		"construtor":
			_tarefa_do_construtor(v, centro)
		"protetor":
			if tarefa != Tarefa.RONDAR or _chegou(0.8):
				_mudar(Tarefa.RONDAR, vilas.ponto_perto(centro, randf_range(8.0, 17.0)))


func _mudar(nova: Tarefa, alvo: Variant) -> void:
	if nova != tarefa:
		_trabalho = 0.0
	tarefa = nova
	_alvo = alvo


func _ponto_do_alvo() -> Vector3:
	if _alvo is Vector3:
		return _alvo
	if _alvo is Node3D and is_instance_valid(_alvo):
		return (_alvo as Node3D).global_position
	return global_position


func _chegou(perto: float) -> bool:
	return distancia_ate(_ponto_do_alvo()) < perto


## Monstro (ou o jogador, se a vila está com raiva dele) perto de mim ou da vila.
func _monstro_perto(centro: Vector3) -> Node3D:
	var ve: float = VE_MONSTRO[oficio]
	var melhor: Node3D = null
	var perto := INF
	for ser in fauna.seres:
		if not is_instance_valid(ser) or not ser.vivo or not ser.agressivo:
			continue
		var d := distancia_ate(ser.global_position)
		var na_vila := ser.global_position.distance_to(centro) < 20.0
		if (d < ve or (na_vila and oficio == "protetor")) and d < perto:
			perto = d
			melhor = ser
	var j := fauna.jogador
	if vilas.com_raiva(chave_da_vila) and j.vivo:
		var d := distancia_ate(j.global_position)
		if d < 18.0 and d < perto:
			melhor = j
	return melhor


func _quer_namorar(v: Dictionary) -> bool:
	if sexo != "femea" or gravida_ate > 0.0 or _dia() < pronta_em or fome < BEM_ALIMENTADO:
		return false
	if vilas.populacao(chave_da_vila) >= POPULACAO_MAXIMA:
		return false
	if _par == null or not is_instance_valid(_par) or not _par.vivo:
		_par = null
		var perto := 30.0
		for s in fauna.seres:
			var c := s as Coelhano
			if c != null and c.vivo and c.chave_da_vila == chave_da_vila and c.sexo == "macho" and not c.filhote() and c.fome > BEM_ALIMENTADO:
				var d := distancia_ate(c.global_position)
				if d < perto:
					perto = d
					_par = c
	if _par == null:
		return false
	_mudar(Tarefa.NAMORAR, _par)
	# ele vem também
	_par._mudar(Tarefa.SEGUIR, self)
	_par._pensar = 3.0
	return true


# --- ofícios ---------------------------------------------------------------------

func _tarefa_do_fazendeiro(v: Dictionary, centro: Vector3) -> void:
	# comida demais na bolsa: leva para a praça
	if _contar_comida() >= 4:
		_mudar(Tarefa.LEVAR_COMIDA, vilas.ponto_perto(centro, 1.5))
		return
	# planta madura: colhe
	var madura := vilas.planta_madura(v, global_position)
	if madura != null:
		_mudar(Tarefa.COLHER, madura)
		return
	# o que caiu da colheita perto: pega
	var item := _item_perto(8.0)
	if item != null:
		_mudar(Tarefa.PEGAR, item)
		return
	# roça vazia e semente na bolsa: planta
	if _tem_semente():
		var vazio: Variant = vilas.canteiro_vazio(v)
		if vazio != null:
			_mudar(Tarefa.PLANTAR, vazio)
			return
	if tarefa != Tarefa.ANDAR or _chegou(0.8):
		_mudar(Tarefa.ANDAR, vilas.ponto_perto(vilas.centro_da_roca(v), 4.0))


func _tarefa_do_construtor(v: Dictionary, centro: Vector3) -> void:
	var obra: Dictionary = vilas.obra(chave_da_vila)
	if obra.is_empty():
		if tarefa != Tarefa.ANDAR or _chegou(0.8):
			_mudar(Tarefa.ANDAR, vilas.ponto_perto(centro, 8.0))
		return
	# madeira na bolsa: leva para a obra
	if int(bolsa.get("madeira", 0)) > 0 or int(obra["madeira"]) > 0:
		if int(bolsa.get("madeira", 0)) > 0:
			_mudar(Tarefa.CONSTRUIR, obra["onde"])
			return
		if int(obra["madeira"]) > 0:
			_mudar(Tarefa.CONSTRUIR, obra["onde"])
			return
	# sem madeira: corta uma árvore perto
	if tarefa == Tarefa.CORTAR and _alvo is String:
		return
	var arvore := vilas.arvore_perto(centro, global_position)
	if not arvore.is_empty():
		_mudar(Tarefa.CORTAR, arvore["chave"])
		set_meta("arvore", arvore)
	else:
		_mudar(Tarefa.ANDAR, vilas.ponto_perto(centro, 10.0))


# --- fazer a tarefa --------------------------------------------------------------

func _fazer_tarefa(delta: float) -> void:
	if _atacando:
		return
	match tarefa:
		Tarefa.NADA:
			visual.tocar("parado")
			cair(delta)
		Tarefa.ANDAR, Tarefa.RONDAR, Tarefa.DORMIR:
			if _chegou(0.7):
				visual.tocar("parado")
				cair(delta)
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE * (0.8 if tarefa == Tarefa.RONDAR else 1.0), delta)
		Tarefa.SEGUIR:
			if not (_alvo is Node3D) or not is_instance_valid(_alvo):
				tarefa = Tarefa.NADA
				return
			if _chegou(1.6):
				visual.tocar("parado")
				cair(delta)
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE * 1.1, delta)
		Tarefa.FUGIR:
			if not (_alvo is Node3D) or not is_instance_valid(_alvo):
				tarefa = Tarefa.NADA
				return
			var longe := global_position + (global_position - (_alvo as Node3D).global_position).normalized() * 5.0
			_andar(longe, CORRENDO, delta)
		Tarefa.LUTAR:
			_lutar(delta)
		Tarefa.COMER:
			_trabalho += delta
			visual.tocar("parado")
			cair(delta)
			if _trabalho > 1.5:
				var id: String = _alvo
				if int(bolsa.get(id, 0)) > 0:
					_tirar_da_bolsa(id, 1)
					fome = minf(fome + maxf(Jogador.sacia(id), 20.0) * 1.2, 100.0)
					vida = minf(vida + float(Itens.dados(id).get("cura", 0.0)), vida_max)
					Sons.tocar("comer", global_position + cima(), -8.0)
				tarefa = Tarefa.NADA
		Tarefa.PEGAR:
			if not (_alvo is ItemNoChao) or not is_instance_valid(_alvo):
				tarefa = Tarefa.NADA
				return
			if _chegou(1.1):
				var item := _alvo as ItemNoChao
				_por_na_bolsa(item.id, item.quantidade)
				item.queue_free()
				tarefa = Tarefa.NADA
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE, delta)
		Tarefa.LEVAR_COMIDA:
			if _chegou(1.2):
				for id: String in bolsa.keys():
					if id in COMIDAS and int(bolsa[id]) > 1:
						var q := int(bolsa[id]) - 1
						_tirar_da_bolsa(id, q)
						fauna.soltar_item(id, global_position + cima() * 0.8 + frente * 0.5, q)
				tarefa = Tarefa.NADA
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE, delta)
		Tarefa.COLHER:
			if not (_alvo is Construcao) or not is_instance_valid(_alvo):
				tarefa = Tarefa.NADA
				return
			if _chegou(1.3):
				_trabalho += delta
				visual.tocar("atacar")
				cair(delta)
				if _trabalho > 1.2:
					(_alvo as Construcao).receber_golpe(999.0)
					tarefa = Tarefa.NADA
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE, delta)
		Tarefa.PLANTAR:
			if not (_alvo is Vector3):
				tarefa = Tarefa.NADA
				return
			if _chegou(1.3):
				_trabalho += delta
				visual.tocar("parado")
				cair(delta)
				if _trabalho > 1.0:
					var semente := "semente_milho" if int(bolsa.get("semente_milho", 0)) > 0 else "semente_trigo"
					if vilas.plantar(_alvo, semente):
						_tirar_da_bolsa(semente, 1)
					tarefa = Tarefa.NADA
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE, delta)
		Tarefa.CORTAR:
			var arvore: Dictionary = get_meta("arvore", {})
			if arvore.is_empty() or vilas.planeta.tirados.has(String(arvore["chave"])):
				tarefa = Tarefa.NADA
				return
			var base: Vector3 = arvore["base"]
			if distancia_ate(base) < float(arvore["raio"]) + 1.2:
				_trabalho += delta
				virar_para_direcao(base - global_position, delta)
				visual.tocar("atacar")
				cair(delta)
				if fmod(_trabalho, 0.75) < delta:
					Sons.tocar("machado", base + cima() * 1.0, -6.0, 0.15)
				if _trabalho > 6.0:
					vilas.cortar_arvore(String(arvore["chave"]), base)
					_por_na_bolsa("madeira", 4)
					tarefa = Tarefa.NADA
			else:
				_andar(base, VELOCIDADE, delta)
		Tarefa.CONSTRUIR:
			if _chegou(2.5):
				var obra: Dictionary = vilas.obra(chave_da_vila)
				if obra.is_empty():
					tarefa = Tarefa.NADA
					return
				# entrega a madeira e põe uma peça a cada pouco
				if int(bolsa.get("madeira", 0)) > 0:
					obra["madeira"] = int(obra["madeira"]) + int(bolsa["madeira"])
					bolsa.erase("madeira")
				_trabalho += delta
				visual.tocar("atacar")
				cair(delta)
				if _trabalho > 1.4:
					_trabalho = 0.0
					if not vilas.por_peca(chave_da_vila):
						tarefa = Tarefa.NADA
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE, delta)
		Tarefa.NAMORAR:
			if not (_alvo is Coelhano) or not is_instance_valid(_alvo) or not (_alvo as Coelhano).vivo:
				tarefa = Tarefa.NADA
				return
			if _chegou(1.4):
				_trabalho += delta
				visual.tocar("parado")
				cair(delta)
				if _trabalho > 2.5:
					Coracoes.soltar(self, altura_do_corpo + 0.2)
					Coracoes.soltar(_alvo as Node3D, (_alvo as Ser).altura_do_corpo + 0.2)
					gravida_ate = _dia() + GESTACAO
					(_alvo as Coelhano).fome -= 10.0
					tarefa = Tarefa.NADA
					_par = null
			else:
				_andar(_ponto_do_alvo(), VELOCIDADE, delta)


func _andar(ponto: Vector3, velocidade: float, delta: float) -> void:
	if forcar_passagem_vila(ponto):
		pass
	visual.tocar("andar")
	andar_para(ponto, velocidade, delta)


## Porta fechada da vila no caminho: abre (e deixa aberta).
func forcar_passagem_vila(ponto: Vector3) -> bool:
	for no: Node in get_tree().get_nodes_in_group("construcao"):
		var c := no as Construcao
		if c == null or c.aberta or not Construcao.TIPOS.get(c.tipo, {}).get("porta", false):
			continue
		if c.global_position.distance_to(global_position) < 1.8:
			c.abrir_ou_fechar(global_position)
			return true
	return false


func _lutar(delta: float) -> void:
	if not (_alvo is Node3D) or not is_instance_valid(_alvo):
		tarefa = Tarefa.NADA
		return
	var alvo := _alvo as Node3D
	if (alvo is Ser and not (alvo as Ser).vivo) or (alvo is Jogador and not (alvo as Jogador).vivo):
		tarefa = Tarefa.NADA
		return
	var alcance: float = ALCANCE_DO_GOLPE[oficio]
	if distancia_ate(alvo.global_position) <= alcance - 0.3:
		virar_para_direcao(alvo.global_position - global_position, delta)
		cair(delta)
		if _descanso <= 0.0:
			_atacando = true
			_bateu = false
			visual.tocar("atacar", true)
		else:
			visual.tocar("parado")
	else:
		_andar(alvo.global_position, CORRENDO, delta)


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "atacar" and _atacando:
		_atacando = false
		_descanso = DESCANSO
		if _alvo is Node3D and is_instance_valid(_alvo):
			var alvo := _alvo as Node3D
			if distancia_ate(alvo.global_position) <= float(ALCANCE_DO_GOLPE[oficio]) + 0.3:
				if alvo is Jogador:
					(alvo as Jogador).receber_dano(dano_de(ATAQUE[oficio]), global_position)
				elif alvo is Ser:
					(alvo as Ser).receber_golpe(dano_de(ATAQUE[oficio]), global_position)


func receber_golpe(dano: float, de_onde: Vector3) -> void:
	var do_jogador := Ser.golpe_do_jogador
	super(dano, de_onde)
	if do_jogador and vilas != null:
		vilas.irritar(chave_da_vila)


func _ao_levar_golpe(de_onde: Vector3) -> void:
	visual.tocar("dano", true)
	_pensar = 0.0


func _ao_morrer(_de_onde: Vector3) -> void:
	visual.tocar("morrer", true)
	for id: String in bolsa:
		if int(bolsa[id]) > 0:
			fauna.soltar_item(id, global_position + cima() * 0.6, int(bolsa[id]))
	bolsa.clear()
	if vilas != null:
		vilas.morreu(self)
	_sumir(4.0)


# --- a bolsa -----------------------------------------------------------------------

func _por_na_bolsa(id: String, q: int) -> void:
	bolsa[id] = int(bolsa.get(id, 0)) + q


func _tirar_da_bolsa(id: String, q: int) -> void:
	bolsa[id] = int(bolsa.get(id, 0)) - q
	if int(bolsa[id]) <= 0:
		bolsa.erase(id)


func _comida_na_bolsa() -> String:
	for id: String in COMIDAS:
		if int(bolsa.get(id, 0)) > 0 and Jogador.sacia(id) > 0.0:
			return id
	return ""


func _contar_comida() -> int:
	var n := 0
	for id: String in bolsa:
		if id in COMIDAS:
			n += int(bolsa[id])
	return n


func _tem_semente() -> bool:
	return int(bolsa.get("semente_milho", 0)) > 0 or int(bolsa.get("semente_trigo", 0)) > 0


func _comida_no_chao(centro: Vector3) -> ItemNoChao:
	var melhor: ItemNoChao = null
	var perto := 25.0
	for no: Node in fauna.itens_no_chao():
		var item := no as ItemNoChao
		if item == null or not item.id in COMIDAS or Jogador.sacia(item.id) <= 0.0:
			continue
		if item.global_position.distance_to(centro) > 25.0:
			continue
		var d := distancia_ate(item.global_position)
		if d < perto:
			perto = d
			melhor = item
	return melhor


func _item_perto(raio: float) -> ItemNoChao:
	for no: Node in fauna.itens_no_chao():
		var item := no as ItemNoChao
		if item != null and (item.id in COMIDAS or item.id.begins_with("semente")) and distancia_ate(item.global_position) < raio:
			return item
	return null


# --- guardar ----------------------------------------------------------------------

func para_guardar() -> Dictionary:
	var d := super()
	d["coelhano"] = {"sexo": sexo, "oficio": oficio, "nascimento": nascimento, "fome": fome, "bolsa": bolsa.duplicate(),
		"casa": casa, "gravida_ate": gravida_ate, "pronta_em": pronta_em}
	return d


func restaurar_coelhano(c: Dictionary) -> void:
	fome = float(c.get("fome", fome))
	bolsa = (c.get("bolsa", {}) as Dictionary).duplicate()
	casa = int(c.get("casa", 0))
	gravida_ate = float(c.get("gravida_ate", -1.0))
	pronta_em = float(c.get("pronta_em", 0.0))


## Para o catálogo.
static func ficha() -> Dictionary:
	return {
		"nome": "Coelhano", "tipo": "povo", "imagem": "docs/imagens/coelhano.png",
		"comportamento": "Povo meio coelho, meio gente, das vilas da mata. Fazendeiro (planta e colhe em volta do laguinho e larga a comida na praça; luta de machado), construtor (corta árvore e levanta casa nova quando nasce alguém; foge da briga) e protetor (ronda de lança). Comem, têm filhote (9 dias; outro 5 dias depois). Neutros: só brigam se alguém da vila apanhar do jogador.",
		"onde": "Nas vilas da floresta (70% das matas têm uma), de 4 a 12 moradores.",
		"dados": [["Vida", VIDA], ["Dano (fazendeiro / protetor)", "%s / %s" % [ATAQUE["fazendeiro"], ATAQUE["protetor"]]], ["Velocidade", "%s m/s" % VELOCIDADE],
			["Gestação", "%d dias" % int(GESTACAO)], ["Entre filhotes", "%d dias" % int(ENTRE_FILHOTES)]],
		"deixa": "O que tiver na bolsa",
	}
