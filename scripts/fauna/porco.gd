class_name Porco
extends Ser
## Porco: passeia à toa, sente fome e come capim e flores do chão. Sem comida
## por perto, sai procurando. Com fome demais, perde vida. Levando golpe, grita
## e foge correndo para o lado contrário de quem bateu. Ao morrer, deixa de 2
## a 5 linguiças.

## Arte do PixelLab (ver ferramentas/tratar_pixellab.py), cada animação nas
## cinco vistas; o lado esquerdo é o direito espelhado.
const APARENCIA := {
	"pasta": "res://arte/seres/porco/",
	"pixels_por_metro": 70.0 / 0.95,  # o porco de lado tem 70 px de altura = 0,95 m
	"animacoes": {
		"parado": {"vistas": {"lado": "parado_lado", "frente": "parado_frente", "tres_quartos_frente": "parado_tres_quartos_frente", "tres_quartos_costas": "parado_tres_quartos_costas", "costas": "parado_costas"}, "quadro": 0},
		"andar": {"vistas": {"lado": "andar_lado", "frente": "andar_frente", "tres_quartos_frente": "andar_tres_quartos_frente", "tres_quartos_costas": "andar_tres_quartos_costas", "costas": "andar_costas"}, "fps": 9.0},
		"correr": {"vistas": {"lado": "correr_lado", "frente": "correr_frente", "tres_quartos_frente": "correr_tres_quartos_frente", "tres_quartos_costas": "correr_tres_quartos_costas", "costas": "correr_costas"}, "fps": 16.0},
		"comer": {"vistas": {"lado": "comer_lado", "frente": "comer_frente", "tres_quartos_frente": "comer_tres_quartos_frente", "tres_quartos_costas": "comer_tres_quartos_costas", "costas": "comer_costas"}, "fps": 6.0, "repete": false},
		"dano": {"vistas": {"lado": "dano_lado", "frente": "dano_frente", "tres_quartos_frente": "dano_tres_quartos_frente", "tres_quartos_costas": "dano_tres_quartos_costas", "costas": "dano_costas"}, "fps": 14.0, "repete": false},
		"morto": {"vistas": {"lado": "parado_lado", "frente": "parado_frente", "tres_quartos_frente": "parado_tres_quartos_frente", "tres_quartos_costas": "parado_tres_quartos_costas", "costas": "parado_costas"}, "quadro": 0},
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

enum Estado { PARADO, PASSEANDO, INDO_COMER, COMENDO, PROCURANDO, DOR, FUGINDO, MORTO }

var estado := Estado.PARADO
var fome := 0.0
var alvo := Vector3.ZERO
var comida := ""  ## chave da planta que está indo comer (reservada)
var de_quem_foge := Vector3.ZERO

var _espera := 0.0
var _tempo_com_fome := 0.0
var _faro := 0.0


func _ready() -> void:
	super()
	vida = VIDA
	vida_max = VIDA
	raio_do_corpo = 0.55
	giro_maximo = 3.0
	fome = randf_range(0.0, 45.0)
	visual = VisualDoSer.new()
	visual.name = "Visual"
	add_child(visual)
	visual.preparar(self, APARENCIA)
	visual.tocar("parado")
	visual.terminou.connect(_ao_terminar_animacao)
	_espera = randf_range(1.0, 5.0)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	_sentir_fome(delta)
	if not vivo:
		return
	match estado:
		Estado.PARADO:
			visual.tocar("parado")
			_espera -= delta
			if fome >= FOME_PARA_COMER:
				_procurar_comida()
			elif _espera <= 0.0:
				alvo = ponto_ao_redor(randf() * TAU, randf_range(5.0, 14.0))
				_espera = 20.0
				estado = Estado.PASSEANDO
		Estado.PASSEANDO:
			visual.tocar("andar")
			_espera -= delta
			if not andar_para(alvo, VEL_ANDAR, delta) or distancia_ate(alvo) < 0.6 or _espera <= 0.0:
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
			elif not andar_para(alvo, VEL_ANDAR * 1.3, delta):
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
			if not andar_para(alvo, VEL_ANDAR * 1.3, delta) or distancia_ate(alvo) < 1.0:
				alvo = ponto_ao_redor(randf() * TAU, randf_range(15.0, 25.0))
		Estado.DOR:
			pass  # espera a animação terminar
		Estado.FUGINDO:
			visual.tocar("correr")
			_espera -= delta
			var longe := global_position - de_quem_foge
			if _espera <= 0.0:
				_parar()
			elif not andar_na_direcao(longe, VEL_CORRER, delta):
				# deu na água: corre de lado
				andar_na_direcao(longe.cross(cima()), VEL_CORRER, delta)


## Procura a planta comestível mais perto. Devolve true se achou.
func _procurar_comida() -> bool:
	_largar_comida()
	var achou := planeta.comida_mais_perto(global_position, ALCANCE_DO_FARO)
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
	de_quem_foge = de_onde
	estado = Estado.DOR
	visual.tocar("dano", true)


func _ao_morrer(_de_onde: Vector3) -> void:
	_largar_comida()
	estado = Estado.MORTO
	visual.tocar("morto")
	var tombo := create_tween()
	tombo.tween_property(visual, "giro", PI / 2.0 * (1.0 if randf() < 0.5 else -1.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in randi_range(LINGUICAS.x, LINGUICAS.y):
		fauna.soltar_item("linguica", global_position + cima() * 0.4)
	_sumir(2.0)
