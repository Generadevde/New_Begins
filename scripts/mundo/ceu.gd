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
const QUANTAS_NUVENS := 72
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
## O tempo de cada lugar (nuvens carregadas, cortinas de chuva, céu fechado,
## relâmpago). Quem cria é o mundo.
var clima: Clima
var _nuvens: Array[MeshInstance3D] = []
var _cortinas: Array[MeshInstance3D] = []
var _escala_das_nuvens: Array[float] = []
var _material_cortina: ShaderMaterial
var _meteoro_t := -1.0
var _proximo_meteoro := 20.0 if not OS.has_environment("NB_METEORO") else 3.0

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
var _energia_ambiente := 1.0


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
	_criar_cinzas()
	_atualizar()


func _process(delta: float) -> void:
	if not parado:
		var nova := hora + delta * 24.0 / DURACAO_DO_DIA * (60.0 if acelerado else 1.0)
		if nova >= 24.0:
			dias += 1
		hora = fposmod(nova, 24.0)
	vermelha = move_toward(vermelha, 1.0 if noite_vermelha else 0.0, delta * 0.08)
	var vento := clima.vento_aqui if clima != null else 1.0
	_roda_de_nuvens.rotate_y(delta * 0.004 * (20.0 if acelerado else 1.0) * (1.0 - vermelha) * (0.6 + vento))
	_estrelas_cadentes(delta)
	_mexer_cinzas()
	if clima != null:
		_material_ceu.set_shader_parameter("arco_iris", clima.arco_iris)
		# o relâmpago acende o céu e as nuvens na hora (não espera o _atualizar)
		_material_ceu.set_shader_parameter("relampago", clima.clarao)
		_material_nuvem.set_shader_parameter("clarao", clima.clarao)
		_material_cortina.set_shader_parameter("clarao", clima.clarao)
		_ambiente.ambient_light_energy = _energia_ambiente + clima.clarao * 1.6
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


## O clima do ciclo das hordas (Perigo põe a cada quadro):
## tensão 0 a 1 nos dias antes da noite vermelha (névoa, céu fechado, cor
## lavada); vitória 0 a 1 na manhã depois dela (amanhecer dourado e limpo).
var tensao := 0.0
var vitoria := 0.0


