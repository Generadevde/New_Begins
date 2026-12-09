class_name Ser
extends CharacterBody3D
## Base de todo ser vivo do mundo (bichos e monstros): vida, posição no
## planeta, andar com física de verdade (pisa no chão em voxel, desce em
## buraco, anda dentro da caverna, bate em parede e em árvore caída), levar
## golpe e morrer. Cada espécie herda daqui e cuida só do próprio
## comportamento. A gravidade de quem ficou parado no quadro a Fauna aplica.
##
## Está no grupo "atingivel": o golpe do jogador acha o ser por aí.

signal morreu(ser: Ser)

var planeta: Planeta
var fauna: Fauna
var vida := 10.0
var vida_max := 10.0
var vivo := true
var agressivo := false  ## ataca o jogador (no minimapa: vermelho; os outros, verde)
var frente := Vector3.FORWARD  ## rumo do corpo, rente ao chão
var raio_do_corpo := 0.45  ## para empurrar e para ser acertado
var giro_maximo := 4.0  ## radianos por segundo que consegue virar
var altura_do_corpo := 1.0  ## altura da cápsula de colisão
var visual: CorpoDoSer
var andou := false  ## já se mexeu (e caiu) neste quadro
## Nível de detalhe (a Fauna escolhe pela distância e pelo orçamento):
## PERTO pensa todo quadro, com física de verdade; MEDIO e LONGE pensam de vez
## em quando (a Fauna chama `passo`) e andam rente ao relevo, sem física.
enum Nivel { PERTO, MEDIO, LONGE }
var nivel := Nivel.PERTO
var acumulado := 0.0  ## tempo desde o último passo (MEDIO e LONGE)
var preso := 0.0:  ## segundos preso na teia (não anda)
	set(valor):
		preso = valor
		_mostrar_teia(valor > 0.0)
var _teia: MeshInstance3D

var _queda := 0.0

## Nível do bicho (o perigo do lugar onde nasceu): cada nível dá
## FORCA_POR_NIVEL a mais de vida e de dano. O tamanho não muda (bicho
## grande vai ser coisa dos chefes).
const FORCA_POR_NIVEL := 0.1
var level := 0
var da_horda := false  ## veio na noite vermelha: caça o jogador e quebra o que tiver na frente
var da_vila := false  ## morador de uma vila (as Vilas cuidam dele: a Fauna não guarda nem manda embora)
var _parado_ha := 0.0
var _melhor_falta := INF
const DISTANCIA_DE_CAVAR := 18.0  ## a horda só quebra o caminho perto do alvo
var _batendo_em := 0.0


## --- chefes, variantes e armas ---------------------------------------------------
## Chefe: bicho agressivo que nasce 2 a 3 vezes maior, com 2 a 5 vezes a vida
## e, sorteado à parte, 2 a 5 vezes o dano (por cima do nível). Chance de 1%
## + 0,25% por nível de perigo do lugar. (É uma variação do bicho; os chefes
## de verdade virão depois.)
## Variante: qualquer bicho (chefe também), 5%: um atributo (velocidade,
## força, vida ou resistência) multiplicado por 0,5 a 10, e a cor muda para
## dizer qual. Arma: espécies que podem segurar arma (por enquanto o
## esqueleto) nascem às vezes com uma; ao morrer, há uma chance (sorteada de
## 0 a 25% quando ele nasce) de a arma cair.
const CHANCE_DE_CHEFE := 0.01
const CHEFE_POR_NIVEL := 0.0025
const CHANCE_DE_VARIANTE := 0.05
const ATRIBUTOS := ["velocidade", "forca", "vida", "resistencia"]
const COR_DO_ATRIBUTO := {
	"velocidade": Color(0.95, 0.82, 0.25),  # amarelo
	"forca": Color(0.9, 0.22, 0.15),  # vermelho
	"vida": Color(0.35, 0.85, 0.35),  # verde
	"resistencia": Color(0.35, 0.55, 0.95),  # azul
}
var chefe := false
var tamanho := 1.0
var mult_dano_chefe := 1.0
## Quem bateu agora foi o jogador (o número de dano sai de outra cor).
static var golpe_do_jogador := false
var variante := ""  ## atributo mexido ("" = normal)
var multiplicador := 1.0
var mult_velocidade := 1.0
var mult_forca := 1.0
var resistencia := 1.0  ## o dano que leva é dividido por isso
var arma := ""
var chance_de_soltar_arma := 0.0
var armadura: Array = []  ## peças de couro vestidas (ids de item)
var res_armadura := 0.0  ## fração do dano que a armadura segura
var _pecas_vestidas: Array[Node3D] = []
const CHANCE_DE_COURO := 0.1  ## bicho de armadura que morre deixa couro
var _modelo_da_arma: Node3D


