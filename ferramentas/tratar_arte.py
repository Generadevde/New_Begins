#!/usr/bin/env python3
"""Converte a arte bruta (fundo magenta) em sprite do jogo.

Uso:  python3 ferramentas/tratar_arte.py            (trata árvores, vegetação e chão)
      python3 ferramentas/tratar_arte.py --paleta   (força as cores de docs/paleta.png)

Para cada imagem em arte_bruta/<pasta>/nome.png gera arte/<pasta>/nome.png:
fundo magenta removido, recortada no conteudo, reduzida 8 vezes (tamanho de sprite) As cores originais da arte sao mantidas, a nao ser com --paleta.
"""
import sys, os
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
BRUTA, SAIDA, PALETA = RAIZ / "arte_bruta", RAIZ / "arte", RAIZ / "docs" / "paleta.png"
PASTAS = ["arvores", "vegetacao", "chao"]

def mascara_fundo(rgb):
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    return (np.minimum(r, b) - g > 90) & (r > 140) & (b > 140)

REDUCAO = 8  # quantos pixels da imagem bruta viram 1 pixel do sprite

def tratar(origem, destino, paleta):
    im = Image.open(origem).convert("RGB")
    rgb = np.asarray(im)
    fundo = mascara_fundo(rgb)
    ys, xs = np.where(~fundo)
    if len(ys) == 0:
        print("  vazio:", origem); return
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    p = REDUCAO
    rgb, fundo = rgb[y0:y1, x0:x1], fundo[y0:y1, x0:x1]
    h, w = max(1, round(rgb.shape[0] / p)), max(1, round(rgb.shape[1] / p))
    alfa = Image.fromarray(((~fundo) * 255).astype(np.uint8)).resize((w, h), Image.BOX)
    solido = np.asarray(alfa) > 140
    # cor media so dos pixels que nao sao fundo (evita borda rosada)
    peso = (~fundo).astype(np.float32)
    canais = []
    for i in range(3):
        num = Image.fromarray(rgb[..., i].astype(np.float32) * peso).resize((w, h), Image.BOX)
        den = Image.fromarray(peso).resize((w, h), Image.BOX)
        canais.append(np.asarray(num) / np.maximum(np.asarray(den), 1e-6))
    cor = Image.fromarray(np.clip(np.stack(canais, 2), 0, 255).astype(np.uint8))
    if paleta is not None:
        cor = cor.quantize(palette=paleta, dither=Image.Dither.NONE).convert("RGB")
    out = np.dstack([np.asarray(cor), (solido * 255).astype(np.uint8)])
    destino.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out, "RGBA").save(destino)
    print(f"  {origem.relative_to(RAIZ)} -> {destino.relative_to(RAIZ)}  {w}x{h}")

def main():
    paleta = None
    if "--paleta" in sys.argv and PALETA.exists():
        paleta = Image.open(PALETA).convert("RGB").quantize(colors=256, dither=Image.Dither.NONE)
    # só as pastas de sprites e texturas do mundo; menu, HUD e céu têm ferramenta própria
    for pasta in PASTAS:
        for origem in sorted((BRUTA / pasta).glob("*.png")):
            tratar(origem, SAIDA / origem.relative_to(BRUTA), paleta)

if __name__ == "__main__":
    main()
