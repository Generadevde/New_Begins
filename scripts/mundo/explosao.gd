class_name Explosao
extends Node3D
## O estouro da pólvora: clarão, bola de fogo, fumaça e lascas. Só o visual e
## o som (quem quebra os blocos e machuca é o Fogo).

static func estourar(pai: Node, centro: Vector3, raio: float, forca: int) -> void:
	var e := Explosao.new()
	e.name = "Explosao"
	pai.add_child(e)
	e.global_transform = Transform3D(Planeta.base_local(centro.normalized()), centro)
	e._montar(raio, forca)
	Sons.tocar("trovao_perto", centro, 2.0 + minf(forca * 0.5, 8.0), 0.1, 160.0)
	Sons.tocar("quebrar_pedra", centro, 0.0, 0.2)
	Lascas.soltar(pai, centro, centro.normalized(), [Color("3a3430"), Color("5a5048"), Color("ff7a20"), Color("ffd060")], 30 + forca * 3, 5.0 + raio, 0.12)


var _tempo := 0.0
var _luz: OmniLight3D
var _bola: MeshInstance3D
var _raio := 2.0


func _montar(raio: float, forca: int) -> void:
	_raio = raio
	_luz = OmniLight3D.new()
	_luz.light_color = Color("ffb060")
	_luz.light_energy = 8.0
	_luz.omni_range = raio * 5.0
	add_child(_luz)
	_bola = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 12
	esfera.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.6, 0.2, 0.9)
	mat.disable_fog = true
	esfera.material = mat
	_bola.mesh = esfera
	_bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bola)
	var fumaca := CPUParticles3D.new()
	fumaca.amount = 24 + forca * 2
	fumaca.lifetime = 3.5
	fumaca.one_shot = true
	fumaca.explosiveness = 0.9
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	q.material = Fogo._mat_fumaca()
	fumaca.mesh = q
	fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fumaca.emission_sphere_radius = raio * 0.5
	fumaca.direction = Vector3.UP
	fumaca.spread = 70.0
	fumaca.gravity = Vector3(0, 0.8, 0)
	fumaca.initial_velocity_min = 1.5
	fumaca.initial_velocity_max = 4.0 + raio
	fumaca.damping_min = 1.5
	fumaca.damping_max = 3.0
	fumaca.scale_amount_min = 1.0
	fumaca.scale_amount_max = 2.5 + raio * 0.3
	var cf := Gradient.new()
	cf.set_color(0, Color(0.35, 0.3, 0.27, 0.8))
	cf.set_color(1, Color(0.2, 0.2, 0.2, 0.0))
	fumaca.color_ramp = cf
	fumaca.emitting = true
	add_child(fumaca)


func _process(delta: float) -> void:
	_tempo += delta
	var t := _tempo / 0.45
	if is_instance_valid(_bola):
		_bola.scale = Vector3.ONE * _raio * (0.3 + 0.9 * minf(t, 1.0))
		(_bola.mesh.material as StandardMaterial3D).albedo_color.a = clampf(1.0 - t, 0.0, 1.0) * 0.9
		if t >= 1.0:
			_bola.queue_free()
	_luz.light_energy = maxf(8.0 * (1.0 - _tempo / 0.7), 0.0)
	if _tempo > 4.0:
		queue_free()
