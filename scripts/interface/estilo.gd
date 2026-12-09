class_name Estilo
extends RefCounted
## Cores e peças desenhadas da interface no estilo sombrio (pedra escura e
## ferro velho, na pegada do Warcraft 3). Tudo é desenhado por código, sem
## imagens, para ficar nítido em qualquer tamanho.

const FONTE := preload("res://arte/fontes/Almendra-Bold.ttf")

const FUNDO := Color("16171b")  ## fundo dos painéis
const BORDA := Color("4d4943")  ## ferro velho da moldura
const BORDA_CLARA := Color("75705f")
const BORDA_ESCURA := Color("0a0a0c")
const REBITE := Color("8a7f62")
const ESPACO_FUNDO := Color("0e0f12")
const ESPACO_LUZ := Color("2c2e35")  ## beirada de baixo/direita do espaço (afundado)
const ESPACO_SOMBRA := Color("050506")
const DESTAQUE := Color("c9a45a")  ## ouro velho: espaço sob o mouse
const TEXTO := Color("d8ceb6")
const TEXTO_APAGADO := Color("6d6659")
const MAO_ESQUERDA := Color("d9b45a")  ## dourado (E)
const MAO_DIREITA := Color("5aa9ff")  ## azul (D)
const VIDA := Color("8e2420")
const VIDA_LUZ := Color("c0443a")
const FOLEGO := Color("3f7290")
const FOLEGO_LUZ := Color("6aa3c2")
const FOME := Color("a8772a")
const FOME_LUZ := Color("d8a850")
const FURIA := Color("b8892c")  ## ouro da fúria
const FURIA_LUZ := Color("f2cf6b")
const NIVEL := Color("8f8466")  ## experiência: ouro apagado
const NIVEL_LUZ := Color("cfc19a")


## Losango (habilidade, nível): fundo, borda e cor de dentro.
static func losango(c: CanvasItem, meio: Vector2, raio: float, dentro: Color, borda := BORDA, grossura := 3.0) -> void:
	var pts := PackedVector2Array([meio + Vector2(0, -raio), meio + Vector2(raio, 0), meio + Vector2(0, raio), meio + Vector2(-raio, 0)])
	var sombra := PackedVector2Array()
	for p in pts:
		sombra.append(p + Vector2(0, 3))
	c.draw_colored_polygon(sombra, Color(0, 0, 0, 0.6))
	c.draw_colored_polygon(pts, dentro)
	pts.append(pts[0])
	c.draw_polyline(pts, BORDA_ESCURA, grossura + 3.0)
	c.draw_polyline(pts, borda, grossura)


## Moldura de painel: fundo escuro, borda de ferro com luz em cima e rebites nos cantos.
static func moldura(c: CanvasItem, r: Rect2, opacidade := 0.94) -> void:
	c.draw_rect(r, Color(FUNDO, opacidade))
	c.draw_rect(r, BORDA_ESCURA, false, 6.0)
	c.draw_rect(r.grow(-2), BORDA, false, 3.0)
	c.draw_line(r.position + Vector2(3, 3), Vector2(r.end.x - 3, r.position.y + 3), BORDA_CLARA, 1.0)
	c.draw_line(r.position + Vector2(3, 3), Vector2(r.position.x + 3, r.end.y - 3), BORDA_CLARA, 1.0)
	for canto in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var p := Vector2(canto) + (r.get_center() - Vector2(canto)).sign() * 6.0
		c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), REBITE)
		c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), BORDA_ESCURA, false, 1.0)


## Um espaço de item, afundado na moldura.
static func espaco(c: CanvasItem, r: Rect2, destaque := false) -> void:
	c.draw_rect(r, ESPACO_FUNDO)
	c.draw_line(r.position, Vector2(r.end.x, r.position.y), ESPACO_SOMBRA, 2.0)
	c.draw_line(r.position, Vector2(r.position.x, r.end.y), ESPACO_SOMBRA, 2.0)
	c.draw_line(Vector2(r.position.x, r.end.y), r.end, ESPACO_LUZ, 2.0)
	c.draw_line(Vector2(r.end.x, r.position.y), r.end, ESPACO_LUZ, 2.0)
	if destaque:
		c.draw_rect(r.grow(-1), DESTAQUE, false, 2.0)


## Texto com sombra.
static func texto(c: CanvasItem, pos: Vector2, s: String, tam: int, cor := TEXTO) -> void:
	c.draw_string(FONTE, pos + Vector2(1, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.9))
	c.draw_string(FONTE, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


static func largura(s: String, tam: int) -> float:
	return FONTE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


## Ícone e quantidade de uma pilha dentro do espaço.
static func pilha(c: CanvasItem, p: Variant, r: Rect2, cor := Color.WHITE) -> void:
	if p == null:
		return
	var icone := Itens.icone(p["id"])
	var dentro := r.grow(-r.size.x * 0.08)
	c.draw_texture_rect(icone, dentro, false, cor)
	var n := int(p["quantidade"])
	if n > 1:
		var s := str(n)
		var tam := int(r.size.y * 0.36)
		texto(c, r.end - Vector2(largura(s, tam) + 4, 5), s, tam, Color.WHITE)
	# durabilidade: barrinha embaixo, só depois de começar a gastar
	var dura := Itens.dura(p["id"])
	var uso := int(p.get("uso", 0))
	if dura > 0 and uso > 0:
		var parte := clampf(1.0 - float(uso) / dura, 0.0, 1.0)
		var fundo := Rect2(r.position + Vector2(r.size.x * 0.14, r.size.y * 0.84), Vector2(r.size.x * 0.72, maxf(3.0, r.size.y * 0.07)))
		c.draw_rect(fundo.grow(1), Color(0, 0, 0, 0.8 * cor.a))
		var tom := Color(0.85, 0.2, 0.15).lerp(Color(0.95, 0.8, 0.2), clampf(parte * 2.0, 0.0, 1.0)).lerp(Color(0.35, 0.85, 0.3), clampf(parte * 2.0 - 1.0, 0.0, 1.0))
		tom.a = cor.a
		c.draw_rect(Rect2(fundo.position, Vector2(fundo.size.x * parte, fundo.size.y)), tom)


## Barra (vida, fôlego) com fundo afundado e brilho em cima.
static func barra(c: CanvasItem, r: Rect2, parte: float, cor: Color, luz: Color) -> void:
	espaco(c, r)
	var cheio := Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * clampf(parte, 0.0, 1.0), r.size.y - 4))
	c.draw_rect(cheio, cor)
	c.draw_rect(Rect2(cheio.position, Vector2(cheio.size.x, maxf(cheio.size.y * 0.3, 1.0))), luz)
