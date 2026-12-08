"""Peças de construção (piso, parede, teto e telhado; madeira e pedra) e as
peças do tamanho de um bloco (1 m): cerca e porteira de madeira.

Medidas da grade: L = 2,5 m de lado, H = 2,5 m de altura de parede.
Origem de cada peça (Blender, Z para cima):
  piso/teto: no meio do quadrado, com o topo da peça em z = 0
  parede: no meio da base, de pé de z = 0 a H, largura em X
  telhado: no meio do quadrado, base em z = 0 do lado -Y subindo até H/2 no +Y
  cerca/porteira: no meio do chão do bloco (1 m), de pé, ao comprido em X
  porteira_folha: origem na dobradiça (x = 0), a folha vai para +X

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


B = 1.0  ## lado de um bloco
ALTURA_CERCA = 1.45
VIGA = "#4a3a2c"
FERRO = "#2e2c2b"


def _mourao(x, alto, mats, rnd, grosso=0.13):
    """Mourão de cerca: tronco quadrado com a ponta chanfrada."""
    p = [m.objeto("mourao", caixa((grosso, grosso, alto - 0.08), (x, 0, (alto - 0.08) / 2), rz=rnd.uniform(-0.04, 0.04)), mats[rnd.randrange(len(mats))])]
    p.append(m.objeto("ponta", caixa((grosso * 0.72, grosso * 0.72, 0.1), (x, 0, alto - 0.05), rz=0.785), mats[0]))
    return p


def cerca():
    """Cerca de madeira de um bloco: dois mourões e três ripas pregadas."""
    m.limpar()
    rnd = random.Random(31)
    mats = tons(MADEIRA, "m")
    escura = tons(["#4f3d2e", "#463627", "#584433"], "e")
    prego = s.mat("prego", FERRO, 0.5, 0.6)
    p = []
    # um mourão no meio do bloco; as ripas vão de ponta a ponta, então uma
    # cerca emenda na outra sem dobrar mourão (um mourão a cada metro)
    p += _mourao(0.0, ALTURA_CERCA, escura, rnd, 0.15)
    for i, z in enumerate((0.38, 0.82, 1.24)):
        p.append(m.objeto("ripa", caixa((B, 0.05, 0.11), (0, 0.1, z + rnd.uniform(-0.015, 0.015))), mats[(i + 1) % len(mats)]))
        p.append(m.objeto("prego", caixa((0.03, 0.02, 0.03), (0.0, 0.13, z)), prego))
    ob = m.juntar("cerca", p)
    cozinhar(ob, None, "cerca")


def cerca_poste():
    """Só o mourão da cerca (no jogo os braços aparecem para cada vizinho)."""
    m.limpar()
    rnd = random.Random(31)
    escura = tons(["#4f3d2e", "#463627", "#584433"], "e")
    ob = m.juntar("cerca_poste", _mourao(0.0, ALTURA_CERCA, escura, rnd, 0.15))
    cozinhar(ob, None, "cerca_poste")


def cerca_braco():
    """Meio lance de cerca: as três ripas do mourão (x = 0) até a beira do
    bloco (x = 0,5), com um prego."""
    m.limpar()
    rnd = random.Random(34)
    mats = tons(MADEIRA, "m")
    prego = s.mat("prego", FERRO, 0.5, 0.6)
    p = []
    for i, z in enumerate((0.38, 0.82, 1.24)):
        p.append(m.objeto("ripa", caixa((B / 2 - 0.06, 0.05, 0.11), (B / 4 + 0.03, 0.0, z + rnd.uniform(-0.015, 0.015))), mats[(i + 1) % len(mats)]))
        p.append(m.objeto("prego", caixa((0.03, 0.065, 0.03), (0.1, 0.0, z)), prego))
    ob = m.juntar("cerca_braco", p)
    cozinhar(ob, None, "cerca_braco")


def porteira():
    """Os dois batentes da porteira (a folha é outra peça, que gira)."""
    m.limpar()
    ob = m.juntar("porteira", _partes_porteira())
    cozinhar(ob, None, "porteira")


def _partes_porteira():
    rnd = random.Random(32)
    escura = tons(["#4f3d2e", "#463627", "#584433"], "e")
    ferro = s.mat("ferro", FERRO, 0.5, 0.6)
    p = []
    for x in (-B / 2 + 0.07, B / 2 - 0.07):
        p += _mourao(x, ALTURA_CERCA + 0.12, escura, rnd, 0.15)
    # pinos da dobradiça (lado esquerdo) e o gancho do trinco (direito)
    for z in (0.35, 1.15):
        p.append(m.objeto("pino", caixa((0.05, 0.05, 0.1), (-B / 2 + 0.15, 0.0, z)), ferro))
    p.append(m.objeto("gancho", caixa((0.06, 0.04, 0.05), (B / 2 - 0.15, 0.06, 0.95)), ferro))
    return p


def porteira_folha():
    """A folha da porteira: tábuas deitadas num quadro, com a trava em Z (a
    marca da porteira de fazenda), dobradiças e trinco de ferro."""
    m.limpar()
    ob = m.juntar("porteira_folha", _partes_folha(0.0))
    cozinhar(ob, None, "porteira_folha")


def _partes_folha(dx):
    rnd = random.Random(33)
    mats = tons(MADEIRA, "m")
    viga = s.mat("viga", VIGA)
    ferro = s.mat("ferro", FERRO, 0.5, 0.6)
    larg = B - 0.32
    x0 = 0.03 + dx
    p = []
    # montantes nas duas pontas
    for x in (x0 + 0.04, x0 + larg - 0.04):
        p.append(m.objeto("montante", caixa((0.08, 0.06, 1.2), (x, 0, 0.72)), viga))
    # tábuas deitadas
    for i, z in enumerate((0.2, 0.52, 0.84, 1.16, 1.3)):
        if i == 4:
            break
        p.append(m.objeto("tabua", caixa((larg, 0.045, 0.13), (x0 + larg / 2, 0.035, z + rnd.uniform(-0.01, 0.01))), mats[i % len(mats)]))
    # trava em Z: diagonal de baixo da dobradiça até em cima do trinco
    comp = math.hypot(larg - 0.12, 0.96)
    p.append(m.objeto("diagonal", caixa((comp, 0.045, 0.1), (x0 + larg / 2, -0.035, 0.68), ry=-math.atan2(0.96, larg - 0.12)), viga))
    # dobradiças e trinco
    for z in (0.35, 1.15):
        p.append(m.objeto("dobradica", caixa((0.2, 0.065, 0.05), (x0 + 0.08, 0, z)), ferro))
    p.append(m.objeto("trinco", caixa((0.14, 0.03, 0.04), (x0 + larg + 0.02, 0.05, 0.95)), ferro))
    return p


def porteira_inteira():
    """Porteira fechada numa peça só (ícone, mão e prévia)."""
    m.limpar()
    p = _partes_porteira() + _partes_folha(-0.35)
    ob = m.juntar("porteira_inteira", p)
    cozinhar(ob, None, "porteira_inteira")


PECAS = {
    "porteira_inteira": porteira_inteira,
    "cerca": cerca,
    "cerca_poste": cerca_poste,
    "cerca_braco": cerca_braco,
    "porteira": porteira,
    "porteira_folha": porteira_folha,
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