## Sobe o bicho para o nível dado (chamado logo depois de nascer). Com
## `sortear`, aqui também se decide se é chefe, variante e se tem arma.
func subir_para(n: int, sortear := true) -> void:
	level = maxi(n, 0)
	var k := 1.0 + FORCA_POR_NIVEL * level
	vida_max *= k
	vida = vida_max
	if not sortear:
		return
	if agressivo and randf() < CHANCE_DE_CHEFE + CHEFE_POR_NIVEL * level:
		tornar_chefe()
	if randf() < CHANCE_DE_VARIANTE:
		tornar_variante()
	var possiveis := armas()
	if not possiveis.is_empty() and randf() < chance_de_arma():
		segurar_arma(possiveis.pick_random())
	var pecas := pecas_de_armadura().keys()
	if not pecas.is_empty() and randf() < chance_de_armadura():
		# quase sempre uma peça; às vezes duas, três ou a armadura toda
		var sorte := randf()
		var quantas := 1 if sorte < 0.6 else (2 if sorte < 0.85 else (3 if sorte < 0.95 else pecas.size()))
		pecas.shuffle()
		vestir(pecas.slice(0, mini(quantas, pecas.size())))


func tornar_chefe(o_tamanho := -1.0, vezes_vida := -1.0, vezes_dano := -1.0) -> void:
	chefe = true
	tamanho = o_tamanho if o_tamanho > 0.0 else randf_range(2.0, 3.0)
	vida_max *= vezes_vida if vezes_vida > 0.0 else randf_range(2.0, 5.0)
	mult_dano_chefe = vezes_dano if vezes_dano > 0.0 else randf_range(2.0, 5.0)
	vida = vida_max
	raio_do_corpo *= tamanho
	altura_do_corpo *= tamanho
	if visual != null:
		visual.scale = Vector3.ONE * tamanho
	var corpo := get_node_or_null("Corpo") as CollisionShape3D
	if corpo != null:  # o corpo já foi montado: monta de novo do tamanho novo
		corpo.queue_free()
		_montar_corpo.call_deferred()


func tornar_variante(atributo := "", mult := -1.0) -> void:
	variante = atributo if not atributo.is_empty() else ATRIBUTOS.pick_random()
	multiplicador = mult if mult > 0.0 else randf_range(0.5, 10.0)
	match variante:
		"velocidade":
			mult_velocidade = multiplicador
		"forca":
			mult_forca = multiplicador
		"vida":
			vida_max *= multiplicador
			vida = vida_max
		"resistencia":
			resistencia = multiplicador
	if visual != null:
		visual.tinta = COR_DO_ATRIBUTO[variante]


## Para as espécies: as armas que podem segurar ([] = nenhuma) e a chance.
func armas() -> Array:
	return []


func chance_de_arma() -> float:
	return 0.35


## Para as espécies: onde a arma fica (nome da parte do corpo e o lugar nela).
func onde_vai_a_arma() -> Array:
	return []


func segurar_arma(id: String, chance := -1.0) -> void:
	arma = id
	chance_de_soltar_arma = chance if chance >= 0.0 else randf_range(0.0, 0.25)
	var onde := onde_vai_a_arma()
	if onde.is_empty() or visual == null:
		return
	var parte: Node3D = visual.parte(onde[0])
	var dados: Dictionary = Itens.DADOS.get(id, {})
	if parte == null or not dados.has("modelo"):
		return
	_modelo_da_arma = Modelo.cena(dados["modelo"])
	_modelo_da_arma.name = "Arma"
	var lugar: Transform3D = onde[1]
	var giro: Dictionary = ARMA_NA_MAO.get(id, {})
	_modelo_da_arma.transform = lugar * Transform3D(Basis.from_euler(giro.get("giro", Vector3.ZERO) * PI / 180.0).scaled(Vector3.ONE * float(giro.get("escala", 1.0))), giro.get("desvio", Vector3.ZERO))
	parte.add_child(_modelo_da_arma)


