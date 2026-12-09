class_name JavaliMacho
extends Porco
## Javali macho: maior, mais escuro, com crista de cerdas e presas grandes.
## Vive como a fêmea (come, passeia, namora), mas não foge: levando golpe,
## corre atrás de quem bateu e ataca com as presas até cansar ou perder de
## vista. É territorial: macho adulto que chega perto de outro briga com ele
## até um morrer.

const APARENCIA_MACHO := {
	"modelo": "res://modelos/seres/javali.glb",
	"poses": "porco",
	"animacoes": Porco.APARENCIA["animacoes"],
}
const VIDA_MACHO := 40.0
const VEL_ANDAR_MACHO := 1.3
const VEL_ATAQUE := 5.0  ## correndo para atacar
const DANO := 7.0
const ALCANCE := 1.9  ## começa a investida a esta distância (do meio do corpo, que é comprido)
const ALCANCE_DO_GOLPE := 2.5  ## a presa acerta se o alvo ainda estiver a esta distância
const QUADRO_DO_GOLPE := 4
const DESCANSO := 1.1  ## segundos entre uma investida e outra
const DESISTE_LONGE := 60.0  ## para de perseguir (quem não é outro macho) além disso
const DESISTE_TEMPO := 25.0  ## ou depois desse tempo sem acertar
const TERRITORIO := 12.0  ## outro macho mais perto que isso: briga
const LINGUICAS_MACHO := Vector2i(1, 4)
const PRESAS := Vector2i(1, 2)

var inimigo: Node3D  ## quem ele está atacando (jogador, outro bicho)
var alcance := ALCANCE
var alcance_do_golpe := ALCANCE_DO_GOLPE
var dano := DANO
var _descanso := 0.0
var _bateu := false
var _sem_acertar := 0.0
var _vigia := 0.0


func _preparar_especie() -> void:
	vida = VIDA_MACHO
	vida_max = VIDA_MACHO
	vel_andar = VEL_ANDAR_MACHO
	vel_correr = VEL_ATAQUE
	linguicas = LINGUICAS_MACHO
	raio_do_corpo = 0.62
	altura_do_corpo = 1.1
	_vigia = randf_range(1.0, 3.0)


func _aparencia() -> Dictionary:
	return APARENCIA_MACHO


func eh_femea() -> bool:
	return false


func eh_macho() -> bool:
	return true


func _physics_process(delta: float) -> void:
	if vivo:
		_descanso = maxf(_descanso - delta, 0.0)
		_vigia -= delta
		if _vigia <= 0.0:
			_vigia = 1.0
			_vigiar_territorio()
	super(delta)


## Outro macho adulto perto: os dois brigam (até a morte).
func _vigiar_territorio() -> void:
	if estado in [Estado.PERSEGUINDO, Estado.ATACANDO, Estado.DOR] or not vivo:
		return
	for ser in fauna.seres:
		if ser != self and ser is JavaliMacho and (ser as JavaliMacho).grupo() == grupo() and ser.vivo and ser.global_position.distance_to(global_position) < TERRITORIO:
			atacar(ser)
			(ser as JavaliMacho).atacar(self)
			return


func atacar(quem: Node3D) -> void:
	_largar_comida()
	if par != null and is_instance_valid(par):
		par.par = null
		par._parar()
	par = null
	inimigo = quem
	_sem_acertar = 0.0
	if estado != Estado.ATACANDO:
		estado = Estado.PERSEGUINDO


func _inimigo_valido() -> bool:
	if inimigo == null or not is_instance_valid(inimigo):
		return false
	if inimigo is Jogador:
		return (inimigo as Jogador).vivo
	if inimigo is Ser:
		return (inimigo as Ser).vivo
	return false


