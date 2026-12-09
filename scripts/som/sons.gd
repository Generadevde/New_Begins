extends Node
## Todo o som do jogo (autoload "Sons").
##
## - Efeitos: `Sons.tocar("passo_grama", ponto)` toca uma das variações
##   (passo_grama_1..4) com um tiquinho de tom diferente a cada vez. Com
##   ponto, o som sai de lá (3D: some com a distância e vem do lado certo);
##   sem ponto, toca "na cabeça" (interface).
## - Ambiente: camadas em laço (vento, ventania, chuva, chuva no teto, mar,
##   rio, cachoeira, grilos, caverna, furacão) com o volume que o Ambiente
##   (scripts/som/ambiente.gd) decide a cada quadro.
## - Música: de exploração de vez em quando, de combate na luta e na noite
##   vermelha (scripts/som/musica.gd).
##
## Barramentos: Musica, Efeitos, Ambiente, Interface (o volume de cada um
## fica nas opções). Debaixo d'água os efeitos e o ambiente ficam abafados.

const PASTA := "res://sons/efeitos/"
const PONTOS_3D := 40
const PONTOS_2D := 10
const ARQUIVO_DAS_OPCOES := "user://opcoes.cfg"

var _variacoes := {}  ## nome -> Array[AudioStream]
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _proximo_3d := 0
var _proximo_2d := 0
var _lacos := {}  ## nome -> AudioStreamPlayer (ambiente)
var _ultimo := {}  ## nome -> msec (não repetir o mesmo som no mesmo quadro)
var musica: Node
var volumes := {"Musica": 0.7, "Efeitos": 0.85, "Ambiente": 0.8, "Interface": 0.7}
var _abafar: AudioEffectLowPassFilter
var _abafar_amb: AudioEffectLowPassFilter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_barramentos()
	_carregar_opcoes()
	for i in PONTOS_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Efeitos"
		p.unit_size = 6.0
		p.max_distance = 60.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.panning_strength = 0.9
		add_child(p)
		_pool_3d.append(p)
	for i in PONTOS_2D:
		var p := AudioStreamPlayer.new()
		p.bus = "Interface"
		add_child(p)
		_pool_2d.append(p)
	musica = preload("res://scripts/som/musica.gd").new()
	musica.name = "Musica"
	add_child(musica)


func _criar_barramentos() -> void:
	for nome in ["Musica", "Efeitos", "Ambiente", "Interface"]:
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, "Master")
	# abafado: debaixo d'água (e um pouco dentro de casa no ambiente)
	_abafar = AudioEffectLowPassFilter.new()
	_abafar.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Efeitos"), _abafar)
	_abafar_amb = AudioEffectLowPassFilter.new()
	_abafar_amb.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Ambiente"), _abafar_amb)
	# um limitador no fim, para nada estourar
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)


## Abafa efeitos e ambiente (0 = normal, 1 = debaixo d'água).
func abafar(quanto: float, ambiente_dentro := 0.0) -> void:
	_abafar.cutoff_hz = lerpf(20000.0, 600.0, clampf(quanto, 0.0, 1.0))
	_abafar_amb.cutoff_hz = minf(lerpf(20000.0, 600.0, clampf(quanto, 0.0, 1.0)), lerpf(20000.0, 1800.0, ambiente_dentro))


# --- efeitos -------------------------------------------------------------------------

func _sons_de(nome: String) -> Array:
	if _variacoes.has(nome):
		return _variacoes[nome]
	var lista := []
	if ResourceLoader.exists(PASTA + nome + ".ogg"):
		lista.append(load(PASTA + nome + ".ogg"))
	else:
		var k := 1
		while ResourceLoader.exists(PASTA + "%s_%d.ogg" % [nome, k]):
			lista.append(load(PASTA + "%s_%d.ogg" % [nome, k]))
			k += 1
	_variacoes[nome] = lista
	return lista


