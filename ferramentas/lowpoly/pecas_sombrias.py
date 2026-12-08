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


# ---------------------------------------------------------------- 0.13.0
MURO_ALTO = 1.25


def _pedra_de_muro(p, rnd, mats, centro, tam):
    """Uma pedra aparelhada do muro: caixa com os cantos tremidos."""
    p.append(m.objeto("pedra", s.pedra(1.0, Vector(centro), tam, rnd.randrange(1000), 0.12), mats[rnd.randrange(len(mats))]))


def muro_poste():
    """Pilar do muro de pedra (no jogo os lances aparecem para cada vizinho)."""
    m.limpar()
    rnd = random.Random(41)
    mats = tons(PEDRA, "p")
    p = []
    for k in range(4):
        z = 0.16 + k * 0.31
        _pedra_de_muro(p, rnd, mats, (rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01), z), (0.21, 0.21, 0.17))
    p.append(m.objeto("capa", caixa((0.44, 0.44, 0.08), (0, 0, MURO_ALTO + 0.04)), s.mat("capa", "#5e6064")))
    ob = m.juntar("muro_poste", p)
    cozinhar(ob, None, "muro_poste")


def _partes_muro_braco(rnd, mats):
    p = []
    rejunte = s.mat("rejunte", "#4a4844")
    p.append(m.objeto("miolo", caixa((0.5, 0.26, MURO_ALTO - 0.05), (0.25, 0, (MURO_ALTO - 0.05) / 2)), rejunte))
    fileiras = 4
    alto = MURO_ALTO / fileiras
    for f in range(fileiras):
        x = 0.0 if f % 2 == 0 else -0.12
        while x < 0.5:
            a, b = max(x, 0.0), min(x + 0.25, 0.5)
            if b - a > 0.06:
                p.append(m.objeto("bloco", caixa((b - a - 0.03, 0.32, alto - 0.03), ((a + b) / 2, rnd.uniform(-0.01, 0.01), f * alto + alto / 2)), mats[rnd.randrange(len(mats))]))
            x += 0.25
    return p


def muro_braco():
    """Meio lance de muro: do pilar (x = 0) até a beira do bloco (x = 0,5)."""
    m.limpar()
    rnd = random.Random(42)
    ob = m.juntar("muro_braco", _partes_muro_braco(rnd, tons(PEDRA, "p")))
    cozinhar(ob, None, "muro_braco")


def muro():
    """Muro inteiro (ícone e prévia): pilar com os dois lances."""
    m.limpar()
    rnd = random.Random(43)
    mats = tons(PEDRA, "p")
    p = []
    for k in range(4):
        _pedra_de_muro(p, rnd, mats, (0, 0, 0.16 + k * 0.31), (0.21, 0.21, 0.17))
    p.append(m.objeto("capa", caixa((0.44, 0.44, 0.08), (0, 0, MURO_ALTO + 0.04)), s.mat("capa", "#5e6064")))
    for lado in (1, -1):
        for ob in _partes_muro_braco(rnd, mats):
            for v in ob.data.vertices:
                v.co.x *= lado
            p.append(ob)
    ob = m.juntar("muro", p)
    cozinhar(ob, None, "muro")


PORTA_LARG = 1.0
PORTA_ALTO = 2.05


def porta():
    """Parede de madeira com o vão da porta no meio (a folha é outra peça)."""
    m.limpar()
    rnd = random.Random(44)
    mats = tons(MADEIRA, "m")
    viga = s.mat("viga", "#4a3a2c")
    esp = 0.16
    p = []
    n = 5
    larg = L / n
    for i in range(n):
        x = (i - (n - 1) / 2) * larg
        if abs(x) < PORTA_LARG / 2:
            # sobre o vão: só um pedaço de tábua em cima
            alto = H - PORTA_ALTO
            p.append(m.objeto("tabua", caixa((larg - 0.025, esp * 0.7, alto), (x, 0, PORTA_ALTO + alto / 2)), mats[i % len(mats)]))
        else:
            p.append(m.objeto("tabua", caixa((larg - 0.025, esp * 0.7, H * rnd.uniform(0.98, 1.0)), (x, 0, H / 2)), mats[i % len(mats)]))
    for z in (0.12, H - 0.12):
        for lado in (-1, 1):
            a = PORTA_LARG / 2 + 0.06
            p.append(m.objeto("travessa", caixa((L / 2 - a, esp, 0.18), (lado * (a + (L / 2 - a) / 2), esp * 0.15, z)), viga))
    # batentes e verga
    for lado in (-1, 1):
        p.append(m.objeto("batente", caixa((0.12, esp * 1.2, PORTA_ALTO + 0.06), (lado * (PORTA_LARG / 2 + 0.06), 0, (PORTA_ALTO + 0.06) / 2)), viga))
    p.append(m.objeto("verga", caixa((PORTA_LARG + 0.36, esp * 1.25, 0.16), (0, 0, PORTA_ALTO + 0.08)), viga))
    ob = m.juntar("porta", p)
    cozinhar(ob, None, "porta")


