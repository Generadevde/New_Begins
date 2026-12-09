class_name Vaca
extends Porco
## Vaca: a fêmea dos bovinos. Vive como a javali fêmea (come, foge, namora,
## fica prenhe e dá cria), com o dobro da vida. Deixa carne bovina e couro (2 a 6).

const APARENCIA_VACA := {"modelo": "res://modelos/seres/vaca.glb", "poses": "porco", "animacoes": Porco.APARENCIA["animacoes"]}
const VIDA_VACA := Porco.VIDA * 2.0
const CARNE := Vector2i(2, 5)


func _preparar_especie() -> void:
	vida = VIDA_VACA
	vida_max = VIDA_VACA
	linguicas = CARNE
	carne = "carne_bovina"
	raio_do_corpo = 0.7
	altura_do_corpo = 1.5


func _aparencia() -> Dictionary:
	return APARENCIA_VACA


func grupo() -> String:
	return "bovino"


func _classe_do_filhote() -> GDScript:
	return Bezerro


static func ficha() -> Dictionary:
	return {
		"nome": "Vaca", "tipo": "manso", "imagem": "docs/imagens/vaca.png",
		"comportamento": "Como a javali fêmea: passeia, come capim e flores, foge apanhando. Bem e cheia, namora com o boi (corações) e em %d a %d dias nasce um bezerro." % [Porco.GESTACAO.x, Porco.GESTACAO.y],
		"onde": "Nos campos, florestas e savanas, onde tem luz, em bandos de um boi e 2 a 3 vacas.",
		"dados": [["Vida", VIDA_VACA], ["Velocidade andando", "%s m/s" % Porco.VEL_ANDAR], ["Velocidade fugindo", "%s m/s" % Porco.VEL_CORRER],
			["Enxerga comida a", "%s m" % Porco.ALCANCE_DO_FARO], ["Gestação", "%d a %d dias" % [Porco.GESTACAO.x, Porco.GESTACAO.y]]],
		"deixa": "Carne bovina (%d a %d)" % [CARNE.x, CARNE.y],
	}


func sons() -> Dictionary:
	return {"voz": "vaca", "voz_a_cada": Vector2(10.0, 28.0), "dor": "vaca"}
