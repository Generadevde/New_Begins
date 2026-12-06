# New Begins

Mundo aberto 3D em primeira pessoa, com personagens, árvores e objetos em sprites pixel art.
Feito em Godot 4.7 com GDScript, por diversão, devagar e aos poucos.

## Quem faz o quê

- **Direção:** o dono do projeto decide e aprova tudo. Nada novo entra sem ele ser consultado.
- **Arte:** gerada no ChatGPT, seguindo `docs/direcao_de_arte.md`.
- **Base e código:** Claude.

## Pastas

| Pasta | O que guarda |
| --- | --- |
| `arte_bruta/` | Imagens do ChatGPT como chegam (fundo magenta). Não entram no jogo. |
| `arte/` | Sprites tratados, prontos para o jogo. Gerados pela ferramenta, não editar à mão. |
| `cenas/` | Cenas do Godot. |
| `scripts/` | Código GDScript. |
| `shaders/` | Efeitos visuais (sprite em pé no mundo, chão). |
| `ferramentas/` | Programas de apoio (tratamento da arte). |
| `atmosfera/` | Os quatro períodos do dia, editáveis no Inspector. |
| `publicado/` | Última versão do jogo, que o botão Atualizar baixa. |
| `docs/` | Imagem-guia, paleta, direção de arte e registro de decisões. |

## Como a arte entra no jogo

1. Pedir a imagem ao ChatGPT usando o texto de estilo de `docs/direcao_de_arte.md`.
2. Salvar o arquivo em `arte_bruta/<tipo>/nome_01.png`.
3. Rodar a ferramenta da pasta: `tratar_arte.py` para árvores, vegetação e chão; `tratar_seres.py` para bichos e itens; `tratar_hud.py`, `tratar_golpes.py`, `separar_menu.py` e `separar_ceu.py` para as outras (precisam de Python com Pillow e NumPy).
4. O sprite pronto aparece em `arte/<tipo>/nome_01.png`.

## Como jogar

Abrir a pasta do projeto no Godot 4.7 e apertar F5.

| Tecla | O que faz |
| --- | --- |
| W A S D ou setas | Andar |
| Shift | Correr (gasta fôlego, a barra azul) |
| Espaço | Pular |
| Botão esquerdo | Soco com a mão vazia; com comida na mão, come |
| 1 a 9 e 0, roda do mouse | Escolher o espaço de itens (o item vai para a mão) |
| Mouse | Olhar em volta |
| Esc | Voltar ao menu |

### Modo dev

Em **Novo Mundo**, antes de **Começar**, dá para ligar o **Modo dev**. Só com ele
ligado funcionam as ferramentas de depuração:

| Tecla | O que faz |
| --- | --- |
| F1 F2 F3 F4 | Pular para manhã, dia, entardecer e noite |
| [ e ] | Voltar e avançar meia hora |
| P | Parar ou soltar o relógio |
| T (segurar) | Acelerar o tempo |
| F9 | Painel com o controle deslizante da hora |
| F10 | Painel do planeta: semente, pedaços, desempenho e mapas |
| V | Pressa: andar 25 vezes mais rápido |
| B / N | Fazer nascer um porco / um bando de esqueletos à frente |

## Jogo pronto para Linux

Extrair o `NewBegins-linux.zip` numa pasta e rodar `NewBegins.x86_64`. Dali em
diante o botão **Atualizar** do menu baixa as versões novas sozinho. Também dá
para atualizar pelo terminal: `./NewBegins.x86_64 -- --atualizar`.

## Como publicar uma versão

1. Subir o número em `project.godot` (`config/version`).
2. Rodar `ferramentas/publicar.sh /caminho/do/godot`. Ele exporta o jogo e
   atualiza `publicado/NewBegins.pck` e `publicado/versao.txt`.
3. Fazer commit e push. O botão Atualizar de quem já tem o jogo passa a
   encontrar a versão nova.

## Como o jogo é montado

- `cenas/menu.tscn` é a primeira tela. O menu é montado pelo código em `scripts/interface/menu.gd`.
- `cenas/jogo.tscn` desenha o mundo 3D numa tela de metade da resolução e amplia sem borrar. É isso que dá o pixel grande em tudo e deixa o jogo leve. A interface fica por cima, em resolução cheia.
- `cenas/mundo.tscn` junta o céu (`ceu.gd`), o planeta e o jogador (`jogador.gd`).
- `scripts/planeta/` é o planeta: `gerador.gd` (os três ruídos e os biomas), `pedaco.gd` (a malha de um pedaço), `planeta.gd` (o que carrega e em que detalhe), `flora.gd` (plantas por bioma) e `mapa_local.gd` (minimapa). Explicação em `docs/planeta.md`.
- `scripts/mundo/periodo_do_dia.gd` descreve a cara de um período; `shaders/atmosfera.gdshader` aplica a gradação de cor na imagem do mundo.
- `scripts/mundo/golpe.gd` é a tabela e a lógica dos golpes (hoje o soco).
- `scripts/fauna/` são os bichos e monstros, e `scripts/itens/` os itens e a barra. Explicação em `docs/fauna.md`.
- `scripts/interface/hud.gd` põe na tela as mãos, as barras, os espaços de itens e o minimapa.
- `scripts/salvamento.gd` guarda o mundo em disco.

## Situação

Versão 0.3.1: planeta esférico gerado por semente, com nove biomas, mar, ciclo
de dia e noite com atmosfera por período, porcos e esqueletos, soco, linguiça
(primeiro item), HUD, menu, salvamento e botão de auto-atualizar.

Próximos passos: mais bichos e itens, e os primeiros lugares (vilas, cavernas).
