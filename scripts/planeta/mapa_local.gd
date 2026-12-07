class_name MapaLocal
extends RefCounted
## Mapa pequeno do terreno em volta do jogador, visto de cima e com o norte
## para cima, com o relevo sombreado. É o que o minimapa mostra (as árvores e
## os bichos o HUD desenha por cima, ao vivo). A imagem é refeita fora da linha
## principal sempre que o jogador se afasta do meio do último mapa.

const PIXELS := 96
const METROS_POR_PIXEL := 2.0
const REFAZER_A_CADA := 24.0  ## metros andados antes de pedir um mapa novo
const RELEVO := 5.0  ## exagero do sombreado do relevo
const CURVA := 6.0  ## metros entre uma curva de nível e outra
const AGUA := Color("1f3442")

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


## Roda fora da linha principal. As cores são as do chão do jogo (Pedaco.PALETA)
## e o relevo aparece sombreado, com a luz vindo do noroeste, e com curvas de
## nível a cada poucos metros.
func _desenhar(meio: Vector3) -> void:
	var base := Planeta.base_local(meio.normalized())
	var n := PIXELS + 1
	var alturas := PackedFloat32Array()
	var materiais := PackedInt32Array()
	alturas.resize(n * n)
	materiais.resize(n * n)
	for py in n:
		for px in n:
			var leste := (px + 0.5 - PIXELS / 2.0) * METROS_POR_PIXEL
			var sul := (py + 0.5 - PIXELS / 2.0) * METROS_POR_PIXEL
			var direcao := (meio + base.x * leste + base.z * sul).normalized()
			var alt := _gerador.altitude(direcao)
			alturas[py * n + px] = alt
			materiais[py * n + px] = Pedaco.MATERIAL_DO_BIOMA[_gerador.bioma(alt, _gerador.temperatura(direcao, alt), _gerador.umidade(direcao))]
	var imagem := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGB8)
	var luz := Vector3(-1.0, 1.4, -1.0).normalized()  # noroeste, de cima
	for py in PIXELS:
		for px in PIXELS:
			var alt := alturas[py * n + px]
			var cor: Color
			if alt < 0.0:
				cor = AGUA.darkened(0.45 * smoothstep(0.0, 60.0, -alt))
			else:
				cor = Pedaco.PALETA[materiais[py * n + px]]
				# relevo: o lado virado para a luz clareia, o de trás escurece
				var dx := (alturas[py * n + px + 1] - alt) / METROS_POR_PIXEL
				var dz := (alturas[(py + 1) * n + px] - alt) / METROS_POR_PIXEL
				var normal := Vector3(-dx * RELEVO, 1.0, -dz * RELEVO).normalized()
				cor = cor * clampf(0.45 + 0.75 * normal.dot(luz), 0.35, 1.35)
				# curva de nível
				if floori(alt / CURVA) != floori(alturas[py * n + px + 1] / CURVA) or floori(alt / CURVA) != floori(alturas[(py + 1) * n + px] / CURVA):
					cor = cor.darkened(0.18)
			imagem.set_pixel(px, py, cor)
	_trava.lock()
	_novo = [imagem, meio, base]
	_trava.unlock()
