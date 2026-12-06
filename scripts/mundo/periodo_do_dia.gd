class_name PeriodoDoDia
extends Resource
## A "cara" de um período do dia: luz, céu, neblina e gradação de cor.
## Cada período vale por inteiro entre `pleno_de` e `pleno_ate`; fora disso o
## jogo mistura aos poucos com o período vizinho.
## Os quatro períodos ficam em res://atmosfera/ e podem ser editados no Inspector.

@export var nome := "Dia"

@export_group("Horário")
## Hora em que o período já está por inteiro.
@export_range(0.0, 24.0, 0.25) var pleno_de := 8.5
## Hora em que ele começa a virar o período seguinte.
@export_range(0.0, 24.0, 0.25) var pleno_ate := 15.5

@export_group("Luz")
## Cor da luz do sol (ou da lua, à noite).
@export var cor_da_luz := Color("fff4e0")
@export_range(0.0, 3.0, 0.05) var energia_da_luz := 1.0
## Luz que chega em tudo, mesmo na sombra.
@export var cor_ambiente := Color("b6c4dc")
@export_range(0.0, 2.0, 0.05) var energia_ambiente := 0.5
## Força das lanternas, tochas e fogueiras (0 = apagadas de dia).
@export_range(0.0, 1.0, 0.05) var luzes_quentes := 0.0

@export_group("Céu")
@export var ceu_topo := Color("3d78d0")
@export var ceu_horizonte := Color("bcdcf5")
@export var tinta_das_nuvens := Color.WHITE
@export_range(0.0, 1.0, 0.05) var estrelas := 0.0

@export_group("Neblina")
@export var cor_da_neblina := Color("bcd6ee")
@export_range(0.0, 0.05, 0.0005) var densidade_da_neblina := 0.004

@export_group("Gradação de cor")
## Cor que multiplica a imagem inteira do mundo (branco = sem mudança).
@export var tinta := Color.WHITE
@export_range(0.0, 2.0, 0.01) var saturacao := 1.0
@export_range(0.5, 1.5, 0.01) var contraste := 1.0
@export_range(0.3, 1.5, 0.01) var brilho := 1.0


## Devolve a mistura entre dois períodos: t = 0 é só `a`, t = 1 é só `b`.
static func misturar(a: PeriodoDoDia, b: PeriodoDoDia, t: float) -> PeriodoDoDia:
	var m := PeriodoDoDia.new()
	m.nome = a.nome if t < 0.5 else b.nome
	m.cor_da_luz = a.cor_da_luz.lerp(b.cor_da_luz, t)
	m.energia_da_luz = lerpf(a.energia_da_luz, b.energia_da_luz, t)
	m.cor_ambiente = a.cor_ambiente.lerp(b.cor_ambiente, t)
	m.energia_ambiente = lerpf(a.energia_ambiente, b.energia_ambiente, t)
	m.luzes_quentes = lerpf(a.luzes_quentes, b.luzes_quentes, t)
	m.ceu_topo = a.ceu_topo.lerp(b.ceu_topo, t)
	m.ceu_horizonte = a.ceu_horizonte.lerp(b.ceu_horizonte, t)
	m.tinta_das_nuvens = a.tinta_das_nuvens.lerp(b.tinta_das_nuvens, t)
	m.estrelas = lerpf(a.estrelas, b.estrelas, t)
	m.cor_da_neblina = a.cor_da_neblina.lerp(b.cor_da_neblina, t)
	m.densidade_da_neblina = lerpf(a.densidade_da_neblina, b.densidade_da_neblina, t)
	m.tinta = a.tinta.lerp(b.tinta, t)
	m.saturacao = lerpf(a.saturacao, b.saturacao, t)
	m.contraste = lerpf(a.contraste, b.contraste, t)
	m.brilho = lerpf(a.brilho, b.brilho, t)
	return m