## Para as espécies: as peças de armadura que podem vestir (id do item ->
## lista de [parte do corpo, modelo]) e a chance de nascer com alguma.
func pecas_de_armadura() -> Dictionary:
	return {}


func chance_de_armadura() -> float:
	return 0.0


## Veste as peças: somam vida e resistência e aparecem no corpo.
func vestir(ids: Array) -> void:
	var lugares := pecas_de_armadura()
	for id: String in ids:
		if id in armadura:
			continue
		armadura.append(id)
		var arm: Dictionary = Itens.dados(id).get("armadura", {})
		vida_max += float(arm.get("vida", 0.0))
		vida = vida_max
		res_armadura = minf(res_armadura + float(arm.get("resistencia", 0.0)), 0.8)
		if visual == null:
			continue
		for par: Array in lugares.get(id, []):
			var no: Node3D = visual.pendurar(par[0], par[1])
			if no != null:
				_pecas_vestidas.append(no)


## Mostra ou esconde as peças vestidas (o esqueleto desmontado fica só o crânio).
func mostrar_armadura(sim: bool) -> void:
	for no in _pecas_vestidas:
		if is_instance_valid(no):
			no.visible = sim


## Como cada arma fica na mão do bicho (graus, escala, desvio), por cima do lugar da mão.
const ARMA_NA_MAO := {
	"faca": {"giro": Vector3(0, 0, 0), "escala": 1.0},
	"espada": {"giro": Vector3(0, 0, 0), "escala": 1.0},
	"machado_de_pedra": {"giro": Vector3(0, 0, 0), "escala": 0.85, "desvio": Vector3(0, 0.0, 0.0)},
	"pa": {"giro": Vector3(0, 0, 0), "escala": 0.8},
	"arco": {"giro": Vector3(-80, 0, 0), "escala": 0.95},
	"lanca": {"giro": Vector3(0, 0, 0), "escala": 0.8},
}


## O quanto a arma soma no ataque do bicho (o dano dela pela metade, por cima do golpe dele).
func _dano_da_arma() -> float:
	if arma.is_empty():
		return 0.0
	return float((Itens.DADOS.get(arma, {}) as Dictionary).get("arma", {}).get("dano", 0.0)) * 0.5


## Dano de um ataque, já com o nível, a força (variante) e a arma.
func dano_de(base: float) -> float:
	return (base + _dano_da_arma()) * (1.0 + FORCA_POR_NIVEL * level) * mult_forca * mult_dano_chefe


