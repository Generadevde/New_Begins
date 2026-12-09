class_name Troll
extends Ser
## Troll Rejeitado (Ex 0.28.0, pedido dele): baixo (menor que o jogador),
## largo e lento. Vida 90, golpe 10. De longe (até 7 blocos) atira pedras;
## de perto, bate. O sol não faz nada com ele: de dia continua atrás do
## jogador. Abre portas e porteiras no caminho. Nasce de noite (como os
## esqueletos) e também sai dos portais da horda.

## Modelo low poly (ferramentas/lowpoly/seres_sombrios.py troll), com as mesmas
## partes do esqueleto: usa as poses dele.
const APARENCIA := {
	"modelo": "res://modelos/seres/troll.glb",
	"poses": "esqueleto",
	"animacoes": {
		"parado": {"fps": 6.0},
		"andar": {"fps": 6.0},
		"atacar": {"fps": 10.0, "quadros": 9, "repete": false},
		"dano": {"fps": 12.0, "quadros": 5, "repete": false},
		"morrer": {"fps": 10.0, "quadros": 12, "repete": false},
	},
}

const VIDA := 90.0
const ATAQUE := 10.0
const VELOCIDADE := 1.5  ## anda devagar (o esqueleto: 2,4)
const VISAO := 40.0
const ALCANCE := 1.6  ## começa o golpe a esta distância
const ALCANCE_DO_GOLPE := 2.1
const QUADRO_DO_GOLPE := 5
const DESCANSO := 1.1
const ALCANCE_DA_PEDRA := 7.0  ## blocos (metros): atira pedra daqui para perto
const PEDRA_MINIMA := 2.6  ## mais perto que isso, bate
const ENTRE_PEDRAS := 2.8
const VELOCIDADE_DA_PEDRA := 13.0

enum Estado { VAGANDO, PERSEGUINDO, ATACANDO, ATIRANDO, DOR, MORRENDO }

var estado := Estado.VAGANDO
var alvo: Node3D
var _destino := Vector3.ZERO
var _espera := 0.0
var _olhar := 0.0
var _bateu := false
var _descanso := 0.0
var _pedra := 1.0
var _portas := 0.0


func _ready() -> void:
	super()
	vida = VIDA
	vida_max = VIDA
	raio_do_corpo = 0.55
	altura_do_corpo = 1.3
	giro_maximo = 3.0
	agressivo = true
	visual = CorpoDoSer.new()
	visual.name = "Visual"
	add_child(visual)
	visual.preparar(self, APARENCIA)
	visual.tocar("parado")
	visual.terminou.connect(_ao_terminar_animacao)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	_descanso = maxf(_descanso - delta, 0.0)
	_pedra = maxf(_pedra - delta, 0.0)
	_olhar -= delta
	if _olhar <= 0.0 and estado in [Estado.VAGANDO, Estado.PERSEGUINDO]:
		_olhar = 0.5
		_escolher_alvo()
	_portas -= delta
	if _portas <= 0.0:
		_portas = 0.4
		_abrir_portas()
	match estado:
		Estado.VAGANDO:
			_espera -= delta
			if _espera > 0.0:
				visual.tocar("parado")
			elif not andar_para(_destino, VELOCIDADE * 0.6, delta) or distancia_ate(_destino) < 0.8:
				_destino = ponto_ao_redor(randf() * TAU, randf_range(4.0, 10.0))
				_espera = randf_range(2.0, 5.0)
			else:
				visual.tocar("andar")
		Estado.PERSEGUINDO:
			if not _alvo_valido():
				estado = Estado.VAGANDO
				return
			var distancia := distancia_ate(alvo.global_position)
			var enxerga := ve_direto(alvo.global_position + alvo.global_position.normalized() * 1.0)
			if distancia <= ALCANCE and enxerga:
				virar_para_direcao(alvo.global_position - global_position, delta)
				if _descanso <= 0.0:
					estado = Estado.ATACANDO
					_bateu = false
					visual.tocar("atacar", true)
				else:
					visual.tocar("parado")
			elif alvo is Jogador and distancia > PEDRA_MINIMA and distancia <= ALCANCE_DA_PEDRA and enxerga and _pedra <= 0.0:
				virar_para_direcao(alvo.global_position - global_position, delta)
				estado = Estado.ATIRANDO
				_bateu = false
				visual.tocar("atacar", true)
			else:
				if forcar_passagem(alvo.global_position, delta):
					visual.tocar("atacar")
				else:
					visual.tocar("andar")
					andar_para(alvo.global_position, VELOCIDADE, delta)
		Estado.ATACANDO, Estado.ATIRANDO:
			if _alvo_valido():
				virar_para_direcao(alvo.global_position - global_position, delta)
			if not _bateu and visual.quadro_atual() >= QUADRO_DO_GOLPE:
				_bateu = true
				if estado == Estado.ATIRANDO:
					_atirar_pedra()
				elif _alvo_valido() and distancia_ate(alvo.global_position) <= ALCANCE_DO_GOLPE and ve_direto(alvo.global_position):
					if alvo is Jogador:
						(alvo as Jogador).receber_dano(dano_de(ATAQUE), global_position)
					else:
						(alvo as Ser).receber_golpe(dano_de(ATAQUE), global_position)
		Estado.DOR, Estado.MORRENDO:
			pass


