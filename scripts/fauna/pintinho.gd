class_name Pintinho
extends Leitao
## Pintinho: o filhote dos galináceos, uma bolinha amarela. Anda perto da
## mãe e em 7 dias vira galo ou galinha (metade de chance cada).

const APARENCIA_PINTINHO := {"modelo": "res://modelos/seres/pintinho.glb", "poses": "ave", "animacoes": Galinha.APARENCIA_GALINHA["animacoes"]}
const VIDA_PINTINHO := Leitao.VIDA_LEITAO * 0.75


func _preparar_especie() -> void:
	super()
	vida = VIDA_PINTINHO
	vida_max = VIDA_PINTINHO
	carne = "carne_frango"
	raio_do_corpo = 0.12
	altura_do_corpo = 0.3


func _aparencia() -> Dictionary:
	return APARENCIA_PINTINHO


func grupo() -> String:
	return "galinaceo"


func _adultos() -> Array:
	return [Galo, Galinha]


static func ficha() -> Dictionary:
	return {
		"nome": "Pintinho", "tipo": "manso", "imagem": "docs/imagens/pintinho.png",
		"comportamento": "Filhote dos galináceos: anda perto da mãe, come e foge como ela. Em %d dias vira galo ou galinha, metade de chance cada." % Porco.CRESCER,
		"onde": "Nasce do ninho, %d dias depois de a galinha juntar %d ovos." % [Galinha.DIAS_CHOCANDO, Galinha.OVOS_PARA_CHOCAR],
		"dados": [["Vida", VIDA_PINTINHO], ["Velocidade andando", "%s m/s" % Leitao.VEL_ANDAR_LEITAO], ["Vira adulto em", "%d dias" % Porco.CRESCER]],
		"deixa": "Carne de frango (1)",
	}


func sons() -> Dictionary:
	return {"voz": "pintinho", "voz_a_cada": Vector2(2.0, 6.0), "dor": "pintinho"}
