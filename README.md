# New Begins

Mundo aberto 3D em primeira pessoa num planeta esférico, em low poly facetado:
de dia bonito, de noite tenebroso. Feito em Godot 4.7 com GDScript, por
diversão, devagar e aos poucos.

## Quem faz o quê

- **Direção:** o dono do projeto decide e aprova tudo. Nada novo entra sem ele ser consultado.
- **Arte e código:** Claude. Os modelos 3D são feitos por código no Blender (`ferramentas/lowpoly/`).

## Como jogar

| Tecla | O que faz |
| --- | --- |
| W A S D ou setas | Andar |
| Shift | Correr (gasta fôlego, a barra azul) |
| Espaço | Pular (dá para subir em árvore caída e na bancada) |
| Botão esquerdo / direito | Cada botão é uma mão (esquerda / direita). A mão que segura bloco, peça ou comida usa (põe, constrói, come); a outra bate e quebra, com a arma ou ferramenta dela ou no soco; segurando o botão ela continua batendo. Mirando num bicho, qualquer mão bate, mesmo com bloco |
| Botão da mão livre (o direito, ou o esquerdo se a direita estiver com bloco) mirando algo | Abre a bancada, abre e fecha a porteira, pega ovo do ninho, pega pedra |
| Bater no chão | Quebra bloco a bloco (1 m): o bloco vai rachando, solta lascas e estoura quando sai. A mão vazia tira terra devagar, a pá tira terra, areia e argila num golpe, a picareta quebra pedra e carvão |
| Segurando terra, areia, argila, pedra ou carvão | O botão dessa mão põe um bloco dele onde se mira |
| Segurando uma peça (piso, parede, teto, telhado) | Mostra onde ela vai (verde pode, vermelho não); o botão dessa mão constrói, encaixando na grade das peças perto |
| Segurando cerca ou porteira | Põe num bloco de ar, como um bloco; as cercas se ligam sozinhas umas às outras, às porteiras e aos blocos do lado |
| Mão livre na fogueira ou na fornalha | Abre a telinha de assar: 4 espaços, clique nos seus itens para pôr; a fornalha pede combustível (madeira, resina ou carvão) e assa 25% mais rápido |
| Espinhos | Quem entra leva 10 de dano; quebram depois de 3 |
| B | Modo construção: com bloco, cerca ou porteira na mão, segure o botão esquerdo e arraste a mira para fazer um plano (piso, fileira, parede); R gira o plano; soltar põe tudo de uma vez; o botão direito cancela; B de novo sai |
| T | Árvore de habilidades: clique no losango para aprender (cada nível dá 1 ponto); arraste o fundo para mover, rodinha para zoom; arraste uma habilidade ativa até o Q ou o R |
| Q / R | Usa a habilidade ativa do atalho (losangos à esquerda da barra). No modo construção, o R gira o plano |
| C | Criação ligando materiais: escolha um (os que combinam ficam à mão) e arraste até outro; cada clique a mais num material põe mais uma unidade (botão direito nele tira). Com os materiais e as quantidades certas, clique no meio. Abas por tipo; botão direito fora desfaz tudo |
| Clique na bancada | A criação na mesa da bancada (tudo, inclusive ferramentas e peças), com os materiais por tipo nos cantos; arraste a mesa, rodinha dá zoom |
| Andando contra um degrau de um bloco | Pula sozinho |
| Bater numa construção | Desmonta e devolve o item (bancada, tocha e peças) |
| Segurando tocha, clicar no chão | Finca a tocha ali (na mão ela já ilumina) |
| 1 a 9 e 0, roda do mouse | Escolher o item da mão esquerda (com Ctrl, da direita) |
| Tab | Inventário e criação (3 espaços) |
| Mouse | Olhar em volta |
| Esc | Voltar ao menu |

No inventário: clique pega e larga, arrastar também funciona, botão direito
pega metade ou larga um por um, Shift+clique (ou duplo clique) manda direto,
clicar fora joga no chão.

### Modo dev

Em **Novo Mundo**, antes de **Começar**, dá para ligar o **Modo dev**:

| Tecla | O que faz |
| --- | --- |
| F1 F2 F3 F4 | Pular para manhã, dia, entardecer e noite |
| [ e ] | Voltar e avançar meia hora |
| P | Parar ou soltar o relógio |
| Y (segurar) | Acelerar o tempo |
| F9 | Painel com o controle deslizante da hora |
| F10 | Painel do planeta: semente, pedaços, desempenho e mapas |
| V | Pressa: andar 25 vezes mais rápido |
| J / N | Fazer nascer um porco / um bando de esqueletos à frente |

## Jogo pronto para Linux

Extrair o `NewBegins-linux.zip` numa pasta e rodar `NewBegins.x86_64`. Dali em
diante o botão **Atualizar** do menu baixa as versões novas sozinho. Também dá
para atualizar pelo terminal: `./NewBegins.x86_64 -- --atualizar`.

<!-- catalogo: gerado por ferramentas/catalogo.gd, não editar à mão -->

## Catálogo do jogo (versão 0.28.0)

Gerado sozinho a partir do código a cada versão publicada.

### Bichos

#### Esqueleto (🔴 agressivo)

<img src="docs/imagens/esqueleto.png" width="160" alt="Esqueleto">

Caça o que estiver mais perto, o jogador ou um bicho manso. Bate com a mão ou com a arma; o de arco fica a uns 10 m e atira. 35% vestem couro. Na luz do sol (tocha e fogueira não) desmonta e fica só o crânio no chão (metade da vida, sem fazer nada, dá para quebrar); no escuro levanta com a vida cheia.

