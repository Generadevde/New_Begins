extends Node
## A música do jogo.
##
## Exploração: de vez em quando (não sem parar) toca uma faixa calma que
## combina com o momento — manhã, campo, mata, noite, neve, caverna, vista do
## alto — e depois fica uns minutos em silêncio, só o mundo soando.
## Combate: na luta entra a música de combate (e sai uns segundos depois que
## a luta acaba); na noite vermelha, a da noite vermelha, a noite toda.
## As trocas são com as duas faixas se cruzando (uma some, a outra entra).

const PASTA := "res://sons/musica/"
const PRIMEIRA_ESPERA := Vector2(25.0, 60.0)
const ESPERA := Vector2(150.0, 360.0)  ## silêncio entre uma faixa calma e outra
const LUTA_DURA := 14.0  ## segundos depois do último golpe em que ainda é luta
const CRUZAR := 3.0

## O momento, que o Ambiente atualiza: hora, bioma, neve, caverna, alto, noite_vermelha.
var contexto := {}

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _atual: AudioStreamPlayer  ## o que está tocando (ou null)
var _faixa := ""
var _espera := 40.0
var _luta_ate := -1.0
var _tempo := 0.0
var _ultimas: Array[String] = []
var ligada := false  ## só toca com o mundo aberto
var no_menu := false  ## no menu toca uma faixa calma em laço


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_a = AudioStreamPlayer.new()
	_b = AudioStreamPlayer.new()
	for p in [_a, _b]:
		p.bus = "Musica"
		p.volume_db = -80.0
		add_child(p)
		p.finished.connect(_acabou.bind(p))
	_espera = randf_range(PRIMEIRA_ESPERA.x, PRIMEIRA_ESPERA.y)


## Houve golpe/perigo agora: é luta por mais uns segundos.
func luta() -> void:
	_luta_ate = _tempo + LUTA_DURA


func _process(delta: float) -> void:
	_tempo += delta
	if no_menu:
		if _faixa != "horizonte":
			_tocar("horizonte", true, 3.0)
		return
	if not ligada:
		if _atual != null:
			_parar(1.5)
		return
	var desejada := ""
	if bool(contexto.get("noite_vermelha", false)):
		desejada = "noite_vermelha"
	elif _tempo < _luta_ate:
		desejada = "combate"
	if not desejada.is_empty():
		if _faixa != desejada:
			_tocar(desejada, true, 1.5)
		return
	# acabou a luta/noite vermelha: a música de combate some
	if _faixa == "combate" or _faixa == "noite_vermelha":
		_parar(4.0)
		_espera = randf_range(40.0, 90.0)
		return
	if _atual != null:
		return
	_espera -= delta
	if _espera <= 0.0:
		var f := _escolher()
		if not f.is_empty():
			_tocar(f, false, 5.0)


## A faixa calma que combina com agora (sem repetir as duas últimas).
func _escolher() -> String:
	var hora := float(contexto.get("hora", 12.0))
	var bioma := str(contexto.get("bioma", ""))
	var opcoes: Array[String] = []
	if bool(contexto.get("caverna", false)):
		opcoes = ["caverna"]
	elif bool(contexto.get("neve", false)):
		opcoes = ["neve", "noite_estrelada" if hora < 6.0 or hora > 19.0 else "horizonte"]
	elif hora < 5.0 or hora >= 19.5:
		opcoes = ["noite_estrelada", "mata_profunda" if bioma == "mata" else "noite_estrelada", "neve"]
	elif hora < 9.5:
		opcoes = ["amanhecer", "campos", "horizonte"]
	elif bioma == "mata":
		opcoes = ["mata_profunda", "amanhecer", "campos"]
	elif bool(contexto.get("alto", false)):
		opcoes = ["horizonte", "campos", "amanhecer"]
	else:
		opcoes = ["campos", "horizonte", "amanhecer", "mata_profunda"]
	var livres := opcoes.filter(func(x: String) -> bool: return not x in _ultimas)
	var f: String = (livres if not livres.is_empty() else opcoes).pick_random()
	_ultimas.append(f)
	if _ultimas.size() > 2:
		_ultimas.pop_front()
	return f


func _tocar(nome: String, em_laco: bool, entrar: float) -> void:
	var caminho := PASTA + nome + ".ogg"
	if not ResourceLoader.exists(caminho):
		return
	var stream := (load(caminho) as AudioStream).duplicate() as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = em_laco
	var novo := _b if _atual == _a else _a
	var velho := _atual
	novo.stream = stream
	novo.volume_db = -40.0
	novo.play()
	_faixa = nome
	_atual = novo
	var t := create_tween()
	t.tween_property(novo, "volume_db", 0.0, entrar).set_trans(Tween.TRANS_SINE)
	if velho != null:
		var t2 := create_tween()
		t2.tween_property(velho, "volume_db", -60.0, minf(entrar, CRUZAR))
		t2.tween_callback(velho.stop)


func _parar(sair: float) -> void:
	if _atual == null:
		return
	var p := _atual
	_atual = null
	_faixa = ""
	var t := create_tween()
	t.tween_property(p, "volume_db", -60.0, sair)
	t.tween_callback(p.stop)


func _acabou(p: AudioStreamPlayer) -> void:
	if p == _atual:
		_atual = null
		_faixa = ""
		_espera = randf_range(ESPERA.x, ESPERA.y)
