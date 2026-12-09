class_name Clima
extends Node3D
## O tempo (clima) de cada lugar do planeta: nuvens, chuva, neve, tempestade
## e vento. Não é igual no mundo todo: é um campo de manchas (as frentes de
## chuva, de uns 1,5 km) que andam pelo planeta com o vento. Dá para ver a
## tempestade chegando de longe: as nuvens carregadas e as cortinas de chuva
## embaixo delas (o Ceu desenha, perguntando aqui).
##
## Perto do jogador: pingos de chuva (ou flocos de neve, onde é frio), folhas
## e poeira no vento forte, o chão molhado, a neve acumulando, a água agitada
## e os rios e lagos enchendo, raios na tempestade. O vento forte empurra.
## A chuva apaga a fogueira e a tocha que estão no tempo (a Construcao
## pergunta `chovendo_em`).

const ESCALA := 1500.0  ## metros de uma frente de chuva (o tamanho das manchas)
const DERIVA := 380.0  ## metros que as frentes andam por hora do jogo
const FRIO_DA_NEVE := 0.33  ## abaixo desta temperatura cai neve no lugar de chuva
const PINGOS := 3200
const FLOCOS := 2200
const FOLHAS := 700
const ALCANCE_DO_RAIO := Vector2(30.0, 170.0)

var gerador: GeradorDoPlaneta
var ceu: Ceu
var jogador: Jogador
var planeta: Planeta

## O tempo aqui no jogador (já suavizado): 0 a 1.
var nuvens_aqui := 0.0
var chuva_aqui := 0.0
var tempestade_aqui := 0.0
var neve_aqui := false  ## o que cai aqui é neve
var vento_aqui := 1.0  ## força: 0 parado, 1 brisa, 2 ventania, 3 furacão
var direcao_do_vento := Vector3.RIGHT  ## para onde sopra (rente ao chão do jogador)
var sob_teto := false  ## a câmera tem algo em cima (casa, caverna)
var molhado := 0.0  ## o chão em volta (seca devagar)
var neve_no_chao := 0.0
var cheia := 0.0  ## metros que rios e lagos subiram
var clarao := 0.0  ## o relâmpago (some rápido)
var arco_iris := 0.0  ## depois da chuva, com sol
var _choveu := 0.0  ## choveu forte há pouco (vai esquecendo em umas horas)

var _frentes: FastNoiseLite
var _miudo: FastNoiseLite
var _epoca: FastNoiseLite  ## semanas mais secas e mais chuvosas
var _rajada: FastNoiseLite
var _tempo_real := 0.0
var _caixa: Node3D
var _chuva: MultiMeshInstance3D
var _neve: MultiMeshInstance3D
var _folhas: MultiMeshInstance3D
var _material_chuva: ShaderMaterial
var _material_neve: ShaderMaterial
var _material_folhas: ShaderMaterial
var _andou := Vector3.ZERO
var _camera_antes := Vector3.ZERO
var _proximo_raio := 6.0
var _espera_teto := 0.0
var _neve_forcada := false
var _forcado := -1.0  ## modo dev/teste: força a chuva aqui (0 a 1); -1 = natural

signal raio_caiu(ponto: Vector3)

const CHANCE_DE_FURACAO := 0.08  ## por hora do jogo, na tempestade forte
const CHANCE_DE_TSUNAMI := 0.025  ## por dia, perto do mar
var _hora_conferida := -1
var _dia_conferido := -1


func _ready() -> void:
	add_to_group("clima")


func preparar(o_gerador: GeradorDoPlaneta, o_ceu: Ceu, o_jogador: Jogador, o_planeta: Planeta) -> void:
	gerador = o_gerador
	ceu = o_ceu
	jogador = o_jogador
	planeta = o_planeta
	var s := gerador.semente
	_frentes = _ruido(s + 401, 1.0 / ESCALA, 3)
	_miudo = _ruido(s + 402, 1.0 / 300.0, 2)
	_epoca = _ruido(s + 403, 1.0, 1)
	_rajada = _ruido(s + 404, 1.0, 2)
	_criar_caixa()


