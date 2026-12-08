class_name Ceu
extends Node3D
## Céu vivo e atmosfera: relógio do mundo, sol, lua, nuvens, estrelas, luz e
## neblina. O sol nasce às 6h e se põe às 18h. A lua tem fases: um ciclo de
## FASES_DA_LUA dias; cheia, ela passa do lado oposto ao sol (nasce no pôr do
## sol), e nova, junto dele. Sol e lua são desenhados no próprio céu
## (shaders/ceu.gdshader) e cada um tem a sua luz, que nasce e se apaga
## devagar com a altura dele. As nuvens são 3D, low poly, iluminadas pelo
## sol. Cada período do dia (manhã, dia, entardecer, noite) tem a sua cara,
## descrita num PeriodoDoDia; entre um e outro a mudança é gradual. De manhã
## cedo sobe uma neblina (mais densa, e a NevoaRasteira no chão).

const DURACAO_DO_DIA := 900.0  ## segundos de verdade para um dia inteiro (15 min)
const QUANTAS_NUVENS := 34
const RAIO_DAS_NUVENS := 2000.0  ## até onde, em volta do jogador, ficam as nuvens
const ALTURA_DAS_NUVENS := Vector2(260.0, 420.0)
const FASES_DA_LUA := 8.0  ## dias de uma lua cheia à outra
const LUZ_DA_LUA := 0.45  ## força da luz da lua cheia lá no alto
const SHADER_CEU := preload("res://shaders/ceu.gdshader")
const SHADER_NUVEM := preload("res://shaders/nuvem.gdshader")

## Os períodos, na ordem do dia. Vazio = usa os de res://atmosfera/.
@export var periodos: Array[PeriodoDoDia] = []

var atual := PeriodoDoDia.new()  ## a atmosfera deste instante, já misturada
var parado := false  ## relógio parado (ferramenta de depuração)
var hora := 8.0  ## de 0 a 24
var dias := 0  ## dias que já passaram (para as fases da lua)
var neblina_da_manha := 0.0  ## 0 a 1: a neblina do amanhecer (a NevoaRasteira lê daqui)
var acelerado := false  ## o tempo corre 60 vezes mais rápido (ferramenta do modo dev)
## Noite vermelha (0 a 1, passa devagar): lua cheia e vermelha, céu puxando
## para o vermelho, sem vento e as nuvens paradas. Quem liga é o Perigo.
var vermelha := 0.0
var noite_vermelha := false

var _ambiente: Environment
var _material_ceu: ShaderMaterial
var _luz: DirectionalLight3D
var _para_o_sol := Vector3.UP  ## nos eixos do céu (que segue o jogador)
## Quanto a câmera está coberta (0 céu aberto, 1 fundo da caverna). Quem mede
## é a Iluminacao; aqui escurece a luz ambiente, apaga o sol e fecha uma
## neblina preta, para a caverna ser escura de verdade.
var coberto := 0.0
var _luz_lua: DirectionalLight3D
var _para_a_lua := Vector3.DOWN
var _roda_de_nuvens: Node3D
var _material_nuvem: ShaderMaterial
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

	_luz_lua = DirectionalLight3D.new()
	_luz_lua.name = "LuzDaLua"
	_luz_lua.light_color = Color(0.62, 0.68, 0.95)
	_luz_lua.shadow_enabled = false
	add_child(_luz_lua)

	_criar_nuvens()
	_atualizar()


