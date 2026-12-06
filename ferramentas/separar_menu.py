#!/usr/bin/env python3
"""Separa a folha de peças do menu (arte_bruta/menu/menu_pecas_01.png) em
imagens soltas dentro de arte/menu/.

A folha traz, sobre fundo magenta: a paisagem de fundo e a placa em cima;
os dois botões (normal e selecionado) e os cinco ícones embaixo.
"""
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
FOLHA = RAIZ / "arte_bruta" / "menu" / "menu_pecas_01.png"
SAIDA = RAIZ / "arte" / "menu"
ICONES = ["icone_novo_mundo", "icone_carregar", "icone_opcoes", "icone_atualizar", "icone_sair"]


def fundo_magenta(rgb):
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    return (np.minimum(r, b) - g > 70) & (r > 130) & (b > 130)


def limpar_borda(rgb, solido, voltas=3):
    """Tira da borda os pixels que ficaram tingidos de magenta."""
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    tingido = (np.minimum(r, b) - g > 25)
    for _ in range(voltas):
        dentro = solido.copy()
        dentro[1:, :] &= solido[:-1, :]
        dentro[:-1, :] &= solido[1:, :]
        dentro[:, 1:] &= solido[:, :-1]
        dentro[:, :-1] &= solido[:, 1:]
        solido = solido & ~(~dentro & tingido)
    return solido


def faixas(ocupado, folga=8):
    """Devolve os trechos (inicio, fim) onde ha conteudo, juntando buracos pequenos."""
    trechos, inicio, vazio = [], None, 0
    for i, tem in enumerate(ocupado):
        if tem:
            if inicio is None:
                inicio = i
            vazio = 0
        elif inicio is not None:
            vazio += 1
            if vazio > folga:
                trechos.append((inicio, i - vazio + 1))
                inicio = None
    if inicio is not None:
        trechos.append((inicio, len(ocupado)))
    return [t for t in trechos if t[1] - t[0] > 12]


def recortar(rgb, solido, y0, y1, x0, x1, nome, transparente=True):
    pedaco, s = rgb[y0:y1, x0:x1], solido[y0:y1, x0:x1]
    if transparente:
        s = limpar_borda(pedaco, s)
    ys, xs = np.where(s)
    pedaco, s = pedaco[ys.min():ys.max() + 1, xs.min():xs.max() + 1], s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    alfa = (s * 255).astype(np.uint8) if transparente else np.full(s.shape, 255, np.uint8)
    Image.fromarray(np.dstack([pedaco, alfa]), "RGBA").save(SAIDA / f"{nome}.png")
    print(f"  {nome}.png  {pedaco.shape[1]}x{pedaco.shape[0]}")


def main():
    rgb = np.asarray(Image.open(FOLHA).convert("RGB"))
    solido = ~fundo_magenta(rgb)
    SAIDA.mkdir(parents=True, exist_ok=True)
    cima, baixo = faixas(solido.sum(1) > 4)[:2]
    # em cima: paisagem e placa
    (fx0, fx1), (px0, px1) = faixas(solido[cima[0]:cima[1]].sum(0) > 4)[:2]
    recortar(rgb, solido, cima[0], cima[1], fx0, fx1, "fundo", transparente=False)
    recortar(rgb, solido, cima[0], cima[1], px0, px1, "placa")
    # embaixo: bloco dos botoes e cinco icones
    colunas = faixas(solido[baixo[0]:baixo[1]].sum(0) > 2)
    bx0, bx1 = colunas[0]
    botoes = faixas(solido[baixo[0]:baixo[1], bx0:bx1].sum(1) > 4, folga=4)
    for (y0, y1), nome in zip(botoes, ["botao", "botao_selecionado"]):
        recortar(rgb, solido, baixo[0] + y0, baixo[0] + y1, bx0, bx1, nome)
    for (x0, x1), nome in zip(colunas[1:], ICONES):
        recortar(rgb, solido, baixo[0], baixo[1], x0, x1, nome)


if __name__ == "__main__":
    main()
