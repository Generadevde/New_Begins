"""Converte um personagem exportado do PixelLab (o .zip da API) para os
arquivos que o VisualDoSer lê: <pasta>/<conjunto>_NN.png.

Cada conjunto é recortado pela caixa que cobre todos os seus quadros, para a
animação não tremer, com os pés na borda de baixo.

Direções do PixelLab -> vistas do jogo (o lado esquerdo é espelhado no jogo):
  south = frente, south-east = três-quartos de frente, east = lado,
  north-east = três-quartos de costas, north = costas.

Uso: python3 ferramentas/tratar_pixellab.py <pasta_do_zip_aberto> <especie>
"""
import glob
import os
import shutil
import sys

from PIL import Image

VISTAS = {
    "south": "frente",
    "south-east": "tres_quartos_frente",
    "east": "lado",
    "north-east": "tres_quartos_costas",
    "north": "costas",
}

## Por espécie: pasta da animação no zip do PixelLab (o nome vem da
## descrição pedida, por isso aceita *) -> nome no jogo, e conjuntos que repetem
## a pose parada (enquanto não há animação própria). quadros = cópias.
ESPECIES = {
    "porco": {
        "animacoes": {"*walking*": "andar"},  # pasta da animação no zip (aceita *)
        "quadros_por_animacao": 8,
        "copias_paradas": {"comer": 8, "dano": 8},
    },
}


def caixa_comum(imagens):
    caixas = [i.getbbox() for i in imagens if i.getbbox()]
    return (min(c[0] for c in caixas), min(c[1] for c in caixas),
            max(c[2] for c in caixas), max(c[3] for c in caixas))


def gravar(imagens, destino, conjunto):
    caixa = caixa_comum(imagens)
    for n, im in enumerate(imagens):
        im.crop(caixa).save(os.path.join(destino, "%s_%02d.png" % (conjunto, n + 1)))


def main():
    origem, especie = sys.argv[1], sys.argv[2]
    regras = ESPECIES[especie]
    raiz = os.path.join(os.path.dirname(__file__), "..")
    destino = os.path.join(raiz, "arte", "seres", especie)
    if os.path.isdir(destino):
        shutil.rmtree(destino)
    os.makedirs(destino)

    for direcao, vista in VISTAS.items():
        parado = Image.open(os.path.join(origem, "Idle", "rotations", direcao + ".png")).convert("RGBA")
        gravar([parado], destino, "parado_" + vista)
        for de, para in regras["animacoes"].items():
            quadros = sorted(glob.glob(os.path.join(origem, "Idle", "animations", de, direcao, "*.png")))
            quadros = quadros[: regras["quadros_por_animacao"]]
            gravar([Image.open(q).convert("RGBA") for q in quadros], destino, para + "_" + vista)
        if vista == "lado":
            for conjunto, copias in regras["copias_paradas"].items():
                gravar([parado] * copias, destino, conjunto + "_lado")
    print("pronto:", len(os.listdir(destino)), "arquivos em", destino)


if __name__ == "__main__":
    main()
