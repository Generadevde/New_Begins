# Fauna e itens

Como os bichos, os monstros e os itens funcionam. Vale para a versão 0.8.0.

## Seres: `scripts/fauna/`

| Arquivo | O que faz |
| --- | --- |
| `ser.gd` | Base de todo ser: vida, andar rente ao chão do planeta, levar golpe, morrer. |
| `visual_do_ser.gd` | Desenha o ser: escolhe a vista pela posição da câmera e toca a animação. |
| `porco.gd` | Javali fêmea (o "porco"), e a base do macho e do leitão: comer, fugir, namorar, gestação. |
| `javali_macho.gd` | Javali macho: revida, ataca com as presas e briga com outro macho. |
| `leitao.gd` | Leitão: anda perto da mãe e vira macho ou fêmea. |
| `coracoes.gd` | Os coraçõezinhos de pixel do namoro e do nascimento. |
| `vaca.gd`, `boi.gd`, `bezerro.gd` | Bovinos: herdam da fêmea, do macho e do filhote do javali. |
| `galinha.gd`, `galo.gd`, `pintinho.gd` | Galináceos: a galinha troca a gestação por ninho e ovos. |
| `ninho.gd` | O ninho de grama da galinha, com os ovos (fica no mundo e no salvamento). |
| `esqueleto.gd` | Comportamento do esqueleto. |
| `aranha.gd` | Aranha gigante: teia, mordida, casulo de dia. |
| `teia_voando.gd` | A teia que a aranha joga (prende 7 s quem pega). |
| `empurrao.gd` | Empurrão num bicho (a Investida fatal). |
| `fauna.gd` | Faz nascer, tira quem ficou longe, empurra um ser do outro, larga itens. |

### Processamento (0.12.0)

Não há limite fixo de bichos: o jogo mede o computador. A cada 2 s olha os
quadros por segundo e o tempo da física; folgado (57+ quadros, física abaixo de
6 ms) a **lotação** sobe 4, sem teto; pesado (menos de 50 quadros ou física
acima de 10 ms) ela cai 15% e os bichos mais longe vão embora (os mansos ficam
guardados). Num computador forte cabem centenas; num fraco, poucos.

Cada ser tem um **nível de detalhe** pela distância:

| Nível | Distância | Como roda |
| --- | --- | --- |
| Perto | até 45 m (encolhe até 18 m quando pesa) | Todo quadro, física de verdade, animação |
| Meio | até 90 m | Pensa 5 vezes por segundo; anda sem física, mas um raio vê cerca, parede e bloco no caminho e a altura vem da grade de blocos (sobe degrau, desce, cai) |
| Longe | até 140 m | Pensa uma vez a cada 0,6 s; a animação só anda nesses passos |

Os passos do meio e de longe dividem um orçamento de 2 ms por quadro; o que
não couber fica para o quadro seguinte. O agressivo que está na briga fica
"perto" mesmo um pouco além. Os bichos só se empurram entre os de perto, com
uma grade de 2 m (não compara todos com todos). O nascimento natural para
quando chega na lotação: 40% dela para mansos, o resto para agressivos.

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

### Bovinos e galináceos

Seguem a mesma lógica dos javalis (bandos de 1 macho e 2 a 3 fêmeas, namoro,
filhote que cresce em 7 dias e vira macho ou fêmea, macho que revida e briga
até a morte com outro do mesmo grupo). Cada grupo só namora e briga entre si.

- **Vaca / boi / bezerro**: o dobro da vida dos javalis (vaca 50, boi 80,
  bezerro 20). Deixam carne bovina (vaca 2 a 5, boi 1 a 4, bezerro 1).
- **Galinha / galo / pintinho**: 25% menos vida que os javalis (galinha
  18,75, galo 30, pintinho 7,5). Deixam carne de frango (galinha e galo 1 a
  2, pintinho 1).
- **Ovos**: depois do namoro com o galo a galinha faz um ninho de grama onde
  está e bota 1 ovo por dia nele. Com 12, senta e choca 2 dias sem sentir
  fome; nascem de 6 a 12 pintinhos (não mais que os ovos que sobraram). O
  jogador pega ovos do ninho com o botão direito. Se o ninho some, ela perde a
  ninhada.
- Os bandos que nascem sozinhos são de um grupo sorteado (javalis, bovinos ou
  galináceos), até 12 mansos por perto.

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


### Aranha gigante (0.13.0)

- Do tamanho de uma vaca. Nasce **sozinha** no escuro (30% das vezes que nascem
  agressivos, no lugar do bando de esqueletos): cavernas, noite, mata fechada.
- Vida 75, mordida 12, anda a 3,2 m/s, enxerga a 24 m. Caça o que estiver
  mais perto, o jogador ou um bicho manso.
- **Teia**: entre 4 e 16 m, se enxerga o alvo, joga a teia (recarga 25 s). Ela
  voa reta para onde o alvo estava, então dá para desviar. Quem é pego (o
  jogador ou outro bicho) fica **preso 7 s**: não anda nem pula, mas olha e
  bate. Na tela aparecem fios nos cantos e os segundos.
- **De dia** (na luz) se enrola num casulo de teia e fica parada; dá para
  bater nela. No escuro rasga o casulo e sai.
- Morre e deixa 0 a 4 teias.

### Agressivos caçam bichos (0.13.0)

Os agressivos (esqueleto e aranha) vão no que estiver mais perto, o jogador ou
um bicho manso. Os machos (javali, boi, galo) revidam em quem bateu, bicho ou
jogador; as fêmeas e os filhotes fogem.
