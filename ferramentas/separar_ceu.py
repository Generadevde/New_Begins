#!/usr/bin/env python3
"""Separa a folha do céu de dia (arte_bruta/ceu/ceu_dia_01.png) em sol, lua e
nuvens soltas dentro de arte/ceu/.

A folha tem fundo azul em vez de magenta. O recorte usa o fato de o fundo ser
um azul muito mais puro que qualquer parte do sol, da lua ou das nuvens.
"""
from pathlib import Path
from collections import deque
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
FOLHA = RAIZ / "arte_bruta" / "ceu" / "ceu_dia_01.png"
SAIDA = RAIZ / "arte" / "ceu"
REDUCAO = 4
SOL, LUA = (230, 220), (640, 225)  # um ponto dentro de cada um, na folha


def regioes(mascara):
    """Rotula as regioes ligadas da mascara. Devolve a grade de rotulos e a quantidade."""
    h, w = mascara.shape
    rotulos = np.zeros((h, w), np.int32)
    n = 0
    for y0 in range(h):
        for x0 in range(w):
            if mascara[y0, x0] and not rotulos[y0, x0]:
                n += 1
                rotulos[y0, x0] = n
                fila = deque([(y0, x0)])
                while fila:
                    y, x = fila.popleft()
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        yy, xx = y + dy, x + dx
                        if 0 <= yy < h and 0 <= xx < w and mascara[yy, xx] and not rotulos[yy, xx]:
                            rotulos[yy, xx] = n
                            fila.append((yy, xx))
    return rotulos, n


def engordar(mascara, voltas):
    for _ in range(voltas):
        m = mascara.copy()
        m[1:, :] |= mascara[:-1, :]
        m[:-1, :] |= mascara[1:, :]
        m[:, 1:] |= mascara[:, :-1]
        m[:, :-1] |= mascara[:, 1:]
        mascara = m
    return mascara


def main():
    im = Image.open(FOLHA).convert("RGB")
    w, h = im.width // REDUCAO, im.height // REDUCAO
    rgb = np.asarray(im.resize((w, h), Image.BOX)).astype(int)
    solido = (rgb[..., 2] - rgb[..., 0]) < 165
    # tapa os buracos: fundo que nao encosta na borda vira parte do desenho
    fundo, _ = regioes(~solido)
    de_fora = set(fundo[0]) | set(fundo[-1]) | set(fundo[:, 0]) | set(fundo[:, -1])
    solido |= ~np.isin(fundo, list(de_fora))
    # junta os fiapos soltos com a nuvem mais proxima
    rotulos, n = regioes(engordar(solido, 3))
    SAIDA.mkdir(parents=True, exist_ok=True)
    especiais = {rotulos[SOL[1] // REDUCAO, SOL[0] // REDUCAO]: "sol", rotulos[LUA[1] // REDUCAO, LUA[0] // REDUCAO]: "lua"}
    nuvens = 0
    for r in range(1, n + 1):
        parte = (rotulos == r) & solido
        if parte.sum() < 900 and r not in especiais:
            continue
        if especiais.get(r) == "sol":
            parte &= rgb[..., 0] > 190  # tira o halo azulado em volta
        ys, xs = np.where(parte)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        if r in especiais:
            nome = especiais[r]
        else:
            nuvens += 1
            nome = f"nuvem_{nuvens:02d}"
        alfa = (parte[y0:y1, x0:x1] * 255).astype(np.uint8)
        saida = np.dstack([rgb[y0:y1, x0:x1].astype(np.uint8), alfa])
        Image.fromarray(saida, "RGBA").save(SAIDA / f"{nome}.png")
        print(f"  {nome}.png  {x1 - x0}x{y1 - y0}")


if __name__ == "__main__":
    main()
