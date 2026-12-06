#!/usr/bin/env python3
"""Trata as peças do HUD de arte_bruta/hud/ e grava em arte/hud/.

O fundo pode ser magenta ou verde puro; a ferramenta descobre qual pelo canto
da imagem. Cada peça é reduzida para o tamanho em que aparece na tela (as mãos
ficam com o pixel grande do mundo; as molduras, mais finas). A imagem do
minimapa é separada em moldura e seta.
"""
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
# quantas vezes cada peça é reduzida; o que não está aqui usa 5
REDUCAO = {"mao_esquerda": 8, "mao_direita": 8, "barra_azul": 10, "minimapa_moldura": 8, "minimapa_seta": 6}
BRUTA, SAIDA = RAIZ / "arte_bruta" / "hud", RAIZ / "arte" / "hud"


def mascaras(rgb):
    """Devolve (fundo, tingido): o que e fundo e o que esta manchado pela cor do fundo."""
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    canto = rgb[2, 2].astype(int)
    if canto[1] > canto[0] + 80 and canto[1] > canto[2] + 80:  # fundo verde
        sobra = g - np.maximum(r, b)
        return (sobra > 80) & (g > 150), sobra > 30
    sobra = np.minimum(r, b) - g  # fundo magenta
    return (sobra > 70) & (r > 130) & (b > 130), sobra > 25


def limpar_borda(solido, tingido, voltas=3):
    for _ in range(voltas):
        dentro = solido.copy()
        dentro[1:, :] &= solido[:-1, :]
        dentro[:-1, :] &= solido[1:, :]
        dentro[:, 1:] &= solido[:, :-1]
        dentro[:, :-1] &= solido[:, 1:]
        solido = solido & ~(~dentro & tingido)
    return solido


def reduzir(rgb, solido, vezes):
    ys, xs = np.where(solido)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgb, solido = rgb[y0:y1, x0:x1], solido[y0:y1, x0:x1]
    h, w = max(1, round(rgb.shape[0] / vezes)), max(1, round(rgb.shape[1] / vezes))
    peso = solido.astype(np.float32)
    den = np.asarray(Image.fromarray(peso).resize((w, h), Image.BOX))
    canais = []
    for i in range(3):
        num = np.asarray(Image.fromarray(rgb[..., i].astype(np.float32) * peso).resize((w, h), Image.BOX))
        canais.append(num / np.maximum(den, 1e-6))
    cor = np.clip(np.stack(canais, 2), 0, 255).astype(np.uint8)
    return np.dstack([cor, ((den > 0.5) * 255).astype(np.uint8)])


def gravar(nome, rgb, solido):
    saida = reduzir(rgb, solido, REDUCAO.get(nome, 5))
    Image.fromarray(saida, "RGBA").save(SAIDA / f"{nome}.png")
    print(f"  {nome}.png  {saida.shape[1]}x{saida.shape[0]}")


def main():
    SAIDA.mkdir(parents=True, exist_ok=True)
    for origem in sorted(BRUTA.glob("*.png")):
        rgb = np.asarray(Image.open(origem).convert("RGB"))
        fundo, tingido = mascaras(rgb)
        solido = limpar_borda(~fundo, tingido)
        nome = origem.stem
        if nome == "minimapa":
            # a seta fica sozinha no meio; o resto e a moldura
            h, w = solido.shape
            meio = np.zeros_like(solido)
            meio[int(h * 0.38):int(h * 0.62), int(w * 0.38):int(w * 0.62)] = True
            gravar("minimapa_moldura", rgb, solido & ~meio)
            gravar("minimapa_seta", rgb, solido & meio)
        else:
            gravar(nome, rgb, solido)


if __name__ == "__main__":
    main()
