# Fauna e itens

Como os bichos, os monstros e os itens funcionam. Vale para a versão 0.7.0.

## Seres: `scripts/fauna/`

| Arquivo | O que faz |
| --- | --- |
| `ser.gd` | Base de todo ser: vida, andar rente ao chão do planeta, levar golpe, morrer. |
| `visual_do_ser.gd` | Desenha o ser: escolhe a vista pela posição da câmera e toca a animação. |
| `porco.gd` | Javali fêmea (o "porco"), e a base do macho e do leitão: comer, fugir, namorar, gestação. |
| `javali_macho.gd` | Javali macho: revida, ataca com as presas e briga com outro macho. |
| `leitao.gd` | Leitão: anda perto da mãe e vira macho ou fêmea. |
| `coracoes.gd` | Os coraçõezinhos de pixel do namoro e do nascimento. |
| `esqueleto.gd` | Comportamento do esqueleto. |
| `fauna.gd` | Faz nascer, tira quem ficou longe, empurra um ser do outro, larga itens. |

Os seres só existem perto do jogador (até 140 m). Longe dele não são
simulados. Os mansos (javalis) ficam **guardados** onde estavam, com vida, fome,
gestação e idade, e voltam quando o jogador chega a 100 m; eles também vão no
salvamento. Os agressivos (esqueletos) somem e nascem de novo no escuro.

### Vistas

Cada ser tem até cinco vistas: frente, três-quartos de frente, lado,
três-quartos de costas e costas. O desenho de lado e de três-quartos olha para
a direita e é espelhado quando a câmera está do outro lado. Vista sem
animação mostra o desenho parado e, andando, dá um pulinho.

### Javalis (fêmea, macho e leitão)

- Nascem em campo, floresta e savana, onde tem luz, em bandos de **1 macho e 2
  a 3 fêmeas**, até 7 por perto.
- Todos: passeiam, sentem fome (de saciado a faminto em 8 minutos), procuram
  capim e flores até 40 m, comem; com a fome no máximo perdem 1 de vida a cada
  4 s; cheios, recuperam 0,1 de vida por segundo.
- **Fêmea** (vida 25, 1,1 / 5 m/s): apanhando, foge. Morre e deixa 2 a 5
  linguiças.
- **Macho** (vida 40, anda a 1,3 m/s, corre a 5 m/s para atacar, dano 7): não
  foge; corre atrás de quem bateu e ataca com as presas, até 30 m ou 25 s sem
  acertar. **Territorial**: dois machos adultos a menos de 12 m brigam até um
  morrer. Morre e deixa 1 a 4 linguiças e 1 a 2 presas.
- **Namoro**: a fêmea adulta, com a vida cheia e pouca fome (abaixo de 30),
  procura um macho também assim a até 20 m. Os dois vão um até o outro, ficam
  juntos 3,5 s soltando corações e ela fica prenhe. O macho descansa meio dia
  antes de namorar de novo.
- **Leitão**: nasce 2 a 3 dias depois do namoro (com corações), anda perto da
  mãe (até 4 m), foge como ela (vida 10). Em 7 dias vira macho ou fêmea,
  metade de chance cada. Depois do parto a fêmea descansa 1 dia.
- Os tempos são em dias do jogo (15 minutos de verdade) e só correm com os
  bichos perto do jogador.
- Sem limite de população por reprodução (o limite de 7 é só do nascimento
  natural).

### Esqueleto

- Vida 30, golpe de 5.
- Nasce à noite (das 19h30 às 5h) em bandos de 2 a 4, a 25 a 40 m do jogador,
  de preferência fora da vista dele. Até 8 por perto.
- Persegue o jogador a menos de 20 m. Sem jogador por perto, caça porcos a
  menos de 20 m.
- Quando o sol nasce, desmorona. Não deixa nada.

### Plantas comidas

Uma planta comida some e volta a nascer em 10 minutos. As plantas comidas
entram no salvamento.

## Itens: `scripts/itens/`

| Arquivo | O que faz |
| --- | --- |
| `itens.gd` | Tabela dos itens: nome, ícone, quantos cabem num espaço, quanto curam. |
| `inventario.gd` | Os dez espaços da barra. |
| `item_no_chao.gd` | Item largado: cai, quica, vai para a barra quando o jogador encosta, some em 5 minutos. |

A linguiça cura 10 de vida (o jogador tem 100). Com ela no espaço escolhido, o
botão esquerdo come em vez de socar. Com a vida cheia, não gasta.

## Jogador

- Vida 100.
- Ao chegar a zero, desmaia. Tudo o que carregava cai no chão onde ele estava
  (e some em 5 minutos, como qualquer item largado).
- Acorda no ponto de partida do mundo com a vida cheia, as mãos vazias e 3
  segundos sem levar dano (as mãos piscam enquanto isso dura).
- Vida, itens da barra e itens largados no chão entram no salvamento.

## Como pôr um bicho novo

1. Pedir a arte ao ChatGPT: folhas de animação de lado (andar, correr, dano...)
   e as vistas paradas (frente, costas, três-quartos), uma por imagem.
2. Pôr em `arte_bruta/seres/<bicho>/` e acrescentar o bicho em
   `ferramentas/tratar_seres.py` (quantos quadros cada folha tem).
3. Criar `scripts/fauna/<bicho>.gd` herdando de `Ser`, com a tabela
   `APARENCIA` e o comportamento.
4. Dizer em `fauna.gd` onde e quando ele nasce.
