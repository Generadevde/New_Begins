class_name Leitao
extends Porco
## Leitão: o filhote do javali, pequeno e listrado. Anda perto da mãe, come e
## foge como ela. Depois de 7 dias (Porco.CRESCER) vira adulto: macho ou fêmea,
## metade de chance cada.

const APARENCIA_LEITAO := {
	"modelo": "res://modelos/seres/leitao.glb",
	"poses": "porco",
	"animacoes": Porco.APARENCIA["animacoes"],
}
const VIDA_LEITAO := 10.0
const VEL_ANDAR_LEITAO := 1.0
const VEL_CORRER_LEITAO := 4.0
const PERTO_DA_MAE := 4.0

var mae: Porco
var idade := 0.0  ## segundos de vida


func _preparar_especie() -> void:
	vida = VIDA_LEITAO
	vida_max = VIDA_LEITAO
	vel_andar = VEL_ANDAR_LEITAO
	vel_correr = VEL_CORRER_LEITAO
	linguicas = Vector2i(1, 1)
	raio_do_corpo = 0.3
	altura_do_corpo = 0.5
	fome = randf_range(0.0, 20.0)


func _aparencia() -> Dictionary:
	return APARENCIA_LEITAO


func eh_femea() -> bool:
	return false


func pode_namorar() -> bool:
	return false


## Passeia perto da mãe (se ela ainda está viva por perto).
func _para_onde_passear() -> Vector3:
	if mae != null and is_instance_valid(mae) and mae.vivo:
		var base := Planeta.base_local(mae.cima())
		return mae.global_position + base.x.rotated(base.y, randf() * TAU) * randf_range(1.0, PERTO_DA_MAE)
	return super()


func _physics_process(delta: float) -> void:
	# longe da mãe, vai atrás dela
	if vivo and estado == Estado.PARADO and mae != null and is_instance_valid(mae) and distancia_ate(mae.global_position) > PERTO_DA_MAE * 2.0:
		_espera = 0.0
	super(delta)


func _tempo_de_vida(delta: float) -> void:
	idade += delta
	if idade >= Porco.CRESCER * Porco.dia():
		_crescer()


## Os adultos em que ele pode virar: [macho, fêmea].
func _adultos() -> Array:
	return [JavaliMacho, Porco]


## Vira adulto: macho ou fêmea, no mesmo lugar, com a mesma fome.
func _crescer() -> void:
	var os_dois := _adultos()
	var adulto: Porco = fauna.nascer(os_dois[0] if randf() < 0.5 else os_dois[1], cima()) as Porco
	adulto.colocar_em(global_position, frente)
	adulto.fome = fome
	queue_free()


func para_guardar() -> Dictionary:
	var d := super()
	d["idade"] = idade
	return d


func restaurar(d: Dictionary) -> void:
	super(d)
	idade = float(d.get("idade", 0.0))


static func ficha() -> Dictionary:
	return {
		"nome": "Leitão", "tipo": "manso", "imagem": "docs/imagens/leitao.png",
		"comportamento": "Filhote do javali, listrado. Anda perto da mãe, come e foge como ela. Em %d dias vira adulto: macho ou fêmea, metade de chance cada." % Porco.CRESCER,
		"onde": "Nasce da fêmea, de %d a %d dias depois do namoro." % [Porco.GESTACAO.x, Porco.GESTACAO.y],
		"dados": [["Vida", VIDA_LEITAO], ["Velocidade andando", "%s m/s" % VEL_ANDAR_LEITAO], ["Velocidade fugindo", "%s m/s" % VEL_CORRER_LEITAO],
			["Vira adulto em", "%d dias" % Porco.CRESCER]],
		"deixa": "Linguiça (1)",
	}


func sons() -> Dictionary:
	return {"voz": "porco", "voz_a_cada": Vector2(4.0, 10.0), "dor": "porco_dor", "tom": 1.45}