## Bicho da horda que não sai do lugar perseguindo: bate no que estiver na
## frente (construção ou bloco) até abrir caminho. Chamar a cada quadro em
## que ele tenta andar até o alvo. Devolve true se está batendo.
func forcar_passagem(alvo_pos: Vector3, delta: float) -> bool:
	if not da_horda:
		return false
	# está chegando perto? (empurrão de outro bicho não conta como andar)
	var falta := global_position.distance_to(alvo_pos)
	if falta < _melhor_falta - 0.3:
		_melhor_falta = falta
		_parado_ha = 0.0
		return false
	if falta > _melhor_falta + 4.0:
		_melhor_falta = falta  # o alvo se afastou: recomeça a conta
	_parado_ha += delta
	if _parado_ha < 1.2:
		return false
	# longe da base, preso no terreno (morro, barranco): não cava o mundo
	# todo; dá a volta (reaparece mais perto, do mesmo lado, fora da vista)
	if falta > DISTANCIA_DE_CAVAR:
		if _parado_ha > 4.0:
			var de_la := (global_position - alvo_pos).normalized()
			var cima_alvo := alvo_pos.normalized()
			de_la = (de_la - cima_alvo * de_la.dot(cima_alvo)).normalized().rotated(cima_alvo, randf_range(-0.5, 0.5))
			colocar((alvo_pos + de_la * randf_range(12.0, DISTANCIA_DE_CAVAR)).normalized(), -de_la)
			_parado_ha = 0.0
			_melhor_falta = INF
		return false
	_batendo_em -= delta
	if _batendo_em > 0.0:
		return true
	_batendo_em = 0.9
	var cima_aqui := cima()
	var rumo := alvo_pos - global_position
	rumo -= cima_aqui * rumo.dot(cima_aqui)
	if rumo.length_squared() < 0.0001:
		return false
	rumo = rumo.normalized()
	virar_para_direcao(rumo, 1.0)
	# construção na frente?
	var espaco := get_world_3d().direct_space_state
	for altura: float in [0.5, 1.3]:
		var de := global_position + cima_aqui * altura
		var pergunta := PhysicsRayQueryParameters3D.create(de, de + rumo * (raio_do_corpo + 1.2), Jogador.CAMADA_DO_MUNDO)
		var achou := espaco.intersect_ray(pergunta)
		if achou.is_empty():
			continue
		var c := Construcao.de(achou.get("collider"))
		if c != null:
			c.receber_golpe(dano_de(4.0))
			Lascas.soltar(get_parent(), achou["position"], -rumo, Lascas.cores_do_mat(Subsolo.Mat.TERRA), 5, 2.0, 0.06)
			return true
	# bloco na frente (nos pés ou na altura do peito): vai rachando até sair
	var sub := planeta.subsolo
	for altura: float in [0.5, 1.4]:
		var id := sub.id_de(global_position + cima_aqui * altura + rumo * (raio_do_corpo + 0.6))
		if sub.macico(id):
			var m := sub.material_do_bloco(id)
			var duro := 5.0 if m in [Subsolo.Mat.PEDRA, Subsolo.Mat.CARVAO, Subsolo.Mat.FERRO, Subsolo.Mat.ENXOFRE, Subsolo.Mat.SILEX] else 2.0
			var feito := float(_trabalho_nos_blocos.get(id, 0.0)) + dano_de(1.0) / duro
			Lascas.soltar(get_parent(), sub.centro(id), -rumo, Lascas.cores_do_mat(m), 4, 2.0, 0.06)
			if feito >= 3.0:
				_trabalho_nos_blocos.erase(id)
				# quebra como se fosse o jogador: o bloco cai no chão como item
				var saiu := planeta.cavar_bloco(id)
				if saiu >= 0:
					Lascas.soltar(get_parent(), sub.centro(id), -rumo, Lascas.cores_do_mat(saiu if saiu != Subsolo.Mat.SUPERFICIE else m), 16, 3.2, 0.11)
					if fauna != null:
						fauna.soltar_item(Subsolo.ITEM_DO_MAT[saiu], sub.centro(id), 1)
			else:
				_trabalho_nos_blocos[id] = feito
			return true
	return false


## Nada sólido (bloco, construção) entre o peito deste bicho e o ponto?
## Para não bater através de parede.
func ve_direto(ponto: Vector3) -> bool:
	var de := global_position + cima() * 1.0
	var pergunta := PhysicsRayQueryParameters3D.create(de, ponto + cima() * 1.0, Jogador.CAMADA_DO_MUNDO)
	return get_world_3d().direct_space_state.intersect_ray(pergunta).is_empty()


static var _trabalho_nos_blocos := {}  ## blocos que a horda já bateu -> quanto


func _ready() -> void:
	add_to_group("atingivel")
	collision_layer = Jogador.CAMADA_DOS_CORPOS
	collision_mask = Jogador.CAMADA_DO_MUNDO
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	# a espécie ajusta raio e altura no _ready dela; o corpo é montado depois
	_montar_corpo.call_deferred()


func _montar_corpo() -> void:
	var forma := CollisionShape3D.new()
	forma.name = "Corpo"
	var capsula := CapsuleShape3D.new()
	capsula.radius = minf(raio_do_corpo, altura_do_corpo * 0.5)
	capsula.height = altura_do_corpo
	forma.shape = capsula
	forma.position.y = altura_do_corpo / 2.0
	add_child(forma)


## Põe o ser de pé no chão, na direção dada (do centro do planeta para fora).
func colocar(direcao: Vector3, rumo := Vector3.ZERO) -> void:
	var cima_aqui := direcao.normalized()
	if rumo.length_squared() < 0.001:
		rumo = Planeta.base_local(cima_aqui).x
	frente = (rumo - cima_aqui * rumo.dot(cima_aqui)).normalized()
	_orientar(cima_aqui * (planeta.raio + Subsolo.topo_em_blocos(planeta.gerador.altitude(cima_aqui)) + 0.05))


