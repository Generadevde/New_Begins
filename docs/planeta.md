# O planeta

Como o mundo é gerado e mostrado. Vale para a versão 1 do gerador.

## Forma

- Esfera de verdade, com raio de 5.000 m (`GeradorDoPlaneta.raio`). A volta
  inteira tem cerca de 31 km.
- A superfície é um cubo inflado: seis faces, cada uma dividida em quatro, e
  cada quarto em quatro de novo, até o nível 7. No nível 7 um pedaço tem cerca
  de 61 m de lado.
- A gravidade aponta para o centro. "Para cima" é a direção que sai do centro.

## Dados: `scripts/planeta/gerador.gd`

Só faz contas, não cria nó nenhum. Recebe uma direção (do centro para fora) e
responde:

| Função | O que devolve |
| --- | --- |
| `altitude` | Metros acima do mar (negativo = fundo do mar) |
| `temperatura` | 0 a 1: cai com a latitude e com a altitude |
| `umidade` | 0 a 1 |
| `bioma` | O bioma, a partir das três coisas acima |

São três ruídos tridimensionais, todos saídos da mesma semente: relevo
(continentes, colinas, serras e detalhe fino), temperatura e umidade. Como a
amostra é 3D, não existe emenda nos polos nem entre as faces.

Regra dos biomas, na ordem em que é testada:

1. Abaixo do mar: oceano.
2. Temperatura abaixo de 0,2: neve.
3. Acima de 190 m: montanha.
4. Até 2,5 m acima do mar: praia.
5. Quente e seco: deserto. Quente e meio seco: savana.
6. Frio: pinheiral.
7. Úmido: floresta. O resto: campo.

Mudou a conta do gerador? Suba `GeradorDoPlaneta.VERSAO`. Mundos salvos com
outra versão avisam que o terreno pode ter mudado.

## Geometria: `scripts/planeta/pedaco.gd`

- `calcular` roda fora da linha principal do jogo e devolve pontos, normais,
  materiais e plantas do pedaço.
- `aplicar` roda na linha principal e só transforma isso em malha.
- Cada pedaço tem uma "saia" (aba para baixo em toda a borda). Quando o
  vizinho está em outro nível de detalhe, a saia tapa a fresta.
- As normais usam uma volta a mais de pontos, então a luz é igual dos dois
  lados da emenda entre pedaços do mesmo nível.
- O chão escolhe o material por vértice (grama, chão de floresta, areia, neve,
  rocha, grama seca, terra). Ladeira íngreme vira rocha. No shader, ganha o
  material de maior peso em cada pixel, com fronteira serrilhada: sem borrão.

## Gerência: `scripts/planeta/planeta.gd`

- Um pedaço se divide em quatro quando o jogador chega a menos de 1,6 vez o
  lado dele. Só troca pelos filhos quando os quatro já têm malha, então nunca
  aparece buraco.
- As malhas são encomendadas em fila, as mais próximas do jogador primeiro, com
  até 4 contas ao mesmo tempo e até 3 malhas entrando por quadro.
- Pedaço fora de uso fica 12 s guardado antes de sair da memória; se a memória
  enche, sai em 2 s.
- Colisão detalhada só nos pedaços do nível 7 a menos de 90 m do jogador.
- O jogador não depende dessa colisão: o chão dele vem direto do gerador, por
  isso ele nunca cai por um pedaço que ainda não carregou.

## Subsolo: `scripts/planeta/subsolo.gd`

Perto do jogador (até 78 m; sai a 110 m) o chão vira **blocos de 1 m**, para
cavar bloco a bloco, pôr blocos e existir caverna.

- **Grade enrolada no planeta**: cada face do cubo-esfera (as mesmas faces
  dos Pedacos) tem 7.808 colunas por lado (128 pedaços finos x 61, blocos de
  1,006 m no nível do mar), e cada coluna tem camadas de 1 m a partir do raio
  do planeta. Um bloco é
  `Vector4i(face, i, j, camada)`. Em qualquer lugar a parede fica em pé e o
  chão, reto. Nas 12 quinas do cubo os blocos de duas faces se encontram meio
  tortos.
