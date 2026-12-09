class_name Sessao
extends RefCounted
## Escolhas feitas no menu que valem para o mundo que vai começar.

## Modo dev: liga as ferramentas de depuração. É escolhido antes de entrar no mundo.
static var modo_dev := false

## Semente do mundo novo. Zero = sortear.
static var semente := 0

## Verdadeiro quando o jogador escolheu Carregar Mundo.
static var carregar := false

## O nome do mundo de agora (o arquivo dele em Salvamento).
static var mundo := "Mundo 1"

const ARQUIVO_DAS_OPCOES := "user://opcoes.cfg"


## Resolução leve: o mundo desenhado em metade da resolução (para PC fraco).
## Normal: resolução cheia, sem pixel. Fica salvo nas opções.
static func resolucao_leve() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO_DAS_OPCOES)
	return bool(cfg.get_value("video", "leve", false))


static func por_resolucao_leve(sim: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO_DAS_OPCOES)
	cfg.set_value("video", "leve", sim)
	cfg.save(ARQUIVO_DAS_OPCOES)


## Transforma o que foi digitado em semente: número vale como está; texto vira
## um número; vazio sorteia.
static func definir_semente(texto: String) -> void:
	texto = texto.strip_edges()
	if texto.is_empty():
		semente = 0
	elif texto.is_valid_int():
		semente = int(texto)
	else:
		semente = hash(texto)