- **Onde nasce:** No escuro, em bandos de 2 a 4: nas cavernas (a qualquer hora), de noite, ou de dia dentro da mata fechada; nunca perto de uma tocha.
- **Deixa ao morrer:** A arma que segura (às vezes); de armadura, às vezes couro

| Dado | Valor |
| --- | --- |
| Vida | 30 |
| Dano do golpe | 5 |
| Velocidade | 2,4 m/s |
| Enxerga a | 40 m |
| Alcance do golpe | 2 m |
| Descanso entre golpes | 0,7 s |

#### Aranha gigante (🔴 agressivo)

<img src="docs/imagens/aranha.png" width="160" alt="Aranha gigante">

Caça o que estiver mais perto, o jogador ou um bicho manso. De longe joga teia (reta, para onde o alvo estava: dá para desviar); quem é pego fica preso 7 s sem andar. De perto morde. De dia se enrola num casulo de teia e fica parada; no escuro sai.

- **Onde nasce:** Sozinha, no escuro: nas cavernas, de noite, ou de dia dentro da mata fechada; nunca perto de uma tocha.
- **Deixa ao morrer:** 0 a 4 teias

| Dado | Valor |
| --- | --- |
| Vida | 75 |
| Dano da mordida | 12 |
| Velocidade | 3,2 m/s |
| Enxerga a | 48 m |
| Teia | de 4 a 16 m, recarga 25 s, prende 7 s |
| Descanso entre mordidas | 1,2 s |

#### Javali macho (🟢 manso)

<img src="docs/imagens/javali.png" width="160" alt="Javali macho">

Vive como a fêmea: passeia, come e namora. Não foge: atacado, corre atrás de quem bateu e ataca com as presas. Territorial: dois machos adultos perto um do outro brigam até um morrer.

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz, com 2 a 3 fêmeas.
- **Deixa ao morrer:** Linguiça (1 a 4), presa (1 a 2)

| Dado | Valor |
| --- | --- |
| Vida | 40 |
| Dano | 7 |
| Velocidade andando | 1,3 m/s |
| Velocidade correndo para atacar | 5 m/s |
| Enxerga comida a | 40 m |
| Território | 12 m |

#### Javali fêmea (🟢 manso)

<img src="docs/imagens/porco.png" width="160" alt="Javali fêmea">

Passeia à toa e come capim e flores do chão; com fome demais perde vida. Apanhando, grita e foge correndo. Bem e cheia, procura um macho: os dois ficam juntos soltando corações e em 2 a 3 dias nasce um leitão.

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz, em bandos de um macho e 2 a 3 fêmeas.
- **Deixa ao morrer:** Linguiça (2 a 5)

| Dado | Valor |
| --- | --- |
| Vida | 25 |
| Velocidade andando | 1,1 m/s |
| Velocidade fugindo | 5 m/s |
| Enxerga comida a | 40 m |
| Foge por | 7 s |
| Gestação | 2 a 3 dias |

#### Leitão (🟢 manso)

<img src="docs/imagens/leitao.png" width="160" alt="Leitão">

Filhote do javali, listrado. Anda perto da mãe, come e foge como ela. Em 7 dias vira adulto: macho ou fêmea, metade de chance cada.

- **Onde nasce:** Nasce da fêmea, de 2 a 3 dias depois do namoro.
- **Deixa ao morrer:** Linguiça (1)

| Dado | Valor |
| --- | --- |
| Vida | 10 |
| Velocidade andando | 1 m/s |
| Velocidade fugindo | 4 m/s |
| Vira adulto em | 7 dias |

#### Boi (🟢 manso)

<img src="docs/imagens/boi.png" width="160" alt="Boi">

Como o javali macho: não foge; atacado, corre atrás de quem bateu e ataca com os chifres. Territorial: dois bois perto brigam até um morrer.

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz, com 2 a 3 vacas.
- **Deixa ao morrer:** Carne bovina (1 a 4)

| Dado | Valor |
| --- | --- |
| Vida | 80 |
| Dano | 7 |
| Velocidade andando | 1,3 m/s |
| Velocidade correndo para atacar | 5 m/s |
| Território | 12 m |

#### Vaca (🟢 manso)

<img src="docs/imagens/vaca.png" width="160" alt="Vaca">

Como a javali fêmea: passeia, come capim e flores, foge apanhando. Bem e cheia, namora com o boi (corações) e em 2 a 3 dias nasce um bezerro.

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz, em bandos de um boi e 2 a 3 vacas.
- **Deixa ao morrer:** Carne bovina (2 a 5)

| Dado | Valor |
| --- | --- |
| Vida | 50 |
| Velocidade andando | 1,1 m/s |
| Velocidade fugindo | 5 m/s |
| Enxerga comida a | 40 m |
| Gestação | 2 a 3 dias |

#### Bezerro (🟢 manso)

<img src="docs/imagens/bezerro.png" width="160" alt="Bezerro">

Filhote dos bovinos: anda perto da mãe, come e foge como ela. Em 7 dias vira boi ou vaca, metade de chance cada.

- **Onde nasce:** Nasce da vaca, de 2 a 3 dias depois do namoro.
- **Deixa ao morrer:** Carne bovina (1)

| Dado | Valor |
| --- | --- |
| Vida | 20 |
| Velocidade andando | 1 m/s |
| Vira adulto em | 7 dias |

#### Galo (🟢 manso)

<img src="docs/imagens/galo.png" width="160" alt="Galo">

Como o javali macho: não foge; atacado, corre atrás de quem bateu e ataca com bicadas. Territorial: dois galos perto brigam até um morrer.

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz, com 2 a 3 galinhas.
- **Deixa ao morrer:** Carne de frango (1 a 2)

