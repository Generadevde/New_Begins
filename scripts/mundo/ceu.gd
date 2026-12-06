class_name Ceu
extends Node3D
## Céu vivo: ciclo de dia e noite, sol, lua, nuvens e estrelas.
## O sol nasce às 6h e se põe às 18h; a lua faz o caminho oposto.
## A luz, a cor do céu e a neblina mudam com a hora.

const DURACAO_DO_DIA := 900.0  ## segundos de verdade para um dia inteiro (15 min)
const DISTANCIA := 360.0  ## a que distância do jogador ficam sol e lua
const DISTANCIA_NUVENS := 330.0
const NUVENS := 5  ## quantas figuras de nuvem existem em arte/ceu/
const QUANTAS_NUVENS := 16
const SHADER_CEU := preload("res://shaders/ceu.gdshader")
const SHADER_SPRITE := preload("res://shaders/sprite_ceu.gdshader")

## Cores de cada momento: luz, luz ambiente, topo do céu, horizonte e neblina.
const DIA := [Color("fff0d2"), Color("b6c4dc"), Color("3d78d0"), Color("bcdcf5"), Color("bcd6ee")]
const POR_DO_SOL := [Color("ffa25a"), Color("d9a08c"), Color("5a4c9c"), Color("ff9248"), Color("eda06a")]
const NOITE := [Color("8fa8ff"), Color("2c3868"), Color("060a22"), Color("1a2450"), Color("121a3c")]

var hora := 8.0  ## de 0 a 24
var acelerado := false  ## segurar T faz o tempo correr, para ver o ciclo

var _ambiente: Environment
var _material_ceu: ShaderMaterial
var _luz: DirectionalLight3D
var _sol: MeshInstance3D
var _lua: MeshInstance3D
var _roda_de_nuvens: Node3D
var _materiais_nuvem: Array[ShaderMaterial] = []
var _espera := 0.0


func _ready() -> void:
	_material_ceu = ShaderMaterial.new()
	_material_ceu.shader = SHADER_CEU
	var abobada := Sky.new()
	abobada.sky_material = _material_ceu
	abobada.radiance_size = Sky.RADIANCE_SIZE_32
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_SKY
	_ambiente.sky = abobada
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_ambiente.fog_enabled = true
	_ambiente.fog_density = 0.007
	_ambiente.fog_sky_affect = 0.0
	var mundo := WorldEnvironment.new()
	mundo.name = "Ambiente"
	mundo.environment = _ambiente
	add_child(mundo)

	_luz = DirectionalLight3D.new()
	_luz.name = "LuzDoCeu"
	_luz.shadow_enabled = true
	_luz.directional_shadow_max_distance = 80.0
	add_child(_luz)

	_sol = _figura("res://arte/ceu/sol.png", 95.0)
	_sol.name = "Sol"
	_lua = _figura("res://arte/ceu/lua.png", 60.0)
	_lua.name = "Lua"
	_criar_nuvens()
	_atualizar()


func _process(delta: float) -> void:
	acelerado = Input.is_physical_key_pressed(KEY_T)
	hora = fposmod(hora + delta * 24.0 / DURACAO_DO_DIA * (60.0 if acelerado else 1.0), 24.0)
	_roda_de_nuvens.rotate_y(delta * 0.004 * (20.0 if acelerado else 1.0))
	# o céu acompanha o jogador, para nunca dar para "chegar" no sol
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position
	# as cores mudam devagar: basta recalcular algumas vezes por segundo
	_espera -= delta
	if _espera <= 0.0 or acelerado:
		_espera = 0.25
		_atualizar()


## Texto da hora, como "08:30".
func hora_em_texto() -> String:
	return "%02d:%02d" % [int(hora), int(fmod(hora, 1.0) * 60.0)]


