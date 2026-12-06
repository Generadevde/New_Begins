class_name MapaLocal
extends RefCounted
## Mapa pequeno do terreno em volta do jogador, visto de cima e com o norte
## para cima. É o que o minimapa mostra. A imagem é refeita fora da linha
## principal sempre que o jogador se afasta do meio do último mapa.

const PIXELS := 96
const METROS_POR_PIXEL := 2.0
const REFAZER_A_CADA := 24.0  ## metros andados antes de pedir um mapa novo

var textura := ImageTexture.new()
var extensao := PIXELS * METROS_POR_PIXEL  ## metros de lado que o mapa cobre

var _gerador: GeradorDoPlaneta
var _meio := Vector3.ZERO  ## ponto do mundo no meio do mapa atual
var _base := Basis.IDENTITY
var _calculando := false
var _trava := Mutex.new()
var _novo: Array = []


func _init(gerador: GeradorDoPlaneta) -> void:
	_gerador = gerador
	textura = ImageTexture.create_from_image(Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGB8))


## Chamar todo quadro. Devolve onde o jogador está no mapa, de 0 a 1.
func atualizar(posicao: Vector3) -> Vector2:
	_trava.lock()
	var chegou: Array = _novo
	_novo = []
	_trava.unlock()
	if not chegou.is_empty():
		textura.update(chegou[0])
		_meio = chegou[1]
		_base = chegou[2]
		_calculando = false
	if not _calculando and (_meio == Vector3.ZERO or _meio.distance_to(posicao) > REFAZER_A_CADA):
		_calculando = true
		WorkerThreadPool.add_task(_desenhar.bind(posicao))
	if _meio == Vector3.ZERO:
		return Vector2(0.5, 0.5)  # o primeiro mapa ainda não chegou
	var fora := posicao - _meio
	return Vector2(0.5, 0.5) + Vector2(fora.dot(_base.x), fora.dot(_base.z)) / extensao


## Roda fora da linha principal.
func _desenhar(meio: Vector3) -> void:
	var base := Planeta.base_local(meio.normalized())
	var imagem := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGB8)
	for py in PIXELS:
		for px in PIXELS:
			var leste := (px + 0.5 - PIXELS / 2.0) * METROS_POR_PIXEL
			var sul := (py + 0.5 - PIXELS / 2.0) * METROS_POR_PIXEL
			var direcao := (meio + base.x * leste + base.z * sul).normalized()
			var alt := _gerador.altitude(direcao)
			var cor: Color = GeradorDoPlaneta.CORES[_gerador.bioma(alt, _gerador.temperatura(direcao, alt), _gerador.umidade(direcao))]
			if alt < 0.0:
				cor = cor.darkened(0.4 * smoothstep(0.0, 60.0, -alt))
			else:
				cor = cor * (0.86 + 0.14 * sin(alt * 0.5))  # curvas de nível suaves
			imagem.set_pixel(px, py, cor)
	_trava.lock()
	_novo = [imagem, meio, base]
	_trava.unlock()
