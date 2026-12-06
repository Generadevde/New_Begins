class_name Vegetacao
extends Node3D
## Planta árvores, arbustos, capim e flores pelo terreno, como sprites em pé.
## Cada tipo vira um único MultiMesh, então milhares de plantas custam pouco.

const SHADER := preload("res://shaders/sprite_mundo.gdshader")

## altura em metros, balanço do vento, quanto afunda no chão, raio do tronco
## (0 = não bloqueia o jogador) e quantidade a plantar.
const TIPOS := {
	"carvalho": {"textura": "res://arte/arvores/carvalho_02.png", "altura": 9.0, "balanco": 0.05, "afunda": 0.25, "tronco": 0.9, "quantidade": 70},
	"pinheiro": {"textura": "res://arte/arvores/pinheiro_01.png", "altura": 11.0, "balanco": 0.05, "afunda": 0.15, "tronco": 0.5, "quantidade": 60},
	"arvore_outono": {"textura": "res://arte/arvores/arvore_outono_01.png", "altura": 12.0, "balanco": 0.05, "afunda": 0.15, "tronco": 0.4, "quantidade": 18},
	"arbusto": {"textura": "res://arte/vegetacao/arbusto_01.png", "altura": 1.7, "balanco": 0.03, "afunda": 0.05, "tronco": 0.0, "quantidade": 140},
	"capim": {"textura": "res://arte/vegetacao/capim_01.png", "altura": 0.8, "balanco": 0.06, "afunda": 0.03, "tronco": 0.0, "quantidade": 2600},
	"flores": {"textura": "res://arte/vegetacao/flores_01.png", "altura": 0.55, "balanco": 0.02, "afunda": 0.04, "tronco": 0.0, "quantidade": 420},
}

var _terreno: Terreno
var _acaso := RandomNumberGenerator.new()
var _bosque := FastNoiseLite.new()
var arvores: Array[Vector2] = []  ## onde há árvore (x, z), para o mapa


func plantar(terreno: Terreno, semente: int) -> void:
	_terreno = terreno
	_acaso.seed = semente
	_bosque.seed = semente + 3
	_bosque.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bosque.frequency = 0.018
	var troncos := StaticBody3D.new()
	troncos.name = "Troncos"
	add_child(troncos)
	for nome in TIPOS:
		_plantar_tipo(nome, TIPOS[nome], troncos)


func _plantar_tipo(nome: String, tipo: Dictionary, troncos: StaticBody3D) -> void:
	var textura: Texture2D = load(tipo["textura"])
	var altura: float = tipo["altura"]
	var largura := altura * textura.get_width() / float(textura.get_height())
	var eh_arvore: bool = tipo["tronco"] > 0.0
	var lugares: Array[Transform3D] = []
	var tentativas := 0
	while lugares.size() < int(tipo["quantidade"]) and tentativas < int(tipo["quantidade"]) * 40:
		tentativas += 1
		var limite := Terreno.TAMANHO / 2.0 - 3.0
		var x := _acaso.randf_range(-limite, limite)
		var z := _acaso.randf_range(-limite, limite)
		if not _serve(nome, eh_arvore, x, z):
			continue
		var escala := _acaso.randf_range(0.8, 1.25)
		var base := Basis().scaled(Vector3.ONE * escala)
		lugares.append(Transform3D(base, Vector3(x, _terreno.altura(x, z), z)))
		if eh_arvore:
			arvores.append(Vector2(x, z))
			var forma := CylinderShape3D.new()
			forma.radius = float(tipo["tronco"]) * escala
			forma.height = 5.0
			var colisao := CollisionShape3D.new()
			colisao.shape = forma
			colisao.position = Vector3(x, _terreno.altura(x, z) + 2.5, z)
			troncos.add_child(colisao)

	var quadro := QuadMesh.new()
	quadro.size = Vector2(largura, altura)
	quadro.center_offset = Vector3(0.0, altura / 2.0 - float(tipo["afunda"]), 0.0)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("textura", textura)
	material.set_shader_parameter("balanco", float(tipo["balanco"]) * altura)
	quadro.material = material

	var conjunto := MultiMesh.new()
	conjunto.transform_format = MultiMesh.TRANSFORM_3D
	conjunto.mesh = quadro
	conjunto.instance_count = lugares.size()
	for i in lugares.size():
		conjunto.set_instance_transform(i, lugares[i])
	var visual := MultiMeshInstance3D.new()
	visual.name = nome.capitalize()
	visual.multimesh = conjunto
	visual.extra_cull_margin = largura
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if eh_arvore else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)


## Diz se o ponto serve para esse tipo de planta.
func _serve(nome: String, eh_arvore: bool, x: float, z: float) -> bool:
	var terra := _terreno.terra_em(x, z)
	var do_inicio := Vector2(x, z).length()
	var bosque := _bosque.get_noise_2d(x, z) * 0.5 + 0.5
	if eh_arvore:
		if terra > 0.05 or do_inicio < 9.0 or bosque < 0.42:
			return false
		if absf(x - Terreno.centro_do_caminho(z)) < 5.0:
			return false
		for outra in arvores:
			if outra.distance_squared_to(Vector2(x, z)) < 30.0:
				return false
		return true
	if terra > 0.3 or do_inicio < 2.0:
		return false
	if nome == "flores":
		return bosque < 0.5  # flores preferem as clareiras
	return true