| Dado | Valor |
| --- | --- |
| Vida | 30 |
| Dano | 7 |
| Velocidade andando | 1,3 m/s |
| Velocidade correndo para atacar | 5 m/s |
| Território | 12 m |

#### Galinha (🟢 manso)

<img src="docs/imagens/galinha.png" width="160" alt="Galinha">

Come, foge e namora como a javali fêmea. Depois do namoro com o galo faz um ninho de grama e bota 1 ovo por dia; com 12 ovos choca 2 dias sem sentir fome e nascem de 6 a 12 pintinhos. Os ovos podem ser pegos do ninho (botão direito).

- **Onde nasce:** Nos campos, florestas e savanas, onde tem luz, em bandos de um galo e 2 a 3 galinhas.
- **Deixa ao morrer:** Carne de frango (1 a 2); ovos no ninho

| Dado | Valor |
| --- | --- |
| Vida | 18,75 |
| Velocidade andando | 1,1 m/s |
| Velocidade fugindo | 5 m/s |
| Ovos para chocar | 12 |
| Chocando | 2 dias |

#### Pintinho (🟢 manso)

<img src="docs/imagens/pintinho.png" width="160" alt="Pintinho">

Filhote dos galináceos: anda perto da mãe, come e foge como ela. Em 7 dias vira galo ou galinha, metade de chance cada.

- **Onde nasce:** Nasce do ninho, 2 dias depois de a galinha juntar 12 ovos.
- **Deixa ao morrer:** Carne de frango (1)

| Dado | Valor |
| --- | --- |
| Vida | 7,5 |
| Velocidade andando | 1 m/s |
| Vira adulto em | 7 dias |

#### Troll Rejeitado (🔴 agressivo)

<img src="docs/imagens/troll.png" width="160" alt="Troll Rejeitado">

Baixo, largo e lento. De perto bate; de longe (até 7 blocos) arranca e atira pedras. O sol não faz nada com ele: de dia continua atrás do jogador. Abre portas e porteiras.

- **Onde nasce:** De noite, como os esqueletos (às vezes no lugar de um bando), e saindo dos portais da horda.
- **Deixa ao morrer:** 2 a 4 pedras; às vezes couro

| Dado | Valor |
| --- | --- |
| Vida | 90 |
| Dano do golpe | 10 |
| Dano da pedra | 10 |
| Velocidade | 1,5 m/s |
| Enxerga a | 40 m |
| Pedras até | 7 m |

#### Coelhano (🟢 manso)

<img src="docs/imagens/coelhano.png" width="160" alt="Coelhano">

Povo meio coelho, meio gente, das vilas da mata. Fazendeiro (planta e colhe em volta do laguinho e larga a comida na praça; luta de machado), construtor (corta árvore e levanta casa nova quando nasce alguém; foge da briga) e protetor (ronda de lança). Comem, têm filhote (9 dias; outro 5 dias depois). Neutros: só brigam se alguém da vila apanhar do jogador.

- **Onde nasce:** Nas vilas da floresta (70% das matas têm uma), de 4 a 12 moradores.
- **Deixa ao morrer:** O que tiver na bolsa

| Dado | Valor |
| --- | --- |
| Vida | 40 |
| Dano (fazendeiro / protetor) | 5 / 8,0 |
| Velocidade | 2,3 m/s |
| Gestação | 9 dias |
| Entre filhotes | 5 dias |

### Itens

#### Linguiça

<img src="arte/itens/linguica.png" width="64" alt="Linguiça">

- Empilha até 20; comer cura 10 de vida.
- **Onde achar:** Cai dos javalis quando morrem (fêmea 2 a 5, macho 1 a 4, leitão 1).

#### Carne bovina

<img src="arte/itens/carne_bovina.png" width="64" alt="Carne bovina">

- Empilha até 20; comer cura 14 de vida.
- **Onde achar:** Cai dos bovinos quando morrem (vaca 2 a 5, boi 1 a 4, bezerro 1).

#### Carne de frango

<img src="arte/itens/carne_frango.png" width="64" alt="Carne de frango">

- Empilha até 20; comer cura 8 de vida.
- **Onde achar:** Cai dos galináceos quando morrem (galinha e galo 1 a 2, pintinho 1).

#### Ovo

<img src="arte/itens/ovo.png" width="64" alt="Ovo">

- Empilha até 16; comer cura 4 de vida.
- **Onde achar:** Do ninho da galinha (botão direito mirando nele).

#### Tora de madeira

<img src="arte/itens/madeira.png" width="64" alt="Tora de madeira">

- Empilha até 20.
- **Onde achar:** Cai da árvore derrubada (3 a 8 por árvore): bate até ela cair e continua batendo no tronco.
- **Serve para criar:** Madeira refinada, Fogueira, Fogueira, Espinhos.

#### Pedra

<img src="arte/itens/pedra.png" width="64" alt="Pedra">

- Empilha até 20.
- **Onde achar:** Espalhada pelo chão, mais nas planícies e montanhas: botão direito para pegar.
- **Serve para criar:** Faca simples, Bancada de trabalho primitiva, Picareta de pedra, Pá de pedra, Muro de pedra, Fornalha de pedra, Faca de presa, Piso de pedra, Parede de pedra, Teto de pedra, Telhado de pedra, Machado de pedra, Lança, Bancada de pedra, Enxada de pedra.

#### Madeira refinada

<img src="arte/itens/madeira_refinada.png" width="64" alt="Madeira refinada">

- Empilha até 20.
- **Criação:** 1 Tora de madeira → 2 Madeira refinada.
- **Serve para criar:** Cabo de madeira, Bancada de trabalho primitiva, Piso de madeira, Parede de madeira, Teto de madeira, Telhado de madeira, Porta de madeira, Cerca de madeira, Porteira de madeira, Telhado de pedra, Bancada de pedra, Enxada de madeira.

