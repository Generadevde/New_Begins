#!/usr/bin/env python3
"""Separa as folhas de animação de golpes em quadros soltos para o HUD.

Uso:  python3 ferramentas/tratar_golpes.py

Lê arte_bruta/golpes/soco_01.png (quadros lado a lado, sobre o fundo
quadriculado claro que o ChatGPT usa para fingir transparência) e grava
arte/hud/soco_01.png ... soco_NN.png.

- O fundo é apagado por inundação a partir das bordas: só some o claro
  acinzentado que encosta no fundo, então brilhos dentro do desenho ficam.
- Cada quadro é uma mancha grande; riscos de movimento soltos vão para o
  quadro mais próximo; pontinhos perdidos são descartados.
- A escala é escolhida para a mão aberta do primeiro quadro ter a mesma área de
  pele da mão parada do HUD.
- A cor da pele é puxada para o tom da mão parada, para não parecer outra mão.
- A manga é esticada para baixo (EXTENSAO linhas, seguindo a inclinação do
  braço), para o braço continuar saindo de fora da tela quando a mão avança.
- Todos os quadros saem na mesma tela, com o canto de baixo da manga original
  no ponto (FOLGA_ESQUERDA, altura - EXTENSAO). Esses dois números estão
  repetidos em Golpe.GOLPES ("ancora"); se mudarem aqui, mudar lá também.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = Path(__file__).resolve().parent.parent
FOLHA = RAIZ / "arte_bruta" / "golpes" / "soco_01.png"
MAO_PARADA = RAIZ / "arte_bruta" / "hud" / "mao_esquerda.png"
REDUCAO_DA_MAO_PARADA = 8  # a mesma do tratar_hud.py
SAIDA = RAIZ / "arte" / "hud"
EXTENSAO = 60  # linhas de manga acrescentadas embaixo
FOLGA_ESQUERDA = 70  # espaço à esquerda do canto da manga, para a manga esticada


def pele(rgb):
    """Pixels cor de pele (sem o dourado do punho, que tem pouco azul)."""
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    return (r > 170) & (g > 100) & (b > 85) & (r - b > 50) & (r - g > 25)


def area_da_pele(rgb, solido):
    return float((pele(rgb) & solido).sum())


def tirar_fundo(rgb):
    claro = (rgb.min(2) > 200) & ((rgb.max(2).astype(int) - rgb.min(2)) < 20)
    rotulos, _ = ndimage.label(claro)
    borda = np.unique(np.concatenate([rotulos[0], rotulos[-1], rotulos[:, 0], rotulos[:, -1]]))
    fundo = np.isin(rotulos, borda[borda > 0])
    # a borda serrilhada do desenho às vezes deixa um fio claro; uma volta a mais o pega
    vizinho = ndimage.binary_dilation(fundo) & claro
    return ~(fundo | vizinho)


def quadros(solido):
    rotulos, n = ndimage.label(solido, structure=np.ones((3, 3)))
    areas = ndimage.sum(solido, rotulos, range(1, n + 1))
    caixas = ndimage.find_objects(rotulos)
    grandes = [i for i in range(n) if areas[i] > 4000]
    grandes.sort(key=lambda i: caixas[i].start if False else caixas[i][1].start)
    dono = {}
    for i in range(n):
        if i in grandes or areas[i] < 220:  # risquinhos perdidos ficam de fora
            continue
        meio = (caixas[i][1].start + caixas[i][1].stop) / 2
        perto = min(grandes, key=lambda g: 0 if caixas[g][1].start <= meio < caixas[g][1].stop
                    else min(abs(meio - caixas[g][1].start), abs(meio - caixas[g][1].stop)))
        dono[i] = perto
    mascaras = []
    for g in grandes:
        m = rotulos == g + 1
        for i, d in dono.items():
            if d == g:
                m |= rotulos == i + 1
        mascaras.append(m)
    return mascaras


def reduzir(rgb, solido, vezes):
    h, w = max(1, round(rgb.shape[0] / vezes)), max(1, round(rgb.shape[1] / vezes))
    peso = solido.astype(np.float32)
    den = np.asarray(Image.fromarray(peso).resize((w, h), Image.BOX))
    canais = []
    for i in range(3):
        num = np.asarray(Image.fromarray(rgb[..., i].astype(np.float32) * peso).resize((w, h), Image.BOX))
        canais.append(num / np.maximum(den, 1e-6))
    cor = np.clip(np.stack(canais, 2), 0, 255).astype(np.uint8)
    return np.dstack([cor, ((den > 0.5) * 255).astype(np.uint8)])


def esticar_manga(q, linhas):
    """Continua a manga para baixo, na direção em que o braço já vinha."""
    a = q[..., 3] > 0
    fim = np.where(a.any(1))[0].max()
    def bordas(y):
        xs = np.where(a[y])[0]
        return xs.min(), xs.max()
    l0, r0 = bordas(fim)
    l1, r1 = bordas(fim - 10)
    inclinacao = ((l0 - l1) + (r0 - r1)) / 20.0  # quanto anda em x a cada linha para baixo
    # o braço vem sempre do canto de baixo à esquerda, nunca em pé
    inclinacao = min(inclinacao, -0.9)
    nova = np.zeros((q.shape[0] + linhas, q.shape[1] + 2 * FOLGA_ESQUERDA, 4), np.uint8)
    nova[:q.shape[0], FOLGA_ESQUERDA:FOLGA_ESQUERDA + q.shape[1]] = q
    # a linha do corte vem clareada pelo fundo da folha: a extensão sai de três
    # linhas acima e cobre também as linhas do corte
    fonte = fim - 3
    for i in range(-2, linhas + 1):
        # a última linha corre ao longo do braço, como dobras do tecido,
        # escurecendo de leve para baixo
        origem = q[fonte].copy()
        origem[..., :3] = (origem[..., :3] * (1.0 - 0.25 * max(i, 0) / linhas)).astype(np.uint8)
        x = FOLGA_ESQUERDA + int(round(inclinacao * (i + 3)))
        destino = nova[fim + i]
        inicio, final = max(0, x), min(nova.shape[1], x + q.shape[1])
        pedaco = origem[inicio - x:final - x]
        cheio = pedaco[..., 3] > 0
        destino[inicio:final][cheio] = pedaco[cheio]
    return nova


def main():
    rgb = np.asarray(Image.open(FOLHA).convert("RGB"))
    solido = tirar_fundo(rgb)

    parada = np.asarray(Image.open(MAO_PARADA).convert("RGB"))
    r, g, b = [parada[..., i].astype(int) for i in range(3)]
    parada_solida = ~((g - np.maximum(r, b) > 80) & (g > 150))
    pele_parada = area_da_pele(parada, parada_solida)

    # a mão aberta do primeiro quadro fica com a mesma área de pele da mão parada
    partes = quadros(solido)
    vezes = REDUCAO_DA_MAO_PARADA * (area_da_pele(rgb, partes[0]) / pele_parada) ** 0.5
    print(f"  {len(partes)} quadros, redução de {vezes:.2f} vezes")

    # a pele dos quadros puxa para o mesmo tom da mão parada
    cor_parada = parada[pele(parada) & parada_solida].mean(0)
    todas = np.zeros(solido.shape, bool)
    for m in partes:
        todas |= m
    ganho = cor_parada / rgb[pele(rgb) & todas].mean(0)
    print("  ganho de cor da pele:", np.round(ganho, 2))

    reduzidos, ancoras = [], []
    for m in partes:
        ys, xs = np.where(m)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        q = reduzir(rgb[y0:y1, x0:x1], m[y0:y1, x0:x1], vezes)
        mancha = pele(q[..., :3]) & (q[..., 3] > 0)
        q[..., :3][mancha] = np.clip(q[..., :3][mancha] * ganho, 0, 255).astype(np.uint8)
        a = q[..., 3] > 0
        fundo_das_linhas = np.where(a.any(1))[0].max()
        base = a[max(0, fundo_das_linhas - 2):fundo_das_linhas + 1].any(0)
        reduzidos.append(esticar_manga(q[:fundo_das_linhas + 1], EXTENSAO))
        ancoras.append(np.where(base)[0].min() + FOLGA_ESQUERDA)

    # tela comum: o canto de baixo da manga original de todos os quadros no
    # ponto (FOLGA_ESQUERDA, altura - EXTENSAO)
    largura = max(FOLGA_ESQUERDA - a + q.shape[1] for q, a in zip(reduzidos, ancoras))
    altura = max(q.shape[0] for q in reduzidos)
    for i, (q, a) in enumerate(zip(reduzidos, ancoras)):
        tela = np.zeros((altura, largura, 4), np.uint8)
        x = FOLGA_ESQUERDA - a
        corte = max(0, -x)  # o que passar da borda esquerda fica de fora
        tela[altura - q.shape[0]:, max(0, x):x + q.shape[1]] = q[:, corte:largura - x]
        Image.fromarray(tela, "RGBA").save(SAIDA / f"soco_{i + 1:02d}.png")
    print(f"  soco_01..{len(partes):02d}.png  {largura}x{altura}, canto da manga em ({FOLGA_ESQUERDA}, {altura - EXTENSAO})")


if __name__ == "__main__":
    main()
