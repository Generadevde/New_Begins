"""Lavoura do New Begins (Co 0.26.0): as plantas em 4 idades, os frutos da
rama, as sementes, a colheita, o pão e as enxadas.

Plantas e frutos: origem no chão, em pé (Z). Itens: pega na origem, como em
itens_sombrios.py.

Uso: python3 lavoura.py <pasta_de_saida> [peças...]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import itens_sombrios as it  # noqa: E402  (traz bpy, bmesh, modelos, sombrio)
from itens_sombrios import bmesh, m, s, Matrix, Vector, caixa, junta_e_cozinha, em_ferro  # noqa: E402


def folha(base, rumo, comp, larg, curva, mat, sem):
    """Folha comprida e fina (milho, trigo): uma tira que dobra para baixo."""
    rnd = random.Random(sem)
    bm = bmesh.new()
    lado = Vector((-rumo.y, rumo.x, 0)).normalized() * larg
    n = 4
    vs = []
    for i in range(n + 1):
        t = i / n
        p = base + rumo * comp * t + Vector((0, 0, comp * (0.55 * t - curva * t * t)))
        w = lado * (1.0 - t) * (0.6 + 0.4 * math.sin(t * math.pi + 0.3))
        vs.append((bm.verts.new(p - w), bm.verts.new(p + w)))
    for i in range(n):
        bm.faces.new((vs[i][0], vs[i][1], vs[i + 1][1], vs[i + 1][0]))
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.004
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
    return m.objeto("folha", s.facetado(bm), mat)


# ------------------------------------------------------------------ milho
def milho(k):
    m.limpar()
    verde = [s.mat("v0", "#4f7a32"), s.mat("v1", "#5f8c3a"), s.mat("v2", "#43692b")]
    if k == 3:
        verde = [s.mat("v0", "#7b8a3a"), s.mat("v1", "#8c9644"), s.mat("v2", "#6a7832")]
    alto = [0.25, 0.75, 1.25, 1.6][k]
    p = [m.objeto("caule", s.tubo([(0, 0, 0), (0.01, 0, alto * 0.5), (-0.01, 0.005, alto)], [0.025, 0.02, 0.012], 5, 0.05, 1), verde[0])]
    nfolhas = [3, 5, 7, 8][k]
    for i in range(nfolhas):
        a = i * 2.4
        z = alto * (0.12 + 0.75 * i / max(nfolhas, 1))
        rumo = Vector((math.cos(a), math.sin(a), 0))
        p.append(folha(Vector((0, 0, z)), rumo, alto * 0.45 + 0.1, 0.035, 0.7, verde[i % 3], 10 + i))
    if k >= 2:
        # pendão no alto
        pendao = s.mat("pendao", "#c9a95a" if k == 3 else "#9fae5a")
        for i in range(5):
            a = i * 1.26
            p.append(m.objeto("pendao", s.tubo([(0, 0, alto), (math.cos(a) * 0.08, math.sin(a) * 0.08, alto + 0.14)], [0.006, 0.003], 3, 0, 20 + i), pendao))
    if k == 3:
        palha = s.mat("palha", "#b7b36a")
        grao = s.mat("grao", "#f0c33c")
        for i, (a, z) in enumerate(((0.4, 0.75), (3.6, 0.95))):
            c = Vector((math.cos(a) * 0.07, math.sin(a) * 0.07, z))
            ob = s.pedra(0.055, c, (0.85, 0.85, 2.2), 30 + i, 0.08)
            p.append(m.objeto("espiga", s.facetado(ob), grao))
            p.append(m.objeto("palha", s.facetado(s.pedra(0.06, c + Vector((0, 0, -0.05)), (0.9, 0.9, 1.8), 40 + i, 0.1)), palha))
    junta_e_cozinha("milho_%d" % k, p)


# ------------------------------------------------------------------ trigo
def trigo(k):
    m.limpar()
    maduro = k == 3
    caules = [s.mat("c0", "#c8a64a" if maduro else "#6f8f3a"), s.mat("c1", "#d8b85a" if maduro else "#7fa045")]
    espiga = s.mat("espiga", "#e2c060" if maduro else "#9cb85a")
    alto = [0.15, 0.35, 0.6, 0.75][k]
    rnd = random.Random(k)
    p = []
    for i in range(11):
        x, y = rnd.uniform(-0.22, 0.22), rnd.uniform(-0.22, 0.22)
        h = alto * rnd.uniform(0.8, 1.1)
        incl = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * 0.06
        topo = Vector((x, y, h)) + incl
        p.append(m.objeto("caule", s.tubo([(x, y, 0), topo], [0.008, 0.005], 3, 0, 50 + i), caules[i % 2]))
        if k >= 2:
            p.append(m.objeto("espiga", s.facetado(s.pedra(0.022, topo + Vector((0, 0, 0.05)), (0.8, 0.8, 2.6), 60 + i, 0.1)), espiga))
    junta_e_cozinha("trigo_%d" % k, p)


# ------------------------------------------------------------------ rama (abóbora e melancia)
def rama(k, qual):
    m.limpar()
    if qual == "abobora":
        tons = ["#4d7a30", "#5c8a38", "#43692a"]
    else:
        tons = ["#3f7040", "#4c7f48", "#365e38"]
    verde = [s.mat("v%d" % i, c) for i, c in enumerate(tons)]
    flor = s.mat("flor", "#f2c23a" if qual == "abobora" else "#e8d84a")
    raio = [0.12, 0.28, 0.42, 0.52][k]
    rnd = random.Random(7 + k)
    p = []
    n = [3, 5, 8, 10][k]
    for i in range(n):
        a = i * 2.39 + rnd.uniform(-0.2, 0.2)
        r = raio * rnd.uniform(0.5, 1.0)
        c = Vector((math.cos(a) * r, math.sin(a) * r, 0.05 + rnd.uniform(0, 0.08) * (k + 1) / 4))
        # folha larga: um disco amassado
        bm = s.pedra(0.07 + 0.02 * k, c, (1.3, 1.1, 0.25), 70 + i, 0.25)
        p.append(m.objeto("folha", s.facetado(bm), verde[i % 3]))
        p.append(m.objeto("talo", s.tubo([(0, 0, 0.02), (c.x * 0.6, c.y * 0.6, c.z + 0.04), (c.x, c.y, c.z)], [0.008, 0.007, 0.006], 3, 0, 90 + i), verde[2]))
    if k >= 2:
        for i in range(2 + k):
            a = i * 1.7 + 0.5
            c = Vector((math.cos(a) * raio * 0.7, math.sin(a) * raio * 0.7, 0.14))
            p.append(m.objeto("flor", s.facetado(s.pedra(0.03, c, (1, 1, 0.6), 100 + i, 0.2)), flor))
    junta_e_cozinha("rama_%s_%d" % (qual, k), p)


def abobora_fruto(nome="abobora_fruto", escala=1.0):
    m.limpar()
    tons = [s.mat("a0", "#d9772a"), s.mat("a1", "#c4651e"), s.mat("a2", "#e8893a")]
    talo = s.mat("talo", "#5b6b2a")
    p = []
    r = 0.36 * escala
    for i in range(8):
        a = i * math.pi / 4
        c = Vector((math.cos(a) * r * 0.45, math.sin(a) * r * 0.45, r * 0.75))
        p.append(m.objeto("gomo", s.facetado(s.pedra(r * 0.62, c, (0.75, 0.75, 1.0), 110 + i, 0.08)), tons[i % 3]))
    p.append(m.objeto("talo", s.tubo([(0, 0, r * 1.35), (0.02 * escala, 0.01, r * 1.6), (0.06 * escala, 0, r * 1.7)], [0.035 * escala, 0.028 * escala, 0.02 * escala], 5, 0, 120), talo))
    junta_e_cozinha(nome, p)


def melancia_fruto(nome="melancia_fruto", escala=1.0):
    m.limpar()
    claro = s.mat("claro", "#5e9a3e")
    escuro = s.mat("escuro", "#2e5a26")
    bm = s.pedra(0.3 * escala, (0, 0, 0.27 * escala), (1.35, 1.0, 0.9), 130, 0.04)
    ob = m.objeto("melancia", s.facetado(bm), claro)
    ob.data.materials.append(escuro)
    listras = []
    # listras escuras pelo comprido
    for f in ob.data.polygons:
        c = f.center
        a = math.atan2(c.z - 0.27 * escala, c.y)
        if math.sin(a * 5.0) > 0.25:
            f.material_index = 1
    for i in range(6):
        a = i * math.pi / 3
        y, z = math.cos(a) * 0.29 * escala, 0.27 * escala + math.sin(a) * 0.26 * escala
        lista = s.tubo([(-0.36 * escala, y * 0.55, 0.27 * escala + (z - 0.27 * escala) * 0.55), (0, y, z), (0.36 * escala, y * 0.55, 0.27 * escala + (z - 0.27 * escala) * 0.55)],
                       [0.03 * escala, 0.045 * escala, 0.03 * escala], 4, 0.0, 132 + i)
        it_ob = m.objeto("listra", lista, escuro)
        it_ob.scale = (1, 1, 1)
        ob_l = it_ob
        for v in ob_l.data.vertices:
            v.co = v.co + (v.co - Vector((v.co.x, 0, 0.27 * escala))).normalized() * 0.0
        listras.append(ob_l)
    p = listras + [ob, m.objeto("talo", s.tubo([(0.4 * escala, 0, 0.3 * escala), (0.47 * escala, 0, 0.34 * escala)], [0.02, 0.015], 4, 0, 131), s.mat("talo", "#5b6b2a"))]
    junta_e_cozinha(nome, p)


# ------------------------------------------------------------------ itens
def semente(qual):
    m.limpar()
    cores = {"milho": ["#f0c33c", "#e0aa2a"], "trigo": ["#d8b866", "#c9a650"], "abobora": ["#efe6c8", "#ddd2ae"], "melancia": ["#2a2422", "#3a302c"]}[qual]
    mats = [s.mat("s0", cores[0]), s.mat("s1", cores[1])]
    rnd = random.Random(hash(qual) % 100)
    p = []
    forma = {"milho": (1, 0.8, 0.7), "trigo": (0.7, 0.7, 1.5), "abobora": (1.4, 0.4, 1.0), "melancia": (1.2, 0.45, 0.85)}[qual]
    for i in range(7):
        c = (rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), rnd.uniform(0, 0.02))
        p.append(m.objeto("grao", s.facetado(s.pedra(0.014, c, forma, 140 + i, 0.15)), mats[i % 2]))
    junta_e_cozinha("semente_" + qual, p)


def milho_item(assado=False):
    m.limpar()
    grao = s.mat("grao", "#b88a2a" if assado else "#f0c33c")
    queimado = s.mat("queimado", "#5a3a1a")
    palha = s.mat("palha", "#b7b36a")
    ob = m.objeto("espiga", s.facetado(s.pedra(0.045, (0, 0, 0.0), (0.85, 0.85, 2.6), 150, 0.06)), grao)
    p = [ob]
    if assado:
        ob.data.materials.append(queimado)
        rnd = random.Random(151)
        for f in ob.data.polygons:
            if rnd.random() < 0.35:
                f.material_index = 1
    else:
        for i, lado in enumerate((1, -1)):
            p.append(m.objeto("palha", s.facetado(s.pedra(0.04, (lado * 0.03, 0, -0.04), (0.6, 0.9, 2.0), 152 + i, 0.15)), palha))
    junta_e_cozinha("milho_assado" if assado else "milho", p)


def trigo_item():
    m.limpar()
    caule = s.mat("caule", "#d8b85a")
    espiga = s.mat("espiga", "#e8c868")
    corda = s.mat("corda", "#8a6a3a")
    p = []
    rnd = random.Random(160)
    for i in range(9):
        a = rnd.uniform(-0.2, 0.2)
        b = rnd.uniform(-0.2, 0.2)
        topo = Vector((a * 0.25, b * 0.25, 0.22))
        p.append(m.objeto("caule", s.tubo([(a * 0.04, b * 0.04, -0.15), (0, 0, 0.0), topo], [0.005, 0.005, 0.004], 3, 0, 161 + i), caule))
        p.append(m.objeto("espiga", s.facetado(s.pedra(0.018, topo + Vector((0, 0, 0.04)), (0.8, 0.8, 2.5), 170 + i, 0.1)), espiga))
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.028, radius2=0.028, depth=0.025)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
    p.append(m.objeto("corda", s.facetado(bm), corda))
    junta_e_cozinha("trigo", p)


def pao(cru=False):
    m.limpar()
    massa = s.mat("massa", "#e2d2a8" if cru else "#c07a32")
    topo = s.mat("topo", "#eee2c0" if cru else "#9a5a22")
    corte = s.mat("corte", "#d8c49a" if cru else "#e8c88a")
    bm = s.pedra(0.09, (0, 0, 0.0), (1.5, 0.95, 0.65), 180, 0.08)
    ob = m.objeto("pao", s.facetado(bm), massa)
    ob.data.materials.append(topo)
    for f in ob.data.polygons:
        if f.center.z > 0.02:
            f.material_index = 1
    p = [ob]
    for i in range(3):
        x = -0.06 + i * 0.06
        p.append(m.objeto("corte", caixa((0.01, 0.06, 0.008), (x, 0, 0.052), rz=0.5), corte))
    junta_e_cozinha("pao_cru" if cru else "pao", p)


def abobora_assada():
    m.limpar()
    casca = s.mat("casca", "#a8521a")
    polpa = s.mat("polpa", "#f0a040")
    tostado = s.mat("tostado", "#7a3a12")
    bm = bmesh.new()
    pts = [(0, 0), (0.12, 0.02), (0.1, 0.06), (0.0, 0.08)]
    vs_baixo = [bm.verts.new((x, y, 0)) for x, y in pts]
    vs_cima = [bm.verts.new((x, y, 0.05)) for x, y in pts]
    bm.faces.new(vs_baixo)
    bm.faces.new(list(reversed(vs_cima)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((vs_baixo[i], vs_baixo[j], vs_cima[j], vs_cima[i]))
    ob = m.objeto("fatia", s.facetado(bm), polpa)
    p = [ob, m.objeto("casca", caixa((0.12, 0.012, 0.05), (0.06, 0.075, 0.025), rz=0.2), casca),
         m.objeto("tostado", caixa((0.08, 0.04, 0.005), (0.05, 0.03, 0.052)), tostado)]
    junta_e_cozinha("abobora_assada", p)


def enxada(material):
    """Enxada: cabo comprido e a lâmina de lado, virada para baixo e para a frente."""
    m.limpar()
    madeira = s.mat("cabo", "#5a4633")
    if material == "madeira":
        lamina = s.mat("lamina", "#6b5038")
        fio = s.mat("fio", "#7a5c40")
    else:
        lamina = s.mat("lamina", "#4a4c51", 0.8)
        fio = s.mat("fio", "#6a6d72", 0.6)
    couro = s.mat("couro", "#3a3028")
    resina = s.brilho("resina", "#4fd86a", 0.9)
    p = [m.objeto("cabo", s.tubo([(0, 0, -0.3), (0.004, 0, 0.2), (-0.003, 0, 0.66)], [0.02, 0.019, 0.018], 6, 0.08, 1), madeira)]
    # lâmina: placa larga presa no topo, apontando para a frente (+Y) e um pouco para baixo
    perfil = [(-0.07, 0.0), (0.07, 0.0), (0.08, 0.1), (0.06, 0.16), (-0.06, 0.16), (-0.08, 0.1)]
    bm = m.bm_perfil(perfil, 0.016)
    rnd = random.Random(200)
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-1, 1), 0, rnd.uniform(-1, 1))) * 0.003
    m.bm_transformar(bm, Matrix.Rotation(-math.pi / 2 + 0.25, 4, "X"))
    m.bm_transformar(bm, Matrix.Translation((0, 0.01, 0.66)))
    p.append(m.objeto("lamina", s.facetado(bm), lamina))
    p.append(m.objeto("fio", caixa((0.15, 0.02, 0.012), (0, 0.16, 0.62), rx=0.25), fio))
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.028, radius2=0.028, depth=0.03)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.63)))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
    p.append(m.objeto("amarra", s.facetado(bm), couro))
    if material != "madeira":
        p.append(m.objeto("resina", s.pedra(0.012, (0.025, -0.02, 0.64), (1, 0.6, 1.5), 9, 0.2), resina))
    junta_e_cozinha("enxada_" + material, p)


PECAS = {}
for _k in range(4):
    PECAS["milho_%d" % _k] = (lambda k=_k: milho(k))
    PECAS["trigo_%d" % _k] = (lambda k=_k: trigo(k))
    PECAS["rama_abobora_%d" % _k] = (lambda k=_k: rama(k, "abobora"))
    PECAS["rama_melancia_%d" % _k] = (lambda k=_k: rama(k, "melancia"))
PECAS.update({
    "abobora_fruto": abobora_fruto, "melancia_fruto": melancia_fruto,
    "semente_milho": lambda: semente("milho"), "semente_trigo": lambda: semente("trigo"),
    "semente_abobora": lambda: semente("abobora"), "semente_melancia": lambda: semente("melancia"),
    "milho": lambda: milho_item(False), "milho_assado": lambda: milho_item(True), "trigo": trigo_item,
    "pao_cru": lambda: pao(True), "pao": lambda: pao(False),
    "abobora": lambda: abobora_fruto("abobora", 0.38), "abobora_assada": abobora_assada,
    "melancia": lambda: melancia_fruto("melancia", 0.4),
    "enxada_madeira": lambda: enxada("madeira"), "enxada_pedra": lambda: enxada("pedra"),
    "enxada_ferro": em_ferro(lambda: enxada("pedra"), "enxada_ferro"),
})

if __name__ == "__main__":
    for nome in sys.argv[2:] or list(PECAS):
        PECAS[nome]()
