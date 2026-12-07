class_name Ceu
extends Node3D
## Céu vivo e atmosfera: relógio do mundo, sol, lua, nuvens, estrelas, luz e
## neblina. O sol nasce às 6h e se põe às 18h; a lua faz o caminho oposto.
## Cada período do dia (manhã, dia, entardecer, noite) tem a sua cara,
## descrita num PeriodoDoDia; entre um e outro a mudança é gradual.

const DURACAO_DO_DIA := 900.0  ## segundos de verdade para um dia inteiro (15 min)
const DISTANCIA := 3600.0  ## a que distância do jogador ficam sol e lua: além de qualquer serra
const DISTANCIA_NUVENS := 3300.0
const NUVENS := 5  ## quantas figuras de nuvem existem em arte/ceu/
const QUANTAS_NUVENS := 16
const SHADER_CEU := preload("res://shaders/ceu.gdshader")
const SHADER_SPRITE := preload("res://shaders/sprite_ceu.gdshader")

## Os períodos, na ordem do dia. Vazio = usa os de res://atmosfera/.
@export var periodos: Array[PeriodoDoDia] = []

var atual := PeriodoDoDia.new()  ## a atmosfera deste instante, já misturada
var parado := false  ## relógio parado (ferramenta de depuração)
var hora := 8.0  ## de 0 a 24
var acelerado := false  ## o tempo corre 60 vezes mais rápido (ferramenta do modo dev)

var _ambiente: Environment
var _material_ceu: ShaderMaterial
var _luz: DirectionalLight3D
var _para_o_sol := Vector3.UP  ## nos eixos do céu (que segue o jogador)
## Quanto a câmera está coberta (0 céu aberto, 1 fundo da caverna). Quem mede
## é a Iluminacao; aqui escurece a luz ambiente, apaga o sol e fecha uma
## neblina preta, para a caverna ser escura de verdade.
var coberto := 0.0
var _sol: MeshInstance3D
var _lua: MeshInstance3D
var _roda_de_nuvens: Node3D
var _materiais_nuvem: Array[ShaderMaterial] = []
var _espera := 0.0


func _ready() -> void:
	add_to_group("ceu")
	if periodos.is_empty():
		for arquivo in ["manha", "dia", "entardecer", "noite"]:
			periodos.append(load("res://atmosfera/%s.tres" % arquivo))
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
	_luz.directional_shadow_max_distance = 110.0
	add_child(_luz)

	_sol = _figura("res://arte/ceu/sol.png", 950.0)
	_sol.name = "Sol"
	_lua = _figura("res://arte/ceu/lua.png", 600.0)
	_lua.name = "Lua"
	_criar_nuvens()
	_atualizar()


func _process(delta: float) -> void:
	if not parado:
		hora = fposmod(hora + delta * 24.0 / DURACAO_DO_DIA * (60.0 if acelerado else 1.0), 24.0)
	_roda_de_nuvens.rotate_y(delta * 0.004 * (20.0 if acelerado else 1.0))
	# quem move e orienta o céu é o mundo: ele acompanha o jogador e fica de pé
	# em relação ao chão do lugar
	_material_ceu.set_shader_parameter("cima", global_transform.basis.y)
	# as cores mudam devagar: basta recalcular algumas vezes por segundo
	_espera -= delta
	if _espera <= 0.0 or acelerado or parado:
		_espera = 0.25
		_atualizar()


## Texto da hora, como "08:30".
func hora_em_texto() -> String:
	return "%02d:%02d" % [int(hora), int(fmod(hora, 1.0) * 60.0)]


## Pula o relógio para a hora dada e aplica a atmosfera na hora.
func ir_para(nova_hora: float) -> void:
	hora = fposmod(nova_hora, 24.0)
	_atualizar()


## Mistura dos períodos para uma hora qualquer.
func atmosfera_em(h: float) -> PeriodoDoDia:
	var n := periodos.size()
	for i in n:
		var este := periodos[i]
		var seguinte := periodos[(i + 1) % n]
		if _passou(h, este.pleno_de, este.pleno_ate) <= 1.0:
			return este
		var t := _passou(h, este.pleno_ate, seguinte.pleno_de)
		if t <= 1.0:
			return PeriodoDoDia.misturar(este, seguinte, smoothstep(0.0, 1.0, t))
	return periodos[0]