func _atualizar() -> void:
	var angulo := (hora - 6.0) / 12.0 * PI
	var para_o_sol := Vector3(cos(angulo), sin(angulo), 0.35 * sin(angulo)).normalized()
	var altura := para_o_sol.y  # 1 = sol a pino, 0 = no horizonte, negativo = noite
	var dia := smoothstep(-0.05, 0.3, altura)
	var crepusculo := clampf(1.0 - absf(altura) / 0.3, 0.0, 1.0)

	var cores: Array[Color] = []
	for i in DIA.size():
		cores.append((NOITE[i] as Color).lerp(DIA[i], dia).lerp(POR_DO_SOL[i], crepusculo))

	# de dia a luz vem do sol; de noite, da lua, bem mais fraca
	var de_dia := altura > -0.05
	var origem := para_o_sol if de_dia else -para_o_sol
	# a luz nunca vem rasteira demais, senão o chão fica preto no pôr do sol
	if origem.y < 0.35:
		origem = Vector3(origem.x, 0.35, origem.z).normalized()
	_luz.basis = Basis.looking_at(-origem, Vector3.UP)
	_luz.light_color = cores[0]
	_luz.light_energy = lerpf(0.45, 1.0, smoothstep(0.0, 0.3, altura)) if de_dia else 0.28 * smoothstep(0.05, 0.3, -altura)
	_ambiente.ambient_light_color = cores[1]
	_ambiente.ambient_light_energy = lerpf(0.55, 0.5, dia) + 0.25 * crepusculo
	_ambiente.fog_light_color = cores[4]
	_material_ceu.set_shader_parameter("topo", cores[2])
	_material_ceu.set_shader_parameter("horizonte", cores[3])
	_material_ceu.set_shader_parameter("chao", cores[4])
	_material_ceu.set_shader_parameter("estrelas", 1.0 - smoothstep(-0.25, 0.05, altura))

	_posicionar(_sol, para_o_sol, Color(1.0, lerpf(0.75, 1.0, dia), lerpf(0.55, 1.0, dia)))
	_posicionar(_lua, -para_o_sol, Color(1, 1, 1).lerp(Color(0.75, 0.82, 1.0), dia))
	var tinta := Color(0.3, 0.36, 0.62).lerp(Color(1, 1, 1), dia).lerp(Color(1.0, 0.72, 0.6), crepusculo * 0.8)
	for material in _materiais_nuvem:
		material.set_shader_parameter("tinta", tinta)


## Põe a figura no céu, na direção dada, e some com ela abaixo do horizonte.
func _posicionar(figura: MeshInstance3D, direcao: Vector3, tinta: Color) -> void:
	figura.position = direcao * DISTANCIA
	figura.basis = Basis.looking_at(direcao, Vector3.UP)
	tinta.a = smoothstep(-0.14, -0.02, direcao.y)
	figura.visible = tinta.a > 0.0
	(figura.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("tinta", tinta)


func _figura(caminho: String, largura: float) -> MeshInstance3D:
	var textura: Texture2D = load(caminho)
	var quadro := QuadMesh.new()
	quadro.size = Vector2(largura, largura * textura.get_height() / float(textura.get_width()))
	var material := ShaderMaterial.new()
	material.shader = SHADER_SPRITE
	material.set_shader_parameter("textura", textura)
	quadro.material = material
	var figura := MeshInstance3D.new()
	figura.mesh = quadro
	figura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(figura)
	return figura


func _criar_nuvens() -> void:
	_roda_de_nuvens = Node3D.new()
	_roda_de_nuvens.name = "Nuvens"
	add_child(_roda_de_nuvens)
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 77
	for i in QUANTAS_NUVENS:
		var nuvem := _figura("res://arte/ceu/nuvem_%02d.png" % (i % NUVENS + 1), acaso.randf_range(90.0, 170.0))
		remove_child(nuvem)
		_roda_de_nuvens.add_child(nuvem)
		_materiais_nuvem.append(nuvem.mesh.surface_get_material(0))
		var giro := TAU * (i + acaso.randf_range(-0.3, 0.3)) / QUANTAS_NUVENS
		var subida := deg_to_rad(acaso.randf_range(9.0, 42.0))
		var direcao := Vector3(cos(giro) * cos(subida), sin(subida), sin(giro) * cos(subida))
		nuvem.position = direcao * DISTANCIA_NUVENS
		nuvem.basis = Basis.looking_at(direcao, Vector3.UP)
