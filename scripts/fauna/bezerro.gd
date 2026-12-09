class_name Bezerro
extends Leitao
## Bezerro: o filhote dos bovinos. Anda perto da mãe e em 7 dias vira boi ou
## vaca (metade de chance cada).

const APARENCIA_BEZERRO := {"modelo": "res://modelos/seres/bezerro.glb", "poses": "porco", "animacoes": Porco.APARENCIA["animacoes"]}
const VIDA_BEZERRO := Leitao.VIDA_LEITAO * 2.0


func _preparar_especie() -> void:
	super()
	vida = VIDA_BEZERRO
	vida_max = VIDA_BEZERRO
	carne = "carne_bovina"
	raio_do_corpo = 0.4
	altura_do_corpo = 0.85


func _aparencia() -> Dictionary:
	return APARENCIA_BEZERRO


func grupo() -> String:
	return "bovino"


func _adultos() -> Array:
	return [Boi, Vaca]


static func ficha() -> Dictionary:
	return {
		"nome": "Bezerro", "tipo": "manso", "imagem": "docs/imagens/bezerro.png",
		"comportamento": "Filhote dos bovinos: anda perto da mãe, come e foge como ela. Em %d dias vira boi ou vaca, metade de chance cada." % Porco.CRESCER,
		"onde": "Nasce da vaca, de %d a %d dias depois do namoro." % [Porco.GESTACAO.x, Porco.GESTACAO.y],
		"dados": [["Vida", VIDA_BEZERRO], ["Velocidade andando", "%s m/s" % Leitao.VEL_ANDAR_LEITAO], ["Vira adulto em", "%d dias" % Porco.CRESCER]],
		"deixa": "Carne bovina (1)",
	}


func sons() -> Dictionary:
	return {"voz": "bezerro", "voz_a_cada": Vector2(8.0, 20.0), "dor": "bezerro"}
