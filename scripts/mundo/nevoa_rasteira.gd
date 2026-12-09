class_name NevoaRasteira
extends Node3D
## Neblina rasteira do amanhecer: manchas leitosas rente ao chão em volta do
## jogador, que aparecem com a neblina da manhã (Ceu.neblina_da_manha) e
## somem com o sol subindo. Cada mancha que fica para trás reaparece do outro
## lado, à frente.

const MANCHAS := 46
const RAIO := 55.0
const TAMANHO := Vector2(14.0, 26.0)

var ceu: Ceu
var planeta: Planeta
var jogador: Node3D

var _manchas: Array[Sprite3D] = []
var _forca := 0.0


func _ready() -> void:
	top_level = true
	var textura := _textura()
	for i in MANCHAS:
		var s := Sprite3D.new()
		s.texture = textura
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.shaded = false
		s.transparent = true
		s.no_depth_test = false
		s.fixed_size = false
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.modulate.a = 0.0
		s.visible = false
		add_child(s)
		_manchas.append(s)


## Mancha redonda e macia (gradiente do meio para a borda).
static func _textura() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0 + 0.5, (y - n / 2.0 + 0.5) * 1.8).length() / (n / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	if ceu == null or jogador == null:
		return
	# depois da chuva a neblina da manhã vem mais forte
	var umida := 1.0 + (ceu.clima.molhado * 0.8 if ceu.clima != null else 0.0)
	_forca = move_toward(_forca, minf(ceu.neblina_da_manha * umida, 1.5) * (1.0 - ceu.coberto), delta * 0.2)
	var ligado := _forca > 0.01
	var centro := jogador.global_position
	var cima := centro.normalized()
	var base := Planeta.base_local(cima)
	var cor: Color = ceu.atual.ceu_horizonte.lightened(0.35)
	for i in _manchas.size():
		var s := _manchas[i]
		s.visible = ligado
		if not ligado:
			continue
		var fora := s.global_position - centro
		fora -= cima * fora.dot(cima)
		if not s.has_meta("posta") or fora.length() > RAIO:
			_por(s, centro, base, s.has_meta("posta"))
		var longe := (s.global_position - centro).length()
		# nos vales (mais baixo que o jogador) ela junta mais grossa; no alto quase some
		var desnivel := float(s.get_meta("alt", 0.0)) - (centro.length() - planeta.raio)
		var vale := clampf(1.0 - desnivel / 12.0, 0.35, 1.8)
		cor.a = minf(_forca * 0.32 * vale, 0.7) * smoothstep(RAIO, RAIO * 0.6, longe) * smoothstep(2.0, 9.0, longe)
		s.modulate = cor


## Põe a mancha num lugar em volta do jogador, rente ao chão.
func _por(s: Sprite3D, centro: Vector3, base: Basis, na_borda: bool) -> void:
	s.set_meta("posta", true)
	var giro := randf() * TAU
	var longe := RAIO * (randf_range(0.75, 0.95) if na_borda else sqrt(randf()) * 0.95)
	var ponto := centro + (base.x * cos(giro) + base.z * sin(giro)) * longe
	var d := ponto.normalized()
	var alt := Subsolo.topo_em_blocos(maxf(planeta.gerador.altitude(d), 0.0))
	var tamanho := randf_range(TAMANHO.x, TAMANHO.y)
	s.set_meta("alt", alt)
	s.pixel_size = tamanho / 64.0
	s.global_transform = Transform3D(base, d * (planeta.raio + alt + tamanho * 0.12))
