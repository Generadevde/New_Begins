class_name Faiscas
extends MultiMeshInstance3D
## Faíscas que sobem do fogo (tocha fincada, fogueira, fornalha): pontinhos
## acesos que sobem tremendo, esfriam (de amarelo a vermelho) e somem.
## `ritmo` é quantas por segundo; `ligada` para de soltar (as no ar terminam).

var ritmo := 6.0
var ligada := true
var espalha := 0.12  ## raio de onde elas saem
var _vivas: Array = []  ## [posição, velocidade, idade, vida, tamanho]
var _falta := 0.0
static var _material: StandardMaterial3D


func _ready() -> void:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE
	caixa.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = caixa
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if ligada:
		_falta += delta * ritmo
		while _falta >= 1.0:
			_falta -= 1.0
			var a := randf() * TAU
			var r := randf() * espalha
			_vivas.append([Vector3(cos(a) * r, 0.0, sin(a) * r), Vector3(randf_range(-0.25, 0.25), randf_range(0.9, 1.8), randf_range(-0.25, 0.25)),
				0.0, randf_range(0.7, 1.5), randf_range(0.02, 0.04)])
	var ficam: Array = []
	for f: Array in _vivas:
		f[2] += delta
		if f[2] >= f[3]:
			continue
		var v: Vector3 = f[1]
		# sobe tremendo, freando
		v += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.5 * delta
		v.y = maxf(v.y - 0.4 * delta, 0.2)
		f[1] = v
		f[0] = (f[0] as Vector3) + v * delta
		ficam.append(f)
	_vivas = ficam
	multimesh.instance_count = _vivas.size()
	for k in _vivas.size():
		var f: Array = _vivas[k]
		var t := float(f[2]) / float(f[3])
		multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(f[4]) * (1.0 - t * 0.6)), f[0]))
		multimesh.set_instance_color(k, Color("fff0a0").lerp(Color("ff5a14"), t).lerp(Color("5a1a0a"), maxf(t - 0.6, 0.0) * 2.0))