#### Cabo de madeira

<img src="arte/itens/cabo.png" width="64" alt="Cabo de madeira">

- Empilha até 20.
- **Criação:** 1 Madeira refinada → 4 Cabo de madeira.
- **Serve para criar:** Faca simples, Tocha, Picareta de pedra, Pá de pedra, Teto de madeira, Fogueira, Cerca de madeira, Porteira de madeira, Machado de pedra, Lança, Flecha de madeira, Arco de madeira, Enxada de madeira, Enxada de pedra, Faca de ferro (cabo de madeira), Picareta de ferro (cabo de madeira), Pá de ferro (cabo de madeira), Machado de ferro (cabo de madeira), Lança de ferro (cabo de madeira), Enxada de ferro (cabo de madeira), Espada de ferro (cabo de madeira).

#### Muda de árvore

<img src="arte/itens/muda.png" width="64" alt="Muda de árvore">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Onde achar:** Às vezes, ao cortar uma árvore. Plante na terra: cresce com chuva ou perto de água; sem água, seca.

#### Resina vegetal

<img src="arte/itens/resina.png" width="64" alt="Resina vegetal">

- Empilha até 20.
- **Onde achar:** Quebrando os arbustos (2 a 4 por arbusto).
- **Serve para criar:** Faca simples, Tocha, Picareta de pedra, Pá de pedra, Telhado de madeira, Fogueira, Faca de presa, Porteira de madeira, Machado de pedra, Lança, Enxada de pedra, Faca de ferro (cabo de madeira), Faca de ferro (cabo de ferro), Picareta de ferro (cabo de madeira), Picareta de ferro (cabo de ferro), Pá de ferro (cabo de madeira), Pá de ferro (cabo de ferro), Machado de ferro (cabo de madeira), Machado de ferro (cabo de ferro), Lança de ferro (cabo de madeira), Lança de ferro (cabo de ferro), Enxada de ferro (cabo de madeira), Enxada de ferro (cabo de ferro).

#### Faca simples

<img src="arte/itens/faca.png" width="64" alt="Faca simples">

- Empilha até 1.
- **Arma:** dano 8, um golpe a cada 0,8 s, alcance 1,9 m, fura para a frente.
- **Durabilidade:** 88 golpes.
- **Criação:** 1 Cabo de madeira + 1 Pedra + 1 Resina vegetal → 1 Faca simples.

#### Machado de pedra

<img src="arte/itens/machado_de_pedra.png" width="64" alt="Machado de pedra">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 20, um golpe a cada 1,5 s, alcance 2,9 m, corta em diagonal, +30% em árvores e madeira.
- **Durabilidade:** 88 golpes.
- **Criação:** 2 Cabo de madeira + 4 Pedra + 4 Resina vegetal → 1 Machado de pedra (só na bancada).

#### Lança

<img src="arte/itens/lanca.png" width="64" alt="Lança">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 15, um golpe a cada 1,2 s, alcance 3,9 m, fura para a frente.
- **Durabilidade:** 88 golpes.
- **Criação:** 4 Cabo de madeira + 1 Pedra + 2 Resina vegetal → 1 Lança (só na bancada).

#### Presa de javali

<img src="arte/itens/presa.png" width="64" alt="Presa de javali">

- Empilha até 20.
- **Onde achar:** Cai do javali macho quando ele morre (1 a 2).
- **Serve para criar:** Faca de presa.

#### Terra

<img src="arte/itens/terra.png" width="64" alt="Terra">

- Empilha até 40.
- **Onde achar:** Cavando o chão (pá, ou devagar com a mão).

#### Areia

<img src="arte/itens/areia.png" width="64" alt="Areia">

- Empilha até 40.
- **Onde achar:** Cavando o chão das praias e desertos.

#### Argila

<img src="arte/itens/argila.png" width="64" alt="Argila">

- Empilha até 40.
- **Onde achar:** Em bolsões na terra, logo abaixo do chão.
- **Serve para criar:** Fornalha de pedra, Piso de pedra, Teto de pedra, Telhado de pedra, Bancada de pedra.

#### Carvão

<img src="arte/itens/carvao.png" width="64" alt="Carvão">

- Empilha até 40.
- **Onde achar:** Veios escuros dentro da pedra: quebre com a picareta (fundo no chão e nas cavernas).
- **Serve para criar:** Tocha, Fogueira.

#### Pá de pedra

<img src="arte/itens/pa.png" width="64" alt="Pá de pedra">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 6, um golpe a cada 0,7 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 88 golpes.
- **Criação:** 3 Cabo de madeira + 2 Resina vegetal + 2 Pedra → 1 Pá de pedra (só na bancada).

#### Picareta de pedra

<img src="arte/itens/picareta.png" width="64" alt="Picareta de pedra">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 12, um golpe a cada 0,9 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 88 golpes.
- **Criação:** 2 Cabo de madeira + 2 Resina vegetal + 4 Pedra → 1 Picareta de pedra (só na bancada).

#### Tocha

<img src="arte/itens/tocha.png" width="64" alt="Tocha">

- Empilha até 20; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 1 Carvão + 1 Cabo de madeira + 1 Resina vegetal → 2 Tocha.

#### Piso de madeira

<img src="arte/itens/piso_madeira.png" width="64" alt="Piso de madeira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 2 Madeira refinada → 1 Piso de madeira (só na bancada).

#### Cerca de madeira

<img src="arte/itens/cerca_madeira.png" width="64" alt="Cerca de madeira">