## Põe o ser num ponto exato (dentro de caverna, por exemplo).
func colocar_em(ponto: Vector3, rumo := Vector3.ZERO) -> void:
	var cima_aqui := ponto.normalized()
	if rumo.length_squared() < 0.001:
		rumo = Planeta.base_local(cima_aqui).x
	frente = (rumo - cima_aqui * rumo.dot(cima_aqui)).normalized()
	_orientar(ponto)


func cima() -> Vector3:
	return global_position.normalized()


## Anda em direção ao ponto. Devolve false se não deu para andar (água).
func andar_para(ponto: Vector3, velocidade: float, delta: float) -> bool:
	return andar_na_direcao(ponto - global_position, velocidade, delta)


## Os fios da teia em volta do corpo, enquanto está preso.
func _mostrar_teia(sim: bool) -> void:
	if sim and _teia == null:
		_teia = MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = raio_do_corpo + 0.15
		esfera.height = altura_do_corpo * 0.9
		esfera.radial_segments = 8
		esfera.rings = 4
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.93, 0.92, 0.88, 0.55)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		esfera.material = material
		_teia.mesh = esfera
		_teia.position.y = altura_do_corpo * 0.4
		add_child(_teia)
	if _teia != null:
		_teia.visible = sim


## Anda para o lado dado (só a parte rente ao chão conta).
func andar_na_direcao(direcao: Vector3, velocidade: float, delta: float) -> bool:
	if preso > 0.0:
		cair(delta)
		return true
	var cima_aqui := cima()
	direcao -= cima_aqui * direcao.dot(cima_aqui)
	if direcao.length_squared() < 0.0001:
		cair(delta)
		return true
	virar_para_direcao(direcao, delta)
	velocidade *= mult_velocidade
	var adiante := (global_position + frente * maxf(velocidade * delta, 0.3)).normalized()
	var relevo := planeta.gerador.relevo_e_agua(adiante)
	if relevo.y > relevo.x + 0.4 and global_position.length() > planeta.raio + relevo.x - 2.0:
		cair(delta)
		return false  # bicho de terra não entra na água (mar, lago, rio)
	_mover(frente * velocidade, delta)
	return true


## Só a gravidade (ficou parado neste quadro).
func cair(delta: float) -> void:
	if not andou:
		_mover(Vector3.ZERO, delta)


## Um passo de quem está longe: pensa e anda com o tempo acumulado.
func passo() -> void:
	var dt := minf(acumulado, 1.0)
	acumulado = 0.0
	if has_method("_physics_process"):
		call("_physics_process", dt)
	if not andou:
		_mover(Vector3.ZERO, dt)
	andou = false
	if nivel == Nivel.LONGE and visual != null:
		visual._process(dt)


## Muda o nível de detalhe (liga ou desliga o processamento de cada quadro).
func mudar_nivel(novo: Nivel) -> void:
	if novo == nivel:
		return
	nivel = novo
	acumulado = 0.0
	set_physics_process(novo == Nivel.PERTO)
	if visual != null:
		visual.set_process(novo != Nivel.LONGE)


func _mover(rente: Vector3, delta: float) -> void:
	andou = true
	_vozear(delta)
	if nivel != Nivel.PERTO:
		_mover_simples(rente, delta)
		return
	var cima_aqui := cima()
	# no chão fica colado; no ar (ou subindo de um pulo) a gravidade puxa
	_queda = -0.5 if is_on_floor() and _queda <= 0.0 else _queda - Jogador.GRAVIDADE * delta
	up_direction = cima_aqui
	velocity = rente + cima_aqui * _queda
	move_and_slide()
	if Degrau.da_para_pular(self, rente, delta):
		_queda = Jogador.PULO  # auto-pulo: degrau de um bloco
	# nunca cai para fora do mundo: abaixo do chão onde não há voxel, volta para cima
	var nova_cima := global_position.normalized()
	var chao := planeta.gerador.altitude(nova_cima)
	var alt := global_position.length() - planeta.raio
	if (not planeta.subsolo.tem_chao_em(global_position) and alt < chao - 1.5) or alt < chao - Subsolo.FUNDO - 6.0:
		_queda = 0.0
		alt = Subsolo.topo_em_blocos(chao) + 0.05
	_orientar(nova_cima * (planeta.raio + alt))