## Toca um efeito. Com `ponto`, sai de lá (3D). `volume` em dB, `tom` é o
## quanto o tom pode variar (0,08 = 8%). Devolve o tocador (ou null).
func tocar(nome: String, ponto: Variant = null, volume := 0.0, tom := 0.08, alcance := 60.0) -> Node:
	var lista := _sons_de(nome)
	if lista.is_empty():
		return null
	var agora := Time.get_ticks_msec()
	if agora - int(_ultimo.get(nome, -1000)) < 25:
		return null  # o mesmo som duas vezes no mesmo instante: soa como um só, mais alto
	_ultimo[nome] = agora
	var stream: AudioStream = lista[randi() % lista.size()]
	if ponto == null:
		var p := _pool_2d[_proximo_2d]
		_proximo_2d = (_proximo_2d + 1) % _pool_2d.size()
		p.stream = stream
		p.volume_db = volume
		p.pitch_scale = 1.0 + randf_range(-tom, tom)
		p.bus = "Interface" if nome.begins_with("ui_") else "Efeitos"
		p.play()
		return p
	var q := _pool_3d[_proximo_3d]
	_proximo_3d = (_proximo_3d + 1) % _pool_3d.size()
	q.stream = stream
	q.global_position = ponto
	q.volume_db = volume
	q.max_distance = alcance
	q.unit_size = clampf(alcance / 10.0, 2.0, 40.0)
	q.pitch_scale = 1.0 + randf_range(-tom, tom)
	q.play()
	return q


## Um som em laço preso num nó (fogo da fogueira, da tocha, o furacão).
func laco_em(no: Node3D, nome: String, volume := 0.0, alcance := 20.0) -> AudioStreamPlayer3D:
	var lista := _sons_de(nome)
	if lista.is_empty():
		return null
	var stream := (lista[0] as AudioStream).duplicate() as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "Ambiente"
	p.volume_db = volume
	p.max_distance = alcance
	p.unit_size = clampf(alcance / 8.0, 1.5, 60.0)
	p.autoplay = true
	no.add_child(p)
	p.play(randf() * 3.0)
	return p


# --- camadas de ambiente ------------------------------------------------------------------

## Põe o volume de uma camada de ambiente (0 a 1). Cria o tocador na primeira vez.
func ambiente(nome: String, quanto: float) -> void:
	var p: AudioStreamPlayer = _lacos.get(nome)
	if p == null:
		if quanto <= 0.001:
			return
		var lista := _sons_de(nome)
		if lista.is_empty():
			return
		var stream := (lista[0] as AudioStream).duplicate() as AudioStream
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		p = AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "Ambiente"
		add_child(p)
		p.volume_db = -60.0
		p.play(randf() * 4.0)
		_lacos[nome] = p
	var alvo := linear_to_db(maxf(quanto, 0.0001))
	p.volume_db = alvo
	if quanto <= 0.001 and p.playing:
		p.stream_paused = true
	elif quanto > 0.001 and p.stream_paused:
		p.stream_paused = false


## Cala o ambiente todo (menu, morte).
func calar_ambiente() -> void:
	for nome: String in _lacos:
		ambiente(nome, 0.0)


# --- opções ----------------------------------------------------------------------------------

func por_volume(barramento: String, quanto: float) -> void:
	volumes[barramento] = clampf(quanto, 0.0, 1.0)
	var i := AudioServer.get_bus_index(barramento)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volumes[barramento], 0.0001)))
		AudioServer.set_bus_mute(i, volumes[barramento] <= 0.001)
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO_DAS_OPCOES)
	for b: String in volumes:
		cfg.set_value("som", b, volumes[b])
	cfg.save(ARQUIVO_DAS_OPCOES)


func _carregar_opcoes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO_DAS_OPCOES)
	for b: String in volumes:
		volumes[b] = float(cfg.get_value("som", b, volumes[b]))
		var i := AudioServer.get_bus_index(b)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volumes[b], 0.0001)))
		AudioServer.set_bus_mute(i, volumes[b] <= 0.001)
