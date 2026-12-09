class_name Galo
extends JavaliMacho
## Galo: o macho dos galináceos, com 25% menos vida que o javali. Revida,
## ataca com bicadas e esporões e briga até a morte com outro galo. Deixa
## carne de frango.

const APARENCIA_GALO := {"modelo": "res://modelos/seres/galo.glb", "poses": "ave", "animacoes": Galinha.APARENCIA_GALINHA["animacoes"]}
const VIDA_GALO := JavaliMacho.VIDA_MACHO * 0.75
const CARNE := Vector2i(1, 2)


func _preparar_especie() -> void:
	super()
	vida = VIDA_GALO
	vida_max = VIDA_GALO
	linguicas = CARNE
	carne = "carne_frango"
	raio_do_corpo = 0.25
	altura_do_corpo = 0.75
	alcance = 1.0
	alcance_do_golpe = 1.5


func _aparencia() -> Dictionary:
	return APARENCIA_GALO


func grupo() -> String:
	return "galinaceo"


func _classe_do_filhote() -> GDScript:
	return Pintinho


static func ficha() -> Dictionary:
	return {
		"nome": "Galo", "tipo": "manso (revida)", "imagem": "docs/imagens/galo.png",
		"comportamento": "Como o javali macho: não foge; atacado, corre atrás de quem bateu e ataca com bicadas. Territorial: dois galos perto brigam até um morrer.",
		"onde": "Nos campos, florestas e savanas, onde tem luz, com 2 a 3 galinhas.",
		"dados": [["Vida", VIDA_GALO], ["Dano", JavaliMacho.DANO], ["Velocidade andando", "%s m/s" % JavaliMacho.VEL_ANDAR_MACHO],
			["Velocidade correndo para atacar", "%s m/s" % JavaliMacho.VEL_ATAQUE], ["Território", "%s m" % JavaliMacho.TERRITORIO]],
		"deixa": "Carne de frango (%d a %d)" % [CARNE.x, CARNE.y],
	}


func sons() -> Dictionary:
	return {"voz": "galinha", "voz_a_cada": Vector2(6.0, 18.0), "dor": "galinha", "canto": "galo"}