func _process(delta: float) -> void:
	if not parado:
		var nova := hora + delta * 24.0 / DURACAO_DO_DIA * (60.0 if acelerado else 1.0)
		if nova >= 24.0:
			dias += 1
		hora = fposmod(nova, 24.0)
	vermelha = move_toward(vermelha, 1.0 if noite_vermelha else 0.0, delta * 0.08)
	RenderingServer.global_shader_parameter_set("forca_do_vento", 1.0 - vermelha)
	_roda_de_nuvens.rotate_y(delta * 0.004 * (20.0 if acelerado else 1.0) * (1.0 - vermelha))
	# quem move e orienta o céu é o mundo: ele acompanha o jogador e fica de pé
	# em relação ao chão do lugar
	_material_ceu.set_shader_parameter("cima", global_transform.basis.y)
	_material_ceu.set_shader_parameter("sol", direcao_do_sol())
	_material_ceu.set_shader_parameter("lua", (global_basis * _para_a_lua).normalized())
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
	var para_o_sol := _no_ceu(angulo)
	_para_o_sol = para_o_sol
	# a lua: cheia (fase 0) do lado oposto ao sol; a cada dia atrasa um pouco
	var fase := fposmod((dias + hora / 24.0) / FASES_DA_LUA, 1.0)
	if noite_vermelha or vermelha > 0.0:
		fase = 0.0  # na noite vermelha a lua está sempre cheia
	_para_a_lua = _no_ceu(angulo + PI + fase * TAU)
	var cheia := 0.5 + 0.5 * cos(fase * TAU)  # quanto da lua está iluminado
	var alt_sol := para_o_sol.y
	var alt_lua := _para_a_lua.y
	var aberto := 1.0 - coberto

	# cada um tem a sua luz, que acende e apaga devagar com a altura dele
	# (nada de troca de repente no pôr do sol)
	_luz.basis = Basis.looking_at(-_rente(para_o_sol), Vector3.UP)
	_luz.light_color = atual.cor_da_luz
	_luz.light_energy = maxf(atual.energia_da_luz, 0.9) * smoothstep(-0.03, 0.32, alt_sol) * aberto
	_luz.visible = _luz.light_energy > 0.001
	_luz_lua.basis = Basis.looking_at(-_rente(_para_a_lua), Vector3.UP)
	_luz_lua.light_color = Color(0.62, 0.68, 0.95).lerp(Color(0.95, 0.25, 0.18), vermelha)
	_luz_lua.light_energy = LUZ_DA_LUA * (0.25 + 0.75 * cheia) * smoothstep(-0.03, 0.3, alt_lua) \
		* (1.0 - smoothstep(-0.2, 0.05, alt_sol)) * aberto
	_luz_lua.visible = _luz_lua.light_energy > 0.001

	# neblina do amanhecer: sobe às 4h30, fica forte das 5h45 às 6h45 e some até as 8h30
	neblina_da_manha = smoothstep(4.5, 5.75, hora) * (1.0 - smoothstep(6.75, 8.5, hora))
	var cor_da_neblina := atual.cor_da_neblina.lerp(atual.ceu_horizonte.lightened(0.25), neblina_da_manha * 0.7)

	var noite := 1.0 - smoothstep(-0.2, 0.05, alt_sol)
	var sangue := vermelha * noite
	_ambiente.ambient_light_color = atual.cor_ambiente.lerp(Color("4a1612"), sangue * 0.6).lerp(Color("1a1822"), coberto)
	cor_da_neblina = cor_da_neblina.lerp(Color("3a100c"), sangue * 0.7)
	_ambiente.ambient_light_energy = lerpf(atual.energia_ambiente, 0.12, coberto)
	_ambiente.fog_light_color = cor_da_neblina
	_ambiente.fog_density = atual.densidade_da_neblina * (1.0 + 4.0 * neblina_da_manha)
	_material_ceu.set_shader_parameter("topo", atual.ceu_topo.lerp(Color("1c0606"), sangue * 0.8))
	_material_ceu.set_shader_parameter("horizonte", atual.ceu_horizonte.lerp(Color("5a140c"), sangue * 0.75))
	_material_ceu.set_shader_parameter("vermelha", vermelha)
	_material_ceu.set_shader_parameter("chao", cor_da_neblina)
	_material_ceu.set_shader_parameter("estrelas", atual.estrelas)
	_material_ceu.set_shader_parameter("cor_do_sol", Color.WHITE.lerp(atual.cor_da_luz, 0.7))
	_material_ceu.set_shader_parameter("neblina", neblina_da_manha)
	_material_ceu.set_shader_parameter("cor_da_neblina", cor_da_neblina)

	# nuvens: o lado do sol na cor da luz da hora, o outro mais escuro; de noite, a lua
	var de_quem := para_o_sol if alt_sol > -0.05 else _para_a_lua
	var forca := clampf(smoothstep(-0.12, 0.25, alt_sol) + 0.35 * cheia * smoothstep(0.0, 0.3, alt_lua) * (1.0 - smoothstep(-0.2, 0.05, alt_sol)), 0.0, 1.0)
	var clara := atual.tinta_das_nuvens
	_material_nuvem.set_shader_parameter("sol", (global_basis * de_quem).normalized())
	_material_nuvem.set_shader_parameter("cor_luz", clara.lerp(atual.ceu_topo, 0.15) * lerpf(0.35, 1.0, forca))
	_material_nuvem.set_shader_parameter("cor_sombra", clara.darkened(0.42).lerp(atual.ceu_topo, 0.35) * lerpf(0.4, 1.0, forca))
	_material_nuvem.set_shader_parameter("horizonte", atual.ceu_horizonte.lerp(cor_da_neblina, neblina_da_manha))


