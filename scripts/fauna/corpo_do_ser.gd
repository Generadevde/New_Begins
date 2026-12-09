class_name CorpoDoSer
extends Node3D
## Ser em 3D low poly, montado em partes (cabeça, braços, pernas...) feitas no
## Blender (ferramentas/lowpoly/seres_sombrios.py). As animações são feitas
## aqui por código: a cada quadro a espécie diz quanto cada parte gira
## (ver Poses), e o corpo aplica sobre a pose de descanso.
##
## A aparência de cada espécie é um dicionário:
##   modelo (.glb), poses (nome da espécie em Poses: animação, segundos ->
##   {parte: [giro, desvio]})
##   e "animacoes": nome -> {"fps": n, "quadros": n, "repete": bool}.
## "quadros" e "fps" só servem para saber a duração e o quadro do golpe
## (quadro_atual), como era com os desenhos.

signal terminou(animacao: String)  ## animação que não repete chegou ao fim

var aparencia: Dictionary
var animacao := ""
var ser: Node3D
var clarao := 0.0  ## vermelho do golpe, some sozinho
var tinta := Color(0, 0, 0, 0):  ## cor da variante (alfa 0 = normal)
	set(c):
		tinta = c
		for material in _materiais:
			material.set_shader_parameter("tinta", Vector3(c.r, c.g, c.b))
			material.set_shader_parameter("tinta_forca", 0.0 if c.a <= 0.0 else 0.55)
var giro := 0.0  ## tombo de lado (radianos), para o bicho morto
var opacidade := 1.0

var _tempo := 0.0
var _acabou := false
var _tombo: Node3D
var _partes := {}  ## nome -> Node3D
var _descanso := {}  ## nome -> Transform3D
var _materiais: Array[ShaderMaterial] = []
var _malhas_escondidas := {}  ## parte -> malha tirada (so_a_parte)


func preparar(o_ser: Node3D, a_aparencia: Dictionary) -> void:
	ser = o_ser
	aparencia = a_aparencia
	_tombo = Node3D.new()
	_tombo.name = "Tombo"
	add_child(_tombo)
	var modelo: Node3D = (load(aparencia["modelo"]) as PackedScene).instantiate()
	modelo.rotation.y = PI  # no Blender a frente é -Y; aqui o ser olha para -Z
	_tombo.add_child(modelo)
	var corpo := ShaderMaterial.new()
	corpo.shader = preload("res://shaders/ser_lowpoly.gdshader")
	var brilho := corpo.duplicate() as ShaderMaterial
	brilho.set_shader_parameter("brilha", true)
	_materiais = [corpo, brilho]
	_guardar(modelo, corpo, brilho)


func _guardar(no: Node, corpo: ShaderMaterial, brilho: ShaderMaterial) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in malha.mesh.get_surface_count():
			var antigo := malha.mesh.surface_get_material(i)
			var nome := antigo.resource_name if antigo != null else ""
			malha.set_surface_override_material(i, brilho if nome.begins_with("brilho") else corpo)
	if no is Node3D and no.name != "Tombo":
		_partes[String(no.name)] = no
		_descanso[String(no.name)] = (no as Node3D).transform
	for filho in no.get_children():
		_guardar(filho, corpo, brilho)


## Pendura um modelo numa parte do corpo (a armadura do esqueleto), com os
## mesmos materiais do corpo (clarão, tinta, sumir). Devolve o nó (ou null).
func pendurar(nome_da_parte: String, caminho: String) -> Node3D:
	var parte_no: Node3D = _partes.get(nome_da_parte)
	if parte_no == null or not ResourceLoader.exists(caminho):
		return null
	var no: Node3D = (load(caminho) as PackedScene).instantiate()
	_pintar(no)
	parte_no.add_child(no)
	return no


func _pintar(no: Node) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in malha.mesh.get_surface_count():
			var antigo := malha.mesh.surface_get_material(i)
			var nome := antigo.resource_name if antigo != null else ""
			malha.set_surface_override_material(i, _materiais[1] if nome.begins_with("brilho") else _materiais[0])
	for filho in no.get_children():
		_pintar(filho)


## Uma parte do corpo pelo nome (null se não tem).
func parte(nome: String) -> Node3D:
	return _partes.get(nome)


## Esconde todas as partes menos uma (o crânio do esqueleto no chão). As
## partes de dentro continuam lá, só sem malha.
func so_a_parte(nome: String) -> void:
	for parte: String in _partes:
		var no: Node3D = _partes[parte]
		if no is MeshInstance3D and parte != nome and (no as MeshInstance3D).mesh != null:
			_malhas_escondidas[parte] = (no as MeshInstance3D).mesh
			(no as MeshInstance3D).mesh = null


## Volta a mostrar as partes escondidas.
func mostrar_partes() -> void:
	for parte: String in _malhas_escondidas:
		(_partes[parte] as MeshInstance3D).mesh = _malhas_escondidas[parte]
	_malhas_escondidas.clear()


## Começa uma animação. Pedir a mesma que já está tocando não reinicia,
## a não ser com `do_inicio`.
func tocar(nome: String, do_inicio := false) -> void:
	if nome == animacao and not do_inicio:
		return
	animacao = nome
	_tempo = 0.0
	_acabou = false


func quadro_atual() -> int:
	var dados: Dictionary = aparencia["animacoes"][animacao]
	return int(_tempo * float(dados.get("fps", 10.0)))


func _duracao(dados: Dictionary) -> float:
	return float(dados.get("quadros", 1)) / float(dados.get("fps", 10.0))


func _process(delta: float) -> void:
	if animacao.is_empty():
		return
	var dados: Dictionary = aparencia["animacoes"][animacao]
	_tempo += delta
	var t := _tempo
	if not dados.get("repete", true):
		var fim := _duracao(dados)
		if _tempo >= fim:
			t = fim
			if not _acabou:
				_acabou = true
				terminou.emit(animacao)
	var pose: Dictionary = Poses.de(aparencia["poses"], animacao, t)
	for nome: String in _partes:
		var parte: Node3D = _partes[nome]
		var descanso: Transform3D = _descanso[nome]
		if pose.has(nome):
			var p: Array = pose[nome]
			parte.transform = Transform3D(descanso.basis * Basis.from_euler(p[0]), descanso.origin + (p[1] if p.size() > 1 else Vector3.ZERO))
		else:
			parte.transform = descanso
	_tombo.rotation.z = giro
	clarao = move_toward(clarao, 0.0, delta * 3.0)
	for material in _materiais:
		material.set_shader_parameter("clarao", clarao)
		material.set_shader_parameter("opacidade", opacidade)
