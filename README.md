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
3. Rodar `python3 ferramentas/tratar_arte.py` (precisa de Python com Pillow e NumPy).
4. O sprite pronto aparece em `arte/<tipo>/nome_01.png`.

## Como jogar

Abrir a pasta do projeto no Godot 4.7 e apertar F5.

| Tecla | O que faz |
| --- | --- |
| W A S D ou setas | Andar |
| Shift | Correr (gasta fôlego, a barra azul) |
| 1 a 9 e 0 | Escolher o espaço de itens |
| Espaço | Pular |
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
- `cenas/mundo.tscn` monta o campo: `terreno.gd` (relevo, grama e caminho), `vegetacao.gd` (árvores e plantas em sprite), `ceu.gd` (dia e noite, sol, lua, nuvens) e `jogador.gd` (primeira pessoa).
- `scripts/mundo/periodo_do_dia.gd` descreve a cara de um período; `shaders/atmosfera.gdshader` aplica a gradação de cor na imagem do mundo.
- `scripts/interface/hud.gd` põe na tela as mãos, as barras, os espaços de itens e o minimapa.
- `shaders/sprite_mundo.gdshader` deixa cada sprite em pé e de frente para a câmera.

## Situação

Versão 0.1.6: menu inicial, botão de auto-atualizar, HUD, atmosfera por período do dia e o
primeiro campo para andar em primeira pessoa, com relevo, caminho de terra,
árvores, arbustos, capim e flores.

Próximos passos: mundo procedural que dá a volta, com biomas.