def _partes_folha_porta(dx):
    rnd = random.Random(45)
    mats = tons(["#6f563f", "#634c38", "#77604a"], "f")
    viga = s.mat("viga", "#4a3a2c")
    ferro = s.mat("ferro", FERRO, 0.5, 0.6)
    p = []
    n = 4
    larg = (PORTA_LARG - 0.04) / n
    for i in range(n):
        p.append(m.objeto("tabua", caixa((larg - 0.015, 0.06, PORTA_ALTO - 0.04), (dx + 0.02 + larg * (i + 0.5), 0, PORTA_ALTO / 2)), mats[i % len(mats)]))
    for z in (0.35, PORTA_ALTO - 0.35):
        p.append(m.objeto("travessa", caixa((PORTA_LARG - 0.1, 0.05, 0.13), (dx + PORTA_LARG / 2, -0.05, z)), viga))
        p.append(m.objeto("dobradica", caixa((0.22, 0.07, 0.05), (dx + 0.1, -0.02, z)), ferro))
    comp = math.hypot(PORTA_LARG - 0.2, PORTA_ALTO - 0.8)
    p.append(m.objeto("diagonal", caixa((comp, 0.05, 0.1), (dx + PORTA_LARG / 2, -0.05, PORTA_ALTO / 2), ry=-math.atan2(PORTA_ALTO - 0.8, PORTA_LARG - 0.2)), viga))
    p.append(m.objeto("macaneta", caixa((0.05, 0.12, 0.05), (dx + PORTA_LARG - 0.12, 0.0, 1.0)), ferro))
    return p


def porta_folha():
    """A folha da porta: origem na dobradiça (x = 0), vai para +X."""
    m.limpar()
    ob = m.juntar("porta_folha", _partes_folha_porta(0.0))
    cozinhar(ob, None, "porta_folha")


def espinhos():
    """Armadilha de espinhos: estacas pontudas de madeira fincadas num
    quadrado de 1 bloco, tortas, com a ponta escurecida no fogo."""
    m.limpar()
    rnd = random.Random(46)
    mats = tons(MADEIRA, "m")
    ponta_m = s.mat("ponta", "#2a211a")
    base = s.mat("base", "#3e3025")
    p = [m.objeto("base", caixa((0.92, 0.92, 0.08), (0, 0, 0.04)), base)]
    for i in range(4):
        for j in range(4):
            x = -0.33 + i * 0.22 + rnd.uniform(-0.04, 0.04)
            y = -0.33 + j * 0.22 + rnd.uniform(-0.04, 0.04)
            alto = rnd.uniform(0.38, 0.55)
            inc = Vector((rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), 0))
            pts = [Vector((x, y, 0.05)), Vector((x, y, 0.05)) + Vector((0, 0, alto * 0.6)) + inc * 0.5]
            p.append(m.objeto("estaca", s.tubo(pts, [0.04, 0.034], 5, 0.05, 200 + i * 4 + j), mats[(i + j) % len(mats)]))
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=0.034, radius2=0.0, depth=alto * 0.4)
            m.bm_transformar(bm, Matrix.Translation(pts[1] + inc * 0.5 + Vector((0, 0, alto * 0.2))))
            p.append(m.objeto("ponta", s.facetado(bm), ponta_m))
    ob = m.juntar("espinhos", p)
    cozinhar(ob, None, "espinhos")


def fogueira():
    """Fogueira: roda de pedras, toras cruzadas em pirâmide e brasa no meio
    (as chamas são outra peça, para o jogo animar e apagar)."""
    m.limpar()
    rnd = random.Random(47)
    pedras = tons(PEDRA, "p")
    madeira = tons(["#4f3d2e", "#5a4634", "#463628"], "m")
    queimado = s.mat("queimado", "#1e1814")
    brasa = s.brilho("brasa", "#ff4a14", 2.5)
    cinza = s.mat("cinza", "#3a3836")
    p = []
    for i in range(10):
        a = i / 10 * math.tau
        p.append(m.objeto("pedra", s.pedra(0.11, Vector((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.06)), (1.2, 1.0, 0.8), 300 + i, 0.25), pedras[i % len(pedras)]))
    p.append(m.objeto("cinza", s.pedra(0.3, Vector((0, 0, 0.0)), (1, 1, 0.12), 310, 0.1), cinza))
    for i in range(6):
        a = i / 6 * math.tau + 0.3
        pe = Vector((math.cos(a) * 0.32, math.sin(a) * 0.32, 0.03))
        topo = Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, 0.48))
        meio = pe.lerp(topo, 0.55)
        p.append(m.objeto("tora", s.tubo([pe, meio], [0.05, 0.045], 6, 0.06, 320 + i), madeira[i % 3]))
        p.append(m.objeto("queimado", s.tubo([meio, topo], [0.045, 0.03], 6, 0.06, 330 + i), queimado))
    for i in range(5):
        p.append(m.objeto("brasa", s.pedra(0.05, Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), 0.05)), (1.2, 1, 0.6), 340 + i, 0.3), brasa))
    ob = m.juntar("fogueira", p)
    cozinhar(ob, None, "fogueira")


