class_name Porco
extends Ser
## Javali fêmea (o "porco"; o macho é JavaliMacho e o filhote, Leitao, e os
## dois herdam daqui). É também a base dos outros bichos mansos que vivem em
## bando e se reproduzem do mesmo jeito: Vaca/Boi/Bezerro e Galinha/Galo/
## Pintinho. Cada um diz o seu grupo(): só namora e briga dentro dele. Passeia à toa, sente fome e come capim e flores do
## chão. Sem comida por perto, sai procurando. Com fome demais, perde vida.
## Levando golpe, grita e foge correndo para o lado contrário de quem bateu.
##
## Reprodução: fêmea adulta bem (vida cheia) e cheia (pouca fome) procura um
## macho também bem e cheio por perto; os dois vão um até o outro, ficam
## juntos soltando corações e ela fica prenhe. Depois de 2 a 3 dias nasce um
## leitão, que anda perto da mãe e em 7 dias vira macho ou fêmea (metade de
## chance cada).
##
## Os tempos são em dias do jogo (Ceu.DURACAO_DO_DIA) e só correm com o bicho
## perto do jogador (longe, ele fica guardado: ver Fauna).

## Modelo low poly (ferramentas/lowpoly/seres_sombrios.py); as animações são
## feitas por código em Poses.porco.
const APARENCIA := {
	"modelo": "res://modelos/seres/porco.glb",
	"poses": "porco",
	"animacoes": {
		"parado": {"fps": 1.0},
		"andar": {"fps": 9.0},
		"correr": {"fps": 16.0},
		"comer": {"fps": 6.0, "quadros": 9, "repete": false},
		"dano": {"fps": 14.0, "quadros": 6, "repete": false},
		"atacar": {"fps": 14.0, "quadros": 9, "repete": false},
		"morto": {"fps": 1.0},
	},
}

const VIDA := 25.0
const VEL_ANDAR := 1.1
const VEL_CORRER := 5.0
const FOME_POR_SEGUNDO := 100.0 / 480.0  ## de saciado a faminto em 8 minutos
const FOME_PARA_COMER := 55.0
const FOME_SACIADO := 15.0
const FOME_POR_PLANTA := 35.0
const DANO_DA_FOME := 1.0  ## vida perdida a cada SEGUNDOS_DA_FOME com a fome no máximo
const SEGUNDOS_DA_FOME := 4.0
const ALCANCE_DO_FARO := 40.0  ## até onde enxerga comida
const TEMPO_DE_FUGA := 7.0
const LINGUICAS := Vector2i(2, 5)

## Reprodução
const CHEIO := 30.0  ## fome abaixo disso: está cheio
const PERTO_DO_PAR := 20.0  ## até onde procura o par
const GESTACAO := Vector2(2.0, 3.0)  ## dias até nascer o leitão
const DESCANSO_DO_PARTO := 1.0  ## dias depois do parto até poder de novo
const DESCANSO_DO_MACHO := 0.5  ## dias do macho entre um namoro e outro
const NAMORO := 3.5  ## segundos juntos soltando corações
const CRESCER := 7.0  ## dias para o leitão virar adulto
const RECUPERA := 0.1  ## vida por segundo que volta quando está cheio

enum Estado { PARADO, PASSEANDO, INDO_COMER, COMENDO, PROCURANDO, DOR, FUGINDO, MORTO, NAMORANDO, ATACANDO, PERSEGUINDO, INDO_AO_NINHO, CHOCANDO }

var estado := Estado.PARADO
var fome := 0.0
var alvo := Vector3.ZERO
var comida := ""  ## chave da planta que está indo comer (reservada)
var de_quem_foge := Vector3.ZERO
var prenhe := -1.0  ## segundos até o parto (-1: não está prenhe)
var descanso_do_namoro := 0.0  ## segundos até poder namorar de novo
var par: Porco  ## com quem está namorando

## Os números da espécie (o macho e o leitão trocam no _ready deles)
var vel_andar := VEL_ANDAR
var vel_correr := VEL_CORRER
var faro := ALCANCE_DO_FARO
var linguicas := LINGUICAS
var carne := "linguica"  ## o item que cai quando morre

