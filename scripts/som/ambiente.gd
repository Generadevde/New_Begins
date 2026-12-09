class_name Ambiente
extends Node
## O som do lugar onde o jogador está: decide, a cada quadro, quanto de cada
## camada de ambiente toca (vento, ventania, chuva, chuva no teto, mar, rio,
## cachoeira, grilos, caverna) e solta os pássaros, a coruja e o farfalhar das
## folhas. Também conta para a música o momento (hora, mata, neve, caverna,
## alto, noite vermelha).

var mundo: Node
var jogador: Jogador
var planeta: Planeta
var clima: Clima
var ceu: Ceu
var perigo: Perigo

var _mar := 0.0
var _rio := 0.0
var _cachoeira := 0.0
var _conferir := 0.0
var _passaro := 4.0
var _coruja := 30.0
var _folhas := 5.0
var _bioma := -1
var _alt := 0.0


func _process(delta: float) -> void:
	if jogador == null or planeta == null or clima == null:
		return
	var carregando: bool = mundo.get("carregando") == true
	Sons.musica.ligada = not carregando and jogador.vivo
	if carregando:
		Sons.calar_ambiente()
		return
	_conferir -= delta
	if _conferir <= 0.0:
		_conferir = 0.8
		_olhar_em_volta()
	var hora := ceu.hora
	var noite := hora >= 19.3 or hora < 5.2
	var dentro := ceu.coberto  # caverna / debaixo da terra
	var teto := 1.0 if clima.sob_teto else 0.0
	var vermelha := ceu.vermelha
	var vento := clima.vento_aqui * (1.0 - vermelha)
	var alto := clampf((_alt - 60.0) / 200.0, 0.0, 1.0)
	var fora := (1.0 - dentro) * (1.0 - 0.6 * teto)

	Sons.ambiente("amb_vento", (0.16 + 0.3 * clampf(vento - 0.5, 0.0, 1.0) + 0.25 * alto) * fora)
	Sons.ambiente("amb_ventania", clampf((vento - 1.15) / 1.2, 0.0, 1.0) * 0.9 * fora)
	var chuva := clima.chuva_aqui * (0.0 if clima.neve_aqui else 1.0) * (1.0 - dentro)
	Sons.ambiente("amb_chuva", (0.25 + 0.75 * chuva) * chuva * (1.0 - teto))
	Sons.ambiente("amb_chuva_teto", (0.3 + 0.7 * chuva) * chuva * teto)
	Sons.ambiente("amb_mar", _mar * 0.85 * (1.0 - dentro))
	Sons.ambiente("amb_rio", _rio * 0.7 * (1.0 - dentro))
	Sons.ambiente("amb_cachoeira", _cachoeira * (1.0 - dentro))
	var frio := _bioma == GeradorDoPlaneta.Bioma.NEVE or clima.neve_aqui
	var grilos := 0.0
	if noite and not frio and vermelha < 0.1:
		grilos = 0.4 * (1.0 - chuva) * (1.0 - dentro)
	Sons.ambiente("amb_grilos", grilos)
	Sons.ambiente("amb_caverna", dentro * 0.7)

	# a vida em volta: pássaros de dia, coruja de noite, folhas no vento
	var com_vida := _bioma in [GeradorDoPlaneta.Bioma.FLORESTA, GeradorDoPlaneta.Bioma.PINHEIRAL, GeradorDoPlaneta.Bioma.CAMPO, GeradorDoPlaneta.Bioma.SAVANA]
	if not noite and com_vida and chuva < 0.3 and dentro < 0.3 and vermelha < 0.1:
		_passaro -= delta * (1.6 if _bioma == GeradorDoPlaneta.Bioma.FLORESTA else 1.0) * (1.5 if hora < 9.0 else 1.0)
		if _passaro <= 0.0:
			_passaro = randf_range(3.0, 11.0)
			Sons.tocar("passaro", _ponto_em_volta(12.0, 38.0, 6.0), -6.0, 0.15, 70.0)
	if noite and _bioma in [GeradorDoPlaneta.Bioma.FLORESTA, GeradorDoPlaneta.Bioma.PINHEIRAL] and dentro < 0.3 and vermelha < 0.1:
		_coruja -= delta
		if _coruja <= 0.0:
			_coruja = randf_range(35.0, 90.0)
			Sons.tocar("coruja", _ponto_em_volta(20.0, 45.0, 8.0), -6.0, 0.05, 90.0)
	if vento > 1.0 and com_vida and dentro < 0.3:
		_folhas -= delta * vento
		if _folhas <= 0.0:
			_folhas = randf_range(2.0, 6.0)
			Sons.tocar("folhas", _ponto_em_volta(4.0, 15.0, 3.0), -8.0, 0.1, 30.0)

	# o momento, para a música
	Sons.musica.contexto = {
		"hora": hora,
		"bioma": "mata" if _bioma in [GeradorDoPlaneta.Bioma.FLORESTA, GeradorDoPlaneta.Bioma.PINHEIRAL] else "",
		"neve": frio,
		"caverna": dentro > 0.6,
		"alto": _alt > 120.0,
		"noite_vermelha": perigo != null and perigo.noite_vermelha(),
	}


## A cada pouco: o que tem em volta (mar, rio, cachoeira, bioma, altitude).
func _olhar_em_volta() -> void:
	var p := jogador.global_position
	var cima := p.normalized()
	var g := planeta.gerador
	_alt = g.altitude(cima)
	_bioma = g.bioma(_alt, g.temperatura(cima, _alt), g.umidade(cima))
	var base := Planeta.base_local(cima)
	var mar_perto := INF
	var rio_perto := INF
	var queda_perto := INF
	if jogador.nadando and g.relevo_e_agua(cima).y == 0.0:
		mar_perto = 0.0
	for d: float in [0.0, 25.0, 60.0, 120.0, 200.0]:
		for k in (1 if d == 0.0 else 10):
			var lado := base.x.rotated(cima, k * TAU / 10.0)
			var q := p + lado * d
			if d >= 25.0 and d < mar_perto:
				var r := g.relevo_e_agua(q.normalized())
				if r.x < 0.0 and r.y == 0.0:
					mar_perto = d
			if d <= 60.0 and g.rios != null:
				var rio: Array = g.rios.no_ponto(q)
				if not rio.is_empty():
					var dist := d + maxf(float(rio[1]) - float(rio[2]), 0.0)
					rio_perto = minf(rio_perto, dist)
					if bool(rio[3]):
						queda_perto = minf(queda_perto, dist)
	_mar = clampf(1.0 - mar_perto / 230.0, 0.0, 1.0) ** 1.4
	_rio = clampf(1.0 - rio_perto / 70.0, 0.0, 1.0) ** 1.2
	_cachoeira = clampf(1.0 - queda_perto / 90.0, 0.0, 1.0) ** 1.3


func _ponto_em_volta(de: float, ate: float, alto: float) -> Vector3:
	var cima := jogador.cima()
	var lado := Planeta.base_local(cima).x.rotated(cima, randf() * TAU)
	return jogador.global_position + lado * randf_range(de, ate) + cima * randf_range(2.0, alto)


func _exit_tree() -> void:
	Sons.calar_ambiente()
	Sons.musica.ligada = false
