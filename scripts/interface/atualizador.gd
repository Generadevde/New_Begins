class_name Atualizador
extends Node
## Procura a última versão publicada na pasta `publicado/` do repositório,
## baixa o pacote novo do jogo (o arquivo .pck) e troca o pacote instalado.
## Depois reinicia o jogo.
## Só funciona no jogo exportado; pelo editor do Godot não há o que trocar.

signal estado(texto: String)  ## texto curto, para mostrar no botão
signal terminou(atualizou: bool)

const ORIGEM := "https://raw.githubusercontent.com/Generadevde/New_Begins/main/publicado/"
const PACOTE := "NewBegins.pck"
const CABECALHOS: PackedStringArray = ["User-Agent: NewBegins"]

var _ocupado := false
var _baixando: HTTPRequest


## A versão como aparece na tela: a inicial do pilar da atualização na frente
## (Ex exploração, Co construção, Cb combate), como "Cb 0.17.0".
static func versao_com_pilar() -> String:
	var pilar := str(ProjectSettings.get_setting("application/config/pilar", ""))
	return (pilar + " " if not pilar.is_empty() else "") + versao_atual()


static func versao_atual() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


## Diz se a versão `a` é mais nova que a `b`. Aceita "v0.1.2" ou "0.1.2".
static func mais_nova(a: String, b: String) -> bool:
	var pa := a.trim_prefix("v").split(".")
	var pb := b.trim_prefix("v").split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false


func pode_atualizar() -> bool:
	return not OS.has_feature("editor") and FileAccess.file_exists(_caminho_do_pacote())


func atualizar() -> void:
	if _ocupado:
		return
	if not pode_atualizar():
		estado.emit("Só no jogo instalado")
		terminou.emit(false)
		return
	_ocupado = true
	estado.emit("Procurando...")
	var pedido := _novo_pedido()
	var erro := pedido.request(ORIGEM + "versao.txt", CABECALHOS)
	if erro != OK:
		pedido.queue_free()
		_falhar("Sem conexão")
		return
	var resposta: Array = await pedido.request_completed
	pedido.queue_free()
	if resposta[0] != HTTPRequest.RESULT_SUCCESS:
		_falhar("Sem conexão")
		return
	if resposta[1] == 404:
		_falhar("Nenhuma versão publicada")
		return
	if resposta[1] != 200:
		_falhar("Erro %d do servidor" % resposta[1])
		return
	var nova := (resposta[3] as PackedByteArray).get_string_from_utf8().strip_edges()
	if nova.is_empty() or nova.length() > 20:
		_falhar("Resposta inválida")
		return
	if not mais_nova(nova, versao_atual()):
		_ocupado = false
		estado.emit("Já está atualizado")
		terminou.emit(false)
		return

	var novo := _caminho_do_pacote() + ".novo"
	_baixando = _novo_pedido()
	_baixando.download_file = novo
	erro = _baixando.request(ORIGEM + PACOTE, CABECALHOS)
	if erro != OK:
		_baixando.queue_free()
		_baixando = null
		_falhar("Sem conexão")
		return
	estado.emit("Baixando v%s..." % nova.trim_prefix("v"))
	resposta = await _baixando.request_completed
	_baixando.queue_free()
	_baixando = null
	if resposta[0] != HTTPRequest.RESULT_SUCCESS or resposta[1] != 200 or not _pacote_valido(novo):
		DirAccess.remove_absolute(novo)
		_falhar("Falha ao baixar")
		return

	# troca o pacote: o atual vira ".antigo" e o novo assume o lugar
	var atual := _caminho_do_pacote()
	var antigo := atual + ".antigo"
	DirAccess.remove_absolute(antigo)
	if DirAccess.rename_absolute(atual, antigo) != OK:
		DirAccess.remove_absolute(novo)
		_falhar("Sem permissão na pasta")
		return
	if DirAccess.rename_absolute(novo, atual) != OK:
		DirAccess.rename_absolute(antigo, atual)
		_falhar("Sem permissão na pasta")
		return
	estado.emit("Reiniciando...")
	terminou.emit(true)
	await get_tree().create_timer(1.0).timeout
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()


func _process(_delta: float) -> void:
	if _baixando != null and _baixando.get_body_size() > 0:
		var parte := 100.0 * _baixando.get_downloaded_bytes() / _baixando.get_body_size()
		estado.emit("Baixando %d%%" % int(parte))


func _falhar(texto: String) -> void:
	_ocupado = false
	estado.emit(texto)
	terminou.emit(false)


func _caminho_do_pacote() -> String:
	return OS.get_executable_path().get_base_dir().path_join(PACOTE)


## Um pacote do Godot começa com as letras GDPC.
func _pacote_valido(caminho: String) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null or arquivo.get_length() < 1024:
		return false
	return arquivo.get_buffer(4).get_string_from_ascii() == "GDPC"


func _novo_pedido() -> HTTPRequest:
	var pedido := HTTPRequest.new()
	pedido.timeout = 60.0
	# respeita o proxy e os certificados do sistema, se houver
	var proxy := OS.get_environment("https_proxy")
	if proxy.is_empty():
		proxy = OS.get_environment("HTTPS_PROXY")
	if not proxy.is_empty():
		var partes := proxy.trim_prefix("http://").trim_prefix("https://").trim_suffix("/").split(":")
		if partes.size() == 2 and partes[1].is_valid_int():
			pedido.set_https_proxy(partes[0], int(partes[1]))
	var certificados := OS.get_environment("SSL_CERT_FILE")
	if not certificados.is_empty() and FileAccess.file_exists(certificados):
		var cadeia := X509Certificate.new()
		if cadeia.load(certificados) == OK:
			pedido.set_tls_options(TLSOptions.client(cadeia))
	add_child(pedido)
	return pedido
