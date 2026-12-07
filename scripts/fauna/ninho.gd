class_name Ninho
extends Node3D
## Ninho de grama de uma galinha, com os ovos dela. Fica no mundo (e no
## salvamento) mesmo com o jogador longe. O botão direito mirando nele pega
## um ovo (vira o item "ovo").

const GRUPO := "ninho"
const MAXIMO := 12
const ESCALA := 1.6

var ovos := 0
var _ovos: Array[Node3D] = []


func _ready() -> void:
	add_to_group(GRUPO)
	var base := Modelo.cena("res://modelos/itens/ninho.glb")
	base.scale = Vector3.ONE * ESCALA
	add_child(base)
	_desenhar()


func por_ovo() -> void:
	ovos = mini(ovos + 1, MAXIMO)
	_desenhar()


## Tira um ovo. Devolve true se tinha.
func tirar_ovo() -> bool:
	if ovos <= 0:
		return false
	ovos -= 1
	_desenhar()
	return true


func _desenhar() -> void:
	for o in _ovos:
		o.queue_free()
	_ovos.clear()
	for i in ovos:
		var o := Modelo.cena("res://modelos/itens/ovo.glb")
		# espiral do meio para a borda, em pé e meio deitados
		var a := i * 2.4
		var r := 0.04 + 0.022 * i
		o.position = Vector3(cos(a) * r, 0.06, sin(a) * r) * ESCALA * 0.75
		o.rotation = Vector3(0.6 * sin(i * 1.7), a, 0.5 * cos(i * 1.3))
		o.scale = Vector3.ONE * 0.9
		add_child(o)
		_ovos.append(o)


func para_salvar() -> Array:
	var p := global_position
	return [p.x, p.y, p.z, ovos]
