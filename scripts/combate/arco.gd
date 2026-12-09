class_name Arco
extends Node
## O arco do jogador. Apertar o botão (com o arco na mão e flecha na bolsa)
## começa a puxar a corda: a puxada vai de 0 a 1 em TEMPO_DA_PUXADA segundos
## e fica cheia. Soltar o botão solta a flecha.
##
## Dano = (dano do arco + dano da flecha) x puxada; se soltar com a puxada
## entre 70% e 80% (a faixa dourada da barrinha), x1,5. Cada tiro gasta uma
## flecha e um de durabilidade do arco. A flecha sai mais rápida quanto mais
## puxada.

const TEMPO_DA_PUXADA := 1.0
const DOCE := Vector2(0.7, 0.8)  ## faixa da puxada com bônus
const BONUS_DOCE := 1.5
const VELOCIDADE := 34.0  ## metros por segundo com a corda toda puxada
const MINIMO := 0.08  ## puxada menor que isso não atira (desiste)

var jogador: Jogador
var puxando := false
var puxada := 0.0
var solta := 0.0  ## 1 logo depois de atirar, cai a 0 (a corda vibra, a mão recua)
var _espaco := -1


## Começa a puxar. Devolve false se não deu (sem flecha).
func puxar(espaco: int) -> bool:
	if puxando:
		return true
	if jogador.inventario.contar("flecha") <= 0:
		Sons.tocar("ui_erro", null, -6.0)
		return false
	puxando = true
	puxada = 0.0
	_espaco = espaco
	Sons.tocar("arco_puxar", jogador.global_position + jogador.cima() * 1.5, -6.0, 0.08)
	return true


func cancelar() -> void:
	puxando = false
	puxada = 0.0


## Dano que a flecha levaria agora.
func dano_agora() -> float:
	var id := jogador.inventario.item(_espaco)
	var base := float(Itens.dados(id).get("arco", {}).get("dano", 6.0)) + float(Itens.dados("flecha")["flecha"]["dano"])
	return base * puxada * (BONUS_DOCE if no_doce() else 1.0)


func no_doce() -> bool:
	return puxada >= DOCE.x and puxada <= DOCE.y


## Solta a corda: atira, se tiver puxado o bastante.
func soltar() -> void:
	if not puxando:
		return
	puxando = false
	var id := jogador.inventario.item(_espaco)
	if puxada < MINIMO or not Itens.dados(id).has("arco") or jogador.inventario.contar("flecha") <= 0:
		puxada = 0.0
		return
	var dano := dano_agora()
	var camera := jogador.get_viewport().get_camera_3d()
	var frente := -camera.global_basis.z
	var de := camera.global_position + frente * 0.5 - camera.global_basis.y * 0.04
	var mundo := jogador.get_parent()
	Flecha.atirar(mundo, de, frente * VELOCIDADE * (0.35 + 0.65 * puxada), dano, true, jogador, jogador, jogador.fauna)
	Sons.tocar("arco_soltar", jogador.global_position + jogador.cima() * 1.5, -2.0, 0.1)
	jogador.inventario.tirar("flecha", 1)
	jogador.gastar_ferramenta(_espaco)
	solta = 1.0
	puxada = 0.0


func _process(delta: float) -> void:
	solta = maxf(solta - delta * 5.0, 0.0)
	if not puxando:
		return
	# trocou de item, morreu ou abriu um painel: desiste
	if not jogador.vivo or not Itens.dados(jogador.inventario.item(_espaco)).has("arco"):
		cancelar()
		return
	puxada = minf(puxada + delta / TEMPO_DA_PUXADA, 1.0)
