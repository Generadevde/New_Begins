class_name Boi
extends JavaliMacho
## Boi: o macho dos bovinos. Vive como o javali macho (revida, ataca, briga
## até a morte com outro boi), com o dobro da vida. Deixa carne bovina e couro (2 a 6).

const APARENCIA_BOI := {"modelo": "res://modelos/seres/boi.glb", "poses": "porco", "animacoes": Porco.APARENCIA["animacoes"]}
const VIDA_BOI := JavaliMacho.VIDA_MACHO * 2.0
const CARNE := Vector2i(1, 4)


func _preparar_especie() -> void:
	super()
	vida = VIDA_BOI
	vida_max = VIDA_BOI
	linguicas = CARNE
	carne = "carne_bovina"
	raio_do_corpo = 0.75
	altura_do_corpo = 1.65
	alcance = 2.4
	alcance_do_golpe = 3.0


func _aparencia() -> Dictionary:
	return APARENCIA_BOI


func grupo() -> String:
	return "bovino"


func _classe_do_filhote() -> GDScript:
	return Bezerro


static func ficha() -> Dictionary:
	return {
		"nome": "Boi", "tipo": "manso (revida)", "imagem": "docs/imagens/boi.png",
		"comportamento": "Como o javali macho: não foge; atacado, corre atrás de quem bateu e ataca com os chifres. Territorial: dois bois perto brigam até um morrer.",
		"onde": "Nos campos, florestas e savanas, onde tem luz, com 2 a 3 vacas.",
		"dados": [["Vida", VIDA_BOI], ["Dano", JavaliMacho.DANO], ["Velocidade andando", "%s m/s" % JavaliMacho.VEL_ANDAR_MACHO],
			["Velocidade correndo para atacar", "%s m/s" % JavaliMacho.VEL_ATAQUE], ["Território", "%s m" % JavaliMacho.TERRITORIO]],
		"deixa": "Carne bovina (%d a %d)" % [CARNE.x, CARNE.y],
	}


func sons() -> Dictionary:
	return {"voz": "vaca", "voz_a_cada": Vector2(12.0, 30.0), "dor": "vaca", "tom": 0.82}