## Quanto do trecho de `de` até `ate` a hora `h` já andou (0 a 1; maior que 1 = fora).
## Funciona também para trechos que atravessam a meia-noite.
func _passou(h: float, de: float, ate: float) -> float:
	var tamanho := fposmod(ate - de, 24.0)
	if tamanho < 0.001:
		return 2.0
	return fposmod(h - de, 24.0) / tamanho


func _atualizar() -> void:
	atual = atmosfera_em(hora)
	var angulo := (hora - 6.0) / 12.0 * PI
	var para_o_sol := Vector3(cos(angulo), sin(angulo), 0.35 * sin(angulo)).normalized()
	var altura := para_o_sol.y  # 1 = sol a pino, 0 = no horizonte, negativo = noite
	_para_o_sol = para_o_sol

	# de dia a luz vem do sol; de noite, da lua. Na troca, perto do horizonte,
	# a luz direta some por um instante e a luz ambiente segura a cena.
	var de_dia := altura > 0.0
	var origem := para_o_sol if de_dia else -para_o_sol
	if origem.y < 0.18:  # luz baixa = sombras longas, mas nunca rasteira demais
		origem = Vector3(origem.x, 0.18, origem.z).normalized()
	var na_troca := 1.0 - smoothstep(0.0, 0.12, absf(altura))
	_luz.basis = Basis.looking_at(-origem, Vector3.UP)
	_luz.light_color = atual.cor_da_luz
	_luz.light_energy = atual.energia_da_luz * (1.0 - na_troca)
	var aberto := 1.0 - coberto
	_luz.light_energy *= aberto
	_ambiente.ambient_light_color = atual.cor_ambiente.lerp(Color("1a1822"), coberto)
	_ambiente.ambient_light_energy = lerpf(atual.energia_ambiente + 0.2 * na_troca, 0.12, coberto)
	_ambiente.fog_light_color = atual.cor_da_neblina.lerp(Color("050508"), coberto)
	_ambiente.fog_density = lerpf(atual.densidade_da_neblina, 0.045, coberto)
	_ambiente.fog_sky_affect = coberto
	_material_ceu.set_shader_parameter("topo", atual.ceu_topo)
	_material_ceu.set_shader_parameter("horizonte", atual.ceu_horizonte)
	_material_ceu.set_shader_parameter("chao", atual.cor_da_neblina)
	_material_ceu.set_shader_parameter("estrelas", atual.estrelas)

	var cor_do_sol := Color.WHITE.lerp(atual.cor_da_luz, 0.6)
	_posicionar(_sol, para_o_sol, cor_do_sol)
	_posicionar(_lua, -para_o_sol, Color.WHITE)
	for material in _materiais_nuvem:
		material.set_shader_parameter("tinta", atual.tinta_das_nuvens)


## Para onde está o sol, no mundo (de noite fica abaixo do horizonte).
func direcao_do_sol() -> Vector3:
	return (global_basis * _para_o_sol).normalized()


## Quanto de luz do dia: 0 de noite, 1 de dia, passando devagar no
## amanhecer e no anoitecer.
func luz_do_dia() -> float:
	return smoothstep(-0.05, 0.25, _para_o_sol.y)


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
		var nuvem := _figura("res://arte/ceu/nuvem_%02d.png" % (i % NUVENS + 1), acaso.randf_range(900.0, 1700.0))
		remove_child(nuvem)
		_roda_de_nuvens.add_child(nuvem)
		_materiais_nuvem.append(nuvem.mesh.surface_get_material(0))
		var giro := TAU * (i + acaso.randf_range(-0.3, 0.3)) / QUANTAS_NUVENS
		var subida := deg_to_rad(acaso.randf_range(9.0, 42.0))
		var direcao := Vector3(cos(giro) * cos(subida), sin(subida), sin(giro) * cos(subida))
		nuvem.position = direcao * DISTANCIA_NUVENS
		nuvem.basis = Basis.looking_at(direcao, Vector3.UP)
