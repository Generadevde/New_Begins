class_name FonteDeLuz
extends OmniLight3D
## Luz quente de lanterna, tocha ou fogueira. Acende sozinha conforme o
## período do dia (valor `luzes_quentes` do período) e treme de leve.
## Basta pôr como filha do objeto que ilumina.

@export var energia_acesa := 3.2
@export_range(0.0, 0.5, 0.01) var tremor := 0.12

var _ceu: Ceu
var _fase := 0.0


func _ready() -> void:
	light_color = Color("ffb057")
	omni_range = 9.0
	omni_attenuation = 1.4
	_fase = randf() * 10.0
	_ceu = get_tree().get_first_node_in_group("ceu") as Ceu


func _process(delta: float) -> void:
	_fase += delta
	var acesa := _ceu.atual.luzes_quentes if _ceu != null else 1.0
	var treme := 1.0 + tremor * (sin(_fase * 9.0) * 0.6 + sin(_fase * 23.0) * 0.4)
	light_energy = energia_acesa * acesa * treme
	visible = acesa > 0.01
