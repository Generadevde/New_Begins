class_name NumeroDeDano
extends Label3D
## O número do dano que sobe e some onde o golpe pegou.
## Branco-amarelado: o jogador bateu. Vermelho: o jogador levou.
## Cinza: um bicho bateu em outro (ou o raio, o furacão...).

const DO_JOGADOR := Color(1.0, 0.92, 0.6)
const NO_JOGADOR := Color(0.95, 0.25, 0.2)
const DE_OUTROS := Color(0.78, 0.78, 0.78)
const DURACAO := 0.9

var _tempo := 0.0
var _sobe := Vector3.ZERO
var _cor := Color.WHITE


static func mostrar(perto: Node, ponto: Vector3, valor: float, cor: Color) -> void:
	if valor < 0.5 or perto == null or not perto.is_inside_tree():
		return
	var n := NumeroDeDano.new()
	n._cor = cor
	n.text = str(roundi(valor))
	var grande := clampf(valor / 30.0, 0.0, 1.0)
	n.font_size = int(40 + 36 * grande)
	n.pixel_size = 0.004
	n.outline_size = 10
	n.outline_modulate = Color(0.05, 0.03, 0.03, 0.9)
	n.modulate = cor
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	n.fixed_size = false
	n.render_priority = 10
	n.font = Estilo.FONTE
	perto.get_tree().current_scene.add_child(n)
	n.global_position = ponto
	var cima := ponto.normalized()
	n._sobe = cima * 0.9 + Planeta.base_local(cima).x.rotated(cima, randf() * TAU) * 0.25


func _process(delta: float) -> void:
	_tempo += delta
	var t := _tempo / DURACAO
	global_position += _sobe * delta * (1.0 - t)
	modulate = Color(_cor, clampf(2.0 - 2.0 * t, 0.0, 1.0))
	outline_modulate.a = modulate.a * 0.9
	scale = Vector3.ONE * (1.0 + 0.4 * maxf(0.0, 0.15 - _tempo) / 0.15)
	if _tempo >= DURACAO:
		queue_free()