func _ruido(semente: int, freq: float, oitavas: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = semente
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = oitavas
	return n


# --- o campo do tempo ----------------------------------------------------------

## Horas de jogo desde o começo (o campo anda com elas).
func horas() -> float:
	return ceu.dias * 24.0 + ceu.hora if ceu != null else 0.0


## O "carregado" do lugar: quanto maior, mais nuvem, chuva e tempestade.
func _carga(direcao: Vector3) -> float:
	var h := horas()
	var deriva := Vector3(0.8, 0.15, 0.55).normalized() * DERIVA * h
	var p := direcao * gerador.raio + deriva
	var n := _frentes.get_noise_3dv(p) * 0.85 + _miudo.get_noise_3dv(p) * 0.15
	# épocas: dias de céu limpo e dias de chuva (o tempo inteiro sobe e desce)
	n += _epoca.get_noise_1d(h * 0.03) * 0.35
	# lugar úmido chove mais; deserto quase nunca
	n += (gerador.umidade(direcao) - 0.5) * 0.45
	return n


func nuvens_em(direcao: Vector3) -> float:
	return smoothstep(-0.35, 0.15, _carga(direcao))


func chuva_em(direcao: Vector3) -> float:
	return smoothstep(0.18, 0.45, _carga(direcao))


func tempestade_em(direcao: Vector3) -> float:
	return smoothstep(0.5, 0.72, _carga(direcao))


## Está chovendo (ou nevando) em cima deste ponto, e ele está no tempo (sem
## teto)? Devolve a força da chuva (0 a 1).
func chovendo_em(ponto: Vector3) -> float:
	var c := chuva_em(ponto.normalized()) if _forcado < 0.0 else _forcado
	if c < 0.05:
		return 0.0
	return c if no_tempo(ponto) else 0.0


## O ponto está debaixo do céu (nada em cima até 40 m)?
func no_tempo(ponto: Vector3) -> bool:
	var cima := ponto.normalized()
	var pergunta := PhysicsRayQueryParameters3D.create(ponto + cima * 0.4, ponto + cima * 40.0, Jogador.CAMADA_DO_MUNDO)
	return get_world_3d().direct_space_state.intersect_ray(pergunta).is_empty()


func neva_em(direcao: Vector3) -> bool:
	return gerador.temperatura(direcao, gerador.altitude(direcao)) < FRIO_DA_NEVE


## Força do vento num lugar (sem a rajada).
func vento_em(direcao: Vector3) -> float:
	return 0.55 + 0.5 * nuvens_em(direcao) + 1.5 * tempestade_em(direcao)


## Para o modo dev e os testes: força a chuva aqui (-1 volta ao natural).
func forcar(chuva: float, neve := false) -> void:
	_forcado = chuva
	_neve_forcada = neve


# --- aqui, perto do jogador ----------------------------------------------------

func _process(delta: float) -> void:
	if jogador == null or ceu == null:
		return
	_tempo_real += delta
	var aqui := jogador.cima()
	var alvo_nuvens := nuvens_em(aqui)
	var alvo_chuva := chuva_em(aqui)
	var alvo_tempestade := tempestade_em(aqui)
	if _forcado >= 0.0:
		alvo_chuva = _forcado
		alvo_nuvens = maxf(alvo_nuvens, minf(_forcado * 1.5, 1.0))
		alvo_tempestade = clampf((_forcado - 0.7) / 0.3, 0.0, 1.0)
	var passo := delta * 0.15
	nuvens_aqui = move_toward(nuvens_aqui, alvo_nuvens, passo)
	chuva_aqui = move_toward(chuva_aqui, alvo_chuva, passo)
	tempestade_aqui = move_toward(tempestade_aqui, alvo_tempestade, passo)
	neve_aqui = neva_em(aqui) or (_forcado >= 0.0 and _neve_forcada)
	# o vento: muda de rumo devagar; força com rajadas
	var base := Planeta.base_local(aqui)
	var giro := _epoca.get_noise_1d(horas() * 0.08 + 500.0) * PI * 1.5
	direcao_do_vento = (base.x * cos(giro) + base.z * sin(giro)).normalized()
	var rajada := 0.5 + 0.5 * _rajada.get_noise_1d(_tempo_real * 0.35)
	var alvo_vento := (0.55 + 0.5 * nuvens_aqui + 1.5 * tempestade_aqui) * (0.75 + 0.5 * rajada)
	# perto do furacão o vento é de arrancar (e sopra em volta dele)
	for f in get_tree().get_nodes_in_group("furacao"):
		var fu := f as Furacao
		var v := fu.vento_em(jogador.global_position)
		if v > 0.0:
			alvo_vento = maxf(alvo_vento, 1.2 + 2.3 * v)
			var fora := jogador.global_position - fu.global_position
			var gira := aqui.cross(fora.normalized())
			direcao_do_vento = direcao_do_vento.lerp(gira, v).normalized()
	vento_aqui = move_toward(vento_aqui, alvo_vento, delta * 0.5)
	var vento_visto := vento_aqui * (1.0 - ceu.vermelha)  # a noite vermelha para o vento
	# o chão molha rápido e seca devagar; a neve acumula e derrete no calor
	var caindo := chuva_aqui
	if neve_aqui:
		neve_no_chao = move_toward(neve_no_chao, 1.0, delta * caindo * 0.012)
		molhado = move_toward(molhado, 0.0, delta * 0.01)
	else:
		molhado = move_toward(molhado, minf(caindo * 1.6, 1.0), delta * (0.08 if caindo > molhado else 0.006))
		neve_no_chao = move_toward(neve_no_chao, 0.0, delta * 0.004 * (1.0 + ceu.luz_do_dia()))
	cheia = move_toward(cheia, chuva_aqui * 0.45, delta * (0.004 if chuva_aqui * 0.45 > cheia else 0.0015))
	clarao = move_toward(clarao, 0.0, delta * 3.5)
	# arco-íris: depois de chuva forte, quando ela para e o sol aparece
	if chuva_aqui > 0.35 and not neve_aqui:
		_choveu = 1.0
	else:
		_choveu = move_toward(_choveu, 0.0, delta * 24.0 / Ceu.DURACAO_DO_DIA / 2.5)
	var sol_alt := ceu.direcao_do_sol().dot(aqui)
	var pode := _choveu > 0.0 and chuva_aqui < 0.12 and nuvens_aqui < 0.85 and sol_alt > 0.05 and sol_alt < 0.65 and not sob_teto
	arco_iris = move_toward(arco_iris, _choveu if pode else 0.0, delta * 0.12)
	RenderingServer.global_shader_parameter_set("forca_do_vento", vento_visto)
	RenderingServer.global_shader_parameter_set("direcao_do_vento", direcao_do_vento)
	RenderingServer.global_shader_parameter_set("molhado", molhado)
	RenderingServer.global_shader_parameter_set("neve_no_chao", neve_no_chao)
	RenderingServer.global_shader_parameter_set("cheia", cheia)
	RenderingServer.global_shader_parameter_set("chuva_aqui", chuva_aqui * (0.0 if neve_aqui else 1.0))
	_espera_teto -= delta
	if _espera_teto <= 0.0:
		_espera_teto = 0.3
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			sob_teto = not no_tempo(cam.global_position) or ceu.coberto > 0.5
	_eventos()
	_mexer_caixa(delta, vento_visto)
	_raios(delta)
	_empurrar(delta, vento_visto)
	if planeta != null and planeta.subsolo != null and planeta.subsolo.agua_viva != null:
		planeta.subsolo.agua_viva.chuva = chuva_aqui if not neve_aqui else 0.0


# --- furacão e tsunami --------------------------------------------------------------

## Raros: o furacão nasce na tempestade forte; o tsunami, perto do mar.
func _eventos() -> void:
	var hora := int(horas())
	if hora != _hora_conferida:
		_hora_conferida = hora
		if tempestade_aqui > 0.6 and not neve_aqui and get_tree().get_nodes_in_group("furacao").is_empty() and randf() < CHANCE_DE_FURACAO:
			chamar_furacao()
	if ceu.dias != _dia_conferido:
		var era := _dia_conferido
		_dia_conferido = ceu.dias
		if era >= 0 and get_tree().get_nodes_in_group("tsunami").is_empty() and randf() < CHANCE_DE_TSUNAMI:
			chamar_tsunami()


## Um furacão nasce longe e vem andando, passando perto do jogador.
func chamar_furacao() -> Furacao:
	var cima := jogador.cima()
	var base := Planeta.base_local(cima)
	var ang := randf() * TAU
	var lado := base.x * cos(ang) + base.z * sin(ang)
	var onde := jogador.global_position + lado * randf_range(260.0, 360.0)
	var alvo := jogador.global_position + base.x.rotated(cima, randf() * TAU) * randf_range(0.0, 60.0)
	var f := Furacao.new()
	f.name = "Furacao"
	get_parent().add_child(f)
	f.preparar(planeta, jogador, self, onde, (alvo - onde).normalized())
	return f


func chamar_tsunami() -> Tsunami:
	return Tsunami.comecar(get_parent(), planeta, jogador)


# --- os pingos, os flocos e as folhas ---------------------------------------------

func _criar_caixa() -> void:
	_caixa = Node3D.new()
	_caixa.name = "CaixaDoTempo"
	add_child(_caixa)
	var shader := preload("res://shaders/chuva.gdshader")
	# pingo: dois riscos cruzados (dá para ver de qualquer lado)
	_material_chuva = ShaderMaterial.new()
	_material_chuva.shader = shader
	_material_chuva.set_shader_parameter("velocidade", 15.0)
	_material_chuva.set_shader_parameter("esticar", 1.0)
	_material_chuva.set_shader_parameter("cor", Color(0.72, 0.78, 0.88, 0.32))
	_material_chuva.set_shader_parameter("cor2", Color(0.8, 0.85, 0.95, 0.42))
	_chuva = _criar_nuvem_de(_cruz(0.012, 0.55), PINGOS, _material_chuva, 1)
	# floco: um losango pequeno que rodopia
	_material_neve = ShaderMaterial.new()
	_material_neve.shader = shader
	_material_neve.set_shader_parameter("velocidade", 1.6)
	_material_neve.set_shader_parameter("esticar", 0.0)
	_material_neve.set_shader_parameter("rodopio", 1.5)
	_material_neve.set_shader_parameter("caixa", Vector3(22.0, 14.0, 22.0))
	_material_neve.set_shader_parameter("cor", Color(0.95, 0.97, 1.0, 0.85))
	_material_neve.set_shader_parameter("cor2", Color(0.85, 0.9, 0.98, 0.7))
	_neve = _criar_nuvem_de(_losango(0.045), FLOCOS, _material_neve, 2)
	# folhas e poeira do vento forte: voam de lado, rodopiando
	_material_folhas = ShaderMaterial.new()
	_material_folhas.shader = shader
	_material_folhas.set_shader_parameter("velocidade", 1.2)
	_material_folhas.set_shader_parameter("esticar", 0.0)
	_material_folhas.set_shader_parameter("rodopio", 6.0)
	_material_folhas.set_shader_parameter("caixa", Vector3(34.0, 10.0, 34.0))
	_material_folhas.set_shader_parameter("cor", Color(0.32, 0.4, 0.22, 0.95))
	_material_folhas.set_shader_parameter("cor2", Color(0.45, 0.33, 0.2, 0.95))
	_folhas = _criar_nuvem_de(_losango(0.09), FOLHAS, _material_folhas, 3)


func _criar_nuvem_de(forma: Mesh, quantos: int, material: ShaderMaterial, semente: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = forma
	mm.instance_count = quantos
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semente
	for i in quantos:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rnd.randf(), rnd.randf(), rnd.randf(), rnd.randf()))
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.extra_cull_margin = 60.0
	no.custom_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	_caixa.add_child(no)
	return no


