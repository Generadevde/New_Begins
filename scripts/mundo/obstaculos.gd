class_name Obstaculos
extends RefCounted
## Coisas sólidas no chão (árvore caída, bancada...). Elas ficam no grupo
## "obstaculo" e respondem a duas perguntas:
##   topo_em(ponto, folga) -> raio (distância ao centro do planeta) do alto da
##       coisa sobre aquele ponto, ou -INF se o ponto não está em cima dela;
##   para_fora(ponto, folga) -> o ponto empurrado para fora dela, rente ao chão.
## Quem anda (jogador, bichos) chama `resolver`: se a coisa é baixa o bastante
## para subir, ela vira chão; se é alta, empurra para fora (trombou). Pulando
## por cima dela, dá para cair em cima e andar por ela.

const GRUPO := "obstaculo"


## Devolve [destino corrigido, raio do piso que as coisas dão ali (-INF se nenhuma)].
## `pes` é o raio dos pés agora; `subir`, quantos metros dá para subir de uma vez.
static func resolver(arvore: SceneTree, destino: Vector3, pes: float, folga: float, subir: float) -> Array:
	var piso := -INF
	for ob in arvore.get_nodes_in_group(GRUPO):
		var alcance: float = ob.get("alcance")
		if (ob as Node3D).global_position.distance_squared_to(destino) > (alcance + folga) * (alcance + folga):
			continue
		var topo: float = ob.topo_em(destino, folga)
		if topo == -INF:
			continue
		if topo > pes + subir:
			destino = ob.para_fora(destino, folga)
		else:
			piso = maxf(piso, topo)
	return [destino, piso]
