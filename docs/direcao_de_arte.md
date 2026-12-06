# Direção de arte

A referência oficial do visual é `docs/imagem_guia.png`. Na dúvida, vale a imagem.

## O jogo em uma frase

Um mundo 3D de verdade, visto em primeira pessoa, habitado por personagens e
elementos em pixel art 2D, com clima de fantasia medieval.

## Regras do visual

- **Câmera:** primeira pessoa. O jogador não tem sprite de corpo; mãos e arma aparecem na frente da tela.
- **O que é 3D:** terreno, relevo, água, construções.
- **O que é sprite 2D:** personagens, bichos, árvores, vegetação e objetos soltos.
- **Clima:** fantasia medieval quente, verdes e marrons terrosos, céu azul vivo, luz dourada.
- **Horário:** dia, tarde e noite são feitos pela luz do jogo. A arte é sempre desenhada em luz neutra de dia.
- **Unidade:** tudo tem que parecer do mesmo mundo. Arte que destoar da imagem-guia é refeita.

## Texto de estilo (colar no início de todo pedido ao ChatGPT)

> Siga exatamente o estilo da imagem de direção artística do projeto: pixel art
> detalhado de fantasia medieval, cores quentes e terrosas, luz de dia neutra
> vindo de cima à esquerda. Um único objeto por imagem, inteiro, visto de frente,
> sem perspectiva, sem sombra no chão, sem texto, sem moldura, sobre fundo liso
> magenta #FF00FF.

## Regras para a arte bruta

- Fundo liso magenta `#FF00FF`, sem cenário e sem degradê.
- Um objeto por imagem, inteiro, sem cortar nas bordas.
- Base do objeto (pé do tronco, pés do personagem) embaixo, no centro.
- Nada de magenta, rosa-choque ou roxo-magenta no próprio objeto: essas cores somem no recorte.
- Baixar o arquivo em tamanho cheio (não usar captura de tela).

## Texturas de chão

Pedido diferente, sem fundo magenta:

> Textura quadrada de [grama / terra batida] em pixel art, vista de cima, que se
> repete sem emenda nas bordas, no estilo da direção artística.

## Paleta

`docs/paleta.png` (e `docs/paleta.hex`) traz 96 cores tiradas da imagem-guia.
Ela serve de referência para luz, céu, neblina e interface. Os sprites mantêm
as cores originais da arte: forçar a paleta neles apagou os verdes no teste.

## Personagens

- Forma humanoide, com proporção de gente, inclusive nas raças animais.
- Traços femininos e masculinos bem definidos.
- Vistas necessárias em primeira pessoa: a definir quando chegarmos nos NPCs.