- Empilha até 20; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 1 Madeira refinada + 2 Cabo de madeira → 3 Cerca de madeira (só na bancada).

#### Porteira de madeira

<img src="arte/itens/porteira_madeira.png" width="64" alt="Porteira de madeira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 2 Madeira refinada + 1 Cabo de madeira + 1 Resina vegetal → 1 Porteira de madeira (só na bancada).

#### Piso de pedra

<img src="arte/itens/piso_pedra.png" width="64" alt="Piso de pedra">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 4 Pedra + 1 Argila → 1 Piso de pedra (só na bancada).

#### Parede de madeira

<img src="arte/itens/parede_madeira.png" width="64" alt="Parede de madeira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 3 Madeira refinada → 1 Parede de madeira (só na bancada).

#### Parede de pedra

<img src="arte/itens/parede_pedra.png" width="64" alt="Parede de pedra">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 4 Pedra → 1 Parede de pedra (só na bancada).

#### Teto de madeira

<img src="arte/itens/teto_madeira.png" width="64" alt="Teto de madeira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 2 Madeira refinada + 1 Cabo de madeira → 1 Teto de madeira (só na bancada).

#### Teto de pedra

<img src="arte/itens/teto_pedra.png" width="64" alt="Teto de pedra">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 3 Pedra + 1 Argila → 1 Teto de pedra (só na bancada).

#### Telhado de madeira

<img src="arte/itens/telhado_madeira.png" width="64" alt="Telhado de madeira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 2 Madeira refinada + 1 Resina vegetal → 1 Telhado de madeira (só na bancada).

#### Telhado de pedra

<img src="arte/itens/telhado_pedra.png" width="64" alt="Telhado de pedra">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 3 Pedra + 1 Argila + 1 Madeira refinada → 1 Telhado de pedra (só na bancada).

#### Carne bovina assada

<img src="arte/itens/carne_bovina_assada.png" width="64" alt="Carne bovina assada">

- Empilha até 20; comer cura 24,5 de vida.
- **Onde achar:** Assando carne bovina na fogueira ou na fornalha.

#### Frango assado

<img src="arte/itens/carne_frango_assada.png" width="64" alt="Frango assado">

- Empilha até 20; comer cura 14 de vida.
- **Onde achar:** Assando carne de frango na fogueira ou na fornalha.

#### Linguiça assada

<img src="arte/itens/linguica_assada.png" width="64" alt="Linguiça assada">

- Empilha até 20; comer cura 17,5 de vida.
- **Onde achar:** Assando linguiça na fogueira ou na fornalha.

#### Ovo cozido

<img src="arte/itens/ovo_cozido.png" width="64" alt="Ovo cozido">

- Empilha até 16; comer cura 7 de vida.
- **Onde achar:** Pondo um ovo na fogueira ou na fornalha.

#### Teia

<img src="arte/itens/teia.png" width="64" alt="Teia">

- Empilha até 40.
- **Onde achar:** Cai da aranha gigante quando ela morre (0 a 4).
- **Serve para criar:** Linha.

#### Espada enferrujada

<img src="arte/itens/espada.png" width="64" alt="Espada enferrujada">

- Empilha até 1.
- **Arma:** dano 14, um golpe a cada 1 s, alcance 2,6 m, corta em diagonal.
- **Durabilidade:** 120 golpes.
- **Onde achar:** Às vezes cai do esqueleto que nasce com ela.

#### Faca de presa

<img src="arte/itens/faca_presa.png" width="64" alt="Faca de presa">

- Empilha até 1.
- **Arma:** dano 16, um golpe a cada 0,8 s, alcance 1,9 m, fura para a frente.
- **Durabilidade:** 88 golpes.
- **Criação:** 2 Presa de javali + 4 Resina vegetal + 2 Pedra → 1 Faca de presa (só na bancada).

#### Fogueira

<img src="arte/itens/fogueira.png" width="64" alt="Fogueira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 1 Tora de madeira + 1 Cabo de madeira + 1 Resina vegetal → 1 Fogueira.
- **Criação:** 1 Tora de madeira + 1 Carvão → 1 Fogueira.

#### Fornalha de pedra

<img src="arte/itens/fornalha.png" width="64" alt="Fornalha de pedra">

- Empilha até 1; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 8 Pedra + 2 Argila → 1 Fornalha de pedra (só na bancada).

#### Muro de pedra

<img src="arte/itens/muro_pedra.png" width="64" alt="Muro de pedra">

- Empilha até 20; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 2 Pedra → 1 Muro de pedra (só na bancada).

#### Porta de madeira

<img src="arte/itens/porta_madeira.png" width="64" alt="Porta de madeira">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 6 Madeira refinada → 1 Porta de madeira (só na bancada).

#### Espinhos

<img src="arte/itens/espinhos.png" width="64" alt="Espinhos">

- Empilha até 10; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 6 Tora de madeira → 1 Espinhos (só na bancada).

#### Bancada de trabalho primitiva

<img src="arte/itens/bancada.png" width="64" alt="Bancada de trabalho primitiva">

- Empilha até 1; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 4 Madeira refinada + 3 Pedra → 1 Bancada de trabalho primitiva.

#### Linha

<img src="arte/itens/linha.png" width="64" alt="Linha">

- Empilha até 40.
- **Onde achar:** Fiando teia de aranha (2 teias = 1 linha).
- **Criação:** 2 Teia → 1 Linha.
- **Serve para criar:** Arco de madeira.

#### Arco de madeira

<img src="arte/itens/arco.png" width="64" alt="Arco de madeira">