var _espera := 0.0
var _tempo_com_fome := 0.0
var _faro := 0.0
var _namoro := 0.0
var _procura_par := 0.0


func _ready() -> void:
	super()
	vida = VIDA
	vida_max = VIDA
	raio_do_corpo = 0.55
	altura_do_corpo = 0.95
	giro_maximo = 3.0
	fome = randf_range(0.0, 45.0)
	_preparar_especie()
	visual = CorpoDoSer.new()
	visual.name = "Visual"
	add_child(visual)
	visual.preparar(self, _aparencia())
	visual.tocar("parado")
	visual.terminou.connect(_ao_terminar_animacao)
	_espera = randf_range(1.0, 5.0)
	_procura_par = randf_range(2.0, 6.0)


## Para o macho e o leitão: os números deles.
func _preparar_especie() -> void:
	pass


func _aparencia() -> Dictionary:
	return APARENCIA


## É fêmea adulta? (o macho e o leitão dizem que não)
func eh_femea() -> bool:
	return true


func eh_macho() -> bool:
	return false


## A que grupo de bichos pertence (só namora e briga dentro dele).
func grupo() -> String:
	return "javali"


## O filhote que nasce da fêmea deste grupo.
func _classe_do_filhote() -> GDScript:
	return Leitao


## Bem e cheio, adulto e sem descanso de namoro: pode namorar.
func pode_namorar() -> bool:
	return vivo and prenhe < 0.0 and descanso_do_namoro <= 0.0 and fome < CHEIO and vida >= vida_max * 0.9 \
		and estado in [Estado.PARADO, Estado.PASSEANDO, Estado.PROCURANDO]


static func dia() -> float:
	return Ceu.DURACAO_DO_DIA


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	_sentir_fome(delta)
	if not vivo:
		return
	descanso_do_namoro = maxf(descanso_do_namoro - delta, 0.0)
	_tempo_de_vida(delta)
	if not vivo or is_queued_for_deletion():
		return
	match estado:
		Estado.PARADO:
			visual.tocar("parado")
			_espera -= delta
			if fome >= FOME_PARA_COMER:
				_procurar_comida()
			elif _espera <= 0.0:
				alvo = _para_onde_passear()
				_espera = 20.0
				estado = Estado.PASSEANDO
		Estado.PASSEANDO:
			visual.tocar("andar")
			_espera -= delta
			if not andar_para(alvo, vel_andar, delta) or distancia_ate(alvo) < 0.6 or _espera <= 0.0:
				_parar()
			elif fome >= FOME_PARA_COMER:
				_procurar_comida()
		Estado.INDO_COMER:
			visual.tocar("andar")
			if not planeta.comida_existe(comida):
				_procurar_comida()  # outro bicho comeu antes
			elif distancia_ate(alvo) < 0.75:
				virar_para_direcao(alvo - global_position, delta)
				planeta.comer(comida)
				estado = Estado.COMENDO
				visual.tocar("comer", true)
			elif not andar_para(alvo, vel_andar * 1.3, delta):
				_largar_comida()
				_parar()
		Estado.COMENDO:
			pass  # espera a animação terminar
		Estado.PROCURANDO:
			visual.tocar("andar")
			_faro -= delta
			if _faro <= 0.0:
				_faro = 3.0
				if _procurar_comida():
					return
			if not andar_para(alvo, vel_andar * 1.3, delta) or distancia_ate(alvo) < 1.0:
				alvo = ponto_ao_redor(randf() * TAU, randf_range(15.0, 25.0))
		Estado.DOR:
			pass  # espera a animação terminar
		Estado.FUGINDO:
			visual.tocar("correr")
			_espera -= delta
			var longe := global_position - de_quem_foge
			if _espera <= 0.0:
				_parar()
			elif not andar_na_direcao(longe, vel_correr, delta):
				# deu na água: corre de lado
				andar_na_direcao(longe.cross(cima()), vel_correr, delta)
		Estado.NAMORANDO:
			_namorar(delta)
		_:
			_outro_estado(delta)
	# a fêmea bem e cheia procura um macho
	if eh_femea() and estado != Estado.NAMORANDO:
		_procura_par -= delta
		if _procura_par <= 0.0:
			_procura_par = 3.0
			if pode_namorar():
				_procurar_par()