## Direção no céu (eixos do céu) para um ângulo do caminho do sol: nasce no
## leste (x), passa alto e um pouco ao sul (z) e se põe no oeste.
func _no_ceu(angulo: float) -> Vector3:
	return Vector3(cos(angulo), sin(angulo), 0.35 * sin(angulo)).normalized()


## A luz nunca vem rasteira demais (sombras longas, mas não infinitas).
func _rente(direcao: Vector3) -> Vector3:
	if direcao.y < 0.18:
		return Vector3(direcao.x, 0.18, direcao.z).normalized()
	return direcao


## Para onde está o sol, no mundo (de noite fica abaixo do horizonte).
func direcao_do_sol() -> Vector3:
	return (global_basis * _para_o_sol).normalized()


## Quanto de luz do dia: 0 de noite, 1 de dia, passando devagar no
## amanhecer e no anoitecer.
func luz_do_dia() -> float:
	return smoothstep(-0.05, 0.25, _para_o_sol.y)


func _criar_nuvens() -> void:
	_roda_de_nuvens = Node3D.new()
	_roda_de_nuvens.name = "Nuvens"
	add_child(_roda_de_nuvens)
	_material_nuvem = ShaderMaterial.new()
	_material_nuvem.shader = SHADER_NUVEM
	_material_nuvem.set_shader_parameter("longe_de", RAIO_DAS_NUVENS * 0.45)
	_material_nuvem.set_shader_parameter("longe_ate", RAIO_DAS_NUVENS * 1.15)
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 77
	var formas: Array[ArrayMesh] = []
	for i in 6:
		formas.append(_forma_de_nuvem(acaso))
	for i in QUANTAS_NUVENS:
		var nuvem := MeshInstance3D.new()
		nuvem.mesh = formas[i % formas.size()]
		nuvem.material_override = _material_nuvem
		nuvem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var giro := acaso.randf() * TAU
		var longe := sqrt(acaso.randf()) * RAIO_DAS_NUVENS
		nuvem.position = Vector3(cos(giro) * longe, acaso.randf_range(ALTURA_DAS_NUVENS.x, ALTURA_DAS_NUVENS.y), sin(giro) * longe)
		nuvem.rotation.y = acaso.randf() * TAU
		nuvem.scale = Vector3.ONE * acaso.randf_range(0.7, 1.5)
		_roda_de_nuvens.add_child(nuvem)


## Uma nuvem low poly: bolotas facetadas juntas, de base achatada.
func _forma_de_nuvem(acaso: RandomNumberGenerator) -> ArrayMesh:
	var bola := SphereMesh.new()
	bola.radial_segments = 7
	bola.rings = 4
	var dados := bola.get_mesh_arrays()
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # faces chapadas
	var comprimento := acaso.randf_range(140.0, 280.0)
	for b in acaso.randi_range(6, 11):
		var t := acaso.randf_range(-1.0, 1.0)
		var raio := acaso.randf_range(32.0, 62.0) * (1.0 - 0.45 * absf(t))
		var meio := Vector3(t * comprimento * 0.5, acaso.randf_range(-6.0, 16.0) * (1.0 - absf(t)), acaso.randf_range(-0.3, 0.3) * comprimento * 0.45)
		var giro := Basis(Vector3.UP, acaso.randf() * TAU)
		for k in indices.size():
			var v := pontos[indices[k]] * 2.0 * raio
			if v.y < 0.0:
				v.y *= 0.35  # base achatada
			st.add_vertex(meio + giro * v)
	st.generate_normals()
	return st.commit()