- Empilha até 1; usa as duas mãos.
- **Arco:** dano 6, mais o da flecha, vezes a puxada (segure o botão e solte; entre 70 e 80% da barra o dano vai a 1,5x).
- **Durabilidade:** 56 golpes.
- **Criação:** 2 Cabo de madeira + 4 Linha → 1 Arco de madeira (só na bancada).

#### Flecha de madeira

<img src="arte/itens/flecha.png" width="64" alt="Flecha de madeira">

- Empilha até 40.
- **Flecha:** dano 2; atirada com o arco.
- **Criação:** 1 Cabo de madeira → 3 Flecha de madeira.

#### Couro

<img src="arte/itens/couro.png" width="64" alt="Couro">

- Empilha até 40.
- **Onde achar:** Cai das vacas e dos bois quando morrem (2 a 6); às vezes do esqueleto de armadura.
- **Serve para criar:** Capuz de couro, Colete de couro, Calças de couro, Sapatos de couro.

#### Minério de ferro

<img src="arte/itens/minerio_ferro.png" width="64" alt="Minério de ferro">

- Empilha até 40.
- **Onde achar:** Veios de pedra com manchas de ferrugem, no fundo do chão e nas cavernas: quebre com a picareta.

#### Enxofre

<img src="arte/itens/enxofre.png" width="64" alt="Enxofre">

- Empilha até 40.
- **Onde achar:** Veios amarelos de 2 a 18 blocos nas montanhas e em volta da lava: quebre com a picareta.
- **Serve para criar:** Pólvora.

#### Sílex

<img src="arte/itens/silex.png" width="64" alt="Sílex">

- Empilha até 40.
- **Onde achar:** Veios pequenos (2 a 6 blocos) no fundo dos rios e na areia dos desertos: quebre com a picareta.
- **Serve para criar:** Isqueiro.

#### Pólvora

<img src="arte/itens/polvora.png" width="64" alt="Pólvora">

- Empilha até 40; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 1 Enxofre → 2 Pólvora.

#### Isqueiro

<img src="arte/itens/isqueiro.png" width="64" alt="Isqueiro">

- Empilha até 1.
- **Durabilidade:** 32 golpes.
- **Criação:** 1 Sílex + 1 Lingote de ferro → 1 Isqueiro.

#### Maçã

<img src="arte/itens/maca.png" width="64" alt="Maçã">

- Empilha até 40; comer cura 6 de vida.
- **Onde achar:** Cai das macieiras adultas.

#### Laranja

<img src="arte/itens/laranja.png" width="64" alt="Laranja">

- Empilha até 40; comer cura 7 de vida.
- **Onde achar:** Cai das laranjeiras adultas.

#### Lingote de ferro

<img src="arte/itens/lingote_ferro.png" width="64" alt="Lingote de ferro">

- Empilha até 40.
- **Onde achar:** Derretendo minério de ferro na fornalha (a fogueira não esquenta o bastante).
- **Serve para criar:** Isqueiro, Cabo de ferro, Chapa de ferro.

#### Cabo de ferro

<img src="arte/itens/cabo_ferro.png" width="64" alt="Cabo de ferro">

- Empilha até 20.
- **Criação:** 6 Lingote de ferro → 1 Cabo de ferro (só na bancada de pedra).
- **Serve para criar:** Faca de ferro (cabo de ferro), Picareta de ferro (cabo de ferro), Pá de ferro (cabo de ferro), Machado de ferro (cabo de ferro), Lança de ferro (cabo de ferro), Enxada de ferro (cabo de ferro), Espada de ferro (cabo de ferro).

#### Chapa de ferro

<img src="arte/itens/chapa_ferro.png" width="64" alt="Chapa de ferro">

- Empilha até 20.
- **Criação:** 14 Lingote de ferro → 1 Chapa de ferro (só na bancada de pedra).
- **Serve para criar:** Faca de ferro (cabo de madeira), Faca de ferro (cabo de ferro), Picareta de ferro (cabo de madeira), Picareta de ferro (cabo de ferro), Pá de ferro (cabo de madeira), Pá de ferro (cabo de ferro), Machado de ferro (cabo de madeira), Machado de ferro (cabo de ferro), Lança de ferro (cabo de madeira), Lança de ferro (cabo de ferro), Enxada de ferro (cabo de madeira), Enxada de ferro (cabo de ferro), Espada de ferro (cabo de madeira), Espada de ferro (cabo de ferro).

#### Bancada de pedra

<img src="arte/itens/bancada_pedra.png" width="64" alt="Bancada de pedra">

- Empilha até 1; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Criação:** 12 Pedra + 4 Madeira refinada + 2 Argila → 1 Bancada de pedra (só na bancada).

#### Capuz de couro

<img src="arte/itens/capuz_couro.png" width="64" alt="Capuz de couro">

- Empilha até 1.
- **Armadura:** +5 de vida, 2% de resistência.
- **Criação:** 6 Couro → 1 Capuz de couro (só na bancada).

#### Colete de couro

<img src="arte/itens/colete_couro.png" width="64" alt="Colete de couro">

- Empilha até 1.
- **Armadura:** +15 de vida, 4% de resistência.
- **Criação:** 16 Couro → 1 Colete de couro (só na bancada).

#### Calças de couro

<img src="arte/itens/calcas_couro.png" width="64" alt="Calças de couro">

- Empilha até 1.
- **Armadura:** +10 de vida, 3% de resistência.
- **Criação:** 10 Couro → 1 Calças de couro (só na bancada).

#### Sapatos de couro

<img src="arte/itens/sapatos_couro.png" width="64" alt="Sapatos de couro">

- Empilha até 1.
- **Armadura:** +2 de vida, 3% de resistência.
- **Criação:** 4 Couro → 1 Sapatos de couro (só na bancada).

#### Faca de ferro (cabo de madeira)