## Para o macho: os estados de briga.
func _outro_estado(_delta: float) -> void:
	pass


## Para onde passear (o leitão fica perto da mãe).
func _para_onde_passear() -> Vector3:
	return ponto_ao_redor(randf() * TAU, randf_range(5.0, 14.0))


# --- reprodução ----------------------------------------------------------------

func _procurar_par() -> void:
	var melhor: Porco
	var perto := PERTO_DO_PAR
	for ser in fauna.seres:
		if ser is Porco and ser != self and (ser as Porco).grupo() == grupo() and (ser as Porco).eh_macho() and (ser as Porco).pode_namorar():
			var d := ser.global_position.distance_to(global_position)
			if d < perto:
				perto = d
				melhor = ser
	if melhor != null:
		_comecar_namoro(melhor)
		melhor._comecar_namoro(self)


func _comecar_namoro(o_par: Porco) -> void:
	_largar_comida()
	par = o_par
	estado = Estado.NAMORANDO
	_namoro = 0.0


func _namorar(delta: float) -> void:
	if par == null or not is_instance_valid(par) or not par.vivo or par.estado != Estado.NAMORANDO:
		par = null
		_parar()
		return
	var d := distancia_ate(par.global_position)
	if d > 1.4:
		visual.tocar("andar")
		andar_para(par.global_position, vel_andar * 1.5, delta)
		return
	visual.tocar("parado")
	virar_para_direcao(par.global_position - global_position, delta)
	if _namoro == 0.0 and eh_femea():
		Coracoes.soltar(self, altura_do_corpo + 0.2)
		par._namoro = 0.001
	_namoro += delta
	if _namoro >= NAMORO and eh_femea():
		_ficou_prenhe()
		par.descanso_do_namoro = DESCANSO_DO_MACHO * Porco.dia()
		par.par = null
		par._parar()
		par = null
		_parar()


## Depois do namoro (a galinha troca por botar ovos num ninho).
func _ficou_prenhe() -> void:
	prenhe = randf_range(GESTACAO.x, GESTACAO.y) * Porco.dia()
	descanso_do_namoro = 1.0  # até o fim da gestação ela não procura


## O tempo passando: gestação (fêmea) e crescimento (leitão).
func _tempo_de_vida(delta: float) -> void:
	if prenhe < 0.0:
		return
	prenhe -= delta
	if prenhe <= 0.0:
		prenhe = -1.0
		descanso_do_namoro = DESCANSO_DO_PARTO * Porco.dia()
		var filhote: Leitao = fauna.nascer(_classe_do_filhote(), cima()) as Leitao
		filhote.colocar_em(global_position + Planeta.base_local(cima()).x.rotated(cima(), randf() * TAU) * 0.9)
		filhote.mae = self
		Coracoes.soltar(filhote, 0.8)


# --- comida, dor e morte --------------------------------------------------------

## Procura a planta comestível mais perto. Devolve true se achou.
func _procurar_comida() -> bool:
	_largar_comida()
	var achou := planeta.comida_mais_perto(global_position, faro)
	if achou.is_empty():
		if estado != Estado.PROCURANDO:
			estado = Estado.PROCURANDO
			alvo = ponto_ao_redor(randf() * TAU, randf_range(15.0, 25.0))
			_faro = 3.0
		return false
	comida = achou["chave"]
	alvo = achou["ponto"]
	planeta.reservar(comida, true)
	estado = Estado.INDO_COMER
	return true


func _largar_comida() -> void:
	if not comida.is_empty():
		planeta.reservar(comida, false)
		comida = ""


func _parar() -> void:
	estado = Estado.PARADO
	_espera = randf_range(3.0, 9.0)


