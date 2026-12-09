class_name Salvamento
extends RefCounted
## Guarda o mundo em disco. O terreno não é salvo: ele sai inteiro da semente
## e da versão do gerador. Ficam guardados a semente, onde o jogador está, a
## vida e os itens dele, os itens largados no chão, a hora do mundo e as
## plantas comidas, árvores derrubadas e pedras pegas, o chão mexido e os
## bichos mansos (os agressivos nascem de novo no escuro).

const CAMINHO := "user://mundo.json"


static func existe() -> bool:
	return FileAccess.file_exists(CAMINHO)


static func salvar(mundo: Node) -> void:
	var jogador: Jogador = mundo.jogador
	var no_chao := []
	for item: ItemNoChao in mundo.fauna.itens_no_chao():
		var p := item.global_position
		no_chao.append({"id": item.id, "quantidade": item.quantidade, "posicao": [p.x, p.y, p.z], "restante": item.restante, "uso": item.uso})
	var construidas := []
	for c: Construcao in mundo.construcoes.get_children():
		construidas.append(c.para_salvar())
	var dados := {
		"versao_do_gerador": GeradorDoPlaneta.VERSAO,
		"versao_da_flora": Flora.VERSAO,
		"semente": mundo.planeta.gerador.semente,
		"raio": mundo.planeta.gerador.raio,
		"posicao": [jogador.global_position.x, jogador.global_position.y, jogador.global_position.z],
		"frente": [jogador.frente.x, jogador.frente.y, jogador.frente.z],
		"hora": mundo.ceu.hora,
		"dias": mundo.ceu.dias,
		"vida": jogador.vida if jogador.vivo else jogador.vida_max,
		"inventario": jogador.inventario.para_salvar(),
		"progresso": jogador.progresso_para_salvar(),
		"comidas": mundo.planeta.comidas,
		"tirados": mundo.planeta.tirados,
		"cavado": mundo.planeta.subsolo.para_salvar(),
		"agua": mundo.planeta.subsolo.agua_viva.para_salvar(),
		"grade_dos_blocos": Subsolo.N,
		"bichos": mundo.fauna.para_salvar(),
		"ninhos": mundo.fauna.ninhos_para_salvar(),
		"perigo": mundo.perigo.para_salvar(),
		"clima": mundo.clima.para_salvar(),
		"itens_no_chao": no_chao,
		"construcoes": construidas,
	}
	var arquivo := FileAccess.open(CAMINHO, FileAccess.WRITE)
	if arquivo != null:
		arquivo.store_string(JSON.stringify(dados, "\t"))


## Devolve os dados salvos, ou um dicionário vazio se não houver ou não servir.
static func carregar() -> Dictionary:
	if not existe():
		return {}
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	if typeof(dados) != TYPE_DICTIONARY or not dados.has("semente"):
		return {}
	return dados
