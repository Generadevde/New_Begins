class_name Lascas
extends MultiMeshInstance3D
## Lascas: cubinhos que voam do que leva golpe (bloco, árvore, pedra,
## construção, planta) e caem pela gravidade do planeta, girando e encolhendo.
## Uma rajada pequena a cada golpe e um estouro maior quando o bloco sai.
## Um nó só (filho do planeta) desenha todas, numa MultiMesh.

const MADEIRA := [Color("7a5a3c"), Color("a7865f"), Color("5e4630")]
const PEDRA := [Color("6c6d71"), Color("85868a"), Color("505155")]
const FOLHA := [Color("4f6b33"), Color("6a8a3f"), Color("3c5228")]
const GRAMA := [Color("5d7a3a"), Color("6b533e"), Color("4a6830")]
const MAXIMO := 160
const VIDA := 0.9  ## segundos de cada lasca
const GRAVIDADE := 14.0

## cada lasca: [posição, velocidade, eixo de giro, giro, tamanho, idade, cor]
var _vivas: Array = []


## Solta `quantas` lascas no `ponto`, voando para o lado `normal`. As cores
## saem sorteadas de `cores`; `forca` é a rapidez da saída (m/s).
static func soltar(pai: Node, ponto: Vector3, normal: Vector3, cores: Array, quantas := 6, forca := 2.6, tamanho := 0.08) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var no := pai.get_node_or_null("Lascas") as Lascas
	if no == null:
		no = Lascas.new()
		no.name = "Lascas"
		pai.add_child(no)
	no._soltar(ponto, normal.normalized(), cores, quantas, forca, tamanho)


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE
	caixa.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = caixa
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func _soltar(ponto: Vector3, normal: Vector3, cores: Array, quantas: int, forca: float, tamanho: float) -> void:
	var cima := ponto.normalized()
	var saida := (normal + cima * 0.6).normalized()
	for k in quantas:
		if _vivas.size() >= MAXIMO:
			_vivas.pop_front()
		var espalha := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.75
		var v := (saida + espalha).normalized() * randf_range(forca * 0.55, forca)
		var eixo := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		if eixo == Vector3.ZERO:
			eixo = Vector3.UP
		_vivas.append([ponto + normal * 0.05 + espalha * 0.06, v, eixo, randf() * TAU,
			tamanho * randf_range(0.6, 1.3), randf() * 0.15, (cores[randi() % cores.size()] as Color).darkened(0.25)])


func _process(delta: float) -> void:
	if _vivas.is_empty():
		if multimesh.instance_count != 0:
			multimesh.instance_count = 0
		return
	# o nó fica perto das lascas (precisão longe do centro do planeta)
	var base: Vector3 = _vivas[0][0]
	global_transform = Transform3D(Basis.IDENTITY, base)
	var ficam: Array = []
	for l: Array in _vivas:
		l[5] += delta
		if l[5] >= VIDA:
			continue
		var p: Vector3 = l[0]
		var cima := p.normalized()
		l[1] = (l[1] as Vector3) * (1.0 - delta * 1.2) - cima * GRAVIDADE * delta
		var novo: Vector3 = p + (l[1] as Vector3) * delta
		# não atravessa o chão em blocos: para em cima dele
		if Construcao.subsolo != null and Construcao.subsolo.macico(Construcao.subsolo.id_de(novo)):
			l[1] = Vector3.ZERO
			novo = p
		l[0] = novo
		l[3] += delta * 9.0
		ficam.append(l)
	_vivas = ficam
	multimesh.instance_count = _vivas.size()
	for k in _vivas.size():
		var l: Array = _vivas[k]
		var encolhe := clampf((VIDA - float(l[5])) / (VIDA * 0.3), 0.0, 1.0)
		var t := Transform3D(Basis(l[2], l[3]).scaled(Vector3.ONE * float(l[4]) * encolhe), (l[0] as Vector3) - base)
		multimesh.set_instance_transform(k, t)
		multimesh.set_instance_color(k, l[6])


## As cores das lascas de um material do chão.
static func cores_do_mat(m: int) -> Array:
	if m == Subsolo.Mat.SUPERFICIE:
		return GRAMA
	if m == Subsolo.Mat.PEDRA:
		return PEDRA
	var c: Color = Subsolo.CORES_MAT.get(m, Color("6b533e"))
	return [c, c.lightened(0.15), c.darkened(0.2)]
