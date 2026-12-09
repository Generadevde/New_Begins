class_name Aranha
extends Ser
## Aranha gigante, do tamanho de uma vaca. Nasce sozinha no escuro (de noite,
## na mata fechada, nas cavernas). Caça o que estiver mais perto, jogador ou
## bicho manso. De longe joga teia (recarga de 25 s; a teia voa reta para onde
## o alvo estava, então dá para desviar): quem é pego fica preso 7 s. De perto
## morde. Na luz do dia ela se enrola num casulo de teia e fica parada (dá
## para bater); no escuro sai dele. Morre e deixa 0 a 4 teias.

## Modelo low poly (ferramentas/lowpoly/seres_sombrios.py: aranha, casulo);
## as animações são feitas por código em Poses.aranha.
const APARENCIA := {
	"modelo": "res://modelos/seres/aranha.glb",
	"poses": "aranha",
	"animacoes": {
		"parado": {"fps": 6.0},
		"andar": {"fps": 10.0},
		"atacar": {"fps": 12.0, "quadros": 8, "repete": false},
		"teia": {"fps": 10.0, "quadros": 8, "repete": false},
		"dano": {"fps": 12.0, "quadros": 5, "repete": false},
		"morrer": {"fps": 10.0, "quadros": 12, "repete": false},
		"enrolar": {"fps": 10.0, "quadros": 12, "repete": false},
		"casulo": {"fps": 1.0},
		"sair": {"fps": 10.0, "quadros": 12, "repete": false},
	},
}
const CASULO := "res://modelos/seres/aranha_casulo.glb"
const TAMANHO_DO_CASULO := Vector3(1.2, 1.5, 1.2)  ## cobre a aranha encolhida inteira

const VIDA := 75.0
const ATAQUE := 12.0
const VELOCIDADE := 3.2
const VISAO := 48.0
const ALCANCE := 2.0  ## começa a mordida a esta distância
const ALCANCE_DO_GOLPE := 2.7
const QUADRO_DA_MORDIDA := 4
const DESCANSO := 1.2
const RECARGA_DA_TEIA := 25.0
const TEIA_DE := 4.0  ## joga teia no alvo entre estas distâncias
const TEIA_ATE := 16.0
const QUADRO_DA_TEIA := 4
const PRESO := 7.0  ## segundos que a teia prende

enum Estado { VAGANDO, PERSEGUINDO, ATACANDO, TEIA, DOR, MORRENDO, ENROLANDO, CASULO, SAINDO }

var estado := Estado.VAGANDO
var alvo: Node3D
var _destino := Vector3.ZERO
var _espera := 0.0
var _olhar := 0.0
var _bateu := false
var _descanso := 0.0
var _recarga_da_teia := 0.5
var _casulo: Node3D


