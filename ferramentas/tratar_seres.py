#!/usr/bin/env python3
"""Separa a arte dos seres (bichos e monstros) em quadros prontos para o jogo.

Uso:  python3 ferramentas/tratar_seres.py

Lê arte_bruta/seres/<ser>/ e grava arte/seres/<ser>/<conjunto>_NN.png.

- Folhas de animação: o fundo (quadriculado claro ou verde) é apagado por
  inundação a partir das bordas; cada quadro é uma mancha grande; marcas
  soltas (sinais de dor, riscos) vão para o quadro mais próximo.
- Os quadros de um conjunto saem todos do mesmo tamanho, com os pés do ser
  no meio da borda de baixo. Pulos e quedas ficam, porque a altura é medida
  em relação ao chão da linha da folha.
- A escala é escolhida para o ser ficar com ALTURA_PX pixels de altura em
  pé; o jogo usa esse mesmo número para saber o tamanho em metros.
- A linguiça (e outros itens) vira ícone em arte/itens/.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = Path(__file__).resolve().parent.parent
BRUTA = RAIZ / "arte_bruta"
SAIDA = RAIZ / "arte"

# Altura do ser em pé, em pixels do jogo. Repetida em scripts/fauna/*.gd.
ALTURA_PORCO = 64
ALTURA_ESQUELETO = 112


# ---------------------------------------------------------------- fundos

def fundo_claro(rgb):
    """Quadriculado claro (e sombras cinzentas) ligado à borda da imagem."""
    cinza = (rgb.max(2).astype(int) - rgb.min(2)) < 28
    claro = cinza & (rgb.min(2) > 150)
    rotulos, _ = ndimage.label(claro)
    borda = np.unique(np.concatenate([rotulos[0], rotulos[-1], rotulos[:, 0], rotulos[:, -1]]))
    fundo = np.isin(rotulos, borda[borda > 0])
    # buracos fechados (entre costelas, entre as pernas) com o quadriculado:
    # bem claros e sem cor nenhuma, coisa que osso e pele não são
    buraco = (rgb.min(2) > 230) & ((rgb.max(2).astype(int) - rgb.min(2)) < 12)
    rotulos, n = ndimage.label(buraco)
    tamanhos = ndimage.sum(buraco, rotulos, range(1, n + 1))
    buraco = np.isin(rotulos, 1 + np.where(tamanhos >= 20)[0])
    fundo |= ndimage.binary_dilation(buraco) & claro
    return fundo | (ndimage.binary_dilation(fundo) & claro)


def fundo_verde(rgb):
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    sobra = g - np.maximum(r, b)
    fundo = (sobra > 80) & (g > 150)
    tingido = sobra > 25
    solido = ~fundo
    for _ in range(3):  # tira a franja esverdeada da borda
        dentro = ndimage.binary_erosion(solido)
        solido &= ~(~dentro & tingido)
    return ~solido


def carregar(caminho):
    im = Image.open(caminho)
    rgba = np.asarray(im.convert("RGBA"))
    rgb = rgba[..., :3]
    if rgba[..., 3].min() < 250:
        solido = rgba[..., 3] > 128
    elif int(rgb[3, 3, 1]) > int(rgb[3, 3, 0]) + 80:
        solido = ~fundo_verde(rgb)
    else:
        solido = ~fundo_claro(rgb)
    return rgb, solido


# ---------------------------------------------------------------- quadros

def separar(solido, esperados):
    """Devolve os quadros da folha em ordem de leitura: lista de
    (mascara_do_corpo, mascara_completa, linha)."""
    rotulos, n = ndimage.label(solido, structure=np.ones((3, 3)))
    areas = ndimage.sum(solido, rotulos, range(1, n + 1))
    caixas = ndimage.find_objects(rotulos)
    tipica = np.median(sorted(areas, reverse=True)[:esperados])
    grandes = [i for i in range(n) if areas[i] > 0.3 * tipica]
    if len(grandes) != esperados:
        print(f"    atenção: {len(grandes)} quadros achados, {esperados} esperados")

    # linhas: quadros cujo meio vertical fica perto uns dos outros
    meio_y = {i: (caixas[i][0].start + caixas[i][0].stop) / 2 for i in grandes}
    altura_tipica = np.median([caixas[i][0].stop - caixas[i][0].start for i in grandes])
    ordem = sorted(grandes, key=lambda i: meio_y[i])
    linhas, atual = [], [ordem[0]]
    for i in ordem[1:]:
        if meio_y[i] - meio_y[atual[-1]] > altura_tipica * 0.5:
            linhas.append(atual)
            atual = [i]
        else:
            atual.append(i)
    linhas.append(atual)
    linha_de = {}
    for k, linha in enumerate(linhas):
        for i in linha:
            linha_de[i] = k
    em_ordem = [i for linha in linhas for i in sorted(linha, key=lambda i: caixas[i][1].start)]

    def distancia(a, b):
        (ya, xa), (yb, xb) = caixas[a], caixas[b]
        dx = max(0, xb.start - xa.stop, xa.start - xb.stop)
        dy = max(0, yb.start - ya.stop, ya.start - yb.stop)
        return dx * dx + dy * dy

    extras = {i: [] for i in grandes}
    for i in range(n):
        if i in extras or areas[i] < 30:
            continue
        extras[min(grandes, key=lambda g: distancia(i, g))].append(i)

    quadros = []
    for i in em_ordem:
        corpo = rotulos == i + 1
        completo = corpo.copy()
        for e in extras[i]:
            completo |= rotulos == e + 1
        quadros.append((corpo, completo, linha_de[i]))
    return quadros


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


def montar(rgb, quadros, vezes, pasta, nome, espelhar=False):
    """Grava os quadros de um conjunto com os pés no meio da borda de baixo."""
    # chão de cada linha: a mediana dos pés dos quadros dela
    pes = {}
    for corpo, _, linha in quadros:
        pes.setdefault(linha, []).append(np.where(corpo.any(1))[0].max())
    chao = {linha: np.median(v) for linha, v in pes.items()}

    pecas = []
    for corpo, completo, linha in quadros:
        ys, xs = np.where(completo)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        meio_x = np.where(corpo)[1].mean()  # centro de massa: espada e rabo pesam pouco
        q = reduzir(rgb[y0:y1, x0:x1], completo[y0:y1, x0:x1], vezes)
        if espelhar:
            q = q[:, ::-1]
            meio_x = x0 + x1 - meio_x
        pecas.append((q, (meio_x - x0) / vezes, (chao[linha] - y0) / vezes))

    largura = int(np.ceil(2 * max(max(ax, q.shape[1] - ax) for q, ax, _ in pecas)))
    altura = int(np.ceil(max(ay for _, _, ay in pecas)))
    largura += largura % 2
    destino = SAIDA / "seres" / pasta
    destino.mkdir(parents=True, exist_ok=True)
    for k, (q, ax, ay) in enumerate(pecas):
        tela = np.zeros((altura, largura, 4), np.uint8)
        x = int(round(largura / 2 - ax))
        y = int(round(altura - ay))
        # recorta o que passar da tela (o que fica abaixo do chão sai)
        sy0, sx0 = max(0, -y), max(0, -x)
        sy1, sx1 = min(q.shape[0], altura - y), min(q.shape[1], largura - x)
        if sy1 > sy0 and sx1 > sx0:
            tela[y + sy0:y + sy1, x + sx0:x + sx1] = q[sy0:sy1, sx0:sx1]
        Image.fromarray(tela, "RGBA").save(destino / f"{nome}_{k + 1:02d}.png")
    print(f"  {pasta}/{nome}_01..{len(pecas):02d}  {largura}x{altura}  (redução {vezes:.2f})")


def altura_do_corpo(quadros):
    return np.median([np.ptp(np.where(c.any(1))[0]) + 1 for c, _, _ in quadros])


def raiz_da_area(quadros):
    return np.median([c.sum() for c, _, _ in quadros]) ** 0.5


# ---------------------------------------------------------------- seres

def porco():
    pasta = BRUTA / "seres" / "porco"
    # o ciclo de andar manda na escala; as outras folhas são ajustadas para o
    # porco ter o mesmo "tamanho de corpo" (raiz da área) que nele
    rgb, solido = carregar(pasta / "andar.png")
    andar = separar(solido, 8)
    vezes = altura_do_corpo(andar[:1]) / ALTURA_PORCO
    corpo_alvo = raiz_da_area(andar) / vezes
    montar(rgb, andar, vezes, "porco", "andar")
    for nome, esperados in (("correr", 16), ("comer", 8), ("dano", 8)):
        rgb, solido = carregar(pasta / f"{nome}.png")
        quadros = separar(solido, esperados)
        montar(rgb, quadros, raiz_da_area(quadros) / corpo_alvo, "porco", nome)

    # vistas paradas: a altura de cada uma em relação à do porco de lado
    for nome, fator in (("frente", 1.12), ("costas", 1.05), ("tres_quartos_frente", 1.06), ("tres_quartos_costas", 1.04)):
        rgb, solido = carregar(pasta / f"{nome}.png")
        quadros = separar(solido, 1)
        montar(rgb, quadros, altura_do_corpo(quadros) / (ALTURA_PORCO * fator), "porco", nome)


def esqueleto():
    rgb, solido = carregar(BRUTA / "seres" / "esqueleto" / "folha.png")
    quadros = separar(solido, 52)
    vezes = altura_do_corpo(quadros[:4]) / ALTURA_ESQUELETO
    conjuntos = [
        ("parado", 0, 4), ("andar", 4, 10), ("atacar", 10, 18), ("dano", 18, 22),
        ("morrer", 22, 28), ("lado", 28, 34), ("costas", 40, 46), ("atacar_costas", 46, 52),
    ]
    for nome, de, ate in conjuntos:
        montar(rgb, quadros[de:ate], vezes, "esqueleto", nome)


def itens():
    rgb, solido = carregar(BRUTA / "itens" / "linguica.png")
    ys, xs = np.where(solido)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    q = reduzir(rgb[y0:y1, x0:x1], solido[y0:y1, x0:x1], (x1 - x0) / 44)
    (SAIDA / "itens").mkdir(parents=True, exist_ok=True)
    Image.fromarray(q, "RGBA").save(SAIDA / "itens" / "linguica.png")
    print(f"  itens/linguica.png  {q.shape[1]}x{q.shape[0]}")
    # versão grande para a mão (desenhada no mesmo pixel das mãos, 2x)
    q = reduzir(rgb[y0:y1, x0:x1], solido[y0:y1, x0:x1], (x1 - x0) / 150)
    Image.fromarray(q, "RGBA").save(SAIDA / "itens" / "linguica_mao.png")
    print(f"  itens/linguica_mao.png  {q.shape[1]}x{q.shape[0]}")


if __name__ == "__main__":
    # o porco agora vem do PixelLab: ferramentas/tratar_pixellab.py
    # porco()
    # esqueleto()  # também vem do PixelLab agora
    itens()