<img src="arte/itens/faca_ferro.png" width="64" alt="Faca de ferro (cabo de madeira)">

- Empilha até 1.
- **Arma:** dano 12, um golpe a cada 0,75 s, alcance 1,9 m, fura para a frente.
- **Durabilidade:** 184 golpes.
- **Criação:** 1 Cabo de madeira + 1 Chapa de ferro + 1 Resina vegetal → 1 Faca de ferro (cabo de madeira) (só na bancada de pedra).

#### Faca de ferro (cabo de ferro)

<img src="arte/itens/faca_ferro.png" width="64" alt="Faca de ferro (cabo de ferro)">

- Empilha até 1.
- **Arma:** dano 12, um golpe a cada 0,75 s, alcance 1,9 m, fura para a frente.
- **Durabilidade:** 312 golpes.
- **Criação:** 1 Cabo de ferro + 1 Chapa de ferro + 1 Resina vegetal → 1 Faca de ferro (cabo de ferro) (só na bancada de pedra).

#### Machado de ferro (cabo de madeira)

<img src="arte/itens/machado_ferro.png" width="64" alt="Machado de ferro (cabo de madeira)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 30, um golpe a cada 1,4 s, alcance 2,9 m, corta em diagonal, +50% em árvores e madeira.
- **Durabilidade:** 184 golpes.
- **Criação:** 2 Cabo de madeira + 4 Chapa de ferro + 4 Resina vegetal → 1 Machado de ferro (cabo de madeira) (só na bancada de pedra).

#### Machado de ferro (cabo de ferro)

<img src="arte/itens/machado_ferro.png" width="64" alt="Machado de ferro (cabo de ferro)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 30, um golpe a cada 1,4 s, alcance 2,9 m, corta em diagonal, +50% em árvores e madeira.
- **Durabilidade:** 312 golpes.
- **Criação:** 2 Cabo de ferro + 4 Chapa de ferro + 4 Resina vegetal → 1 Machado de ferro (cabo de ferro) (só na bancada de pedra).

#### Lança de ferro (cabo de madeira)

<img src="arte/itens/lanca_ferro.png" width="64" alt="Lança de ferro (cabo de madeira)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 22, um golpe a cada 1,1 s, alcance 3,9 m, fura para a frente.
- **Durabilidade:** 184 golpes.
- **Criação:** 4 Cabo de madeira + 1 Chapa de ferro + 2 Resina vegetal → 1 Lança de ferro (cabo de madeira) (só na bancada de pedra).

#### Lança de ferro (cabo de ferro)

<img src="arte/itens/lanca_ferro.png" width="64" alt="Lança de ferro (cabo de ferro)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 22, um golpe a cada 1,1 s, alcance 3,9 m, fura para a frente.
- **Durabilidade:** 312 golpes.
- **Criação:** 4 Cabo de ferro + 1 Chapa de ferro + 2 Resina vegetal → 1 Lança de ferro (cabo de ferro) (só na bancada de pedra).

#### Pá de ferro (cabo de madeira)

<img src="arte/itens/pa_ferro.png" width="64" alt="Pá de ferro (cabo de madeira)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 9, um golpe a cada 0,55 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 184 golpes.
- **Criação:** 3 Cabo de madeira + 2 Resina vegetal + 2 Chapa de ferro → 1 Pá de ferro (cabo de madeira) (só na bancada de pedra).

#### Pá de ferro (cabo de ferro)

<img src="arte/itens/pa_ferro.png" width="64" alt="Pá de ferro (cabo de ferro)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 9, um golpe a cada 0,55 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 312 golpes.
- **Criação:** 3 Cabo de ferro + 2 Resina vegetal + 2 Chapa de ferro → 1 Pá de ferro (cabo de ferro) (só na bancada de pedra).

#### Picareta de ferro (cabo de madeira)

<img src="arte/itens/picareta_ferro.png" width="64" alt="Picareta de ferro (cabo de madeira)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 17, um golpe a cada 0,75 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 184 golpes.
- **Criação:** 2 Cabo de madeira + 2 Resina vegetal + 4 Chapa de ferro → 1 Picareta de ferro (cabo de madeira) (só na bancada de pedra).

#### Picareta de ferro (cabo de ferro)

<img src="arte/itens/picareta_ferro.png" width="64" alt="Picareta de ferro (cabo de ferro)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 17, um golpe a cada 0,75 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 312 golpes.
- **Criação:** 2 Cabo de ferro + 2 Resina vegetal + 4 Chapa de ferro → 1 Picareta de ferro (cabo de ferro) (só na bancada de pedra).

#### Espada de ferro (cabo de madeira)

<img src="arte/itens/espada_ferro.png" width="64" alt="Espada de ferro (cabo de madeira)">

- Empilha até 1.
- **Arma:** dano 22, um golpe a cada 0,9 s, alcance 2,7 m, corta em diagonal.
- **Durabilidade:** 184 golpes.
- **Criação:** 1 Cabo de madeira + 3 Chapa de ferro → 1 Espada de ferro (cabo de madeira) (só na bancada de pedra).

#### Espada de ferro (cabo de ferro)

<img src="arte/itens/espada_ferro.png" width="64" alt="Espada de ferro (cabo de ferro)">

- Empilha até 1.
- **Arma:** dano 22, um golpe a cada 0,9 s, alcance 2,7 m, corta em diagonal.
- **Durabilidade:** 312 golpes.
- **Criação:** 1 Cabo de ferro + 3 Chapa de ferro → 1 Espada de ferro (cabo de ferro) (só na bancada de pedra).

#### Enxada de madeira

