extends Node3D
## Monta o primeiro campo: céu com dia e noite, terreno, vegetação e o jogador.

const SEMENTE := 2026

var jogador: Jogador
var ceu: Ceu
var terreno: Terreno
var vegetacao: Vegetacao


func _ready() -> void:
	ceu = Ceu.new()
	ceu.name = "Ceu"
	add_child(ceu)
	terreno = Terreno.new()
	terreno.name = "Terreno"
	add_child(terreno)
	terreno.gerar(SEMENTE)
	vegetacao = Vegetacao.new()
	vegetacao.name = "Vegetacao"
	add_child(vegetacao)
	vegetacao.plantar(terreno, SEMENTE)
	jogador = Jogador.new()
	jogador.name = "Jogador"
	add_child(jogador)
	var x := Terreno.centro_do_caminho(0.0)
	jogador.position = Vector3(x, terreno.altura(x, 0.0) + 0.5, 0.0)


## Desenha o mapa do mundo visto de cima, com 1 pixel por metro: grama, terra
## e um ponto escuro em cada árvore. É o que o minimapa mostra.
func criar_mapa() -> ImageTexture:
	var n := Terreno.TAMANHO
	var metade := n / 2.0
	var imagem := Image.create(n, n, false, Image.FORMAT_RGB8)
	var grama := Color("5f9a3c")
	var terra := Color("a9693d")
	for z in n:
		for x in n:
			var mx := x - metade + 0.5
			var mz := z - metade + 0.5
			var cor := terra if terreno.terra_em(mx, mz) > 0.5 else grama
			imagem.set_pixel(x, z, cor * (0.9 + 0.035 * terreno.altura(mx, mz)))
	for arvore in vegetacao.arvores:
		var x := int(arvore.x + metade)
		var z := int(arvore.y + metade)
		for dz in 2:
			for dx in 2:
				imagem.set_pixel(clampi(x + dx, 0, n - 1), clampi(z + dz, 0, n - 1), Color("2c5a2a"))
	return ImageTexture.create_from_image(imagem)