func _ready() -> void:
	super()
	vida = VIDA
	vida_max = VIDA
	raio_do_corpo = 0.9
	altura_do_corpo = 1.1
	giro_maximo = 4.0
	agressivo = true
	visual = CorpoDoSer.new()
	visual.name = "Visual"
	add_child(visual)
	visual.preparar(self, APARENCIA)
	visual.tocar("parado")
	visual.terminou.connect(_ao_terminar_animacao)
	_casulo = Modelo.cena(CASULO)
	_casulo.visible = false
	_casulo.rotation.y = PI  # o modelo olha para +Z; o ser, para -Z (igual ao visual)
	add_child(_casulo)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	_descanso = maxf(_descanso - delta, 0.0)
	_recarga_da_teia = maxf(_recarga_da_teia - delta, 0.0)
	_olhar -= delta
	if _olhar <= 0.0 and estado in [Estado.VAGANDO, Estado.PERSEGUINDO]:
		_olhar = 0.5
		_escolher_alvo()
	if preso > 0.0 and estado in [Estado.VAGANDO, Estado.PERSEGUINDO]:
		cair(delta)
		return
	match estado:
		Estado.VAGANDO:
			_espera -= delta
			if _espera > 0.0:
				visual.tocar("parado")
			elif not andar_para(_destino, VELOCIDADE * 0.4, delta) or distancia_ate(_destino) < 1.0:
				_destino = ponto_ao_redor(randf() * TAU, randf_range(4.0, 12.0))
				_espera = randf_range(2.0, 6.0)
			else:
				visual.tocar("andar")
		Estado.PERSEGUINDO:
			if not _alvo_valido():
				estado = Estado.VAGANDO
				return
			var distancia := distancia_ate(alvo.global_position)
			var preso_o_alvo: bool = float(alvo.get("preso")) > 0.0
			if distancia <= ALCANCE and ve_direto(alvo.global_position):
				virar_para_direcao(alvo.global_position - global_position, delta)
				if _descanso <= 0.0:
					estado = Estado.ATACANDO
					_bateu = false
					visual.tocar("atacar", true)
				else:
					visual.tocar("parado")
			elif _recarga_da_teia <= 0.0 and not preso_o_alvo and distancia > TEIA_DE and distancia < TEIA_ATE and _ve(alvo):
				estado = Estado.TEIA
				_bateu = false
				visual.tocar("teia", true)
			else:
				if forcar_passagem(alvo.global_position, delta):
					visual.tocar("atacar")
					som("ataque", -1.0)
				else:
					visual.tocar("andar")
					andar_para(alvo.global_position, VELOCIDADE, delta)
		Estado.ATACANDO:
			if _alvo_valido():
				virar_para_direcao(alvo.global_position - global_position, delta)
			if not _bateu and visual.quadro_atual() >= QUADRO_DA_MORDIDA:
				_bateu = true
				if _alvo_valido() and distancia_ate(alvo.global_position) <= ALCANCE_DO_GOLPE and ve_direto(alvo.global_position):
					if alvo is Jogador:
						(alvo as Jogador).receber_dano(dano_de(ATAQUE), global_position)
					else:
						(alvo as Ser).receber_golpe(dano_de(ATAQUE), global_position)
		Estado.TEIA:
			if _alvo_valido():
				virar_para_direcao(alvo.global_position - global_position, delta * 2.0)
			if not _bateu and visual.quadro_atual() >= QUADRO_DA_TEIA:
				_bateu = true
				_recarga_da_teia = RECARGA_DA_TEIA
				if _alvo_valido():
					_jogar_teia()
		Estado.DOR, Estado.MORRENDO, Estado.ENROLANDO, Estado.CASULO, Estado.SAINDO:
			pass


## A teia sai da boca e voa reta para onde o alvo está agora (um pouco
## espalhada): se ele se mexer, ela erra.
func _jogar_teia() -> void:
	var boca := global_position + cima() * 0.75 + frente * 1.0
	var mira := alvo.global_position + (alvo.global_position.normalized() * 0.9)
	mira += Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * 0.6
	var t := TeiaVoando.new()
	t.dono = self
	t.fauna = fauna
	get_parent().add_child(t)
	t.lancar(boca, mira)


## Enxerga o alvo (nada no caminho)?
func _ve(quem: Node3D) -> bool:
	var de := global_position + cima() * 0.8
	var ate := quem.global_position + quem.global_position.normalized() * 0.9
	var pergunta := PhysicsRayQueryParameters3D.create(de, ate, Jogador.CAMADA_DO_MUNDO)
	return get_world_3d().direct_space_state.intersect_ray(pergunta).is_empty()


## O que estiver mais perto, jogador ou bicho manso (dentro da visão).
func _escolher_alvo() -> void:
	alvo = null
	var melhor := VISAO
	var jogador: Jogador = fauna.jogador
	if da_horda and jogador.vivo:
		alvo = jogador
		estado = Estado.PERSEGUINDO
		return
	if jogador.vivo:
		var d := distancia_ate(jogador.global_position)
		if d <= melhor:
			melhor = d
			alvo = jogador
	for ser in fauna.seres:
		if ser != self and ser.vivo and not ser.agressivo:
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


