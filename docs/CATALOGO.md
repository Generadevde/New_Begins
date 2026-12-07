# New Begins: bichos e itens

## Catálogo do jogo (versão 0.5.6)

Gerado sozinho a partir do código a cada versão publicada.

### Bichos

#### Esqueleto (🔴 agressivo)

<img src="../docs/imagens/esqueleto.png" width="160" alt="Esqueleto">

Persegue o jogador que chega perto; sem jogador, caça porcos. Bate com a espada. Na luz desmonta e fica só o crânio no chão (metade da vida, sem fazer nada, dá para quebrar); no escuro levanta com a vida cheia.

- **Onde nasce:** No escuro, em bandos de 2 a 4: de noite, ou de dia dentro da mata fechada; nunca perto de uma tocha.
- **Deixa ao morrer:** Nada

| Dado | Valor |
| --- | --- |
| Vida | 30 |
| Dano do golpe | 5 |
| Velocidade | 2,4 m/s |
| Enxerga a | 20 m |
| Alcance do golpe | 2 m |
| Descanso entre golpes | 0,7 s |

#### Porco (🟢 manso)

<img src="../docs/imagens/porco.png" width="160" alt="Porco">

Passeia à toa e come capim e flores do chão; com fome demais perde vida. Apanhando, grita e foge correndo.

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz.
- **Deixa ao morrer:** Linguiça (2 a 5)

| Dado | Valor |
| --- | --- |
| Vida | 25 |
| Velocidade andando | 1,1 m/s |
| Velocidade fugindo | 5 m/s |
| Enxerga comida a | 40 m |
| Foge por | 7 s |

### Itens

#### Linguiça

<img src="../arte/itens/linguica.png" width="64" alt="Linguiça">

- Empilha até 20; comer cura 10 de vida.
- **Onde achar:** Cai do porco quando ele morre (2 a 5).

#### Tora de madeira

<img src="../arte/itens/madeira.png" width="64" alt="Tora de madeira">

- Empilha até 20.
- **Onde achar:** Cai da árvore derrubada (3 a 8 por árvore): bate até ela cair e continua batendo no tronco.
- **Serve para criar:** Madeira refinada.

#### Pedra

<img src="../arte/itens/pedra.png" width="64" alt="Pedra">

- Empilha até 20.
- **Onde achar:** Espalhada pelo chão, mais nas planícies e montanhas: clique para pegar.
- **Serve para criar:** Faca simples, Bancada de trabalho primitiva, Machado de pedra, Lança.

#### Madeira refinada

<img src="../arte/itens/madeira_refinada.png" width="64" alt="Madeira refinada">

- Empilha até 20.
- **Criação:** 1 Tora de madeira → 2 Madeira refinada.
- **Serve para criar:** Cabo de madeira, Bancada de trabalho primitiva.

#### Cabo de madeira

<img src="../arte/itens/cabo.png" width="64" alt="Cabo de madeira">

- Empilha até 20.
- **Criação:** 1 Madeira refinada → 4 Cabo de madeira.
- **Serve para criar:** Faca simples, Tocha, Machado de pedra, Lança.

#### Resina vegetal

<img src="../arte/itens/resina.png" width="64" alt="Resina vegetal">

- Empilha até 20.
- **Onde achar:** Quebrando os arbustos (2 a 4 por arbusto).
- **Serve para criar:** Faca simples, Tocha, Machado de pedra, Lança.

#### Faca simples

<img src="../arte/itens/faca.png" width="64" alt="Faca simples">

- Empilha até 1.
- **Arma:** dano 8, um golpe a cada 0,8 s, alcance 1,9 m, fura para a frente.
- **Criação:** 1 Cabo de madeira + 1 Pedra + 1 Resina vegetal → 1 Faca simples.

#### Machado de pedra

<img src="../arte/itens/machado_de_pedra.png" width="64" alt="Machado de pedra">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 20, um golpe a cada 1,5 s, alcance 2,9 m, corta em diagonal, +30% em árvores e madeira.
- **Criação:** 2 Cabo de madeira + 4 Pedra + 4 Resina vegetal → 1 Machado de pedra (só na bancada).

#### Lança

<img src="../arte/itens/lanca.png" width="64" alt="Lança">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 15, um golpe a cada 1,2 s, alcance 3,9 m, fura para a frente.
- **Criação:** 4 Cabo de madeira + 1 Pedra + 2 Resina vegetal → 1 Lança (só na bancada).

#### Tocha

<img src="../arte/itens/tocha.png" width="64" alt="Tocha">

- Empilha até 20; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 1 Cabo de madeira + 1 Resina vegetal → 2 Tocha.

#### Bancada de trabalho primitiva

<img src="../arte/itens/bancada.png" width="64" alt="Bancada de trabalho primitiva">

- Empilha até 1; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 4 Madeira refinada + 3 Pedra → 1 Bancada de trabalho primitiva.