func _outro_estado(delta: float) -> void:
	match estado:
		Estado.PERSEGUINDO:
			_sem_acertar += delta
			var rival := inimigo is JavaliMacho and (inimigo as JavaliMacho).grupo() == grupo()
			if not _inimigo_valido() or (not rival and (distancia_ate(inimigo.global_position) > DESISTE_LONGE or _sem_acertar > DESISTE_TEMPO)):
				inimigo = null
				_parar()
				return
			var d := distancia_ate(inimigo.global_position)
			if d <= alcance:
				virar_para_direcao(inimigo.global_position - global_position, delta)
				if _descanso <= 0.0:
					estado = Estado.ATACANDO
					_bateu = false
					visual.tocar("atacar", true)
					som("ataque", 0.0)
				else:
					visual.tocar("parado")
			else:
				visual.tocar("correr")
				andar_para(inimigo.global_position, vel_correr, delta)
		Estado.ATACANDO:
			if _inimigo_valido():
				virar_para_direcao(inimigo.global_position - global_position, delta)
			if not _bateu and visual.quadro_atual() >= QUADRO_DO_GOLPE:
				_bateu = true
				if _inimigo_valido() and distancia_ate(inimigo.global_position) <= alcance_do_golpe:
					_sem_acertar = 0.0
					if inimigo is Jogador:
						(inimigo as Jogador).receber_dano(dano_de(dano), global_position)
					else:
						(inimigo as Ser).receber_golpe(dano_de(dano), global_position)


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "atacar" and estado == Estado.ATACANDO:
		_descanso = DESCANSO
		estado = Estado.PERSEGUINDO
	elif nome == "dano" and estado == Estado.DOR:
		estado = Estado.PERSEGUINDO if _inimigo_valido() else Estado.PARADO
	else:
		super(nome)


## Levando golpe: não foge; vira para quem bateu e ataca.
func _ao_levar_golpe(de_onde: Vector3) -> void:
	if de_onde.distance_to(global_position) < 0.01:
		return  # dor da fome
	var quem := _quem_bateu(de_onde)
	if quem != null and not (inimigo is JavaliMacho and (inimigo as JavaliMacho).grupo() == grupo() and _inimigo_valido()):
		atacar(quem)
	if estado != Estado.ATACANDO:
		estado = Estado.DOR
		visual.tocar("dano", true)


## Quem estava no lugar de onde veio o golpe: o jogador ou o bicho mais perto.
func _quem_bateu(de_onde: Vector3) -> Node3D:
	var melhor: Node3D
	var perto := 3.0
	if fauna.jogador != null and fauna.jogador.global_position.distance_to(de_onde) < perto:
		melhor = fauna.jogador
		perto = fauna.jogador.global_position.distance_to(de_onde)
	for ser in fauna.seres:
		if ser != self and ser.vivo and ser.global_position.distance_to(de_onde) < perto:
			melhor = ser
			perto = ser.global_position.distance_to(de_onde)
	return melhor


func _soltar_mais() -> void:
	inimigo = null
	if grupo() == "javali":
		for i in randi_range(PRESAS.x, PRESAS.y):
			fauna.soltar_item("presa", global_position + cima() * 0.4)


static func ficha() -> Dictionary:
	return {
		"nome": "Javali macho", "tipo": "manso (revida)", "imagem": "docs/imagens/javali.png",
		"comportamento": "Vive como a fêmea: passeia, come e namora. Não foge: atacado, corre atrás de quem bateu e ataca com as presas. Territorial: dois machos adultos perto um do outro brigam até um morrer.",
		"onde": "Nos campos, florestas e savanas, onde tem luz, com 2 a 3 fêmeas.",
		"dados": [["Vida", VIDA_MACHO], ["Dano", DANO], ["Velocidade andando", "%s m/s" % VEL_ANDAR_MACHO], ["Velocidade correndo para atacar", "%s m/s" % VEL_ATAQUE],
			["Enxerga comida a", "%s m" % Porco.ALCANCE_DO_FARO], ["Território", "%s m" % TERRITORIO]],
		"deixa": "Linguiça (%d a %d), presa (%d a %d)" % [LINGUICAS_MACHO.x, LINGUICAS_MACHO.y, PRESAS.x, PRESAS.y],
	}


func sons() -> Dictionary:
	return {"voz": "javali_bufo", "voz_a_cada": Vector2(4.0, 11.0), "dor": "javali_dor", "ataque": "javali_investida"}
