class_name Portal
extends Node3D
## O portal da horda: um rasgo vermelho em pé, no chão ou no ar, com pedras
## escuras em volta, brasas saindo e uma luz vermelha. Abre devagar, solta os
## bichos da onda (de 1 a 4 por segundo) e, quando sai o último, fecha
## encolhendo. Não pode ser destruído e não faz som (pedido dele).

const CHANCE_DE_TROLL := 0.12  ## dos que saem do portal, tantos são trolls
const ALTURA := 5.0
var abertura := 0.0
var _alvo := 1.0
# a onda que sai dele (Fauna.abrir_portais põe)
var fauna: Fauna
var especie: GDScript
var restantes := 0
var nivel := 0
var por_segundo := 2.0
var _acumulado := 0.0
var _disco: MeshInstance3D
var _material: ShaderMaterial
var _luz: OmniLight3D
var _brasas: CPUParticles3D


func _ready() -> void:
	# o rasgo
	_disco = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(ALTURA * 0.72, ALTURA)
	_disco.mesh = q
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/portal.gdshader")
	_disco.material_override = _material
	_disco.position.y = ALTURA * 0.5 + 0.1
	_disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_disco)
	# pedras tortas e escuras em volta, como se o chão tivesse rachado
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color(0.12, 0.09, 0.1)
	pedra.emission_enabled = true
	pedra.emission = Color(0.6, 0.08, 0.02)
	pedra.emission_energy_multiplier = 0.35
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 4
	for i in 11:
		var a := TAU * i / 11.0
		var lasca := MeshInstance3D.new()
		var forma := PrismMesh.new()
		var alto := rnd.randf_range(0.6, 1.6) * (1.6 if i in [0, 5, 6] else 1.0)
		forma.size = Vector3(rnd.randf_range(0.35, 0.6), alto, rnd.randf_range(0.3, 0.5))
		lasca.mesh = forma
		lasca.material_override = pedra
		var raio_x := ALTURA * 0.4
		var raio_y := ALTURA * 0.53
		var em := Vector3(cos(a) * raio_x, ALTURA * 0.5 + sin(a) * raio_y, rnd.randf_range(-0.15, 0.15))
		lasca.position = em + Vector3(0, 0.1, 0)
		lasca.rotation = Vector3(rnd.randf_range(-0.3, 0.3), rnd.randf_range(-0.4, 0.4), a - PI / 2.0 + rnd.randf_range(-0.3, 0.3))
		add_child(lasca)
	# brasas e cinzas
	_brasas = CPUParticles3D.new()
	_brasas.amount = 160
	_brasas.lifetime = 2.6
	_brasas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_brasas.emission_box_extents = Vector3(ALTURA * 0.3, ALTURA * 0.45, 0.2)
	_brasas.position.y = ALTURA * 0.5
	_brasas.direction = Vector3(0, 0.4, 1)
	_brasas.spread = 60.0
	_brasas.initial_velocity_min = 0.6
	_brasas.initial_velocity_max = 2.2
	_brasas.gravity = Vector3(0, 0.6, 0)
	_brasas.scale_amount_min = 0.6
	_brasas.scale_amount_max = 1.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 0.3, 1.0))
	ramp.set_color(1, Color(0.3, 0.02, 0.02, 0.0))
	_brasas.color_ramp = ramp
	var bq := QuadMesh.new()
	bq.size = Vector2(0.07, 0.07)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.vertex_color_use_as_albedo = true
	bq.material = bm
	_brasas.mesh = bq
	add_child(_brasas)
	# a luz vermelha no chão
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.25, 0.1)
	_luz.omni_range = 14.0
	_luz.position = Vector3(0, ALTURA * 0.45, 0.8)
	add_child(_luz)


func fechar() -> void:
	_alvo = 0.0


func _process(delta: float) -> void:
	abertura = move_toward(abertura, _alvo, delta * 0.5)
	# aberto, solta a onda pela boca
	if _alvo > 0.0 and abertura > 0.6 and fauna != null and especie != null:
		_acumulado += por_segundo * delta
		while _acumulado >= 1.0 and restantes > 0:
			_acumulado -= 1.0
			restantes -= 1
			_soltar_um()
		if restantes <= 0:
			fechar()
	_material.set_shader_parameter("abertura", abertura)
	_luz.light_energy = 3.5 * abertura * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.006))
	_brasas.emitting = abertura > 0.2
	if _alvo == 0.0 and abertura <= 0.0:
		queue_free()


## Um bicho sai pela boca do portal (cai, se o portal estiver no ar).
func _soltar_um() -> void:
	var boca := global_position + global_basis.y * ALTURA * 0.45 * scale.y + global_basis.z * 0.8 \
		+ global_basis.x * randf_range(-0.8, 0.8) * scale.x
	# às vezes sai um troll no meio da horda
	var qual: GDScript = Troll if randf() < CHANCE_DE_TROLL else especie
	var ser := fauna.nascer(qual, boca.normalized())
	ser.colocar_em(boca, global_basis.z)
	ser.da_horda = true
	ser.subir_para(nivel)
