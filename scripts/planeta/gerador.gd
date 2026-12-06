class_name GeradorDoPlaneta
extends RefCounted
## Gerador de dados do planeta. Só faz contas: não cria malha nem nó nenhum.
##
## Tudo sai de três ruídos tridimensionais (relevo, temperatura e umidade),
## amostrados na direção que vai do centro do planeta até o ponto da
## superfície. Como a amostra é 3D, não existe emenda nos polos nem nas
## junções das faces. A mesma semente e a mesma versão dão sempre o mesmo mundo.

## Mudar este número quando a conta do gerador mudar: mundos salvos com outra
## versão não seriam mais iguais.
const VERSAO := 1

enum Bioma { OCEANO, PRAIA, CAMPO, FLORESTA, PINHEIRAL, SAVANA, DESERTO, NEVE, MONTANHA }

const NOMES: PackedStringArray = ["Oceano", "Praia", "Campo", "Floresta", "Pinheiral", "Savana", "Deserto", "Neve", "Montanha"]
const CORES: Array[Color] = [
	Color("2d6fb5"), Color("e8d59a"), Color("6fb24a"), Color("2f7d3a"), Color("3f6f5c"),
	Color("b9a14a"), Color("e0b46a"), Color("f2f6fb"), Color("8a7a6c"),
]

const ALTURA_DA_PRAIA := 2.5  ## até quantos metros acima do mar ainda é areia
const ALTURA_DA_MONTANHA := 190.0  ## acima disso o chão vira rocha
const FRIO_DA_NEVE := 0.2  ## temperatura abaixo da qual há neve

var semente: int
var raio: float

var _continente: FastNoiseLite
var _colinas: FastNoiseLite
var _cordilheira: FastNoiseLite
var _onde_ha_montanha: FastNoiseLite
var _detalhe: FastNoiseLite
var _temperatura: FastNoiseLite
var _umidade: FastNoiseLite


func _init(a_semente: int, o_raio := 5000.0) -> void:
	semente = a_semente
	raio = o_raio
	# As frequências valem para a esfera de raio 1: frequência 1 = formas do
	# tamanho do raio do planeta.
	# --- Relevo ---
	_continente = _ruido(1, 0.75, 5)
	_colinas = _ruido(2, 9.0, 3)
	_cordilheira = _ruido(3, 5.0, 4)
	_onde_ha_montanha = _ruido(4, 2.2, 2)
	_detalhe = _ruido(5, 180.0, 2)
	# --- Temperatura ---
	_temperatura = _ruido(6, 2.5, 3)
	# --- Umidade ---
	_umidade = _ruido(7, 1.6, 4)


## Altitude do chão em metros, em relação ao nível do mar (negativa = fundo do mar).
## `direcao` é o vetor de tamanho 1 que aponta do centro do planeta ao ponto.
func altitude(direcao: Vector3) -> float:
	var terra := _continente.get_noise_3dv(direcao) + 0.1
	var alt: float
	if terra < 0.0:
		alt = -140.0 * smoothstep(0.0, 0.35, -terra)
	else:
		var interior := smoothstep(0.02, 0.22, terra)
		alt = 60.0 * smoothstep(0.0, 0.5, terra)
		alt += _colinas.get_noise_3dv(direcao) * 28.0 * interior
		var serra := smoothstep(0.1, 0.45, _onde_ha_montanha.get_noise_3dv(direcao)) * smoothstep(0.08, 0.3, terra)
		if serra > 0.0:
			var crista := 1.0 - absf(_cordilheira.get_noise_3dv(direcao))
			alt += serra * crista * crista * 380.0
	return alt + _detalhe.get_noise_3dv(direcao) * 1.6 * smoothstep(-6.0, 4.0, alt)


## Temperatura de 0 (gelado) a 1 (muito quente): quente no equador, fria nos
## polos e mais fria quanto mais alto.
func temperatura(direcao: Vector3, alt: float) -> float:
	var latitude := absf(direcao.y)  # 0 no equador, 1 nos polos
	var t := 1.0 - 0.95 * pow(latitude, 1.5)
	t += _temperatura.get_noise_3dv(direcao) * 0.12
	t -= maxf(alt, 0.0) / 400.0 * 0.45
	return clampf(t, 0.0, 1.0)


## Umidade de 0 (seco) a 1 (encharcado).
func umidade(direcao: Vector3) -> float:
	return clampf(0.5 + _umidade.get_noise_3dv(direcao) * 0.75, 0.0, 1.0)


## O bioma sai só da combinação de altitude, temperatura e umidade.
func bioma(alt: float, temp: float, umid: float) -> Bioma:
	if alt < 0.0:
		return Bioma.OCEANO
	if temp < FRIO_DA_NEVE:
		return Bioma.NEVE
	if alt > ALTURA_DA_MONTANHA:
		return Bioma.MONTANHA
	if alt < ALTURA_DA_PRAIA:
		return Bioma.PRAIA
	if temp > 0.7 and umid < 0.33:
		return Bioma.DESERTO
	if temp > 0.6 and umid < 0.48:
		return Bioma.SAVANA
	if temp < 0.4:
		return Bioma.PINHEIRAL
	if umid > 0.56:
		return Bioma.FLORESTA
	return Bioma.CAMPO


func bioma_em(direcao: Vector3) -> Bioma:
	var alt := altitude(direcao)
	return bioma(alt, temperatura(direcao, alt), umidade(direcao))


## Mapa do planeta inteiro aberto num retângulo (longitude na horizontal,
## latitude na vertical). `tipo` é "relevo", "temperatura", "umidade" ou "biomas".
func mapa(tipo: String, largura := 512) -> Image:
	var altura := largura / 2
	var imagem := Image.create(largura, altura, false, Image.FORMAT_RGB8)
	for py in altura:
		var latitude := (0.5 - (py + 0.5) / altura) * PI
		for px in largura:
			var longitude := (px + 0.5) / largura * TAU - PI
			var direcao := Vector3(cos(latitude) * cos(longitude), sin(latitude), cos(latitude) * sin(longitude))
			var alt := altitude(direcao)
			var cor: Color
			match tipo:
				"relevo":
					cor = _cor_do_relevo(alt)
				"temperatura":
					cor = Color("2a4bd0").lerp(Color("f2e86a"), minf(temperatura(direcao, alt) * 2.0, 1.0)).lerp(Color("d8301e"), maxf(temperatura(direcao, alt) * 2.0 - 1.0, 0.0))
				"umidade":
					cor = Color("d9c08a").lerp(Color("1f7a8c"), umidade(direcao))
				_:
					cor = CORES[bioma(alt, temperatura(direcao, alt), umidade(direcao))]
					if alt < 0.0:
						cor = cor.darkened(0.45 * smoothstep(0.0, 140.0, -alt))
			imagem.set_pixel(px, py, cor)
	return imagem


func _cor_do_relevo(alt: float) -> Color:
	if alt < 0.0:
		return Color("4f97d6").lerp(Color("0e2a5c"), smoothstep(0.0, 140.0, -alt))
	if alt < 60.0:
		return Color("7fbf5a").lerp(Color("d9c77a"), alt / 60.0)
	if alt < 220.0:
		return Color("d9c77a").lerp(Color("8a6a4c"), (alt - 60.0) / 160.0)
	return Color("8a6a4c").lerp(Color.WHITE, minf((alt - 220.0) / 180.0, 1.0))


func _ruido(desvio: int, frequencia: float, oitavas: int) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = hash(Vector2i(semente, desvio))
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = frequencia
	r.fractal_type = FastNoiseLite.FRACTAL_FBM
	r.fractal_octaves = oitavas
	return r