func _atualizar() -> void:
	atual = _no_ciclo(atmosfera_em(hora))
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
	# céu fechado: nuvens carregadas tapam o sol e deixam tudo cinza
	var fechado := 0.0
	var chuva := 0.0
	var tempestade := 0.0
	if clima != null:
		fechado = smoothstep(0.35, 1.0, clima.nuvens_aqui) * 0.55 + clima.chuva_aqui * 0.35 + clima.tempestade_aqui * 0.1
		chuva = clima.chuva_aqui
		tempestade = clima.tempestade_aqui
	# a tensão antes da noite vermelha fecha o céu; a vitória abre
	fechado = maxf(fechado, tensao * 0.5) * (1.0 - vitoria)

	# cada um tem a sua luz, que acende e apaga devagar com a altura dele
	# (nada de troca de repente no pôr do sol)
	_luz.basis = Basis.looking_at(-_rente(para_o_sol), Vector3.UP)
	_luz.light_energy = maxf(atual.energia_da_luz, 0.9) * smoothstep(-0.03, 0.32, alt_sol) * aberto * (1.0 - 0.72 * fechado)
	_luz.light_color = atual.cor_da_luz.lerp(Color(0.78, 0.8, 0.86), fechado * 0.6)
	_luz.visible = _luz.light_energy > 0.001
	_luz_lua.basis = Basis.looking_at(-_rente(_para_a_lua), Vector3.UP)
	_luz_lua.light_color = Color(0.62, 0.68, 0.95).lerp(Color(0.95, 0.25, 0.18), vermelha)
	_luz_lua.light_energy = LUZ_DA_LUA * (0.25 + 0.75 * cheia) * smoothstep(-0.03, 0.3, alt_lua) \
		* (1.0 - smoothstep(-0.2, 0.05, alt_sol)) * aberto * (1.0 + 0.9 * vermelha)
	# sem lua (lua nova, ou já posta no fim da madrugada): uma luz fraca de
	# estrelas vem do alto, para a noite não ficar preta (ele reclamou que
	# depois da meia-noite não se via nada)
	var noite_aqui := 1.0 - smoothstep(-0.2, 0.05, alt_sol)
	var minimo := LUZ_DA_LUA * 0.8 * noite_aqui * (1.0 - 0.6 * coberto)
	if _luz_lua.light_energy < minimo:
		var falta := clampf(1.0 - _luz_lua.light_energy / maxf(minimo, 0.0001), 0.0, 1.0)
		var de_cima := _no_ceu(PI * 0.42)
		var rumo := (-_rente(_para_a_lua)).normalized().slerp((-_rente(de_cima)).normalized(), falta)
		_luz_lua.basis = Basis.looking_at(rumo.normalized(), Vector3.UP)
		_luz_lua.light_color = _luz_lua.light_color.lerp(Color(0.55, 0.6, 0.85), falta)
		_luz_lua.light_energy = minimo
	_luz_lua.visible = _luz_lua.light_energy > 0.001

	# neblina do amanhecer: sobe às 4h30, fica forte das 5h45 às 6h45 e some até as 8h30
	neblina_da_manha = smoothstep(4.5, 5.75, hora) * (1.0 - smoothstep(6.75, 8.5, hora)) * maxf(neblina_do_dia(), tensao) * (1.0 - vitoria)
	var cor_da_neblina := atual.cor_da_neblina.lerp(atual.ceu_horizonte.lightened(0.25), neblina_da_manha * 0.7)

	var noite := 1.0 - smoothstep(-0.2, 0.05, alt_sol)
	var sangue := vermelha * noite
	_ambiente.ambient_light_color = atual.cor_ambiente.lerp(Color("8c3424"), sangue * 0.65).lerp(Color("1a1822"), coberto)
	cor_da_neblina = cor_da_neblina.lerp(Color("6e2016"), sangue * 0.7)
	# chuva: a neblina fecha e fica cinza-azulada (a cor do dia, apagada)
	var cinza := Color(0.4, 0.43, 0.48).lerp(atual.ceu_horizonte, 0.12).lerp(Color(0.2, 0.22, 0.26), tempestade * 0.6) * lerpf(0.22, 1.0, luz_do_dia())
	cor_da_neblina = cor_da_neblina.lerp(cinza, minf(fechado * 1.1, 0.95))
	_energia_ambiente = lerpf(atual.energia_ambiente, 0.12, coberto) * (1.0 - 0.35 * fechado - 0.2 * tempestade)
	# lua baixa ou fina (o fim da madrugada): o céu estrelado clareia um pouco,
	# para a noite não ficar preta de não enxergar nada
	var falta_de_lua := 1.0 - clampf(_luz_lua.light_energy / (LUZ_DA_LUA * 0.6), 0.0, 1.0)
	_energia_ambiente *= 1.0 + 0.3 * noite * falta_de_lua
	# a noite vermelha é clara de vermelho (dá para ver a horda chegando)
	_energia_ambiente *= 1.0 + 0.9 * sangue
	_ambiente.ambient_light_energy = _energia_ambiente
	_ambiente.ambient_light_color = _ambiente.ambient_light_color.lerp(Color(0.6, 0.64, 0.72) * atual.cor_ambiente.get_luminance() * 1.4, minf(fechado, 0.9))
	_ambiente.fog_light_color = cor_da_neblina
	_ambiente.fog_density = atual.densidade_da_neblina * (1.0 + 4.0 * neblina_da_manha) * (1.0 + 2.5 * chuva + 2.0 * tempestade)
	var topo := atual.ceu_topo.lerp(Color(0.3, 0.33, 0.38).lerp(Color(0.16, 0.17, 0.2), tempestade) * lerpf(0.12, 1.0, luz_do_dia()), minf(fechado * 1.1, 0.97))
	var horizonte := atual.ceu_horizonte.lerp(cinza, minf(fechado * 1.1, 0.97))
	_material_ceu.set_shader_parameter("topo", topo.lerp(Color("2e0a08"), sangue * 0.8))
	_material_ceu.set_shader_parameter("horizonte", horizonte.lerp(Color("8a2414"), sangue * 0.75))
	_material_ceu.set_shader_parameter("fechado", fechado)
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
	_material_nuvem.set_shader_parameter("horizonte", horizonte.lerp(cor_da_neblina, neblina_da_manha))
	_material_cortina.set_shader_parameter("luz", clampf(luz_do_dia() + 0.1, 0.1, 1.0))
	_material_cortina.set_shader_parameter("cor", cinza.lerp(Color(0.45, 0.5, 0.58), 0.5))
	_tempo_das_nuvens()


