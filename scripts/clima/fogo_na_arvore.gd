class_name FogoNaArvore
extends Node3D
## Árvore pegando fogo (raio). As chamas sobem pelo tronco e pela copa, a
## luz pisca, as faíscas voam; no fim a árvore tomba (vira tora no chão,
## como cortada) e o fogo se apaga devagar no pé dela.

const DURACAO := 26.0
static var _queimando := {}  ## chave da árvore -> true

var planeta: Planeta
var chave := ""
var base := Vector3.ZERO
var _tempo := 0.0
var _chamas: Array[Node3D] = []
var _luz: FonteDeLuz
var _faiscas: Faiscas
var _caiu := false


static func acender(pai: Node, o_planeta: Planeta, a_base: Vector3, a_chave: String) -> void:
	if _queimando.has(a_chave):
		return
	_queimando[a_chave] = true
	var f := FogoNaArvore.new()
	f.planeta = o_planeta
	f.chave = a_chave
	f.base = a_base
	f.name = "FogoNaArvore"
	pai.add_child(f)


func _ready() -> void:
	var cima := base.normalized()
	global_transform = Transform3D(Planeta.base_local(cima), base)
	for i in 7:
		var chama := Modelo.cena("res://modelos/pecas/fogueira_chama.glb")
		var ang := i * 2.4
		var alto := 1.0 + i * 1.1
		var longe := 0.35 + 0.25 * float(i > 2) + randf() * 0.6
		chama.position = Vector3(cos(ang) * longe, alto, sin(ang) * longe)
		chama.scale = Vector3.ONE * 0.01
		add_child(chama)
		_chamas.append(chama)
	_luz = FonteDeLuz.new()
	_luz.position = Vector3(0, 3.5, 0)
	add_child(_luz)
	_luz.preparar(26.0, 1.3)
	_faiscas = Faiscas.new()
	_faiscas.ritmo = 26.0
	_faiscas.espalha = 1.4
	_faiscas.position = Vector3(0, 4.5, 0)
	add_child(_faiscas)


func _process(delta: float) -> void:
	_tempo += delta
	# o fogo sobe pela árvore: cada chama acende um pouco depois da de baixo
	for i in _chamas.size():
		var c := _chamas[i]
		var vez := clampf((_tempo - i * 0.9) / 2.5, 0.0, 1.0)
		if _caiu:
			vez = clampf(1.0 - (_tempo - DURACAO) / 6.0, 0.0, 1.0) * float(i < 3)
		var t := _tempo * 7.0 + i * 1.7
		c.scale = Vector3.ONE * (1.6 + 0.5 * float(i % 2)) * vez * Vector3(1.0 + 0.08 * sin(t), 0.9 + 0.2 * sin(t * 1.3), 1.0 + 0.08 * cos(t))
	if not _caiu and _tempo >= DURACAO:
		_caiu = true
		_queimando.erase(chave)
		if planeta != null and not planeta.tirados.has(chave):
			planeta.bater_na_arvore(chave, base, 99999.0, base + global_basis.x * 2.0)
		for i in range(3, _chamas.size()):
			_chamas[i].visible = false
		_faiscas.ritmo = 6.0
		_faiscas.position = Vector3(0, 0.6, 0)
	if _caiu:
		_luz._base = 2.2 * 1.3 * clampf(1.0 - (_tempo - DURACAO) / 6.0, 0.0, 1.0)
		if _tempo > DURACAO + 6.0:
			queue_free()