## Andar de quem está longe: sem física, mas respeitando o que tem no
## caminho. Um raio vê parede, cerca e bloco na frente; a altura vem da
## grade de blocos (sobe um degrau, desce até 4, cai devagar se não achar
## chão). Assim o bicho do curral não foge quando o jogador se afasta.
func _mover_simples(rente: Vector3, delta: float) -> void:
	var sub := planeta.subsolo
	var pos := global_position
	var nova := pos + rente * delta
	if rente.length_squared() > 0.0001:
		var cima_aqui := cima()
		# na altura de 1,2 m: passa por cima de degrau de um bloco, bate em
		# cerca (1,5 m), parede e bloco de dois de altura
		var de := pos + cima_aqui * 1.2
		var ate := nova + cima_aqui * 1.2 + rente.normalized() * raio_do_corpo
		var pergunta := PhysicsRayQueryParameters3D.create(de, ate, Jogador.CAMADA_DO_MUNDO)
		if not get_world_3d().direct_space_state.intersect_ray(pergunta).is_empty():
			nova = pos  # tem algo na frente: fica
	var cima_novo := nova.normalized()
	var id := sub.id_de(nova + cima_novo * 0.1)
	var base := planeta.gerador.raio
	if sub.macico(id):
		# degrau de um bloco: sobe, se tiver ar em cima
		if sub.macico(sub.vizinho(id, Vector4i(0, 0, 0, 1))):
			return
		nova = cima_novo * (base + (id.w + 1) * Subsolo.LADO)
	else:
		var achou := false
		for k in range(1, 5):
			var abaixo := sub.vizinho(id, Vector4i(0, 0, 0, -k))
			if sub.macico(abaixo):
				nova = cima_novo * (base + (abaixo.w + 1) * Subsolo.LADO)
				achou = true
				break
		if not achou:
			nova -= cima_novo * minf(delta * 8.0, 2.0)
	_queda = 0.0
	_orientar(nova + cima_novo * 0.02)


func virar_para_direcao(direcao: Vector3, delta: float) -> void:
	var cima_aqui := cima()
	direcao -= cima_aqui * direcao.dot(cima_aqui)
	if direcao.length_squared() < 0.0001:
		return
	var angulo := frente.signed_angle_to(direcao.normalized(), cima_aqui)
	frente = frente.rotated(cima_aqui, clampf(angulo, -giro_maximo * delta, giro_maximo * delta)).normalized()
	_orientar(global_position)


## Distância rente ao chão até um ponto.
func distancia_ate(ponto: Vector3) -> float:
	var fora := ponto - global_position
	var alto := fora.dot(cima())
	var rente := (fora - cima() * alto).length()
	# diferença de altura grande (caverna embaixo, morro em cima) também conta
	var sobra := maxf(absf(alto) - 2.0 * tamanho, 0.0)
	return sqrt(rente * rente + sobra * sobra)


## Um ponto do chão a `metros` daqui, na direção que faz `angulo` com o norte.
func ponto_ao_redor(angulo: float, metros: float) -> Vector3:
	var base := Planeta.base_local(cima())
	var direcao := (-base.z).rotated(base.y, angulo)
	return global_position + direcao * metros


## Chamado pelo golpe do jogador e pelos ataques dos monstros.
func receber_golpe(dano: float, de_onde: Vector3) -> void:
	if not vivo:
		return
	dano *= 1.0 - res_armadura
	vida -= dano / resistencia
	NumeroDeDano.mostrar(self, global_position + cima() * (altura_do_corpo + 0.3), dano / resistencia,
		NumeroDeDano.DO_JOGADOR if golpe_do_jogador else NumeroDeDano.DE_OUTROS)
	golpe_do_jogador = false
	visual.clarao = 1.0
	som("morte" if vida <= 0.0 and sons().has("morte") else "dor", 0.0)
	if vida <= 0.0:
		vida = 0.0
		vivo = false
		if not arma.is_empty() and randf() < chance_de_soltar_arma and fauna != null:
			fauna.soltar_item(arma, global_position + cima() * 0.8 * tamanho, 1)
		if not armadura.is_empty() and randf() < CHANCE_DE_COURO and fauna != null:
			fauna.soltar_item("couro", global_position + cima() * 0.8 * tamanho, randi_range(1, 2))
		if _modelo_da_arma != null:
			_modelo_da_arma.visible = false
		remove_from_group("atingivel")
		_ao_morrer(de_onde)
		morreu.emit(self)
	else:
		_ao_levar_golpe(de_onde)


