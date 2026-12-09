class_name Galinha
extends Porco
## Galinha: a fêmea dos galináceos, com 25% menos vida que a javali. Come,
## foge e namora como ela, mas não fica prenhe: depois do namoro com o galo
## faz um ninho de grama onde está e bota 1 ovo por dia nele. Com 12 ovos,
## senta no ninho e choca 2 dias sem sentir fome; aí nascem de 6 a 12
## pintinhos (não mais que os ovos que sobraram: o jogador pode pegar ovos do
## ninho). Deixa carne de frango.

const APARENCIA_GALINHA := {
	"modelo": "res://modelos/seres/galinha.glb",
	"poses": "ave",
	"animacoes": {
		"parado": {"fps": 1.0}, "andar": {"fps": 9.0}, "correr": {"fps": 16.0},
		"comer": {"fps": 6.0, "quadros": 9, "repete": false}, "dano": {"fps": 14.0, "quadros": 6, "repete": false},
		"atacar": {"fps": 14.0, "quadros": 9, "repete": false}, "chocar": {"fps": 2.0}, "morto": {"fps": 1.0},
	},
}
const VIDA_GALINHA := Porco.VIDA * 0.75
const CARNE := Vector2i(1, 2)
const OVOS_PARA_CHOCAR := 12
const DIAS_CHOCANDO := 2.0
const PINTINHOS := Vector2i(6, 12)

var fecundada := false  ## namorou e está botando os ovos
var ninho: Ninho
var ate_o_ovo := 0.0  ## segundos até o próximo ovo
var chocando := -1.0  ## segundos até nascerem os pintinhos (-1: não está chocando)


func _preparar_especie() -> void:
	vida = VIDA_GALINHA
	vida_max = VIDA_GALINHA
	linguicas = CARNE
	carne = "carne_frango"
	raio_do_corpo = 0.22
	altura_do_corpo = 0.6


func _aparencia() -> Dictionary:
	return APARENCIA_GALINHA


func grupo() -> String:
	return "galinaceo"


func _classe_do_filhote() -> GDScript:
	return Pintinho


func pode_namorar() -> bool:
	return super() and not fecundada


## Depois do namoro: faz o ninho e vai botar o primeiro ovo.
func _ficou_prenhe() -> void:
	fecundada = true
	descanso_do_namoro = 1.0
	ninho = fauna.criar_ninho(global_position)
	ate_o_ovo = 0.0


func _sentir_fome(delta: float) -> void:
	if chocando >= 0.0:
		return  # chocando não sente fome
	super(delta)


func _tempo_de_vida(delta: float) -> void:
	if not fecundada:
		return
	if ninho == null or not is_instance_valid(ninho):
		# o ninho sumiu: perde a ninhada
		fecundada = false
		chocando = -1.0
		if estado in [Estado.INDO_AO_NINHO, Estado.CHOCANDO]:
			_parar()
		return
	if chocando >= 0.0:
		chocando -= delta
		if chocando <= 0.0:
			_nascer_pintinhos()
		elif estado == Estado.PARADO or estado == Estado.PASSEANDO:
			estado = Estado.INDO_AO_NINHO  # volta para o ninho (depois de fugir, por exemplo)
		return
	ate_o_ovo -= delta
	if ate_o_ovo <= 0.0 and estado in [Estado.PARADO, Estado.PASSEANDO, Estado.PROCURANDO]:
		estado = Estado.INDO_AO_NINHO


func _outro_estado(delta: float) -> void:
	match estado:
		Estado.INDO_AO_NINHO:
			if ninho == null or not is_instance_valid(ninho):
				_parar()
				return
			visual.tocar("andar")
			if distancia_ate(ninho.global_position) > 0.35:
				if not andar_para(ninho.global_position, vel_andar * 1.3, delta):
					_parar()
				return
			if chocando < 0.0:
				ninho.por_ovo()
				ate_o_ovo = Porco.dia()
				if ninho.ovos >= OVOS_PARA_CHOCAR:
					chocando = DIAS_CHOCANDO * Porco.dia()
				else:
					_parar()
					return
			estado = Estado.CHOCANDO
		Estado.CHOCANDO:
			visual.tocar("chocar")
			if ninho == null or not is_instance_valid(ninho):
				_parar()


func _nascer_pintinhos() -> void:
	chocando = -1.0
	fecundada = false
	descanso_do_namoro = Porco.DESCANSO_DO_PARTO * Porco.dia()
	var quantos := mini(randi_range(PINTINHOS.x, PINTINHOS.y), ninho.ovos)
	var base := Planeta.base_local(cima())
	for i in quantos:
		var filhote: Leitao = fauna.nascer(Pintinho, cima()) as Leitao
		filhote.colocar_em(ninho.global_position + base.x.rotated(base.y, randf() * TAU) * randf_range(0.2, 0.8))
		filhote.mae = self
	Coracoes.soltar(self, altura_do_corpo + 0.2)
	ninho.queue_free()
	ninho = null
	_parar()


func para_guardar() -> Dictionary:
	var d := super()
	d["fecundada"] = fecundada
	d["ate_o_ovo"] = ate_o_ovo
	d["chocando"] = chocando
	if ninho != null and is_instance_valid(ninho):
		var p := ninho.global_position
		d["ninho"] = [p.x, p.y, p.z]
	return d


func restaurar(d: Dictionary) -> void:
	super(d)
	fecundada = bool(d.get("fecundada", false))
	ate_o_ovo = float(d.get("ate_o_ovo", 0.0))
	chocando = float(d.get("chocando", -1.0))
	var n: Array = d.get("ninho", [])
	if n.size() == 3:
		ninho = fauna.ninho_em(Vector3(n[0], n[1], n[2]))


static func ficha() -> Dictionary:
	return {
		"nome": "Galinha", "tipo": "mansa", "imagem": "docs/imagens/galinha.png",
		"comportamento": "Come, foge e namora como a javali fêmea. Depois do namoro com o galo faz um ninho de grama e bota 1 ovo por dia; com %d ovos choca %d dias sem sentir fome e nascem de %d a %d pintinhos. Os ovos podem ser pegos do ninho (botão direito)." % [OVOS_PARA_CHOCAR, DIAS_CHOCANDO, PINTINHOS.x, PINTINHOS.y],
		"onde": "Nos campos, florestas e savanas, onde tem luz, em bandos de um galo e 2 a 3 galinhas.",
		"dados": [["Vida", VIDA_GALINHA], ["Velocidade andando", "%s m/s" % Porco.VEL_ANDAR], ["Velocidade fugindo", "%s m/s" % Porco.VEL_CORRER],
			["Ovos para chocar", OVOS_PARA_CHOCAR], ["Chocando", "%d dias" % DIAS_CHOCANDO]],
		"deixa": "Carne de frango (%d a %d); ovos no ninho" % [CARNE.x, CARNE.y],
	}


func sons() -> Dictionary:
	return {"voz": "galinha", "voz_a_cada": Vector2(5.0, 15.0), "dor": "galinha"}
