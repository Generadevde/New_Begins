extends Node3D
## Monta o primeiro campo: céu, luz, neblina, terreno, vegetação e o jogador.

const SEMENTE := 2026

var jogador: Jogador


func _ready() -> void:
	_criar_ceu_e_luz()
	var terreno := Terreno.new()
	terreno.name = "Terreno"
	add_child(terreno)
	terreno.gerar(SEMENTE)
	var vegetacao := Vegetacao.new()
	vegetacao.name = "Vegetacao"
	add_child(vegetacao)
	vegetacao.plantar(terreno, SEMENTE)
	jogador = Jogador.new()
	jogador.name = "Jogador"
	add_child(jogador)
	var x := Terreno.centro_do_caminho(0.0)
	jogador.position = Vector3(x, terreno.altura(x, 0.0) + 0.5, 0.0)


func _criar_ceu_e_luz() -> void:
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color("3d78d0")
	ceu.sky_horizon_color = Color("bcdcf5")
	ceu.sky_curve = 0.12
	ceu.ground_horizon_color = Color("bcdcf5")
	ceu.ground_bottom_color = Color("7a9a66")
	ceu.sun_angle_max = 12.0
	var abobada := Sky.new()
	abobada.sky_material = ceu

	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = abobada
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("b6c4dc")
	ambiente.ambient_light_energy = 0.5
	ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color("bcd6ee")
	ambiente.fog_density = 0.007
	ambiente.fog_sky_affect = 0.15
	var mundo := WorldEnvironment.new()
	mundo.name = "Ambiente"
	mundo.environment = ambiente
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-48.0, -140.0, 0.0)
	sol.light_color = Color("fff0d2")
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 80.0
	add_child(sol)