- Maciço ou ar: abaixo da altitude do relevo é maciço (o topo fica em degraus
  de um bloco, `topo_em_blocos`); as cavernas (túneis e salões de ruído 3D, de 4
  a 36 m de fundo, com bocas na superfície) furam; o que o jogador mexeu manda
  (`_edicoes`: 0 ar, 2 + material posto).
- Materiais: grama do bioma em cima (com franja verde nos lados); até 3,5 m
  terra, areia (praia e deserto) ou argila; mais fundo pedra, com veios de
  carvão.
- O trabalho é feito em pedaços de 16 x 16 x 16 m de uma grade cartesiana do
  mundo; cada bloco pertence ao pedaço onde cai o meio dele. Primeiro o chão
  raso (até 6 m de fundo) de toda a área; depois o fundo (cavernas), só a até
  40 m do jogador. A conta roda em 4 linhas de execução; trechos de pedra
  longe de qualquer caverna são pulados.
- A malha tem só as faces que dão para o ar. Cada vértice leva: cor, cantinho
  escuro (oclusão), quanto do céu ele vê (caverna = 0) e a luz das tochas. A
  borda do bloco escurece só nas quinas (no chão plano os blocos emendam).
  Shader: `shaders/blocos.gdshader`.
- Os cantos são calculados em precisão dupla e a malha fica perto da origem do
  seu pedaço de trabalho: a 5 km do centro, em precisão simples, as faces
  vizinhas ficariam com degraus de meio milímetro e o corpo enroscaria.
- A física é a Jolt (`physics/3d/physics_engine`): com a física padrão do
  Godot o corpo enroscava no chão de blocos longe da origem. Andando contra
  um degrau de um bloco, o corpo pula sozinho (`scripts/mundo/degrau.gd`).
- Pôr ou tirar um bloco refaz na hora (na linha principal) os pedaços de
  trabalho que encostam nele; os outros, que só mudam a luz do céu, vão para a
  fila. Cada encomenda tem uma versão, e conta velha que chega depois é jogada
  fora.
- **Luz das tochas como no Minecraft**: cada tocha fincada espalha a luz pelo
  ar numa grade de 1 m (não atravessa chão, dobra esquinas, até 22 m) e ela
  fica gravada nos vértices; a luz do motor da tocha é pequena e só pega nas
  coisas, não no chão. Dá para ter muitas sem pesar. A tocha na mão continua
  sendo luz do motor.
- O que foi cavado e posto vai no salvamento (`"cavado"`).

## Vegetação: `scripts/planeta/flora.gd`

Tabela de plantas por bioma. Cada pedaço do nível 7 sorteia 110 pontos; o
sorteio depende só da semente e do endereço do pedaço, então o mesmo lugar tem
sempre as mesmas plantas. Hoje têm vegetação: campo, floresta, pinheiral,
savana e neve.

## Salvamento: `scripts/salvamento.gd`

`user://mundo.json` guarda semente, versão do gerador, raio, posição, rumo,
hora e as modificações do jogador (por enquanto nenhuma). O terreno nunca é
salvo: ele sai inteiro da semente.

## O que foi medido

Testes feitos sem placa de vídeo, na máquina de desenvolvimento do Claude:

- Mundo pronto para jogar em cerca de 2 s.
- Cerca de 1,3 ms de conta por pedaço.
- Uma volta completa andando em linha reta: 360°, voltando a 16 m do ponto de
  partida, cruzando quatro faces e os dois polos, sem os pés atravessarem o chão.
- Parado: cerca de 270 pedaços na memória e 60 MB.

O desempenho em computador de verdade, com placa de vídeo, ainda não foi medido.
