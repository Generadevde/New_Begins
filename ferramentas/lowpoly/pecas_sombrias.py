"""Peças de construção (piso, parede, teto e telhado; madeira e pedra).

Medidas da grade: L = 2,5 m de lado, H = 2,5 m de altura de parede.
Origem de cada peça (Blender, Z para cima):
  piso/teto: no meio do quadrado, com o topo da peça em z = 0
  parede: no meio da base, de pé de z = 0 a H, largura em X
  telhado: no meio do quadrado, base em z = 0 do lado -Y subindo até H/2 no +Y

Uso: python3 pecas_sombrias.py <pasta_de_saida> [peças...]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # antes de bmesh
import bmesh
from mathutils import Matrix, Vector

import modelos as m
import sombrio as s
from flora_sombria import cozinhar
from itens_sombrios import caixa

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "pecas"
os.makedirs(SAIDA, exist_ok=True)
L = 2.5
H = 2.5
MADEIRA = ["#6b5440", "#5c4836", "#76604a", "#634c39", "#7a6248"]
PEDRA = ["#7a7c80", "#6c6e72", "#86888c", "#727068", "#65676b"]


def tons(nomes, base, aspereza=0.92):
    return [s.mat("%s%d" % (base, i), c, aspereza) for i, c in enumerate(nomes)]


def piso(nome, de_pedra, espessura):
    m.limpar()
    p = []
    rnd = random.Random(1 if de_pedra else 2)
    if de_pedra:
        mats = tons(PEDRA, "p")
        n = 3
        lado = L / n
        for i in range(n):
            for j in range(n):
                h = espessura * rnd.uniform(0.85, 1.0)
                p.append(m.objeto("laje", caixa((lado - 0.05, lado - 0.05, h), ((i - 1) * lado, (j - 1) * lado, -h / 2), rz=rnd.uniform(-0.02, 0.02)), mats[rnd.randrange(len(mats))]))
        rejunte = s.mat("rejunte", "#4a4844")
        p.append(m.objeto("base", caixa((L, L, espessura * 0.6), (0, 0, -espessura * 0.65)), rejunte))
    else:
        mats = tons(MADEIRA, "m")
        n = 5
        larg = L / n
        for i in range(n):
            h = espessura * 0.6
            p.append(m.objeto("tabua", caixa((larg - 0.03, L * rnd.uniform(0.97, 1.0), h), ((i - (n - 1) / 2) * larg, 0, -h / 2), rz=rnd.uniform(-0.01, 0.01)), mats[i % len(mats)]))
        viga = s.mat("viga", "#4a3a2c")
        for y in (-L / 2 + 0.15, L / 2 - 0.15):
            p.append(m.objeto("viga", caixa((L, 0.18, espessura * 0.4), (0, y, -espessura * 0.8)), viga))
    ob = m.juntar(nome, p)
    cozinhar(ob, None, nome)


def parede(nome, de_pedra):
    m.limpar()
    p = []
    rnd = random.Random(3 if de_pedra else 4)
    esp = 0.22 if de_pedra else 0.16
    if de_pedra:
        mats = tons(PEDRA, "p")
        rejunte = s.mat("rejunte", "#4a4844")
        p.append(m.objeto("miolo", caixa((L - 0.02, esp * 0.8, H - 0.02), (0, 0, H / 2)), rejunte))
        fileiras = 6
        alto = H / fileiras
        for f in range(fileiras):
            desloca = 0.0 if f % 2 == 0 else 0.5
            larg = L / 4
            x = -L / 2 - desloca * larg
            while x < L / 2 - 0.01:
                a = max(x, -L / 2)
                b = min(x + larg, L / 2)
                if b - a > 0.08:
                    p.append(m.objeto("bloco", caixa((b - a - 0.04, esp, alto - 0.04), ((a + b) / 2, rnd.uniform(-0.01, 0.01), f * alto + alto / 2)), mats[rnd.randrange(len(mats))]))
                x += larg
    else:
        mats = tons(MADEIRA, "m")
        n = 5
        larg = L / n
        for i in range(n):
            p.append(m.objeto("tabua", caixa((larg - 0.025, esp * 0.7, H * rnd.uniform(0.98, 1.0)), ((i - (n - 1) / 2) * larg, 0, H / 2)), mats[i % len(mats)]))
        viga = s.mat("viga", "#4a3a2c")
        for z in (0.12, H - 0.12):
            p.append(m.objeto("travessa", caixa((L, esp, 0.18), (0, esp * 0.15, z)), viga))
        p.append(m.objeto("diagonal", caixa((0.12, esp * 0.9, H * 1.2), (0, esp * 0.2, H / 2), ry=math.atan2(L - 0.3, H - 0.3)), viga))
    ob = m.juntar(nome, p)
    cozinhar(ob, None, nome)


def telhado(nome, de_pedra):
    m.limpar()
    p = []
    rnd = random.Random(5 if de_pedra else 6)
    subida = H / 2
    comprimento = math.hypot(L, subida)
    angulo = math.atan2(subida, L)
    mats = tons(["#55575c", "#4b4d52", "#5f6166", "#505258"] if de_pedra else ["#4a3528", "#563e2e", "#3f2d22", "#5c4433"], "t")
    base = s.mat("base", "#3a2c22" if not de_pedra else "#3c3e42")
    # tábua de baixo inclinada
    p.append(m.objeto("base", caixa((L, comprimento, 0.06), (0, 0, subida / 2 - 0.05), rx=angulo), base))
    # fileiras de telhas/lascas sobrepostas
    fileiras = 6
    for f in range(fileiras):
        t = (f + 0.5) / fileiras
        y = -L / 2 + t * L
        z = t * subida + 0.03
        n = 7
        for i in range(n):
            x = -L / 2 + (i + 0.5 + (0.5 if f % 2 else 0.0)) * (L / n)
            if x > L / 2 - 0.05:
                continue
            p.append(m.objeto("telha", caixa((L / n - 0.02, comprimento / fileiras * 1.25, 0.05), (x, y, z), rx=angulo + rnd.uniform(-0.04, 0.04), rz=rnd.uniform(-0.03, 0.03)), mats[rnd.randrange(len(mats))]))
    ob = m.juntar(nome, p)
    cozinhar(ob, None, nome)


PECAS = {
    "piso_madeira": lambda: piso("piso_madeira", False, 0.22),
    "parede_madeira": lambda: parede("parede_madeira", False),
    "teto_madeira": lambda: piso("teto_madeira", False, 0.14),
    "telhado_madeira": lambda: telhado("telhado_madeira", False),
    "piso_pedra": lambda: piso("piso_pedra", True, 0.25),
    "parede_pedra": lambda: parede("parede_pedra", True),
    "teto_pedra": lambda: piso("teto_pedra", True, 0.16),
    "telhado_pedra": lambda: telhado("telhado_pedra", True),
}

if __name__ == "__main__":
    for nome in sys.argv[2:] or list(PECAS):
        PECAS[nome]()
