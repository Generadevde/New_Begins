class_name Salvamento
extends RefCounted
## Guarda o mundo em disco. O terreno não é salvo: ele sai inteiro da semente
## e da versão do gerador. Ficam guardados a semente, onde o jogador está, a
## vida e os itens dele, os itens largados no chão, a hora do mundo e as
## plantas comidas, árvores derrubadas e pedras pegas, o chão mexido e os
## bichos mansos (os agressivos nascem de novo no escuro).

##
## Cada mundo é um arquivo em user://mundos/ (o nome do mundo vira o nome do
## arquivo). O mundo de agora é Sessao.mundo.

const PASTA := "user://mundos/"
const ANTIGO := "user://mundo.json"  ## o único mundo das versões antes da 0.24


static func caminho(nome := "") -> String:
	return PASTA + _arquivo(nome if not nome.is_empty() else Sessao.mundo) + ".json"


## O nome do mundo em nome de arquivo (só letras, números, espaço, - e _).
static func _arquivo(nome: String) -> String:
	var limpo := ""
	for c in nome.strip_edges():
		limpo += c if (c.is_valid_identifier() or c.is_valid_int() or c in " -_" or c.unicode_at(0) > 127) else "_"
	return limpo if not limpo.is_empty() else "Mundo"


static func existe(nome := "") -> bool:
	_trazer_o_antigo()
	return FileAccess.file_exists(caminho(nome))


## Tem algum mundo salvo?
static func algum() -> bool:
	return not lista().is_empty()


## Os mundos salvos, do jogado por último ao mais antigo:
## [{"nome", "dias", "semente", "quando" (unix), "versao"}].
static func lista() -> Array:
	_trazer_o_antigo()
	var mundos := []
	var pasta := DirAccess.open(PASTA)
	if pasta == null:
		return mundos
	for arquivo in pasta.get_files():
		if not arquivo.ends_with(".json"):
			continue
		var cam := PASTA + arquivo
		var nome := arquivo.trim_suffix(".json")
		var resumo := {"nome": nome, "dias": 0, "semente": 0, "quando": FileAccess.get_modified_time(cam), "versao": ""}
		# lê só o resumo (o começo do arquivo)
		var f := FileAccess.open(cam, FileAccess.READ)
		if f != null:
			var dados: Variant = JSON.parse_string(f.get_as_text())
			if dados is Dictionary:
				resumo["nome"] = str(dados.get("nome", nome))
				resumo["dias"] = int(dados.get("dias", 0))
				resumo["semente"] = int(dados.get("semente", 0))
				resumo["versao"] = str(dados.get("versao_do_jogo", ""))
		mundos.append(resumo)
	mundos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["quando"]) > int(b["quando"]))
	return mundos


static func apagar(nome: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho(nome)))


## Um nome que ainda não foi usado ("Mundo 1", "Mundo 2"...).
static func nome_livre(base := "Mundo") -> String:
	var n := 1
	while FileAccess.file_exists(caminho("%s %d" % [base, n])):
		n += 1
	return "%s %d" % [base, n]


## O mundo salvo das versões antigas vira o "Mundo 1" da pasta nova.
static func _trazer_o_antigo() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	if FileAccess.file_exists(ANTIGO):
		var destino := caminho("Mundo 1") if not FileAccess.file_exists(caminho("Mundo 1")) else caminho(nome_livre())
		DirAccess.rename_absolute(ProjectSettings.globalize_path(ANTIGO), ProjectSettings.globalize_path(destino))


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
		"nome": Sessao.mundo,
		"versao_do_jogo": Atualizador.versao_com_pilar(),
		"versao_do_gerador": GeradorDoPlaneta.VERSAO,
		"versao_da_flora": Flora.VERSAO,
		"semente": mundo.planeta.gerador.semente,
		"raio": mundo.planeta.gerador.raio,
		"posicao": [jogador.global_position.x, jogador.global_position.y, jogador.global_position.z],
		"frente": [jogador.frente.x, jogador.frente.y, jogador.frente.z],
		"hora": mundo.ceu.hora,
		"dias": mundo.ceu.dias,
		"vida": jogador.vida if jogador.vivo else jogador.vida_max,
		"fome": jogador.fome if jogador.vivo else Jogador.FOME_MAX,
		"inventario": jogador.inventario.para_salvar(),
		"progresso": jogador.progresso_para_salvar(),
		"comidas": mundo.planeta.comidas,
		"tirados": mundo.planeta.tirados,
		"cavado": mundo.planeta.subsolo.para_salvar(),
		"agua": mundo.planeta.subsolo.agua_viva.para_salvar(),
		"lava": mundo.lava.para_salvar() if mundo.lava != null else {},
		"vilas": mundo.vilas.para_salvar() if mundo.vilas != null else {},
		"grade_dos_blocos": Subsolo.N,
		"bichos": mundo.fauna.para_salvar(),
		"ninhos": mundo.fauna.ninhos_para_salvar(),
		"perigo": mundo.perigo.para_salvar(),
		"clima": mundo.clima.para_salvar(),
		"itens_no_chao": no_chao,
		"construcoes": construidas,
	}
	_trazer_o_antigo()
	var arquivo := FileAccess.open(caminho(), FileAccess.WRITE)
	if arquivo != null:
		arquivo.store_string(JSON.stringify(dados, "\t"))


## Devolve os dados salvos, ou um dicionário vazio se não houver ou não servir.
static func carregar() -> Dictionary:
	if not existe():
		return {}
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho()))
	if typeof(dados) != TYPE_DICTIONARY or not dados.has("semente"):
		return {}
	return dados
