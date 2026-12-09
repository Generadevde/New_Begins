class_name Relampago
extends Node3D
## O risco do raio: um caminho torto do céu até o chão, com galhos, que pisca
## duas ou três vezes e some. Acende uma luz forte onde cai.

const DURACAO := 0.5
static var _material: StandardMaterial3D

var _tempo := 0.0
var _luz: OmniLight3D
var _risco: MeshInstance3D


func preparar(de: Vector3, ate: Vector3) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.albedo_color = Color(0.92, 0.94, 1.0)
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.disable_fog = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caminho := _caminho(de, ate, 14, 0.09)
	_fita(st, caminho, 0.55)
	# galhos que saem do meio e morrem no ar
	for k in 4:
		var i := randi_range(2, caminho.size() - 4)
		var p: Vector3 = caminho[i]
		var lado := (ate - de).cross(ate.normalized()).normalized().rotated((ate - de).normalized(), randf() * TAU)
		var fim := p + lado * randf_range(25, 70) + (ate - de).normalized() * randf_range(20, 60)
		_fita(st, _caminho(p, fim, 6, 0.12), 0.25)
	_risco = MeshInstance3D.new()
	_risco.mesh = st.commit()
	_risco.material_override = _material
	_risco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_risco.extra_cull_margin = 400.0
	add_child(_risco)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(0.8, 0.85, 1.0)
	_luz.light_energy = 9.0
	_luz.omni_range = 70.0
	_luz.position = ate + ate.normalized() * 6.0
	add_child(_luz)


func _caminho(de: Vector3, ate: Vector3, partes: int, torto: float) -> Array[Vector3]:
	var lista: Array[Vector3] = [de]
	var comp := de.distance_to(ate)
	var eixo := (ate - de).normalized()
	var a := eixo.cross(Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := eixo.cross(a)
	for i in range(1, partes):
		var t := float(i) / partes
		var p := de.lerp(ate, t) + (a * randf_range(-1, 1) + b * randf_range(-1, 1)) * comp * torto * (1.0 - t * 0.7)
		lista.append(p)
	lista.append(ate)
	return lista


## Duas fitas cruzadas ao longo do caminho (dá para ver de qualquer lado).
func _fita(st: SurfaceTool, pts: Array[Vector3], largura: float) -> void:
	for i in pts.size() - 1:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var eixo := (p1 - p0).normalized()
		var a := eixo.cross(Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT).normalized()
		var l0 := largura * (1.0 - 0.4 * float(i) / pts.size())
		var l1 := largura * (1.0 - 0.4 * float(i + 1) / pts.size())
		for lado: Vector3 in [a, eixo.cross(a)]:
			var v := [p0 - lado * l0, p0 + lado * l0, p1 + lado * l1, p1 - lado * l1]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(v[k])


func _process(delta: float) -> void:
	_tempo += delta
	# pisca: acende, apaga, acende de novo, some
	var aceso := _tempo < 0.08 or (_tempo > 0.14 and _tempo < 0.22) or (_tempo > 0.3 and _tempo < 0.36)
	_risco.visible = aceso
	_luz.light_energy = 9.0 if aceso else 1.5 * (1.0 - _tempo / DURACAO)
	if _tempo > DURACAO:
		queue_free()
