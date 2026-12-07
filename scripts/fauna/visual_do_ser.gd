class_name VisualDoSer
extends MeshInstance3D
## Desenha um ser como sprite em pé no mundo. A cada quadro escolhe a vista
## (frente, três-quartos, lado, costas) pela posição da câmera em relação ao
## rumo do ser, e toca a animação pedida naquela vista.
##
## A aparência de cada espécie é um dicionário:
##   pasta, pixels_por_metro e "animacoes":
##   nome -> {"vistas": {vista: conjunto}, "fps": n, "repete": bool,
##            "quadro": n (opcional: usa só esse quadro)}
## Os conjuntos são os arquivos <pasta>/<conjunto>_NN.png gerados por
## ferramentas/tratar_seres.py. Vista sem animação mostra o primeiro quadro
## e, andando, balança para cima e para baixo.

signal terminou(animacao: String)  ## animação que não repete chegou ao fim

const VISTAS := ["frente", "tres_quartos_frente", "lado", "tres_quartos_costas", "costas"]

static var _texturas := {}
static var _contagem := {}

var aparencia: Dictionary
var animacao := ""
var vista := "lado"
var ser: Node3D
var clarao := 0.0  ## vermelho do golpe, some sozinho
var giro := 0.0
var opacidade := 1.0

var _tempo := 0.0
var _quadro := 0
var _acabou := false
var _material := ShaderMaterial.new()
var _quadro_visto := Vector2.ZERO


func preparar(o_ser: Node3D, a_aparencia: Dictionary) -> void:
	ser = o_ser
	aparencia = a_aparencia
	mesh = QuadMesh.new()
	_material.shader = preload("res://shaders/sprite_ser.gdshader")
	mesh.material = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0


## Começa uma animação. Pedir a mesma que já está tocando não reinicia,
## a não ser com `do_inicio`.
func tocar(nome: String, do_inicio := false) -> void:
	if nome == animacao and not do_inicio:
		return
	animacao = nome
	_tempo = 0.0
	_quadro = 0
	_acabou = false


func quadro_atual() -> int:
	return _quadro


func _process(delta: float) -> void:
	var dados: Dictionary = aparencia["animacoes"][animacao]
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# --- vista: de onde a câmera olha o ser ---
	var cima := ser.global_position.normalized()
	var para_camera := camera.global_position - ser.global_position
	para_camera -= cima * para_camera.dot(cima)
	var frente: Vector3 = ser.frente
	var direita := frente.cross(cima)
	var angulo := rad_to_deg(atan2(para_camera.dot(direita), para_camera.dot(frente)))
	var absoluto := absf(angulo)
	if absoluto < 22.5:
		vista = "frente"
	elif absoluto < 67.5:
		vista = "tres_quartos_frente"
	elif absoluto < 112.5:
		vista = "lado"
	elif absoluto < 157.5:
		vista = "tres_quartos_costas"
	else:
		vista = "costas"
	var conjunto: String = dados["vistas"].get(vista, "")
	if conjunto.is_empty():
		conjunto = dados["vistas"].values()[0]
	var total := _quantos(conjunto)

	# --- tempo da animação ---
	var fps: float = dados.get("fps", 0.0)
	if fps > 0.0 and not _acabou:
		_tempo += delta
		var passo := int(_tempo * fps)
		if dados.get("repete", true):
			_quadro = passo
		elif passo >= _duracao_em_quadros(dados):
			_quadro = _duracao_em_quadros(dados) - 1
			_acabou = true
			terminou.emit(animacao)
		else:
			_quadro = passo
	var mostrar := int(dados.get("quadro", _quadro % maxi(total, 1)))
	if not dados.get("repete", true):
		mostrar = mini(int(dados.get("quadro", _quadro)), total - 1)

	var textura := _textura(conjunto, mostrar)
	if textura.get_size() != _quadro_visto:
		_quadro_visto = textura.get_size()
		var tamanho := _quadro_visto / float(aparencia["pixels_por_metro"])
		(mesh as QuadMesh).size = tamanho
		(mesh as QuadMesh).center_offset = Vector3(0.0, tamanho.y / 2.0, 0.0)
		_material.set_shader_parameter("meio", tamanho.y * 0.5)
	_material.set_shader_parameter("textura", textura)
	# o desenho de lado e de três-quartos olha para a direita: espelha quando
	# a câmera está do lado esquerdo do ser
	_material.set_shader_parameter("espelhar", vista != "frente" and vista != "costas" and angulo < 0.0)
	clarao = move_toward(clarao, 0.0, delta * 3.0)
	_material.set_shader_parameter("clarao", clarao)
	_material.set_shader_parameter("giro", giro)
	_material.set_shader_parameter("opacidade", opacidade)

	# vista parada enquanto anda: balança um pouco
	position = Vector3.ZERO
	if total <= 1 and fps > 0.0 and dados.get("repete", true):
		position.y = absf(sin(_tempo * fps * 0.8)) * float(dados.get("pulo", 0.05))


## Quantos quadros a animação tem na vista principal (a primeira da lista).
func _duracao_em_quadros(dados: Dictionary) -> int:
	return _quantos(dados["vistas"].values()[0])


func _quantos(conjunto: String) -> int:
	var chave: String = aparencia["pasta"] + conjunto
	if not _contagem.has(chave):
		var n := 0
		while ResourceLoader.exists("%s%s_%02d.png" % [aparencia["pasta"], conjunto, n + 1]):
			n += 1
		_contagem[chave] = n
	return _contagem[chave]


func _textura(conjunto: String, indice: int) -> Texture2D:
	var caminho := "%s%s_%02d.png" % [aparencia["pasta"], conjunto, indice + 1]
	if not _texturas.has(caminho):
		_texturas[caminho] = load(caminho)
	return _texturas[caminho]