## O que estiver mais perto: o jogador ou um bicho manso (de dia também).
func _escolher_alvo() -> void:
	alvo = null
	var jogador: Jogador = fauna.jogador
	if da_horda and jogador.vivo:
		alvo = jogador
		estado = Estado.PERSEGUINDO
		return
	var melhor := VISAO
	if jogador.vivo and distancia_ate(jogador.global_position) <= melhor:
		melhor = distancia_ate(jogador.global_position)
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


## Porta ou porteira fechada na frente (no caminho): abre.
func _abrir_portas() -> void:
	if estado != Estado.PERSEGUINDO and estado != Estado.VAGANDO:
		return
	for no: Node in get_tree().get_nodes_in_group("construcao"):
		var c := no as Construcao
		if c == null or c.aberta:
			continue
		var d: Dictionary = Construcao.TIPOS.get(c.tipo, {})
		if not (d.get("porta", false) or d.get("porteira", false)):
			continue
		var ate := c.global_position - global_position
		if ate.length() > 2.2:
			continue
		ate -= cima() * ate.dot(cima())
		if ate.length() < 0.01 or frente.angle_to(ate) < deg_to_rad(75.0):
			c.abrir_ou_fechar(global_position)


## Arranca uma pedra e joga no alvo, mirando um pouco acima (ela cai).
func _atirar_pedra() -> void:
	_pedra = ENTRE_PEDRAS
	if not _alvo_valido():
		return
	var cima_aqui := cima()
	var de := global_position + cima_aqui * 1.4 * tamanho + frente * 0.5
	var mira := alvo.global_position + alvo.global_position.normalized() * 1.0
	var dist := de.distance_to(mira)
	var tempo := dist / VELOCIDADE_DA_PEDRA
	mira += mira.normalized() * 0.5 * PedraAtirada.GRAVIDADE * tempo * tempo
	mira += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * dist * 0.04
	PedraAtirada.atirar(get_parent(), de, (mira - de).normalized() * VELOCIDADE_DA_PEDRA, dano_de(ATAQUE), self, fauna.jogador)
	som("ataque", -2.0)


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "atacar" and estado in [Estado.ATACANDO, Estado.ATIRANDO]:
		if estado == Estado.ATACANDO:
			_descanso = DESCANSO
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO
	elif nome == "dano" and estado == Estado.DOR:
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO


func _ao_levar_golpe(de_onde: Vector3) -> void:
	if de_onde.distance_to(fauna.jogador.global_position) < 3.0 and fauna.jogador.vivo:
		alvo = fauna.jogador
	# grande e pesado: só às vezes se encolhe com o golpe
	if randf() < 0.4:
		estado = Estado.DOR
		visual.tocar("dano", true)
	else:
		estado = Estado.PERSEGUINDO if _alvo_valido() else estado


func _ao_morrer(_de_onde: Vector3) -> void:
	estado = Estado.MORRENDO
	visual.tocar("morrer", true)
	if fauna != null:
		fauna.soltar_item("pedra", global_position + cima() * 0.6, randi_range(2, 4))
		if randf() < 0.5:
			fauna.soltar_item("couro", global_position + cima() * 0.6, 1)
	_sumir(4.0)


func sons() -> Dictionary:
	return {"voz": "javali_bufo", "voz_a_cada": Vector2(5.0, 11.0), "dor": "javali_dor", "morte": "javali_dor", "ataque": "javali_bufo"}


## Dados para o catálogo (docs/CATALOGO.md), tirados das constantes acima.
static func ficha() -> Dictionary:
	return {
		"nome": "Troll Rejeitado", "tipo": "agressivo", "imagem": "docs/imagens/troll.png",
		"comportamento": "Baixo, largo e lento. De perto bate; de longe (até %d blocos) arranca e atira pedras. O sol não faz nada com ele: de dia continua atrás do jogador. Abre portas e porteiras." % int(ALCANCE_DA_PEDRA),
		"onde": "De noite, como os esqueletos (às vezes no lugar de um bando), e saindo dos portais da horda.",
		"dados": [["Vida", VIDA], ["Dano do golpe", ATAQUE], ["Dano da pedra", ATAQUE], ["Velocidade", "%s m/s" % VELOCIDADE], ["Enxerga a", "%s m" % VISAO],
			["Pedras até", "%s m" % ALCANCE_DA_PEDRA]],
		"deixa": "2 a 4 pedras; às vezes couro",
	}
