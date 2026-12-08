class_name Rachadura
extends MeshInstance3D
## O desenho das rachaduras por cima do bloco que está sendo quebrado. Uma
## casca um pouco maior que o bloco, feita dos cantos dele (a grade é curva),
## com o shader rachadura.gdshader. Some sozinha se o bloco parar de apanhar.

const FOLGA := 0.03  ## quanto a casca sai para fora do bloco (m)
const ESQUECER := 5.0  ## segundos sem golpe até o bloco "sarar"

var bloco := Subsolo.NENHUM
var _parado := 0.0
var _material: ShaderMaterial


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/rachadura.gdshader")
	_material.render_priority = 1
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Mostra o bloco `id` rachado até `progresso` (0 a 1).
func mostrar(subsolo: Subsolo, id: Vector4i, progresso: float) -> void:
	if id != bloco:
		bloco = id
		_montar(subsolo, id)
	_parado = 0.0
	_material.set_shader_parameter("progresso", clampf(progresso, 0.0, 1.0))
	visible = progresso > 0.0


func esconder() -> void:
	bloco = Subsolo.NENHUM
	visible = false


## Passou tempo demais sem golpe? (quem chama zera o trabalho)
func esqueceu(delta: float) -> bool:
	if bloco == Subsolo.NENHUM:
		return false
	_parado += delta
	if _parado < ESQUECER:
		return false
	esconder()
	return true


func _montar(subsolo: Subsolo, id: Vector4i) -> void:
	var cantos := subsolo.cantos(id)
	var meio := subsolo.centro(id)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for f in 6:
		var quad: Array[Vector3] = []
		for c: Vector3i in Subsolo.CANTOS_DA_FACE[f]:
			var p: Vector3 = cantos[c.x + c.y * 2 + c.z * 4] - meio
			quad.append(p + p.normalized() * FOLGA)
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uvs[k])
			st.set_uv2(Vector2(f, 0))
			st.add_vertex(quad[k])
	mesh = st.commit()
	position = meio  # o pai é o planeta, com o centro na origem
