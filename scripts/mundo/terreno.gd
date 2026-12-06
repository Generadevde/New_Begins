class_name Terreno
extends StaticBody3D
## Chão do mundo: relevo suave gerado por ruído, com grama, um caminho de terra
## e manchas de terra. Também responde qual é a altura do chão em cada ponto.

const TAMANHO := 240  ## metros de lado
const ALTURA_MAX := 5.0
const SHADER := preload("res://shaders/terreno.gdshader")

var _n := TAMANHO + 1
var _alturas := PackedFloat32Array()
var _manchas := FastNoiseLite.new()


func gerar(semente: int) -> void:
	var relevo := FastNoiseLite.new()
	relevo.seed = semente
	relevo.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	relevo.frequency = 0.012
	relevo.fractal_octaves = 3
	_manchas.seed = semente + 7
	_manchas.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_manchas.frequency = 0.035

	_alturas.resize(_n * _n)
	var meio := TAMANHO / 2.0
	for iz in _n:
		for ix in _n:
			var x := ix - meio
			var z := iz - meio
			var h := relevo.get_noise_2d(x, z) * ALTURA_MAX
			# achata o chão perto do ponto de partida
			h *= smoothstep(6.0, 30.0, Vector2(x, z).length())
			_alturas[iz * _n + ix] = h
	_criar_malha()
	_criar_colisao()


## Altura do chão no ponto (x, z) do mundo.
func altura(x: float, z: float) -> float:
	var meio := TAMANHO / 2.0
	var fx := clampf(x + meio, 0.0, TAMANHO - 0.001)
	var fz := clampf(z + meio, 0.0, TAMANHO - 0.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var a := _alturas[iz * _n + ix]
	var b := _alturas[iz * _n + ix + 1]
	var c := _alturas[(iz + 1) * _n + ix]
	var d := _alturas[(iz + 1) * _n + ix + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)


## Onde passa o meio do caminho de terra, para cada z.
static func centro_do_caminho(z: float) -> float:
	return 14.0 * sin(z * 0.03) + 5.0 * sin(z * 0.085 + 1.3)


## Quanto de terra há no ponto: 0 = só grama, 1 = só terra.
func terra_em(x: float, z: float) -> float:
	var caminho := 1.0 - smoothstep(1.3, 2.8, absf(x - centro_do_caminho(z)))
	var mancha := smoothstep(0.55, 0.75, _manchas.get_noise_2d(x, z) * 0.5 + 0.5)
	return maxf(caminho, mancha * 0.9)


func _criar_malha() -> void:
	var meio := TAMANHO / 2.0
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	pontos.resize(_n * _n)
	normais.resize(_n * _n)
	cores.resize(_n * _n)
	for iz in _n:
		for ix in _n:
			var i := iz * _n + ix
			var x := ix - meio
			var z := iz - meio
			pontos[i] = Vector3(x, _alturas[i], z)
			var esq := _alturas[iz * _n + maxi(ix - 1, 0)]
			var dir := _alturas[iz * _n + mini(ix + 1, _n - 1)]
			var tras := _alturas[maxi(iz - 1, 0) * _n + ix]
			var frente := _alturas[mini(iz + 1, _n - 1) * _n + ix]
			normais[i] = Vector3(esq - dir, 2.0, tras - frente).normalized()
			cores[i] = Color(terra_em(x, z), 0.0, 0.0)
	indices.resize(TAMANHO * TAMANHO * 6)
	var k := 0
	for iz in TAMANHO:
		for ix in TAMANHO:
			var a := iz * _n + ix
			var b := a + 1
			var c := a + _n
			var d := c + 1
			indices[k] = a
			indices[k + 1] = b
			indices[k + 2] = c
			indices[k + 3] = b
			indices[k + 4] = d
			indices[k + 5] = c
			k += 6
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pontos
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_COLOR] = cores
	dados[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("grama", load("res://arte/chao/grama_01.png"))
	material.set_shader_parameter("terra", load("res://arte/chao/terra_01.png"))
	malha.surface_set_material(0, material)
	var visual := MeshInstance3D.new()
	visual.name = "Malha"
	visual.mesh = malha
	add_child(visual)


func _criar_colisao() -> void:
	var forma := HeightMapShape3D.new()
	forma.map_width = _n
	forma.map_depth = _n
	forma.map_data = _alturas
	var colisao := CollisionShape3D.new()
	colisao.name = "Colisao"
	colisao.shape = forma
	add_child(colisao)
