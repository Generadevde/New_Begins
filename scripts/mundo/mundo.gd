extends Node3D
## Monta o mundo: céu com dia e noite, o planeta, o jogador e a fauna.

signal pronto  ## o chão em volta do jogador já carregou e dá para jogar

var jogador: Jogador
var ceu: Ceu
var planeta: Planeta
var mapa_local: MapaLocal
var fauna: Fauna
var iluminacao: Iluminacao
var construcoes: Node3D  ## bancadas e o que mais o jogador construir
var ponto_inicial := Vector3.RIGHT  ## onde o jogador começa e renasce
var carregando := true


func _ready() -> void:
	var salvo := Salvamento.carregar() if Sessao.carregar else {}
	var semente: int = salvo.get("semente", Sessao.semente)
	if salvo.has("versao_do_gerador") and int(salvo["versao_do_gerador"]) != GeradorDoPlaneta.VERSAO:
		push_warning("Mundo salvo com outra versão do gerador: o terreno pode ter mudado.")
	if semente == 0:
		semente = randi_range(1, 999999)

	ceu = Ceu.new()
	ceu.name = "Ceu"
	add_child(ceu)
	planeta = Planeta.new()
	planeta.name = "Planeta"
	add_child(planeta)
	planeta.preparar(semente)
	mapa_local = MapaLocal.new(planeta.gerador)
	construcoes = Node3D.new()
	construcoes.name = "Construcoes"
	add_child(construcoes)
	jogador = Jogador.new()
	jogador.name = "Jogador"
	jogador.planeta = planeta
	add_child(jogador)

	iluminacao = Iluminacao.new()
	iluminacao.name = "Iluminacao"
	add_child(iluminacao)
	iluminacao.preparar(ceu, planeta)
	fauna = Fauna.new()
	fauna.name = "Fauna"
	add_child(fauna)
	fauna.preparar(planeta, jogador, ceu)
	fauna.iluminacao = iluminacao
	planeta.fauna = fauna
	jogador.fauna = fauna
	jogador.construir = _construir
	jogador.morreu.connect(_ao_jogador_morrer)

	ponto_inicial = _ponto_de_partida()
	if salvo.has("vida"):
		jogador.vida = float(salvo["vida"])
	if salvo.has("inventario"):
		jogador.inventario.carregar(salvo["inventario"])
	if salvo.has("comidas"):
		for chave: String in salvo["comidas"]:
			planeta.comidas[chave] = true
	if salvo.has("tirados"):
		for chave: String in salvo["tirados"]:
			planeta.tirados[chave] = true
	for c: Dictionary in salvo.get("construcoes", []):
		var cp: Array = c["posicao"]
		if Construcao.TIPOS.has(c.get("tipo", "")):
			_por_construcao(c["tipo"], Vector3(cp[0], cp[1], cp[2]))
	for item: Dictionary in salvo.get("itens_no_chao", []):
		var p: Array = item["posicao"]
		fauna.repor_item(item["id"], Vector3(p[0], p[1], p[2]), int(item["quantidade"]), float(item["restante"]))
	if salvo.has("posicao"):
		var p: Array = salvo["posicao"]
		var f: Array = salvo.get("frente", [0, 0, -1])
		jogador.colocar(Vector3(p[0], p[1], p[2]), Vector3(f[0], f[1], f[2]))
		ceu.ir_para(float(salvo.get("hora", 8.0)))
	else:
		jogador.colocar(ponto_inicial)
	jogador.set_physics_process(false)
	planeta.foco = jogador.global_position


## Segurando um item que constrói, o clique põe a construção no chão para
## onde o jogador olha (até ALCANCE_DE_CONSTRUIR). Devolve true se construiu.
const ALCANCE_DE_CONSTRUIR := 4.5

func _construir(tipo: String) -> bool:
	var camera := get_viewport().get_camera_3d()
	var origem := camera.global_position
	var pergunta := PhysicsRayQueryParameters3D.create(origem, origem - camera.global_basis.z * ALCANCE_DE_CONSTRUIR)
	var achou := get_world_3d().direct_space_state.intersect_ray(pergunta)
	if achou.is_empty():
		return false
	var ponto: Vector3 = achou["position"]
	if ponto.length() < planeta.gerador.raio + 0.3:  # não constrói dentro d'água
		return false
	_por_construcao(tipo, ponto)
	return true


func _por_construcao(tipo: String, ponto: Vector3) -> void:
	var c := Construcao.new()
	c.name = "Construcao"
	construcoes.add_child(c)
	c.preparar(tipo, ponto)


func _process(_delta: float) -> void:
	planeta.foco = jogador.global_position
	ceu.global_transform = Transform3D(Planeta.base_local(jogador.cima()), jogador.global_position + jogador.cima() * Jogador.ALTURA_DOS_OLHOS)
	if carregando and planeta.area_pronta(jogador.global_position):
		carregando = false
		jogador.set_physics_process(true)
		pronto.emit()


## O jogador morreu: tudo o que ele carregava cai onde ele estava.
func _ao_jogador_morrer() -> void:
	var onde := jogador.global_position + jogador.cima() * 0.6
	for item: Dictionary in jogador.inventario.esvaziar():
		fauna.soltar_item(item["id"], onde, item["quantidade"])


## Procura um lugar agradável para começar: campo ou floresta, longe do mar e
## sem ser no alto de uma serra. O sorteio vem da semente, então o mesmo mundo
## começa sempre no mesmo lugar.
func _ponto_de_partida() -> Vector3:
	var gerador := planeta.gerador
	var acaso := RandomNumberGenerator.new()
	acaso.seed = gerador.semente
	var melhor := Vector3.RIGHT
	for _i in 4000:
		var direcao := Vector3(acaso.randfn(), acaso.randfn() * 0.5, acaso.randfn()).normalized()
		var alt := gerador.altitude(direcao)
		if alt < 8.0 or alt > 70.0:
			continue
		var bioma := gerador.bioma(alt, gerador.temperatura(direcao, alt), gerador.umidade(direcao))
		if bioma == GeradorDoPlaneta.Bioma.CAMPO:
			return direcao
		if bioma == GeradorDoPlaneta.Bioma.FLORESTA:
			melhor = direcao
	return melhor
