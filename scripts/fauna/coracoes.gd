class_name Coracoes
extends Node3D
## Coraçõezinhos de pixel que sobem e somem em cima de um bicho (namoro,
## nascimento). Desenhados por código, sem imagem.

const DESENHO := [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
]
const DURACAO := 2.6

static var _textura: ImageTexture


## Solta alguns corações em cima do bicho, a `alto` metros do chão dele.
static func soltar(sobre: Node3D, alto: float) -> void:
	var c := Coracoes.new()
	sobre.add_child(c)
	c.position = Vector3(0, alto, 0)


static func _figura() -> ImageTexture:
	if _textura == null:
		var img := Image.create(DESENHO[0].length(), DESENHO.size(), false, Image.FORMAT_RGBA8)
		for y in DESENHO.size():
			var linha: String = DESENHO[y]
			for x in linha.length():
				if linha[x] == "X":
					var claro := y <= 1 and x in [1, 2]
					img.set_pixel(x, y, Color("ff9aa8") if claro else Color("d8263c"))
		_textura = ImageTexture.create_from_image(img)
	return _textura


func _ready() -> void:
	for i in 4:
		var s := Sprite3D.new()
		s.texture = Coracoes._figura()
		s.pixel_size = 0.04
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.shaded = false
		s.position = Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
		s.modulate.a = 0.0
		add_child(s)
		var t := create_tween()
		t.tween_interval(i * 0.45)
		t.tween_property(s, "modulate:a", 1.0, 0.2)
		t.parallel().tween_property(s, "position:y", 0.9, DURACAO - 0.6).as_relative()
		t.tween_property(s, "modulate:a", 0.0, 0.5)
	await get_tree().create_timer(DURACAO + 4 * 0.45).timeout
	queue_free()
