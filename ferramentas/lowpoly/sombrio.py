"""Estilo sombrio (dark facetado) do New Begins, com a vibe do Celestia:
cores apagadas e frias, fundo escuro, poucos pontos de luz quentes ou estranhos,
formas tortas e gastas.

Uso: python3 sombrio.py <pasta_de_saida>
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

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "saida_sombrio"
os.makedirs(SAIDA, exist_ok=True)


# ---------------------------------------------------------------- materiais
def lin(cor):
    """Hex (sRGB, como a gente escolhe a cor) para o linear que o Blender usa."""
    c = m.cor_hex(cor)
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c[:3]) + (1.0,)


def mat(nome, cor, aspereza=0.92, metal=0.0):
    x = m.mat_cor(nome, lin(cor), aspereza)
    x.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = metal
    return x


def brilho(nome, cor, forca):
    x = m.mat_cor(nome, lin(cor), 0.6)
    b = x.node_tree.nodes["Principled BSDF"]
    b.inputs["Emission Color"].default_value = lin(cor)
    b.inputs["Emission Strength"].default_value = forca
    return x


def facetado(bm):
    """Divide os quads em triângulos: dá o ar facetado irregular."""
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return bm


def variar(ob, cores, semente=0, aspereza=0.9):
    """Cada face pega um tom um pouco diferente: realça as facetas."""
    rnd = random.Random(semente)
    base = len(ob.data.materials)
    for i, c in enumerate(cores):
        ob.data.materials.append(mat("%s_v%d" % (ob.name, i), c, aspereza))
    for p in ob.data.polygons:
        if rnd.random() < 0.55:
            p.material_index = base + rnd.randrange(len(cores))
    return ob


# ---------------------------------------------------------------- tubo torto
def tubo(pontos, raios, lados, tremor=0.0, semente=0, fechar=True):
    """Tubo que segue uma linha de pontos, com anéis de raio variável."""
    rnd = random.Random(semente)
    bm = bmesh.new()
    aneis = []
    n = len(pontos)
    ref = Vector((0.31, 0.77, 0.12)).normalized()
    for i, p in enumerate(pontos):
        p = Vector(p)
        a = Vector(pontos[max(i - 1, 0)])
        b = Vector(pontos[min(i + 1, n - 1)])
        t = (b - a).normalized()
        u = t.cross(ref).normalized()
        v = t.cross(u).normalized()
        anel = []
        for k in range(lados):
            ang = 2 * math.pi * k / lados + i * 0.35
            r = raios[i] * (1 + rnd.uniform(-tremor, tremor))
            anel.append(bm.verts.new(p + (u * math.cos(ang) + v * math.sin(ang)) * r))
        aneis.append(anel)
    for i in range(n - 1):
        for k in range(lados):
            k2 = (k + 1) % lados
            bm.faces.new((aneis[i][k], aneis[i][k2], aneis[i + 1][k2], aneis[i + 1][k]))
    if fechar:
        bm.faces.new(list(reversed(aneis[0])))
        bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return facetado(bm)


def caminho(inicio, direcao, comprimento, passos, curva, semente):
    """Linha que vai torcendo de leve a cada passo."""
    rnd = random.Random(semente)
    p = Vector(inicio)
    d = Vector(direcao).normalized()
    pts = [p.copy()]
    for _ in range(passos):
        d = (d + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.4, 0.6))) * curva).normalized()
        p = p + d * (comprimento / passos)
        pts.append(p.copy())
    return pts


def pedra(raio, centro, escala, semente, tremor=0.25):
    bm = m.bm_esfera(raio, 1, Vector(centro), escala, tremor=tremor, semente=semente)
    return bm


def tufo(raio, centro, escala, semente, tremor=0.22):
    """Tufo de folhas: esfera facetada que treme só para fora/para dentro,
    assim fica redonda e irregular, sem virar caixote."""
    rnd = random.Random(semente)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=raio)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-tremor, tremor)
        v.co = Vector((v.co.x * escala[0], v.co.y * escala[1], v.co.z * escala[2]))
    m.bm_transformar(bm, Matrix.Rotation(rnd.uniform(0, 6.28), 4, "Z"))
    m.bm_transformar(bm, Matrix.Translation(Vector(centro)))
    return bm


# ---------------------------------------------------------------- árvore
def arvore():
    m.limpar()
    casca = mat("casca", "#2f2826")
    casca_clara = mat("casca2", "#433a36")
    folhas = [mat("f%d" % i, c, 0.95) for i, c in enumerate(["#26332a", "#2e3d2c", "#364332", "#222c24", "#3b3a30"])]
    musgo = mat("musgo", "#4d5a3a")
    fungo = brilho("fungo", "#2fd89a", 1.4)
    partes = []
    # tronco torto, inclinado
    pts = caminho((0, 0, 0), (0.15, 0.05, 1), 4.2, 7, 0.22, 3)
    raios = [0.55 - 0.035 * i for i in range(len(pts))]
    raios[0] = 0.7
    partes.append(variar(m.objeto("tronco", tubo(pts, raios, 6, 0.18, 1), casca), ["#3a302c", "#262120", "#35302f"], 1))
    topo = pts[-1]
    # galhos: alguns com folha, outros secos
    galhos = []
    for i, (base_i, dire, comp, seco) in enumerate([
            (4, (1, 0.3, 0.7), 2.4, False), (5, (-1, -0.2, 0.8), 2.2, False), (6, (0.2, 1, 0.9), 1.8, False),
            (7, (-0.3, -1, 0.6), 1.9, False), (3, (1, -0.8, 0.3), 2.0, True), (5, (-0.6, 0.9, 0.2), 1.7, True)]):
        b = pts[base_i]
        gp = caminho(b, dire, comp, 4, 0.35, 10 + i)
        gr = [raios[base_i] * 0.45 * (1 - j / 5) + 0.02 for j in range(len(gp))]
        partes.append(m.objeto("galho", tubo(gp, gr, 5, 0.15, 20 + i), casca_clara if seco else casca))
        if seco:
            # pontinhas secas
            for j in range(2):
                sp = caminho(gp[-2], Vector(dire) + Vector((0, 0, 0.8 * (j - 0.3))), 0.7, 2, 0.5, 40 + i * 3 + j)
                partes.append(m.objeto("ponta", tubo(sp, [0.05, 0.03, 0.01], 4, 0.1, 50 + i), casca_clara))
        else:
            galhos.append(gp[-1])
    # raízes que agarram o chão
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.3
        rp = caminho((0, 0, 0.5), (math.cos(a), math.sin(a), -0.5), 1.4, 3, 0.2, 60 + k)
        rp[-1].z = min(rp[-1].z, -0.05)
        partes.append(m.objeto("raiz", tubo(rp, [0.28, 0.18, 0.1, 0.04], 5, 0.2, 70 + k), casca))
    # copa ralinha, em tufos baixos e pesados
    rnd = random.Random(5)
    centros = galhos + [topo]
    for i, c in enumerate(centros):
        for j in range(4):
            off = Vector((rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8), rnd.uniform(-0.3, 0.5)))
            r = rnd.uniform(0.5, 0.85)
            partes.append(m.objeto("copa", tufo(r, c + off, (1.15, 1.15, 0.85), 80 + i * 5 + j),
                                   folhas[(i + j) % len(folhas)]))
    # musgo pendurado
    for i, c in enumerate(centros[:4]):
        for j in range(3):
            x = c + Vector((rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8), -0.45))
            comp = rnd.uniform(0.5, 1.1)
            partes.append(m.objeto("musgo", tubo([x, x + Vector((0.03, 0, -comp * 0.5)), x + Vector((0, 0.02, -comp))],
                                                 [0.06, 0.035, 0.01], 3, 0.1, 90 + i * 3 + j), musgo))
    # fungos que brilham no tronco
    for i, (zi, ang) in enumerate([(1, 0.4), (1, 1.2), (2, 3.6), (0, 5.0), (3, 2.2)]):
        p = pts[zi] + Vector((0, 0, 0.3))
        r = raios[zi] * 0.95
        c = p + Vector((math.cos(ang) * r, math.sin(ang) * r, 0))
        bm = m.bm_cilindro(0.13, 0.02, 0.05, 6, c)
        partes.append(m.objeto("fungo", bm, fungo))
    return m.juntar("arvore_sombria", partes)


# ---------------------------------------------------------------- esqueleto
def esqueleto():
    m.limpar()
    osso = mat("osso", "#a59a80", 0.85)
    osso_esc = mat("osso2", "#7d735f", 0.9)
    buraco = mat("buraco", "#0b0a0c")
    olho = brilho("olho", "#3fbfff", 2.5)
    pano = mat("pano", "#2b2630", 0.98)
    pano2 = mat("pano2", "#3a2a2a", 0.98)
    ferro = mat("ferro", "#77736c", 0.6, 0.25)
    ferrugem = mat("ferrugem", "#5e3a26", 0.9)
    partes = []

    def osso_tubo(a, b, r, sem, material=osso):
        a, b = Vector(a), Vector(b)
        meio = (a + b) / 2
        partes.append(m.objeto("osso", tubo([a, meio, b], [r * 1.3, r * 0.8, r * 1.25], 5, 0.12, sem), material))

    def junta(c, r, sem):
        partes.append(m.objeto("junta", pedra(r, c, (1, 1, 1), sem, 0.15), osso))

    # postura: alto, magro, corcunda (frente = -Y)
    quadril = Vector((0, 0.04, 1.02))
    peito = Vector((0, -0.08, 1.52))
    pescoco = Vector((0, -0.2, 1.74))
    cabeca = Vector((0, -0.27, 1.84))
    # coluna em vértebras
    col = [quadril.lerp(peito, t) + Vector((0, 0.06 * math.sin(t * math.pi), 0)) for t in [i / 6 for i in range(7)]]
    col += [peito.lerp(pescoco, t) for t in (0.5, 1.0)]
    for i, c in enumerate(col):
        partes.append(m.objeto("vertebra", pedra(0.035, c, (1.3, 1, 0.7), 100 + i, 0.2), osso_esc))
    # crânio alongado, facetado
    partes.append(m.objeto("cranio", pedra(0.13, cabeca + Vector((0, 0.02, 0.03)), (0.9, 1.15, 1.05), 7, 0.12), osso))
    partes.append(m.objeto("maxilar", m.bm_caixa((0.13, 0.1, 0.06), cabeca + Vector((0, -0.05, -0.1)), rot_x=0.3), osso_esc))
    for x in (-0.045, 0.045):
        partes.append(m.objeto("orbita", pedra(0.04, cabeca + Vector((x, -0.12, 0.03)), (1, 0.6, 1.1), 9, 0.1), buraco))
        partes.append(m.objeto("olho", pedra(0.013, cabeca + Vector((x, -0.145, 0.03)), (1, 1, 1), 11, 0.0), olho))
    partes.append(m.objeto("nariz", pedra(0.018, cabeca + Vector((0, -0.14, -0.03)), (1, 0.6, 1.4), 12, 0.1), buraco))
    for k in range(5):
        partes.append(m.objeto("dente", m.bm_caixa((0.014, 0.01, 0.025), cabeca + Vector(((k - 2) * 0.02, -0.13, -0.075))), osso))
    # costelas: arcos abertos
    for i in range(5):
        c = col[4].lerp(peito + Vector((0, 0, 0.08)), i / 4.5)
        r = 0.15 - abs(i - 2) * 0.012
        for lado in (-1, 1):
            arco = [c + Vector((lado * r * 1.05 * math.sin(a), r * 0.85 * math.cos(a) - r * 0.85 + 0.02, -a * 0.035))
                    for a in [0.15 + j * 0.48 for j in range(6)]]
            partes.append(m.objeto("costela", tubo(arco, [0.014] * 5 + [0.008], 4, 0.1, 120 + i * 2 + (lado > 0)), osso))
    # clavícula e bacia
    ombros = {l: peito + Vector((0.22 * l, -0.02, 0.12)) for l in (-1, 1)}
    osso_tubo(ombros[-1], ombros[1], 0.02, 140)
    partes.append(m.objeto("bacia", pedra(0.14, quadril, (1.25, 0.7, 0.6), 141, 0.2), osso_esc))
    # braços compridos, caídos, um segurando a espada
    for l in (-1, 1):
        cot = ombros[l] + Vector((0.06 * l, -0.05, -0.36))
        mao = cot + Vector((0.02 * l, -0.18 if l > 0 else -0.02, -0.32))
        junta(ombros[l], 0.045, 150 + l)
        osso_tubo(ombros[l], cot, 0.022, 152 + l)
        junta(cot, 0.032, 154 + l)
        osso_tubo(cot, mao, 0.017, 156 + l)
        # dedos compridos
        for d in range(4):
            dp = mao + Vector(((d - 1.5) * 0.015, -0.02, -0.02))
            partes.append(m.objeto("dedo", tubo([dp, dp + Vector((0, -0.03, -0.06)), dp + Vector((0, -0.05, -0.1))],
                                                [0.008, 0.006, 0.003], 3, 0, 160 + d), osso))
        if l > 0:
            mao_espada = mao
    # pernas
    for l in (-1, 1):
        q = quadril + Vector((0.1 * l, 0, -0.04))
        joelho = q + Vector((0.02 * l, -0.07, -0.47))
        pe = joelho + Vector((0.01 * l, 0.05, -0.47))
        junta(q, 0.045, 170 + l)
        osso_tubo(q, joelho, 0.03, 172 + l)
        junta(joelho, 0.04, 174 + l)
        osso_tubo(joelho, pe, 0.024, 176 + l)
        partes.append(m.objeto("pe", pedra(0.05, pe + Vector((0, -0.06, -0.02)), (0.8, 1.9, 0.45), 178 + l, 0.15), osso_esc))
    # capuz e manto rasgado nas costas
    bm = pedra(0.19, cabeca + Vector((0, 0.06, 0.05)), (1.05, 1.1, 1.1), 180, 0.12)
    frente = cabeca.y - 0.02
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < frente], context="VERTS")
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
    partes.append(m.objeto("capuz", bm, pano))
    manto = []
    lados = 9
    for i in range(lados):
        a = math.pi * (0.1 + 0.8 * i / (lados - 1))  # só as costas e os lados
        x, y = -math.cos(a), math.sin(a)
        topo = peito + Vector((x * 0.24, y * 0.2 + 0.05, 0.18))
        comp = 0.9 + random.Random(i).uniform(-0.25, 0.25)
        base = topo + Vector((x * 0.12, y * 0.12 + 0.05, -comp))
        manto.append((topo, base))
    bm = bmesh.new()
    vs = [(bm.verts.new(t), bm.verts.new(b)) for t, b in manto]
    for i in range(lados - 1):
        bm.faces.new((vs[i][0], vs[i + 1][0], vs[i + 1][1], vs[i][1]))
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1)
    rnd = random.Random(3)
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.025
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.015)
    partes.append(m.objeto("manto", facetado(bm), pano))
    # trapo na cintura
    partes.append(m.objeto("cinto", tubo([quadril + Vector((0, 0, 0.06)), quadril + Vector((0, 0, 0.02))],
                                         [0.16, 0.165], 7, 0.1, 189), pano2))
    rt = random.Random(190)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.45 + rt.uniform(-0.1, 0.1)
        b0 = quadril + Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 0.03))
        comp = rt.uniform(0.2, 0.42)
        b1 = b0 + Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, -comp))
        bm = bmesh.new()
        lx = Vector((-math.sin(a), math.cos(a), 0)) * rt.uniform(0.035, 0.06)
        vs = [bm.verts.new(b0 - lx), bm.verts.new(b0 + lx), bm.verts.new(b1 + lx * 0.6), bm.verts.new(b1 - lx * 0.9)]
        bm.faces.new(vs)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        partes.append(m.objeto("tira", bm, pano2))
    # ombreira enferrujada
    partes.append(m.objeto("ombreira", pedra(0.085, ombros[-1] + Vector((-0.02, 0.01, 0.045)), (1.0, 1.1, 0.55), 191, 0.2), ferrugem))
    # espada lascada, ponta pra baixo
    gume = [(-0.035, 0.0), (0.035, 0.0), (0.04, 0.2), (0.028, 0.26), (0.038, 0.32), (0.034, 0.55), (0.024, 0.6),
            (0.03, 0.66), (0.0, 0.78), (-0.032, 0.62), (-0.036, 0.4), (-0.026, 0.36), (-0.038, 0.3)]
    bm = m.bm_perfil(gume, 0.014)
    bm_t = Matrix.Translation(mao_espada + Vector((0, 0, -0.04))) @ Matrix.Rotation(math.pi - 0.45, 4, "Y") @ Matrix.Rotation(0.3, 4, "X")
    m.bm_transformar(bm, bm_t)
    partes.append(m.objeto("lamina", facetado(bm), ferro))
    partes.append(m.objeto("guarda", m.bm_caixa((0.16, 0.035, 0.03), mao_espada + Vector((0, 0, -0.03))), ferrugem))
    partes.append(m.objeto("punho", m.bm_cilindro(0.016, 0.016, 0.12, 5, mao_espada + Vector((0, 0, -0.03)))
                           , ferrugem))
    return m.juntar("esqueleto_sombrio", partes)


# ---------------------------------------------------------------- machado
def machado():
    m.limpar()
    madeira = mat("cabo", "#47362b")
    madeira2 = mat("cabo2", "#5a4535")
    lasca = mat("pedra", "#3b3d42", 0.9)
    gume = mat("gume", "#5e6166", 0.7)
    couro = mat("amarra", "#3d3328")
    resina = brilho("resina", "#4fd86a", 1.0)
    partes = []
    # cabo levemente torto, com nós
    pts = [(0, 0, 0), (0.01, 0, 0.25), (-0.005, 0.005, 0.5), (0.008, 0, 0.75), (0, 0, 0.98)]
    partes.append(m.objeto("cabo", tubo(pts, [0.03, 0.028, 0.026, 0.027, 0.03], 6, 0.1, 1), madeira))
    for i, z in enumerate((0.3, 0.58)):
        partes.append(m.objeto("no", pedra(0.016, (0.027, 0, z), (1, 1, 1.4), 2 + i, 0.2), madeira2))
    # cabeça de pedra lascada: corpo e gume irregulares
    perfil = [(0.01, 0.73), (0.09, 0.7), (0.17, 0.645), (0.235, 0.6), (0.29, 0.62), (0.315, 0.7),
              (0.305, 0.76), (0.322, 0.83), (0.3, 0.92), (0.25, 0.975), (0.18, 0.94), (0.1, 0.9), (0.01, 0.88)]
    bm = m.bm_perfil(perfil, 0.085)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    rnd = random.Random(4)
    for v in bm.verts:
        v.co.y *= max(0.12, 1.0 - v.co.x / 0.34)
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1) * 0.5, rnd.uniform(-1, 1))) * 0.008
    partes.append(variar(m.objeto("lamina", facetado(bm), lasca), ["#2f3135", "#45484d", "#34363a", "#3f3b38"], 2))
    # fio mais claro onde foi afiado
    fio = [(0.27, 0.625), (0.3, 0.61), (0.322, 0.7), (0.31, 0.76), (0.33, 0.83), (0.305, 0.93), (0.26, 0.985), (0.245, 0.96),
           (0.29, 0.88), (0.3, 0.8), (0.285, 0.7)]
    bm = m.bm_perfil(fio, 0.03)
    for v in bm.verts:
        v.co.y *= 0.5
    partes.append(m.objeto("fio", facetado(bm), gume))
    # contrapeso atrás
    partes.append(m.objeto("talao", pedra(0.05, (-0.04, 0, 0.8), (1.0, 0.8, 1.4), 6, 0.25), lasca))
    # amarra de couro cruzada, gasta
    for i, z in enumerate((0.7, 0.76, 0.82, 0.88)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.047, radius2=0.047, depth=0.03)
        m.bm_transformar(bm, Matrix.Rotation(0.25 * (1 if i % 2 else -1), 4, "X"))
        m.bm_transformar(bm, Matrix.Translation((0.005, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
        partes.append(m.objeto("amarra", facetado(bm), couro))
    # ponta solta da amarra
    partes.append(m.objeto("solta", tubo([(0.04, -0.03, 0.7), (0.06, -0.05, 0.62), (0.05, -0.06, 0.55)], [0.008, 0.006, 0.004], 3, 0, 9), couro))
    # resina verde escorrendo na junta
    for i, (x, z, s) in enumerate([(0.055, 0.74, 1.0), (0.06, 0.69, 0.7), (-0.03, 0.85, 0.8)]):
        partes.append(m.objeto("resina", pedra(0.018 * s, (x, -0.035, z), (1, 0.6, 1.6), 20 + i, 0.2), resina))
    return m.juntar("machado_sombrio", partes)


# ---------------------------------------------------------------- foto
def fotografar(ob, nome, distancia=1.0, lado=1.0, neblina=True):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.samples = 96
    cena.cycles.device = "CPU"
    cena.render.resolution_x = 480
    cena.render.resolution_y = 480
    cena.view_settings.view_transform = "Standard"
    cena.view_settings.look = "None"
    mundo = bpy.data.worlds.new("mundo")
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs["Color"].default_value = lin("#2a3048")
    fundo.inputs["Strength"].default_value = 0.7
    cena.world = mundo
    chao = m.objeto("chao", m.bm_caixa((400, 400, 0.02), (0, 0, -0.01)), mat("chao", "#1b1e19"))
    extras = [chao]
    # pedrinhas no chão
    pedras = mat("pedrinha", "#3a3d40")
    caixa = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    zmin = min(c.z for c in caixa)
    zmax = max(c.z for c in caixa)
    alto = zmax - zmin
    rnd = random.Random(1)
    for i in range(7):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.4, 1.2) * alto * 0.5
        extras.append(m.objeto("seixo", pedra(alto * rnd.uniform(0.015, 0.035), (math.cos(a) * d, math.sin(a) * d, 0),
                                              (1.3, 1, 0.6), 300 + i, 0.3), pedras))
    # luz fria e pálida, de cima (fim de tarde nublado)
    sol = bpy.data.lights.new("sol", "SUN")
    sol.energy = 6.5
    sol.color = lin("#b9c6e0")[:3]
    s = bpy.data.objects.new("sol", sol)
    s.rotation_euler = (math.radians(55), 0, math.radians(-30))
    cena.collection.objects.link(s)
    # contraluz roxa por trás
    rim = bpy.data.lights.new("rim", "SUN")
    rim.energy = 3.5
    rim.color = lin("#8a6fb0")[:3]
    r = bpy.data.objects.new("rim", rim)
    r.rotation_euler = (math.radians(70), 0, math.radians(160))
    cena.collection.objects.link(r)
    # neblina rasteira
    if neblina:
        n = m.objeto("neblina", m.bm_caixa((alto * 6, alto * 6, alto * 0.35), (0, 0, alto * 0.175)))
        nm = bpy.data.materials.new("neblina")
        nm.use_nodes = True
        nos = nm.node_tree.nodes
        nos.remove(nos["Principled BSDF"])
        vol = nos.new("ShaderNodeVolumePrincipled")
        vol.inputs["Color"].default_value = lin("#9aa6c4")
        vol.inputs["Density"].default_value = 0.11 / alto
        nm.node_tree.links.new(vol.outputs["Volume"], nos["Material Output"].inputs["Volume"])
        n.data.materials.append(nm)
        extras.append(n)
    centro = Vector((sum(c.x for c in caixa) / 8, sum(c.y for c in caixa) / 8, (zmin + zmax) / 2))
    cam = bpy.data.cameras.new("cam")
    cam.lens = 50
    c = bpy.data.objects.new("cam", cam)
    d = alto * 1.7 * distancia
    c.location = centro + Vector((0.55 * d * lado, -d, alto * 0.35))
    c.rotation_euler = (centro - c.location).to_track_quat("-Z", "Y").to_euler()
    cena.collection.objects.link(c)
    cena.camera = c
    cena.render.filepath = os.path.join(SAIDA, nome + ".png")
    bpy.ops.render.render(write_still=True)
    for e in extras:
        bpy.data.objects.remove(e)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), use_selection=True, export_format="GLB")


if __name__ == "__main__":
    quais = sys.argv[2:] or ["arvore", "esqueleto", "machado"]
    if "arvore" in quais:
        fotografar(arvore(), "arvore_sombria")
    if "esqueleto" in quais:
        fotografar(esqueleto(), "esqueleto_sombrio", distancia=0.9)
    if "machado" in quais:
        ax = machado()
        ax.rotation_euler = (0, 0, math.radians(-40))
        fotografar(ax, "machado_sombrio", lado=0.3, neblina=False)
    print("pronto", flush=True)
