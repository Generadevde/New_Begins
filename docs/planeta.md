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

Perto do jogador (até 78 m; sai a 110 m) o chão vira voxel para dar para
cavar e para existir caverna. É uma grade cartesiana global de 1 m, em blocos
de 16³, com a superfície tirada por *surface nets*.

- Densidade = (raio + altitude) − distância ao centro, menos as cavernas,
  menos o que foi cavado. As cavernas são túneis (dois ruídos cruzados) e
  salões, a partir de 4 m de fundo até 36 m; nas entradas o túnel sobe até
  a superfície.
- Materiais pela profundidade: grama/chão do bioma em cima; até 3,5 m terra,
  areia (praia e deserto) ou argila; mais fundo pedra, com veios de carvão.
- A altitude de cada "coluna" (direção quantizada) vai num cache, para os
  blocos vizinhos baterem e não abrir fresta.
- Os triângulos são agrupados pelo pedaço fino do chão em placas (com 1,5 m
  de sobra nos vizinhos). Quando todos os blocos de um pedaço ficam prontos,
  o grupo aparece e o chão em placas daquele pedaço some. Os triângulos com
  mais de 3 m de fundo (caverna) ficam num grupo sempre visível.
- Blocos calculados em 4 linhas de execução; blocos todo ar ou todo maciço
  pulam o cálculo.
- O que foi cavado é guardado como edição por voxel e vai no salvamento
  (`"cavado"`).
- Debaixo da terra a Iluminacao mede quanto a câmera está coberta pelo chão e
  o céu apaga a luz e fecha uma neblina preta: caverna é escura de verdade, só
  a tocha ilumina.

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
