class_name Esqueleto
extends Ser
## Esqueleto: nasce no escuro (de noite, ou na mata fechada) em bandos de 2 a
## 4. Persegue o jogador quando ele chega a menos de 20 m; sem jogador por
## perto, caça porcos. Bate com a mão, ou com a arma que nasceu segurando. Na luz, a ossada desmorona e afunda
## e fica só o crânio no chão, com metade da vida, sem fazer nada (dá para
## quebrar). No escuro de novo, ele se levanta com a vida cheia (ver Fauna).

## Modelo low poly (ferramentas/lowpoly/seres_sombrios.py); as animações são
## feitas por código em Poses.esqueleto.
const APARENCIA := {
	"modelo": "res://modelos/seres/esqueleto.glb",
	"poses": "esqueleto",
	"animacoes": {
		"parado": {"fps": 6.0},
		"andar": {"fps": 8.0},
		"atacar": {"fps": 12.0, "quadros": 9, "repete": false},
		"dano": {"fps": 12.0, "quadros": 5, "repete": false},
		"morrer": {"fps": 10.0, "quadros": 12, "repete": false},
		"desmontar": {"fps": 10.0, "quadros": 14, "repete": false},
		"cranio": {"fps": 1.0},
		"levantar": {"fps": 10.0, "quadros": 14, "repete": false},
	},
}

const VIDA := 30.0
const ATAQUE := 5.0
const VELOCIDADE := 2.4
const VISAO := 40.0  ## persegue o que estiver a menos disso
const ALCANCE := 1.5  ## começa o golpe a esta distância
const ALCANCE_DO_GOLPE := 2.0  ## o golpe acerta se o alvo ainda estiver a esta distância
const QUADRO_DO_GOLPE := 5  ## quadro da animação de ataque em que a espada pega
const DESCANSO := 0.7  ## segundos entre um golpe e outro
# com arco: fica longe e atira
const DISTANCIA_DO_ARQUEIRO := Vector2(7.0, 12.0)  ## chega se estiver mais longe; recua se mais perto
const TIRO := 6.0  ## dano base da flecha do esqueleto (o nível e a força somam por cima)
const ENTRE_TIROS := 2.2  ## segundos
const VELOCIDADE_DA_FLECHA := 26.0
const PECAS := {
	"capuz_couro": [["cabeca", "res://modelos/seres/esqueleto_capuz_cabeca.glb"]],
	"colete_couro": [["tronco", "res://modelos/seres/esqueleto_colete_tronco.glb"]],
	"calcas_couro": [["quadril", "res://modelos/seres/esqueleto_calcas_quadril.glb"], ["coxa_e", "res://modelos/seres/esqueleto_calcas_coxa_e.glb"], ["coxa_d", "res://modelos/seres/esqueleto_calcas_coxa_d.glb"]],
	"sapatos_couro": [["canela_e", "res://modelos/seres/esqueleto_sapatos_canela_e.glb"], ["canela_d", "res://modelos/seres/esqueleto_sapatos_canela_d.glb"]],
}

enum Estado { VAGANDO, PERSEGUINDO, ATACANDO, DOR, MORRENDO, DESMONTANDO, CRANIO, LEVANTANDO }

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
	altura_do_corpo = 1.7
	giro_maximo = 5.0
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
			if arqueiro() and alvo is Jogador:
				_arquear(distancia, delta)
				return
			if distancia <= ALCANCE and ve_direto(alvo.global_position):
				virar_para_direcao(alvo.global_position - global_position, delta)
				if _descanso <= 0.0:
					estado = Estado.ATACANDO
					_bateu = false
					visual.tocar("atacar", true)
				else:
					visual.tocar("parado")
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
			if not _bateu and visual.quadro_atual() >= QUADRO_DO_GOLPE and arqueiro() and alvo is Jogador:
				_bateu = true
				_atirar()
			elif not _bateu and visual.quadro_atual() >= QUADRO_DO_GOLPE:
				_bateu = true
				if _alvo_valido() and distancia_ate(alvo.global_position) <= ALCANCE_DO_GOLPE and ve_direto(alvo.global_position):
					if alvo is Jogador:
						(alvo as Jogador).receber_dano(dano_de(ATAQUE), global_position)
					else:
						(alvo as Ser).receber_golpe(dano_de(ATAQUE), global_position)
		Estado.DOR, Estado.MORRENDO, Estado.DESMONTANDO, Estado.CRANIO, Estado.LEVANTANDO:
			pass  # espera a animação terminar (o crânio no chão não faz nada)