## Dois retângulos finos cruzados, em pé (y para cima).
func _cruz(largura: float, altura: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for eixo: Vector3 in [Vector3(largura, 0, 0), Vector3(0, 0, largura)]:
		var a := -eixo
		var b := eixo
		var c := eixo + Vector3(0, altura, 0)
		var d := -eixo + Vector3(0, altura, 0)
		for p: Vector3 in [a, b, c, a, c, d]:
			st.add_vertex(p - Vector3(0, altura * 0.5, 0))
	return st.commit()


func _losango(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, r, 0), Vector3(r * 0.7, 0, 0), Vector3(0, -r, 0), Vector3(-r * 0.7, 0, 0)]
	for p: Vector3 in [pts[0], pts[1], pts[2], pts[0], pts[2], pts[3]]:
		st.add_vertex(p)
	return st.commit()


func _mexer_caixa(_delta: float, vento: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cima := cam.global_position.normalized()
	_caixa.global_transform = Transform3D(Planeta.base_local(cima), cam.global_position)
	# a chuva fica parada no mundo enquanto a câmera anda
	var mexeu := cam.global_position - _camera_antes
	_camera_antes = cam.global_position
	if mexeu.length() < 20.0:
		_andou += _caixa.global_basis.inverse() * mexeu
	_andou = Vector3(fposmod(_andou.x, 1000.0), fposmod(_andou.y, 1000.0), fposmod(_andou.z, 1000.0))
	# o vento de lado, nos eixos da caixa
	var v := _caixa.global_basis.inverse() * direcao_do_vento
	var lado := Vector2(v.x, v.z).normalized()
	var luz := clampf(ceu.luz_do_dia() * 0.85 + 0.12, 0.1, 1.0) * (1.0 - 0.35 * tempestade_aqui)
	var dentro := sob_teto
	var cai := chuva_aqui * (0.0 if dentro else 1.0)
	for par: Array in [[_material_chuva, _chuva, PINGOS, 0.0 if neve_aqui else cai, 3.0 + 4.5 * maxf(vento - 0.8, 0.0)],
			[_material_neve, _neve, FLOCOS, cai if neve_aqui else 0.0, 1.0 + 3.0 * maxf(vento - 0.6, 0.0)],
			[_material_folhas, _folhas, FOLHAS, 0.0 if dentro or neve_aqui else clampf((vento - 1.15) / 1.0, 0.0, 1.0), 6.0 + 7.0 * maxf(vento - 1.0, 0.0)]]:
		var m: ShaderMaterial = par[0]
		var no: MultiMeshInstance3D = par[1]
		var quanto: float = par[3]
		no.multimesh.visible_instance_count = int(float(par[2]) * clampf(quanto, 0.0, 1.0))
		no.visible = quanto > 0.01
		m.set_shader_parameter("vento", lado * float(par[4]))
		m.set_shader_parameter("andou", _andou)
		m.set_shader_parameter("luz", luz)
		m.set_shader_parameter("clarao", clarao)


# --- raios ---------------------------------------------------------------------

var _trovao_ao_longe := 8.0


func _raios(delta: float) -> void:
	# tempestade em outro lugar: trovão rolando ao longe
	_trovao_ao_longe -= delta
	if _trovao_ao_longe <= 0.0:
		_trovao_ao_longe = randf_range(9.0, 25.0)
		var b := Planeta.base_local(jogador.cima())
		var lado := b.x.rotated(jogador.cima(), randf() * TAU)
		if tempestade_em((jogador.global_position + lado * 1500.0).normalized()) > 0.3 and tempestade_aqui < 0.25:
			Sons.tocar("trovao_longe", null, -10.0, 0.1)
	if tempestade_aqui < 0.25 or neve_aqui:
		return
	_proximo_raio -= delta
	if _proximo_raio > 0.0:
		return
	_proximo_raio = randf_range(3.0, 14.0) / (0.4 + tempestade_aqui)
	var cima := jogador.cima()
	var base := Planeta.base_local(cima)
	var ponto := Vector3.ZERO
	# de vez em quando, quem está no tempo, no alto, leva o raio
	var no_alto := gerador.altitude(cima) > gerador.altitude((jogador.global_position + base.x * 25.0).normalized()) + 4.0
	if not sob_teto and randf() < (0.1 if no_alto else 0.025) * tempestade_aqui:
		ponto = jogador.global_position
	else:
		var ang := randf() * TAU
		var d := randf_range(ALCANCE_DO_RAIO.x, ALCANCE_DO_RAIO.y)
		var dir := (jogador.global_position + (base.x * cos(ang) + base.z * sin(ang)) * d).normalized()
		ponto = dir * (gerador.raio + Subsolo.topo_em_blocos(gerador.relevo_e_agua(dir).x))
		# a árvore alta perto chama o raio
		var arvores: Array = planeta.troncos_perto(ponto)
		if not arvores.is_empty():
			var a: Array = arvores[randi() % arvores.size()]
			ponto = a[0]
	cair_raio(ponto)


## Um raio cai no ponto (no chão). Acende o céu, machuca quem está perto e
## põe fogo em árvore.
func cair_raio(ponto: Vector3) -> void:
	clarao = 1.0
	# o estalo no lugar e o trovão que chega depois (o som anda 343 m/s)
	var longe := ponto.distance_to(jogador.global_position)
	Sons.tocar("raio_estalo", ponto, 6.0 - longe / 40.0, 0.05, 400.0)
	get_tree().create_timer(longe / 343.0).timeout.connect(func() -> void:
		Sons.tocar("trovao_perto" if longe < 120.0 else "trovao_longe", null, -longe / 60.0, 0.08))
	if OS.has_environment("NB_CHUVA"):
		print("RAIO ", int(ponto.distance_to(jogador.global_position)), " m")
	var cima := ponto.normalized()
	var topo := ponto + cima * 320.0 + Planeta.base_local(cima).x * randf_range(-60, 60)
	var raio := Relampago.new()
	add_child(raio)
	raio.preparar(topo, ponto)
	Lascas.soltar(get_parent(), ponto + cima * 0.3, cima, [Color(0.95, 0.95, 1.0), Color(1.0, 0.8, 0.4), Color(0.3, 0.3, 0.3)], 24, 6.0, 0.08)
	# quem está perto se machuca
	if jogador.vivo and jogador.global_position.distance_to(ponto) < 4.0:
		jogador.receber_dano(lerpf(45.0, 15.0, jogador.global_position.distance_to(ponto) / 4.0), ponto)
	for no in get_tree().get_nodes_in_group("atingivel"):
		var ser := no as Ser
		if ser != null and ser.vivo and ser.global_position.distance_to(ponto) < 4.0:
			ser.receber_golpe(60.0, ponto)
	# árvore pega fogo
	for a: Array in planeta.troncos_perto(ponto):
		if (a[0] as Vector3).distance_to(ponto) < 2.0:
			FogoNaArvore.acender(get_parent(), planeta, a[0], str(a[2]))
			break
	raio_caiu.emit(ponto)


# --- o vento empurra --------------------------------------------------------------

func _empurrar(delta: float, vento: float) -> void:
	var forte := vento - 1.4
	if forte <= 0.0 or sob_teto or not jogador.vivo:
		return
	# no jogador: um empurrão contínuo para o lado do vento (mais nas rajadas)
	jogador.velocity += direcao_do_vento * forte * 4.5 * delta
	# os itens soltos no chão rolam
	for item in get_tree().get_nodes_in_group("item_no_chao"):
		if item is Node3D and (item as Node3D).global_position.distance_to(jogador.global_position) < 40.0 and item.has_method("empurrar"):
			item.call("empurrar", direcao_do_vento * forte * 1.5 * delta)


func para_salvar() -> Dictionary:
	return {"molhado": molhado, "neve": neve_no_chao, "cheia": cheia}


func carregar(d: Dictionary) -> void:
	molhado = float(d.get("molhado", 0.0))
	neve_no_chao = float(d.get("neve", 0.0))
	cheia = float(d.get("cheia", 0.0))