def _linguas(p, centro, escala, semente):
    rnd = random.Random(semente)
    fora = s.brilho("chama", "#ff6a1a", 3.0)
    meio = s.brilho("chama2", "#ffc03a", 4.0)
    dentro = s.brilho("chama3", "#fff2c0", 5.0)
    p.append(m.objeto("miolo", s.facetado(s.pedra(0.12 * escala, centro + Vector((0, 0, 0.08 * escala)), (1, 1, 1.1), semente, 0.15)), dentro))
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.2, 0.2)
        d = rnd.uniform(0.03, 0.12) * escala
        alto = rnd.uniform(0.3, 0.62) * escala
        raio = rnd.uniform(0.06, 0.1) * escala
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=raio, radius2=0.0, depth=alto)
        m.bm_transformar(bm, Matrix.Translation((0, 0, alto / 2)))
        m.bm_transformar(bm, Matrix.Rotation(0.2, 4, "X"))
        m.bm_transformar(bm, Matrix.Rotation(a, 4, "Z"))
        m.bm_transformar(bm, Matrix.Translation(centro + Vector((math.cos(a) * d, math.sin(a) * d, 0))))
        p.append(m.objeto("chama", s.facetado(bm), [fora, meio, fora, dentro][k % 4]))


def fogueira_chama():
    m.limpar()
    p = []
    _linguas(p, Vector((0, 0, 0.12)), 1.0, 350)
    ob = m.juntar("fogueira_chama", p)
    cozinhar(ob, None, "fogueira_chama")


def fornalha():
    """Fornalha de pedra: um forno baixo de pedras com boca em arco na
    frente (-Y), grelha e chaminé atrás."""
    m.limpar()
    rnd = random.Random(48)
    mats = tons(PEDRA, "p")
    escuro = s.mat("escuro", "#16120f")
    grelha = s.mat("grelha", FERRO, 0.5, 0.6)
    p = []
    # corpo de pedras empilhadas, 1 bloco de largura
    for f in range(5):
        z = 0.1 + f * 0.19
        for lado in range(4):
            for k in range(3):
                t = (k - 1) * 0.3
                if lado == 0 and f < 3 and abs(t) < 0.2:
                    continue  # a boca
                ang = lado * math.pi / 2
                c = Vector((math.cos(ang) * 0.4 - math.sin(ang) * t, math.sin(ang) * 0.4 + math.cos(ang) * t, z))
                c = Matrix.Rotation(-math.pi / 2, 3, "Z") @ c
                p.append(m.objeto("pedra", s.pedra(1.0, c, (0.17, 0.17, 0.11), rnd.randrange(1000), 0.12), mats[rnd.randrange(len(mats))]))
    p.append(m.objeto("tampo", caixa((0.98, 0.98, 0.12), (0, 0, 1.06)), mats[0]))
    p.append(m.objeto("fundo", caixa((0.6, 0.6, 0.5), (0, 0.08, 0.3)), escuro))
    for k in range(4):
        p.append(m.objeto("grelha", caixa((0.5, 0.03, 0.03), (0, -0.25 + k * 0.1, 0.58)), grelha))
    # chaminé
    for f in range(4):
        _pedra_de_muro(p, rnd, mats, (0, 0.28, 1.2 + f * 0.17), (0.16, 0.16, 0.1))
    ob = m.juntar("fornalha", p)
    cozinhar(ob, None, "fornalha")


def fornalha_fogo():
    m.limpar()
    p = []
    _linguas(p, Vector((0, 0.02, 0.18)), 0.55, 360)
    ob = m.juntar("fornalha_fogo", p)
    cozinhar(ob, None, "fornalha_fogo")


PECAS = {
    "muro_poste": muro_poste, "muro_braco": muro_braco, "muro": muro,
    "porta": porta, "porta_folha": porta_folha, "espinhos": espinhos,
    "fogueira": fogueira, "fogueira_chama": fogueira_chama, "fornalha": fornalha, "fornalha_fogo": fornalha_fogo,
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
