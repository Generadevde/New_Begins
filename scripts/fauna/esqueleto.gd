class_name Esqueleto
extends Ser
## Esqueleto: aparece à noite em bandos de 2 a 4. Persegue o jogador quando
## ele chega a menos de 20 m; sem jogador por perto, caça porcos. Bate com a
## espada. Quando o sol nasce, desmorona.

const APARENCIA := {
	"pasta": "res://arte/seres/esqueleto/",
	"pixels_por_metro": 112.0 / 1.75,  # 112 px de altura (ver tratar_seres.py) = 1,75 m
	"animacoes": {
		"parado": {"vistas": {"frente": "parado", "tres_quartos_frente": "parado", "lado": "lado", "tres_quartos_costas": "costas", "costas": "costas"}, "fps": 4.0},
		"andar": {"vistas": {"frente": "andar", "tres_quartos_frente": "andar", "lado": "lado", "tres_quartos_costas": "costas", "costas": "costas"}, "fps": 7.0},
		"atacar": {"vistas": {"frente": "atacar", "tres_quartos_frente": "atacar", "lado": "atacar", "tres_quartos_costas": "atacar_costas", "costas": "atacar_costas"}, "fps": 10.0, "repete": false},
		"dano": {"vistas": {"frente": "dano", "tres_quartos_frente": "dano", "lado": "dano", "tres_quartos_costas": "costas", "costas": "costas"}, "fps": 10.0, "repete": false},
		"morrer": {"vistas": {"frente": "morrer", "tres_quartos_frente": "morrer", "lado": "morrer", "tres_quartos_costas": "morrer", "costas": "morrer"}, "fps": 8.0, "repete": false},
	},
}

const VIDA := 30.0
const ATAQUE := 5.0
const VELOCIDADE := 2.4
const VISAO := 20.0  ## persegue o que estiver a menos disso
const ALCANCE := 1.5  ## começa o golpe a esta distância
const ALCANCE_DO_GOLPE := 2.0  ## o golpe acerta se o alvo ainda estiver a esta distância
const QUADRO_DO_GOLPE := 5  ## quadro da animação de ataque em que a espada pega
const DESCANSO := 0.7  ## segundos entre um golpe e outro

enum Estado { VAGANDO, PERSEGUINDO, ATACANDO, DOR, MORRENDO }

var estado := Estado.VAGANDO
var alvo: Node3D  ## o jogador ou um porco
var _destino := Vector3.ZERO
var _espera := 0.0
var _olhar := 0.0
var _bateu := false
var _descanso := 0.0


func _ready() -> void:
	super()
	vida = VIDA
	vida_max = VIDA
	raio_do_corpo = 0.4
	giro_maximo = 5.0
	visual = VisualDoSer.new()
	visual.name = "Visual"
	add_child(visual)
	visual.preparar(self, APARENCIA)
	visual.tocar("parado")
	visual.terminou.connect(_ao_terminar_animacao)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	_descanso = maxf(_descanso - delta, 0.0)
	_olhar -= delta
	if _olhar <= 0.0 and estado in [Estado.VAGANDO, Estado.PERSEGUINDO]:
		_olhar = 0.5
		_escolher_alvo()
	match estado:
		Estado.VAGANDO:
			_espera -= delta
			if _espera > 0.0:
				visual.tocar("parado")
			elif not andar_para(_destino, VELOCIDADE * 0.5, delta) or distancia_ate(_destino) < 0.8:
				_destino = ponto_ao_redor(randf() * TAU, randf_range(4.0, 10.0))
				_espera = randf_range(2.0, 5.0)
			else:
				visual.tocar("andar")
		Estado.PERSEGUINDO:
			if not _alvo_valido():
				estado = Estado.VAGANDO
				return
			var distancia := distancia_ate(alvo.global_position)
			if distancia <= ALCANCE:
				virar_para_direcao(alvo.global_position - global_position, delta)
				if _descanso <= 0.0:
					estado = Estado.ATACANDO
					_bateu = false
					visual.tocar("atacar", true)
				else:
					visual.tocar("parado")
			else:
				visual.tocar("andar")
				andar_para(alvo.global_position, VELOCIDADE, delta)
		Estado.ATACANDO:
			if _alvo_valido():
				virar_para_direcao(alvo.global_position - global_position, delta)
			if not _bateu and visual.quadro_atual() >= QUADRO_DO_GOLPE:
				_bateu = true
				if _alvo_valido() and distancia_ate(alvo.global_position) <= ALCANCE_DO_GOLPE:
					if alvo is Jogador:
						(alvo as Jogador).receber_dano(ATAQUE, global_position)
					else:
						(alvo as Ser).receber_golpe(ATAQUE, global_position)
		Estado.DOR, Estado.MORRENDO:
			pass  # espera a animação terminar


## Desmorona sem deixar nada (o sol nasceu).
func desmoronar() -> void:
	if vivo:
		receber_golpe(vida, global_position)


## O jogador, se estiver perto; senão o porco mais perto.
func _escolher_alvo() -> void:
	alvo = null
	var jogador: Jogador = fauna.jogador
	if jogador.vivo and distancia_ate(jogador.global_position) <= VISAO:
		alvo = jogador
	else:
		var melhor := VISAO
		for ser in fauna.seres:
			if ser is Porco and ser.vivo:
				var d := distancia_ate(ser.global_position)
				if d < melhor:
					melhor = d
					alvo = ser
	if alvo != null:
		estado = Estado.PERSEGUINDO
	elif estado == Estado.PERSEGUINDO:
		estado = Estado.VAGANDO


func _alvo_valido() -> bool:
	if alvo == null or not is_instance_valid(alvo):
		return false
	if alvo is Jogador:
		return (alvo as Jogador).vivo
	return (alvo as Ser).vivo


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "atacar" and estado == Estado.ATACANDO:
		_descanso = DESCANSO
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO
	elif nome == "dano" and estado == Estado.DOR:
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO


func _ao_levar_golpe(de_onde: Vector3) -> void:
	# apanhando, vira para quem bateu
	if de_onde.distance_to(fauna.jogador.global_position) < 3.0 and fauna.jogador.vivo:
		alvo = fauna.jogador
	estado = Estado.DOR
	visual.tocar("dano", true)


func _ao_morrer(_de_onde: Vector3) -> void:
	estado = Estado.MORRENDO
	visual.tocar("morrer", true)
	_sumir(4.0)
