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
| `ferramentas/` | Programas de apoio (tratamento da arte). |
| `docs/` | Imagem-guia, paleta, direção de arte e registro de decisões. |

## Como a arte entra no jogo

1. Pedir a imagem ao ChatGPT usando o texto de estilo de `docs/direcao_de_arte.md`.
2. Salvar o arquivo em `arte_bruta/<tipo>/nome_01.png`.
3. Rodar `python3 ferramentas/tratar_arte.py` (precisa de Python com Pillow e NumPy).
4. O sprite pronto aparece em `arte/<tipo>/nome_01.png`.

## Situação

Fundação pronta: estrutura, direção de arte e primeira leva de vegetação tratada.
Próximo passo: o primeiro campo para andar em primeira pessoa.
