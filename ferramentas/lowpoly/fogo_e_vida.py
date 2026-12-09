"""Fogo e vida (Ex 0.28.0): minérios novos (enxofre, sílex), pólvora,
isqueiro, frutas, árvores de fruta e as árvores secas.

Itens: pega na origem, como em itens_sombrios.py. Árvores e peças do chão:
origem no chão, em pé (Z), como em flora_sombria.py.

Uso: python3 fogo_e_vida.py <pasta_de_saida> [peças...]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import itens_sombrios as it  # noqa: E402  (traz bpy, bmesh, modelos, sombrio)
from itens_sombrios import bmesh, m, s, Matrix, Vector, caixa, junta_e_cozinha, torrao  # noqa: E402
import flora_sombria as fl  # noqa: E402


# ------------------------------------------------------------------ minérios
def enxofre():
    def cristais():
        amarelo = [s.brilho("cr0", "#e8d040", 0.6), s.mat("cr1", "#d8c030", 0.5), s.mat("cr2", "#f0e070", 0.5)]
        rnd = random.Random(301)
        p = []
        for i in range(6):
            a = rnd.uniform(0, 6.28)
            base = Vector((math.cos(a) * 0.02, math.sin(a) * 0.02, 0.01))
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=0.012, radius2=0.0, depth=rnd.uniform(0.04, 0.07))
            m.bm_transformar(bm, Matrix.Rotation(rnd.uniform(-0.6, 0.6), 4, "X") @ Matrix.Rotation(rnd.uniform(-0.6, 0.6), 4, "Y"))
            m.bm_transformar(bm, Matrix.Translation(base + Vector((0, 0, 0.03))))
            p.append(m.objeto("cristal", s.facetado(bm), amarelo[i % 3]))
        return p
    torrao("enxofre", ["#8a7a3a", "#a89640", "#6e6236", "#c9b240"], semente=300, extra=cristais)


def silex():
    m.limpar()
    escuro = [s.mat("s0", "#2c2a30", 0.4), s.mat("s1", "#3a3640", 0.35), s.mat("s2", "#24222a", 0.4)]
    casca = s.mat("casca", "#c9c2b0", 0.95)
    ob = m.objeto("pedra", s.facetado(s.pedra(0.06, (0, 0, 0.0), (1.2, 0.85, 0.75), 310, 0.35)), escuro[0])
    for mt in escuro[1:] + [casca]:
        ob.data.materials.append(mt)
    rnd = random.Random(311)
    for f in ob.data.polygons:
        f.material_index = 3 if f.normal.z > 0.55 and rnd.random() < 0.7 else rnd.randrange(3)
    junta_e_cozinha("silex", [ob])


def polvora():
    """Saquinho de pano amarrado, com um pouco de pó preto derramado."""
    m.limpar()
    pano = s.mat("pano", "#5a4a3a")
    pano2 = s.mat("pano2", "#4a3c30")
    corda = s.mat("corda", "#b9a27c")
    po = s.mat("po", "#1e1c1e")
    p = [m.objeto("saco", s.facetado(s.pedra(0.055, (0, 0, 0.0), (1.0, 1.0, 1.1), 320, 0.18)), pano)]
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.02, radius2=0.035, depth=0.04)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.07)))
    p.append(m.objeto("boca", s.facetado(bm), pano2))
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.023, radius2=0.023, depth=0.012)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.055)))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
    p.append(m.objeto("corda", s.facetado(bm), corda))
    p.append(m.objeto("po", s.facetado(s.pedra(0.03, (0.04, -0.02, 0.085), (1.2, 1.0, 0.35), 321, 0.2)), po))
    junta_e_cozinha("polvora", p)


def polvora_chao():
    """O montinho de pólvora posto no chão (origem no chão)."""
    m.limpar()
    po = [s.mat("p0", "#1c1a1c"), s.mat("p1", "#2a272a"), s.mat("p2", "#151315")]
    rnd = random.Random(330)
    p = []
    for i in range(9):
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(0.0, 0.22)
        c = Vector((math.cos(a) * r, math.sin(a) * r, 0.0))
        p.append(m.objeto("po", s.facetado(s.pedra(rnd.uniform(0.07, 0.12), c, (1.3, 1.3, 0.28), 331 + i, 0.2)), po[i % 3]))
    ob = m.juntar("polvora_chao", p)
    fl.cozinhar(ob, None, "polvora_chao")


def isqueiro():
    """Fuzil de ferro em C com a lasca de sílex presa por uma tira de couro."""
    m.limpar()
    ferro = s.mat("ferro", "#5f6267", 0.45, 0.6)
    pedra = s.mat("silex", "#2e2b32", 0.4)
    couro = s.mat("couro", "#4a3628")
    pts = [(-0.05, 0, 0.0), (-0.055, 0, 0.03), (-0.035, 0, 0.05), (0.035, 0, 0.05), (0.055, 0, 0.03), (0.05, 0, 0.0)]
    p = [m.objeto("fuzil", s.tubo(pts, [0.006] * 6, 5, 0.0, 340), ferro)]
    p.append(m.objeto("barra", caixa((0.11, 0.012, 0.012), (0, 0, 0.0)), ferro))
    p.append(m.objeto("lasca", s.facetado(s.pedra(0.024, (0, 0.0, 0.085), (1.1, 0.6, 1.2), 341, 0.35)), pedra))
    p.append(m.objeto("tira", caixa((0.03, 0.02, 0.05), (0, 0, 0.045)), couro))
    junta_e_cozinha("isqueiro", p)


def fruta(nome, cor, cor2, forma):
    m.limpar()
    casca = s.mat("casca", cor, 0.6)
    casca2 = s.mat("casca2", cor2, 0.6)
    cabo = s.mat("cabo", "#4a3a26")
    folha = s.mat("folha", "#3d6a2e")
    ob = m.objeto("fruta", s.facetado(s.pedra(0.04, (0, 0, 0.0), forma, 350 + len(nome), 0.08)), casca)
    ob.data.materials.append(casca2)
    rnd = random.Random(352)
    for f in ob.data.polygons:
        if rnd.random() < 0.3:
            f.material_index = 1
    p = [ob]
    p.append(m.objeto("cabo", s.tubo([(0, 0, 0.035), (0.003, 0, 0.05), (0.006, 0, 0.06)], [0.004, 0.003, 0.002], 4, 0, 353), cabo))
    bm = s.pedra(0.016, (0.016, 0, 0.055), (1.6, 0.6, 0.2), 354, 0.1)
    p.append(m.objeto("folha", s.facetado(bm), folha))
    junta_e_cozinha(nome, p)


# ------------------------------------------------------------------ árvores
def arvore_de_fruta(nome, fruto, fruto2, folhas_cores, semente):
    m.limpar()
    casca = s.mat("casca", "#3a2e26")
    folhas = [s.mat("f%d" % i, c, 0.92) for i, c in enumerate(folhas_cores)]
    f1 = s.mat("fr1", fruto, 0.55)
    f2 = s.mat("fr2", fruto2, 0.55)
    partes = []
    pts = s.caminho((0, 0, 0), (0.08, 0.04, 1), 2.4, 5, 0.18, semente)
    raios = [0.3 - 0.03 * i for i in range(len(pts))]
    raios[0] = 0.38
    partes.append(m.objeto("tronco", s.tubo(pts, raios, 6, 0.15, semente + 1), casca))
    rnd = random.Random(semente + 2)
    pontas = []
    for i in range(5):
        a = i * 2 * math.pi / 5 + rnd.uniform(-0.3, 0.3)
        b = pts[rnd.randint(2, len(pts) - 1)]
        gp = s.caminho(b, (math.cos(a), math.sin(a), 0.7), rnd.uniform(1.3, 1.9), 3, 0.3, semente + 10 + i)
        partes.append(m.objeto("galho", s.tubo(gp, [0.12, 0.08, 0.05, 0.03], 5, 0.12, semente + 20 + i), casca))
        pontas.append(gp[-1])
    for k in range(4):
        a = k * 1.6 + 0.4
        rp = s.caminho((0, 0, 0.3), (math.cos(a), math.sin(a), -0.6), 0.9, 2, 0.2, semente + 30 + k)
        partes.append(m.objeto("raiz", s.tubo(rp, [0.16, 0.09, 0.03], 4, 0.2, semente + 40 + k), casca))
    # copa cheia e redonda
    centros = pontas + [pts[-1] + Vector((0, 0, 0.4))]
    copa = []
    for i, c in enumerate(centros):
        for j in range(3):
            off = Vector((rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), rnd.uniform(-0.2, 0.6)))
            r = rnd.uniform(0.85, 1.2)
            copa.append((c + off, r))
            partes.append(m.objeto("copa", s.tufo(r, c + off, (1.1, 1.1, 0.9), semente + 50 + i * 4 + j), folhas[(i + j) % len(folhas)]))
    # frutas penduradas na borda da copa
    for k in range(22):
        c, r = copa[rnd.randrange(len(copa))]
        a = rnd.uniform(0, 6.28)
        z = rnd.uniform(-0.5, 0.2)
        onde = c + Vector((math.cos(a) * r * 1.08, math.sin(a) * r * 1.08, z * r))
        partes.append(m.objeto("fruta", s.facetado(s.pedra(0.19, onde, (1, 1, 0.95), semente + 100 + k, 0.1)), f1 if k % 3 else f2))
    return m.juntar(nome, partes)


def macieira():
    return arvore_de_fruta("macieira", "#b0262a", "#c84a2e", ["#3c6a2e", "#467a34", "#355e2a", "#4f8238"], 400)


def laranjeira():
    return arvore_de_fruta("laranjeira", "#e8821e", "#f0a030", ["#2e5a2a", "#376832", "#284e24", "#3f7236"], 500)


def arvore_seca():
    """Árvore morta: tronco cinza, galhos pelados, sem folha."""
    m.limpar()
    casca = s.mat("casca", "#4a4440")
    casca2 = s.mat("casca2", "#5e5650")
    partes = []
    pts = s.caminho((0, 0, 0), (0.12, 0.05, 1), 5.5, 7, 0.25, 600)
    raios = [0.5 - 0.05 * i for i in range(len(pts))]
    raios[0] = 0.62
    partes.append(s.variar(m.objeto("tronco", s.tubo(pts, raios, 6, 0.2, 601), casca), ["#4a4440", "#3e3936", "#57504a"], 602))
    rnd = random.Random(603)
    for i in range(8):
        a = i * 2.4 + rnd.uniform(-0.3, 0.3)
        b = pts[rnd.randint(2, len(pts) - 1)]
        gp = s.caminho(b, (math.cos(a), math.sin(a), rnd.uniform(0.2, 0.9)), rnd.uniform(1.4, 2.6), 4, 0.45, 610 + i)
        partes.append(m.objeto("galho", s.tubo(gp, [0.14, 0.09, 0.05, 0.03, 0.01], 4, 0.15, 620 + i), casca2 if i % 2 else casca))
        for j in range(2):
            sp = s.caminho(gp[-2], (math.cos(a + j - 0.5), math.sin(a + j - 0.5), 0.6), 0.7, 2, 0.5, 640 + i * 2 + j)
            partes.append(m.objeto("ponta", s.tubo(sp, [0.04, 0.02, 0.006], 3, 0.1, 660 + i), casca2))
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.3
        rp = s.caminho((0, 0, 0.4), (math.cos(a), math.sin(a), -0.5), 1.2, 3, 0.25, 680 + k)
        rp[-1].z = min(rp[-1].z, -0.05)
        partes.append(m.objeto("raiz", s.tubo(rp, [0.24, 0.15, 0.08, 0.03], 5, 0.2, 690 + k), casca))
    return m.juntar("arvore_seca", partes)


def pinheiro_seco():
    m.limpar()
    casca = s.mat("casca", "#3e3532")
    seco = [s.mat("s0", "#5a4a32"), s.mat("s1", "#4a3e2c")]
    partes = []
    pts = s.caminho((0, 0, 0), (0.05, 0.02, 1), 7.0, 6, 0.06, 700)
    raios = [0.32 - 0.045 * i for i in range(len(pts))]
    raios[0] = 0.42
    partes.append(m.objeto("tronco", s.tubo(pts, raios, 5, 0.15, 701), casca))
    rnd = random.Random(702)
    for i in range(14):
        t = i / 13
        z = 1.2 + t * 5.4
        a = i * 2.39
        c = Vector((0.05 * z / 7, 0.02 * z / 7, z))
        comp = 1.6 * (1 - t) + 0.4
        gp = s.caminho(c, (math.cos(a), math.sin(a), -0.15), comp, 2, 0.3, 710 + i)
        partes.append(m.objeto("galho", s.tubo(gp, [0.05, 0.03, 0.008], 3, 0.1, 730 + i), seco[i % 2] if rnd.random() < 0.4 else casca))
    for k in range(4):
        a = k * 1.7
        rp = s.caminho((0, 0, 0.3), (math.cos(a), math.sin(a), -0.6), 0.8, 2, 0.2, 750 + k)
        partes.append(m.objeto("raiz", s.tubo(rp, [0.16, 0.08, 0.03], 4, 0.2, 760 + k), casca))
    return m.juntar("pinheiro_seco", partes)


ITENS = {
    "enxofre": enxofre, "silex": silex, "polvora": polvora, "isqueiro": isqueiro,
    "maca": lambda: fruta("maca", "#b0262a", "#d0603a", (1.0, 1.0, 0.92)),
    "laranja": lambda: fruta("laranja", "#e8821e", "#f0a838", (1.0, 1.0, 0.95)),
}
CHAO = {"polvora_chao": polvora_chao}
ARVORES = {"macieira": (macieira, 7.5), "laranjeira": (laranjeira, 7.0), "arvore_seca": (arvore_seca, 9.0), "pinheiro_seco": (pinheiro_seco, 13.0)}

if __name__ == "__main__":
    quais = sys.argv[2:] or list(ITENS) + list(CHAO) + list(ARVORES)
    for nome in quais:
        if nome in ITENS:
            ITENS[nome]()
        elif nome in CHAO:
            CHAO[nome]()
        else:
            f, alto = ARVORES[nome]
            ob = f()
            fl.cozinhar(ob, alto, nome)
            fl.versao_de_longe(ob, 0.3)