## De noite, com céu limpo, de vez em quando uma estrela cadente risca o céu.
func _estrelas_cadentes(delta: float) -> void:
	if _meteoro_t >= 0.0:
		_meteoro_t += delta / 0.9
		if _meteoro_t > 1.0:
			_meteoro_t = -1.0
		_material_ceu.set_shader_parameter("meteoro_t", _meteoro_t)
		return
	if atual.estrelas < 0.3 or (clima != null and clima.nuvens_aqui > 0.8):
		return
	_proximo_meteoro -= delta
	if _proximo_meteoro > 0.0:
		return
	_proximo_meteoro = randf_range(12.0, 45.0) if not OS.has_environment("NB_METEORO") else 2.0
	# nasce alto no céu e cai inclinada
	var giro := randf() * TAU
	var de := Vector3(cos(giro) * 0.6, randf_range(0.55, 0.85), sin(giro) * 0.6).normalized()
	var rumo := Vector3(-sin(giro), -randf_range(0.25, 0.6), cos(giro)) * (1.0 if randf() < 0.5 else -1.0)
	var ate := (de + rumo.normalized() * randf_range(0.18, 0.35)).normalized()
	var de_mundo := (global_basis * de).normalized()
	var ate_mundo := (global_basis * ate).normalized()
	if OS.has_environment("NB_METEORO") and get_viewport().get_camera_3d() != null:
		var olho := -get_viewport().get_camera_3d().global_basis.z
		de_mundo = (olho + get_viewport().get_camera_3d().global_basis.x * 0.15 + get_viewport().get_camera_3d().global_basis.y * 0.1).normalized()
		ate_mundo = (olho - get_viewport().get_camera_3d().global_basis.x * 0.15 - get_viewport().get_camera_3d().global_basis.y * 0.05).normalized()
	_material_ceu.set_shader_parameter("meteoro_de", de_mundo)
	_material_ceu.set_shader_parameter("meteoro_ate", ate_mundo)
	_meteoro_t = 0.0
	if OS.has_environment("NB_METEORO"):
		print("METEORO NASCEU")


## Cada nuvem toma o tempo do lugar embaixo dela: some no céu limpo, cresce e
## escurece onde vai chover, e a de chuva ganha a cortina de chuva embaixo.
func _tempo_das_nuvens() -> void:
	if clima == null or clima.gerador == null:
		return
	var R := clima.gerador.raio
	for i in _nuvens.size():
		var n := _nuvens[i]
		var mundo := n.global_position
		var dir := mundo.normalized()
		var nuvem := clima.nuvens_em(dir)
		var chuva := clima.chuva_em(dir)
		var tempestade := clima.tempestade_em(dir)
		var parte := float(i) / _nuvens.size()  # mais nuvens no céu quanto mais carregado
		n.visible = nuvem > parte * 0.85 + 0.08
		n.scale = Vector3.ONE * _escala_das_nuvens[i] * (0.6 + 0.9 * nuvem + 0.4 * tempestade) * Vector3(1.0, 0.8 + 0.6 * tempestade, 1.0)
		n.set_instance_shader_parameter("carregada", chuva * 1.05 + tempestade * 0.4)
		var c := _cortinas[i]
		c.visible = n.visible and chuva > 0.25 and clima.gerador.temperatura(dir, 0.0) >= Clima.FRIO_DA_NEVE
		if c.visible:
			# do pé da nuvem até o chão lá longe (que fica mais baixo: o planeta é redondo)
			var d := Vector2(n.position.x, n.position.z).length()
			var desce := n.position.y + d * d / (2.0 * R) + 40.0
			c.position = Vector3(n.position.x, n.position.y - desce * 0.5 - 10.0, n.position.z)
			c.scale = Vector3(n.scale.x * 1.15, desce / 100.0, n.scale.z * 1.15)
			c.set_instance_shader_parameter("forca", smoothstep(0.25, 0.7, chuva) * (0.75 + 0.35 * tempestade))


## Direção no céu (eixos do céu) para um ângulo do caminho do sol: nasce no
## leste (x), passa alto e um pouco ao sul (z) e se põe no oeste.
func _no_ceu(angulo: float) -> Vector3:
	return Vector3(cos(angulo), sin(angulo), 0.35 * sin(angulo)).normalized()


## A luz nunca vem rasteira demais (sombras longas, mas não infinitas).
func _rente(direcao: Vector3) -> Vector3:
	if direcao.y < 0.18:
		return Vector3(direcao.x, 0.18, direcao.z).normalized()
	return direcao


# --- cinzas da noite vermelha -------------------------------------------------

var _cinzas: CPUParticles3D


## Brasas e cinzas subindo no ar em volta do jogador na noite vermelha.
func _criar_cinzas() -> void:
	_cinzas = CPUParticles3D.new()
	_cinzas.name = "Cinzas"
	_cinzas.amount = 420
	_cinzas.lifetime = 7.0
	_cinzas.preprocess = 4.0
	_cinzas.emitting = false
	_cinzas.local_coords = false
	_cinzas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_cinzas.emission_box_extents = Vector3(22, 8, 22)
	_cinzas.direction = Vector3(0, 1, 0)
	_cinzas.spread = 35.0
	_cinzas.initial_velocity_min = 0.3
	_cinzas.initial_velocity_max = 1.1
	_cinzas.gravity = Vector3.ZERO
	_cinzas.scale_amount_min = 0.5
	_cinzas.scale_amount_max = 1.4
	_cinzas.color = Color(1.0, 0.36, 0.12)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.55, 0.2, 0.0))
	ramp.set_color(1, Color(0.35, 0.05, 0.03, 0.0))
	ramp.add_point(0.15, Color(1.0, 0.45, 0.15, 1.0))
	ramp.add_point(0.7, Color(0.7, 0.12, 0.06, 0.8))
	_cinzas.color_ramp = ramp
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_keep_scale = true
	q.material = m
	_cinzas.mesh = q
	add_child(_cinzas)


