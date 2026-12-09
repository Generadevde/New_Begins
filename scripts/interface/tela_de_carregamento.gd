class_name TelaDeCarregamento
extends Control
## Tela de carregamento: cobre tudo até o mundo em volta estar pronto (relevo,
## chão em blocos e cavernas). Mostra a etapa, uma barra de progresso e dicas.

const DICAS := [
	"Blocos só se põem no modo construção (tecla B); fora dele, os cliques quebram.",
	"Tecla E pega o que estiver no chão na sua mira. Esc abre a pausa: salvar, carregar e opções.",
	"Aperte B para o modo construção: arraste um plano e ponha tudo de uma vez.",
	"Segure o botão para continuar quebrando.",
	"A fúria enche no meio da briga e baixa devagar quando ela acaba.",
	"Aperte T para ver a árvore de habilidades. Cada nível dá um ponto.",
	"À noite os esqueletos saem. A luz do sol desmancha a ossada deles.",
	"As cercas se ligam sozinhas; a porteira abre com a mão livre.",
	"Tochas fincadas clareiam em volta e afastam o escuro das cavernas.",
]

var mundo: Mundo
var _parte := 0.0  ## o que a barra mostra (anda suave até o valor de verdade)
var _dica := 0
var _troca := 6.0


func preparar(o_mundo: Mundo) -> void:
	mundo = o_mundo
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dica = randi() % DICAS.size()


func _process(delta: float) -> void:
	if not visible or mundo == null:
		return
	var p: Array = mundo.progresso_da_carga()
	_parte = move_toward(_parte, float(p[0]), delta * 0.8)
	_troca -= delta
	if _troca <= 0.0:
		_troca = 6.0
		_dica = (_dica + 1) % DICAS.size()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0b0e"))
	# um degradê quente embaixo, como o começo de um amanhecer
	for k in 24:
		var y := size.y * (0.55 + 0.45 * k / 24.0)
		draw_rect(Rect2(0, y, size.x, size.y / 48.0 + 1), Color(0.35, 0.18, 0.08, 0.012 * k))
	var meio := size / 2.0
	var titulo := "New Begins"
	Estilo.texto(self, Vector2(meio.x - Estilo.largura(titulo, 64) / 2.0, meio.y - 90), titulo, 64, Estilo.FURIA_LUZ)
	var etapa: String = mundo.progresso_da_carga()[1] + "..." if mundo != null else "..."
	Estilo.texto(self, Vector2(meio.x - Estilo.largura(etapa, 22) / 2.0, meio.y - 20), etapa, 22, Estilo.TEXTO)
	var r := Rect2(meio.x - 260, meio.y + 6, 520, 16)
	draw_rect(r.grow(3), Estilo.BORDA_ESCURA)
	draw_rect(r.grow(2), Estilo.BORDA, false, 2.0)
	Estilo.barra(self, r, _parte, Estilo.FURIA, Estilo.FURIA_LUZ)
	var pct := "%d%%" % int(_parte * 100.0)
	Estilo.texto(self, Vector2(meio.x - Estilo.largura(pct, 16) / 2.0, meio.y + 52), pct, 16, Estilo.TEXTO_APAGADO)
	var dica: String = DICAS[_dica]
	Estilo.texto(self, Vector2(meio.x - Estilo.largura(dica, 17) / 2.0, size.y - 60), dica, 17, Estilo.TEXTO_APAGADO)
	# um losango girando, para mostrar que está trabalhando
	var t := Time.get_ticks_msec() * 0.003
	var c := Vector2(meio.x, meio.y + 90)
	var pts := PackedVector2Array()
	for k in 4:
		pts.append(c + Vector2(cos(t + k * PI / 2.0), sin(t + k * PI / 2.0)) * 9.0)
	draw_colored_polygon(pts, Estilo.FURIA)