func _sentir_fome(delta: float) -> void:
	fome = minf(fome + FOME_POR_SEGUNDO * delta, 100.0)
	# cheio, o corpo se recupera devagar
	if fome < CHEIO and vida < vida_max:
		vida = minf(vida + RECUPERA * delta, vida_max)
	if fome < 100.0:
		_tempo_com_fome = 0.0
		return
	_tempo_com_fome += delta
	if _tempo_com_fome >= SEGUNDOS_DA_FOME:
		_tempo_com_fome = 0.0
		receber_golpe(DANO_DA_FOME, global_position)


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "comer" and estado == Estado.COMENDO:
		comida = ""
		fome = maxf(fome - FOME_POR_PLANTA, 0.0)
		if fome > FOME_SACIADO:
			_procurar_comida()
		else:
			_parar()
	elif nome == "dano" and estado == Estado.DOR:
		estado = Estado.FUGINDO
		_espera = TEMPO_DE_FUGA


func _ao_levar_golpe(de_onde: Vector3) -> void:
	if de_onde.distance_to(global_position) < 0.01:
		return  # dor da fome: não foge de ninguém
	_largar_comida()
	if par != null and is_instance_valid(par):
		par.par = null
	par = null
	de_quem_foge = de_onde
	estado = Estado.DOR
	visual.tocar("dano", true)


func _ao_morrer(_de_onde: Vector3) -> void:
	_largar_comida()
	estado = Estado.MORTO
	visual.tocar("morto")
	var tombo := create_tween()
	tombo.tween_property(visual, "giro", PI / 2.0 * (1.0 if randf() < 0.5 else -1.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in randi_range(linguicas.x, linguicas.y):
		fauna.soltar_item(carne, global_position + cima() * 0.4)
	# os bovinos grandes (vaca e boi) deixam couro
	if grupo() == "bovino" and not self is Bezerro:
		var couros := randi_range(2, 6)
		fauna.soltar_item("couro", global_position + cima() * 0.5, couros)
	_soltar_mais()
	_sumir(2.0)


## Para o macho: o que mais cai (presas).
func _soltar_mais() -> void:
	pass


# --- guardar (longe do jogador e no salvamento) ----------------------------------

func para_guardar() -> Dictionary:
	var d := super()
	d["fome"] = fome
	d["prenhe"] = prenhe
	d["descanso"] = descanso_do_namoro
	return d


func restaurar(d: Dictionary) -> void:
	super(d)
	fome = float(d.get("fome", fome))
	prenhe = float(d.get("prenhe", -1.0))
	descanso_do_namoro = float(d.get("descanso", 0.0))


## Dados para o catálogo (docs/CATALOGO.md), tirados das constantes acima.
static func ficha() -> Dictionary:
	return {
		"nome": "Javali fêmea", "tipo": "manso", "imagem": "docs/imagens/porco.png",
		"comportamento": "Passeia à toa e come capim e flores do chão; com fome demais perde vida. Apanhando, grita e foge correndo. Bem e cheia, procura um macho: os dois ficam juntos soltando corações e em %d a %d dias nasce um leitão." % [GESTACAO.x, GESTACAO.y],
		"onde": "Nos campos, florestas e savanas, onde tem luz, em bandos de um macho e 2 a 3 fêmeas.",
		"dados": [["Vida", VIDA], ["Velocidade andando", "%s m/s" % VEL_ANDAR], ["Velocidade fugindo", "%s m/s" % VEL_CORRER],
			["Enxerga comida a", "%s m" % ALCANCE_DO_FARO], ["Foge por", "%s s" % TEMPO_DE_FUGA], ["Gestação", "%d a %d dias" % [GESTACAO.x, GESTACAO.y]]],
		"deixa": "Linguiça (%d a %d)" % [LINGUICAS.x, LINGUICAS.y],
	}


func sons() -> Dictionary:
	return {"voz": "porco", "voz_a_cada": Vector2(5.0, 14.0), "dor": "porco_dor"}