func _mexer_cinzas() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var noite := 1.0 - luz_do_dia()
	_cinzas.emitting = vermelha * noite > 0.3
	var cima := cam.global_position.normalized()
	_cinzas.global_transform = Transform3D(Planeta.base_local(cima), cam.global_position + cima * 2.0)


## A cara do período mexida pelo ciclo das hordas.
func _no_ciclo(p: PeriodoDoDia) -> PeriodoDoDia:
	if tensao < 0.01 and vitoria < 0.01:
		return p
	var m := PeriodoDoDia.misturar(p, p, 0.0)
	if tensao > 0.0:
		# dias 7 a 9: cor lavada e fria, céu acinzentado, névoa que não vai embora
		var t := tensao
		m.saturacao *= 1.0 - 0.38 * t
		m.tinta = m.tinta.lerp(Color(0.86, 0.9, 0.92), 0.5 * t)
		var cinza_topo := Color(m.ceu_topo.get_luminance(), m.ceu_topo.get_luminance(), m.ceu_topo.get_luminance()) * Color(0.9, 0.95, 1.0)
		var cinza_horiz := Color(m.ceu_horizonte.get_luminance(), m.ceu_horizonte.get_luminance(), m.ceu_horizonte.get_luminance()) * Color(0.92, 0.95, 0.97)
		m.ceu_topo = m.ceu_topo.lerp(cinza_topo, 0.75 * t)
		m.ceu_horizonte = m.ceu_horizonte.lerp(cinza_horiz, 0.75 * t)
		m.cor_da_neblina = m.cor_da_neblina.lerp(cinza_horiz * 0.85, 0.7 * t)
		m.densidade_da_neblina *= 1.0 + 3.5 * t
		m.energia_da_luz *= 1.0 - 0.3 * t
		m.cor_da_luz = m.cor_da_luz.lerp(Color(0.85, 0.88, 0.92), 0.5 * t)
		m.tinta_das_nuvens = m.tinta_das_nuvens.lerp(Color(0.6, 0.62, 0.66), 0.6 * t)
	if vitoria > 0.0:
		# dia 11: amanhecer dourado, céu limpo e cores fortes
		var v := vitoria
		m.saturacao *= 1.0 + 0.22 * v
		m.contraste *= 1.0 + 0.05 * v
		m.brilho *= 1.0 + 0.06 * v
		m.energia_da_luz *= 1.0 + 0.3 * v
		m.cor_da_luz = m.cor_da_luz.lerp(Color(1.0, 0.8, 0.45), 0.5 * v)
		m.ceu_horizonte = m.ceu_horizonte.lerp(Color(1.0, 0.72, 0.38), 0.55 * v)
		m.tinta = m.tinta.lerp(Color(1.0, 0.93, 0.8), 0.5 * v)
		m.densidade_da_neblina *= 1.0 - 0.6 * v
	return m


## A neblina da manhã não vem todo dia: em uns é forte, em outros fraca e em
## muitos quase nada (sorteado pelo dia, igual para quem joga o mesmo mundo).
var forcar_neblina := -1.0  ## para testes: >= 0 fixa a força


func neblina_do_dia() -> float:
	if forcar_neblina >= 0.0:
		return forcar_neblina
	var r := fposmod(sin(float(dias) * 12.9898 + 7.31) * 43758.5453, 1.0)
	if r < 0.35:
		return 1.0
	if r < 0.6:
		return 0.4
	return 0.08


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
	_material_cortina = ShaderMaterial.new()
	_material_cortina.shader = preload("res://shaders/cortina_de_chuva.gdshader")
	var tubo := CylinderMesh.new()
	tubo.top_radius = 55.0
	tubo.bottom_radius = 75.0
	tubo.height = 100.0
	tubo.radial_segments = 10
	tubo.rings = 1
	tubo.cap_top = false
	tubo.cap_bottom = false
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
		_nuvens.append(nuvem)
		_escala_das_nuvens.append(nuvem.scale.x)
		var cortina := MeshInstance3D.new()
		cortina.mesh = tubo
		cortina.material_override = _material_cortina
		cortina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cortina.visible = false
		cortina.extra_cull_margin = 200.0
		_roda_de_nuvens.add_child(cortina)
		_cortinas.append(cortina)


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
