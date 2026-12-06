# Fauna e itens

Como os bichos, os monstros e os itens funcionam. Vale para a versão 0.3.1.

## Seres: `scripts/fauna/`

| Arquivo | O que faz |
| --- | --- |
| `ser.gd` | Base de todo ser: vida, andar rente ao chão do planeta, levar golpe, morrer. |
| `visual_do_ser.gd` | Desenha o ser: escolhe a vista pela posição da câmera e toca a animação. |
| `porco.gd` | Comportamento do porco. |
| `esqueleto.gd` | Comportamento do esqueleto. |
| `fauna.gd` | Faz nascer, tira quem ficou longe, empurra um ser do outro, larga itens. |

Os seres só existem perto do jogador (até 140 m). Longe dele não são simulados
nem salvos: nascem de novo quando o jogador volta.

### Vistas

Cada ser tem até cinco vistas: frente, três-quartos de frente, lado,
três-quartos de costas e costas. O desenho de lado e de três-quartos olha para
a direita e é espelhado quando a câmera está do outro lado. Vista sem
animação mostra o desenho parado e, andando, dá um pulinho.

### Porco

- Vida 25. Cada soco tira 5: morre com 5 socos.
- Passeia à toa: para um pouco, anda até um ponto perto, para de novo.
- Fome: vai de saciado a faminto em 8 minutos. Com fome acima de 55, procura o
  capim ou as flores mais perto (até 40 m) e come; cada planta tira 35 de fome
  e ele continua comendo até ficar abaixo de 15.
- Sem comida à vista, anda 15 a 25 m numa direção qualquer e procura de novo.
- Com a fome no máximo, perde 1 de vida a cada 4 segundos.
- Levando golpe: animação de dor, depois foge correndo para o lado contrário de
  quem bateu por 7 segundos e para.
- Morrendo: tomba, deixa de 2 a 5 linguiças e some.
- Nasce em campo, floresta e savana, em grupos de 1 a 3, até 7 por perto.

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