## Na luz: a ossada desmorona e fica só o crânio, com metade da vida.
func desmoronar() -> void:
	if not vivo or estado in [Estado.DESMONTANDO, Estado.CRANIO, Estado.MORRENDO]:
		return
	alvo = null
	estado = Estado.DESMONTANDO
	vida = vida_max / 2.0
	raio_do_corpo = 0.2
	mostrar_armadura(false)
	visual.tocar("desmontar", true)


## No escuro de novo: o crânio puxa a ossada de volta e ele se levanta inteiro.
func levantar() -> void:
	if not vivo or estado != Estado.CRANIO:
		return
	estado = Estado.LEVANTANDO
	vida = vida_max
	raio_do_corpo = 0.4
	visual.mostrar_partes()
	mostrar_armadura(true)
	visual.tocar("levantar", true)


func caido() -> bool:
	return estado in [Estado.DESMONTANDO, Estado.CRANIO]


## O que estiver mais perto: o jogador ou um bicho manso.
func _escolher_alvo() -> void:
	# o que estiver mais perto: o jogador ou um bicho manso
	alvo = null
	var melhor := VISAO
	var jogador: Jogador = fauna.jogador
	if da_horda and jogador.vivo:
		alvo = jogador
		estado = Estado.PERSEGUINDO
		return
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


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "desmontar" and estado == Estado.DESMONTANDO:
		estado = Estado.CRANIO
		visual.so_a_parte("cabeca")
		visual.tocar("cranio")
		return
	if nome == "levantar" and estado == Estado.LEVANTANDO:
		estado = Estado.VAGANDO
		_espera = 0.5
		return
	if nome == "atacar" and estado == Estado.ATACANDO:
		_descanso = ENTRE_TIROS if arqueiro() else DESCANSO
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO
	elif nome == "dano" and estado == Estado.DOR:
		estado = Estado.PERSEGUINDO if _alvo_valido() else Estado.VAGANDO


func _ao_levar_golpe(de_onde: Vector3) -> void:
	if estado in [Estado.DESMONTANDO, Estado.CRANIO, Estado.LEVANTANDO]:
		return  # o crânio no chão só leva o golpe (o clarão vermelho)
	# apanhando, vira para quem bateu
	if de_onde.distance_to(fauna.jogador.global_position) < 3.0 and fauna.jogador.vivo:
		alvo = fauna.jogador
	estado = Estado.DOR
	visual.tocar("dano", true)


func _ao_morrer(_de_onde: Vector3) -> void:
	if estado in [Estado.DESMONTANDO, Estado.CRANIO]:
		# o crânio quebrou: some de vez
		estado = Estado.MORRENDO
		_sumir(0.2)
		return
	estado = Estado.MORRENDO
	visual.tocar("morrer", true)
	_sumir(4.0)