## Na luz do dia: enrola-se num casulo e fica parada.
func desmoronar() -> void:
	if not vivo or estado in [Estado.ENROLANDO, Estado.CASULO, Estado.MORRENDO]:
		return
	alvo = null
	estado = Estado.ENROLANDO
	visual.tocar("enrolar", true)
	_casulo.visible = true
	_casulo.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_casulo, "scale", TAMANHO_DO_CASULO, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## No escuro: rasga o casulo e sai.
func levantar() -> void:
	if not vivo or estado != Estado.CASULO:
		return
	estado = Estado.SAINDO
	visual.tocar("sair", true)
	var t := create_tween()
	t.tween_property(_casulo, "scale", Vector3.ONE * 0.1, 0.8)
	t.tween_callback(func() -> void: _casulo.visible = false)
	Lascas.soltar(get_parent(), global_position + cima() * 0.6, cima(), TeiaVoando.CORES, 14, 2.5, 0.1)


func caido() -> bool:
	return estado in [Estado.ENROLANDO, Estado.CASULO]


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "enrolar" and estado == Estado.ENROLANDO:
		estado = Estado.CASULO
		visual.tocar("casulo")
		return
	if nome == "sair" and estado == Estado.SAINDO:
		estado = Estado.VAGANDO
		_espera = 0.3
		return
	if nome == "atacar" and estado == Estado.ATACANDO:
		_descanso = DESCANSO
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO
	elif nome == "teia" and estado == Estado.TEIA:
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO
	elif nome == "dano" and estado == Estado.DOR:
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO


func _ao_levar_golpe(de_onde: Vector3) -> void:
	if estado in [Estado.ENROLANDO, Estado.CASULO, Estado.SAINDO]:
		return  # no casulo só leva o golpe
	if de_onde.distance_to(fauna.jogador.global_position) < 3.0 and fauna.jogador.vivo:
		alvo = fauna.jogador
	if estado != Estado.ATACANDO and estado != Estado.TEIA:
		estado = Estado.DOR
		visual.tocar("dano", true)


func _ao_morrer(_de_onde: Vector3) -> void:
	estado = Estado.MORRENDO
	_casulo.visible = false
	visual.tocar("morrer", true)
	var n := randi_range(0, 4)
	if n > 0:
		fauna.soltar_item("teia", global_position + cima() * 0.8, n)
	_sumir(5.0)


## Dados para o catálogo (docs/CATALOGO.md), tirados das constantes acima.
static func ficha() -> Dictionary:
	return {
		"nome": "Aranha gigante", "tipo": "agressivo", "imagem": "docs/imagens/aranha.png",
		"comportamento": "Caça o que estiver mais perto, o jogador ou um bicho manso. De longe joga teia (reta, para onde o alvo estava: dá para desviar); quem é pego fica preso %d s sem andar. De perto morde. De dia se enrola num casulo de teia e fica parada; no escuro sai." % int(PRESO),
		"onde": "Sozinha, no escuro: nas cavernas, de noite, ou de dia dentro da mata fechada; nunca perto de uma tocha.",
		"dados": [["Vida", VIDA], ["Dano da mordida", ATAQUE], ["Velocidade", "%s m/s" % VELOCIDADE], ["Enxerga a", "%s m" % VISAO],
			["Teia", "de %s a %s m, recarga %s s, prende %s s" % [TEIA_DE, TEIA_ATE, RECARGA_DA_TEIA, PRESO]], ["Descanso entre mordidas", "%s s" % DESCANSO]],
		"deixa": "0 a 4 teias",
	}


func sons() -> Dictionary:
	return {"voz": "aranha_chiado", "voz_a_cada": Vector2(5.0, 11.0), "dor": "aranha_chiado", "morte": "aranha_morre", "ataque": "aranha_ataque", "passos": "aranha_passos"}