<img src="arte/itens/enxada_madeira.png" width="64" alt="Enxada de madeira">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 4, um golpe a cada 0,6 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 56 golpes.
- **Criação:** 2 Cabo de madeira + 2 Madeira refinada → 1 Enxada de madeira.

#### Enxada de pedra

<img src="arte/itens/enxada_pedra.png" width="64" alt="Enxada de pedra">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 6, um golpe a cada 0,55 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 88 golpes.
- **Criação:** 2 Cabo de madeira + 2 Pedra + 1 Resina vegetal → 1 Enxada de pedra (só na bancada).

#### Enxada de ferro (cabo de madeira)

<img src="arte/itens/enxada_ferro.png" width="64" alt="Enxada de ferro (cabo de madeira)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 8, um golpe a cada 0,5 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 184 golpes.
- **Criação:** 2 Cabo de madeira + 2 Chapa de ferro + 1 Resina vegetal → 1 Enxada de ferro (cabo de madeira) (só na bancada de pedra).

#### Enxada de ferro (cabo de ferro)

<img src="arte/itens/enxada_ferro.png" width="64" alt="Enxada de ferro (cabo de ferro)">

- Empilha até 1; usa as duas mãos.
- **Arma:** dano 8, um golpe a cada 0,5 s, alcance 3,2 m, corta em diagonal.
- **Durabilidade:** 312 golpes.
- **Criação:** 2 Cabo de ferro + 2 Chapa de ferro + 1 Resina vegetal → 1 Enxada de ferro (cabo de ferro) (só na bancada de pedra).

#### Semente de milho

<img src="arte/itens/semente_milho.png" width="64" alt="Semente de milho">

- Empilha até 40; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Onde achar:** Às vezes cai das graminhas cortadas; a colheita devolve 2.

#### Semente de trigo

<img src="arte/itens/semente_trigo.png" width="64" alt="Semente de trigo">

- Empilha até 40; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Onde achar:** Às vezes cai das graminhas cortadas; a colheita devolve 2.

#### Semente de abóbora

<img src="arte/itens/semente_abobora.png" width="64" alt="Semente de abóbora">

- Empilha até 40; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Onde achar:** Às vezes cai das graminhas cortadas; a colheita devolve 2.

#### Semente de melancia

<img src="arte/itens/semente_melancia.png" width="64" alt="Semente de melancia">

- Empilha até 40; segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços).
- **Onde achar:** Às vezes cai das graminhas cortadas; a colheita devolve 2.

#### Milho

<img src="arte/itens/milho.png" width="64" alt="Milho">

- Empilha até 40; comer cura 5 de vida.
- **Onde achar:** Colhendo o milho maduro (1 a 2).

#### Milho assado

<img src="arte/itens/milho_assado.png" width="64" alt="Milho assado">

- Empilha até 40; comer cura 12 de vida.
- **Onde achar:** Assando milho na fogueira ou na fornalha.

#### Trigo

<img src="arte/itens/trigo.png" width="64" alt="Trigo">

- Empilha até 40.
- **Onde achar:** Colhendo o trigo maduro.
- **Serve para criar:** Pão cru.

#### Pão cru

<img src="arte/itens/pao_cru.png" width="64" alt="Pão cru">

- Empilha até 40.
- **Criação:** 20 Trigo → 1 Pão cru.

#### Pão

<img src="arte/itens/pao.png" width="64" alt="Pão">

- Empilha até 40; comer cura 35 de vida.
- **Onde achar:** Assando pão cru na fogueira ou na fornalha.

#### Abóbora

<img src="arte/itens/abobora.png" width="64" alt="Abóbora">

- Empilha até 40; comer cura 6 de vida.
- **Onde achar:** A rama madura de abóbora solta abóboras do lado.

#### Abóbora assada

<img src="arte/itens/abobora_assada.png" width="64" alt="Abóbora assada">

- Empilha até 40; comer cura 16 de vida.
- **Onde achar:** Assando abóbora na fogueira ou na fornalha.

#### Melancia

<img src="arte/itens/melancia.png" width="64" alt="Melancia">

- Empilha até 40; comer cura 10 de vida.
- **Onde achar:** A rama madura de melancia solta melancias do lado.


<!-- fim do catalogo -->

## Como publicar uma versão

1. Subir o número em `project.godot` (`config/version`).
2. Rodar `ferramentas/publicar.sh /caminho/do/godot`. Ele refaz o catálogo de
   bichos e itens (aqui na página e em `docs/CATALOGO.md`), exporta o jogo e
   atualiza `publicado/NewBegins.pck` e `publicado/versao.txt`.
3. Fazer commit e push. O botão Atualizar de quem já tem o jogo passa a
   encontrar a versão nova.

## Como o jogo é montado

- `cenas/menu.tscn` é a primeira tela; `cenas/jogo.tscn` desenha o mundo 3D numa tela de metade da resolução e amplia sem borrar, com a interface por cima em resolução cheia.
- `scripts/planeta/`: o planeta (gerador, pedaços com o chão facetado, plantas, árvore caída, minimapa). Explicação em `docs/planeta.md`.
- `scripts/fauna/`: os bichos (`corpo_do_ser.gd` monta o modelo 3D em partes e `poses.gd` anima por código). Explicação em `docs/fauna.md`.
- `scripts/itens/`: itens, receitas e inventário.
- `scripts/mundo/`: céu e períodos do dia, jogador, mãos 3D, golpes, construções e obstáculos.
- `scripts/interface/`: HUD, inventário e o estilo desenhado da interface (`estilo.gd`).
- `modelos/`: os modelos 3D (.glb); `ferramentas/lowpoly/`: os scripts do Blender que os fazem.
- `docs/decisoes.md`: tudo o que foi decidido, em ordem.