## Os sons da espécie: {"voz": nome, "voz_a_cada": Vector2(s), "dor": nome,
## "morte": nome, "ataque": nome, "tom": 1.0 (filhote mais agudo)}.
func sons() -> Dictionary:
	return {}


var _proxima_voz := randf_range(3.0, 12.0)


## Toca um dos sons da espécie de onde o bicho está.
func som(qual: String, volume := 0.0) -> void:
	var lista := sons()
	if not lista.has(qual):
		return
	var p := Sons.tocar(str(lista[qual]), global_position + cima() * 0.8, volume, 0.1, 45.0)
	if p != null and lista.has("tom"):
		p.set("pitch_scale", float(p.get("pitch_scale")) * float(lista["tom"]))


## A voz de vez em quando (só de quem está perto o bastante para ouvir).
func _vozear(delta: float) -> void:
	_proxima_voz -= delta
	if _proxima_voz > 0.0:
		return
	var lista := sons()
	var a_cada: Vector2 = lista.get("voz_a_cada", Vector2(6.0, 16.0))
	_proxima_voz = randf_range(a_cada.x, a_cada.y)
	if vivo and nivel != Nivel.LONGE:
		var hora := float(Sons.musica.contexto.get("hora", 12.0))
		if lista.has("canto") and hora > 4.8 and hora < 7.5 and randf() < 0.5:
			som("canto", 2.0)  # o galo canta ao amanhecer
		else:
			som("voz", -4.0)


## Para as espécies: o que fazer ao levar golpe sem morrer.
func _ao_levar_golpe(_de_onde: Vector3) -> void:
	pass


## Para as espécies: o que fazer ao morrer.
func _ao_morrer(_de_onde: Vector3) -> void:
	pass


## O que guardar do bicho quando ele sai de perto do jogador (e no
## salvamento), para voltar igual. As espécies acrescentam o delas.
func para_guardar() -> Dictionary:
	var p := global_position
	var d := {"especie": (get_script() as Script).resource_path, "pos": [p.x, p.y, p.z], "frente": [frente.x, frente.y, frente.z], "vida": vida, "level": level}
	if chefe:
		d["chefe"] = [tamanho, vida_max, mult_dano_chefe]
	if not variante.is_empty():
		d["variante"] = [variante, multiplicador]
	if not arma.is_empty():
		d["arma"] = [arma, chance_de_soltar_arma]
	if not armadura.is_empty():
		d["armadura"] = armadura.duplicate()
	return d


## Volta com o que foi guardado (a posição a Fauna já pôs).
func restaurar(d: Dictionary) -> void:
	if d.has("level"):
		subir_para(int(d["level"]), false)
	if d.has("variante"):
		tornar_variante(str(d["variante"][0]), float(d["variante"][1]))
	if d.has("chefe"):
		var antes := vida_max
		tornar_chefe(float(d["chefe"][0]), float(d["chefe"][1]) / maxf(antes, 0.001), float(d["chefe"][2]) if d["chefe"].size() > 2 else -1.0)
	if d.has("arma"):
		segurar_arma(str(d["arma"][0]), float(d["arma"][1]))
	if d.has("armadura"):
		vestir(Array(d["armadura"]))
	vida = minf(float(d.get("vida", vida)), vida_max)
	var f: Array = d.get("frente", [])
	if f.size() == 3:
		frente = Vector3(f[0], f[1], f[2])
		_orientar(global_position)


## Some aos poucos e sai do mundo.
func _sumir(espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	while visual.opacidade > 0.0:
		visual.opacidade -= get_process_delta_time() * 1.2
		await get_tree().process_frame
	queue_free()


func _orientar(ponto: Vector3) -> void:
	var cima_aqui := ponto.normalized()
	frente = (frente - cima_aqui * frente.dot(cima_aqui)).normalized()
	global_transform = Transform3D(Basis(frente.cross(cima_aqui), cima_aqui, -frente), ponto)
