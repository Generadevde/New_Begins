extends Node3D
## Monta o primeiro campo: céu com dia e noite, terreno, vegetação e o jogador.

const SEMENTE := 2026

var jogador: Jogador
var ceu: Ceu


func _ready() -> void:
	ceu = Ceu.new()
	ceu.name = "Ceu"
	add_child(ceu)
	var terreno := Terreno.new()
	terreno.name = "Terreno"
	add_child(terreno)
	terreno.gerar(SEMENTE)
	var vegetacao := Vegetacao.new()
	vegetacao.name = "Vegetacao"
	add_child(vegetacao)
	vegetacao.plantar(terreno, SEMENTE)
	jogador = Jogador.new()
	jogador.name = "Jogador"
	add_child(jogador)
	var x := Terreno.centro_do_caminho(0.0)
	jogador.position = Vector3(x, terreno.altura(x, 0.0) + 0.5, 0.0)