## Dados para o catálogo (docs/CATALOGO.md), tirados das constantes acima.
static func ficha() -> Dictionary:
	return {
		"nome": "Esqueleto", "tipo": "agressivo", "imagem": "docs/imagens/esqueleto.png",
		"comportamento": "Caça o que estiver mais perto, o jogador ou um bicho manso. Bate com a mão ou com a arma; o de arco fica a uns 10 m e atira. 35% vestem couro. Na luz do sol (tocha e fogueira não) desmonta e fica só o crânio no chão (metade da vida, sem fazer nada, dá para quebrar); no escuro levanta com a vida cheia.",
		"onde": "No escuro, em bandos de %d a %d: nas cavernas (a qualquer hora), de noite, ou de dia dentro da mata fechada; nunca perto de uma tocha." % [Fauna.BANDO_DE_ESQUELETOS.x, Fauna.BANDO_DE_ESQUELETOS.y],
		"dados": [["Vida", VIDA], ["Dano do golpe", ATAQUE], ["Velocidade", "%s m/s" % VELOCIDADE], ["Enxerga a", "%s m" % VISAO],
			["Alcance do golpe", "%s m" % ALCANCE_DO_GOLPE], ["Descanso entre golpes", "%s s" % DESCANSO]],
		"deixa": "A arma que segura (às vezes); de armadura, às vezes couro",
	}


## O esqueleto pode nascer com uma faca, um machado, uma pá, uma espada ou um arco.
func armas() -> Array:
	return ["faca", "machado_de_pedra", "pa", "espada", "arco"]


## 35% nascem com alguma peça de couro (quase sempre uma; às vezes a armadura toda).
func pecas_de_armadura() -> Dictionary:
	return PECAS


func chance_de_armadura() -> float:
	return 0.35


func arqueiro() -> bool:
	return arma == "arco"


## Com arco: mantém uns 10 m do alvo e atira quando enxerga ele.
func _arquear(distancia: float, delta: float) -> void:
	var enxerga := ve_direto(alvo.global_position + alvo.global_position.normalized() * 1.2)
	if distancia > DISTANCIA_DO_ARQUEIRO.y or not enxerga:
		if forcar_passagem(alvo.global_position, delta):
			visual.tocar("atacar")
		else:
			visual.tocar("andar")
			andar_para(alvo.global_position, VELOCIDADE, delta)
		return
	virar_para_direcao(alvo.global_position - global_position, delta)
	if distancia < DISTANCIA_DO_ARQUEIRO.x:
		# perto demais: recua andando para trás
		var longe := global_position + (global_position - alvo.global_position).normalized() * 3.0
		if andar_para(longe, VELOCIDADE * 0.6, delta):
			virar_para_direcao(alvo.global_position - global_position, delta)
			visual.tocar("andar")
			return
	if _descanso <= 0.0:
		estado = Estado.ATACANDO
		_bateu = false
		visual.tocar("atacar", true)
	else:
		visual.tocar("parado")


## Solta a flecha no alvo, mirando um pouco acima (a flecha cai).
func _atirar() -> void:
	if not _alvo_valido():
		return
	var cima_aqui := cima()
	var de := global_position + cima_aqui * 1.5 * tamanho + frente * 0.4
	var mira := alvo.global_position + alvo.global_position.normalized() * 1.2
	var dist := de.distance_to(mira)
	var tempo := dist / VELOCIDADE_DA_FLECHA
	mira += mira.normalized() * 0.5 * Flecha.GRAVIDADE * tempo * tempo
	# erra um pouco
	mira += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * dist * 0.03
	Flecha.atirar(get_parent(), de, (mira - de).normalized() * VELOCIDADE_DA_FLECHA, dano_de(TIRO), false, self, fauna.jogador, fauna)
	Sons.tocar("arco_soltar", de, -3.0, 0.1, 40.0)
	_descanso = ENTRE_TIROS


## A arma vai na mão direita (no fim do antebraço), apontando para a frente.
func onde_vai_a_arma() -> Array:
	return ["antebraco_d", Transform3D(Basis.from_euler(Vector3(deg_to_rad(78.0), 0.0, 0.0)), Vector3(0.01, -0.35, 0.06))]


func sons() -> Dictionary:
	return {"voz": "esqueleto_chacoalha", "voz_a_cada": Vector2(4.0, 9.0), "dor": "esqueleto_chacoalha", "morte": "esqueleto_morre", "ataque": "esqueleto_ataque"}
