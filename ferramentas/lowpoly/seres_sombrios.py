"""Seres do New Begins no estilo sombrio, em partes para animar no jogo.

Cada parte é um objeto com a origem no ponto de giro (ombro, joelho...),
pendurado na parte de cima (antebraço dentro do braço, e assim por diante).
O jogo gira essas partes por código. Frente = -Y no Blender.

Uso: python3 seres_sombrios.py <pasta_de_saida> [esqueleto] [porco] [javali] [leitao]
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
from flora_sombria import CLAREAR

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "seres"
os.makedirs(SAIDA, exist_ok=True)


class Corpo:
    """Junta as peças em partes, cada parte com seu ponto de giro e seu pai."""

    def __init__(self):
        self.pecas = {}
        self.giros = {}
        self.pais = {}

    def parte(self, nome, giro, pai=None):
        self.pecas[nome] = []
        self.giros[nome] = Vector(giro)
        self.pais[nome] = pai

    def por(self, nome, ob):
        self.pecas[nome].append(ob)

    def montar(self, raiz_nome, escala=1.0):
        corpo_m = bpy.data.materials.new("corpo")
        brilho_m = bpy.data.materials.new("brilho")
        obs = {}
        for nome, lista in self.pecas.items():
            ob = m.juntar(nome, lista) if len(lista) > 1 else lista[0]
            ob.name = nome
            _cozinhar_cores(ob, corpo_m, brilho_m)
            giro = self.giros[nome]
            for v in ob.data.vertices:
                v.co -= giro
            ob.location = giro
            obs[nome] = ob
        for nome, ob in obs.items():
            pai = self.pais[nome]
            if pai:
                ob.parent = obs[pai]
                ob.location = self.giros[nome] - self.giros[pai]
        raiz = obs[raiz_nome]
        raiz.scale = (escala, escala, escala)
        return raiz, obs


def _cozinhar_cores(ob, corpo_m, brilho_m):
    malha = ob.data
    atr = malha.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    info = []
    for mt in malha.materials:
        b = mt.node_tree.nodes["Principled BSDF"]
        info.append((tuple(b.inputs["Base Color"].default_value)[:3], b.inputs["Emission Strength"].default_value))
    for p in malha.polygons:
        cor, forca = info[p.material_index]
        a = min(forca / 10.0, 1.0) if forca > 0 else 1.0
        if forca == 0:
            cor = tuple(min(c * CLAREAR, 1.0) for c in cor)
        for li in p.loop_indices:
            atr.data[li].color = cor + (a,)
        p.material_index = 1 if forca > 0 else 0
    malha.materials.clear()
    malha.materials.append(corpo_m)
    malha.materials.append(brilho_m)
    malha.color_attributes.active_color = atr


def exportar(nome):
    bpy.ops.object.select_all(action="SELECT")
    caminho = os.path.join(SAIDA, nome + ".glb")
    bpy.ops.export_scene.gltf(filepath=caminho, use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_apply=True)
    print(nome, "pronto", flush=True)


def ob(nome, bm, mat):
    return m.objeto(nome, s.facetado(bm) if bm.faces else bm, mat)


# ---------------------------------------------------------------- esqueleto
def esqueleto():
    m.limpar()
    osso = s.mat("osso", "#a59a80", 0.85)
    osso_esc = s.mat("osso2", "#7d735f", 0.9)
    buraco = s.mat("buraco", "#0b0a0c")
    olho = s.brilho("olho", "#3fbfff", 5.0)
    pano = s.mat("pano", "#2b2630", 0.98)
    pano2 = s.mat("pano2", "#3a2a2a", 0.98)
    ferro = s.mat("ferro", "#77736c", 0.6, 0.25)
    ferrugem = s.mat("ferrugem", "#5e3a26", 0.9)
    C = Corpo()

    quadril = Vector((0, 0.03, 1.0))
    peito = Vector((0, -0.05, 1.5))
    pescoco = Vector((0, -0.13, 1.72))
    cabeca = Vector((0, -0.18, 1.84))
    ombros = {l: peito + Vector((0.22 * l, -0.02, 0.12)) for l in (-1, 1)}
    C.parte("quadril", quadril)
    C.parte("tronco", quadril + Vector((0, 0, 0.08)), "quadril")
    C.parte("cabeca", pescoco, "tronco")
    for l, lado in ((-1, "e"), (1, "d")):
        C.parte("braco_" + lado, ombros[l], "tronco")
        C.parte("antebraco_" + lado, ombros[l] + Vector((0.05 * l, 0.0, -0.36)), "braco_" + lado)
        C.parte("coxa_" + lado, quadril + Vector((0.1 * l, 0, -0.04)), "quadril")
        C.parte("canela_" + lado, quadril + Vector((0.11 * l, -0.03, -0.51)), "coxa_" + lado)

    def osso_tubo(parte, a, b, r, sem, mat=osso):
        a, b = Vector(a), Vector(b)
        C.por(parte, m.objeto("osso", s.tubo([a, (a + b) / 2, b], [r * 1.3, r * 0.8, r * 1.25], 5, 0.12, sem), mat))

    def junta(parte, c, r, sem):
        C.por(parte, m.objeto("junta", s.pedra(r, c, (1, 1, 1), sem, 0.15), osso))

    # quadril: bacia, cinto e tiras de pano
    C.por("quadril", m.objeto("bacia", s.pedra(0.14, quadril, (1.25, 0.7, 0.6), 141, 0.2), osso_esc))
    C.por("quadril", m.objeto("cinto", s.tubo([quadril + Vector((0, 0, 0.06)), quadril + Vector((0, 0, 0.02))], [0.16, 0.165], 7, 0.1, 189), pano2))
    rt = random.Random(190)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.45 + rt.uniform(-0.1, 0.1)
        b0 = quadril + Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 0.03))
        b1 = b0 + Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, -rt.uniform(0.2, 0.42)))
        bm = bmesh.new()
        lx = Vector((-math.sin(a), math.cos(a), 0)) * rt.uniform(0.035, 0.06)
        bm.faces.new([bm.verts.new(b0 - lx), bm.verts.new(b0 + lx), bm.verts.new(b1 + lx * 0.6), bm.verts.new(b1 - lx * 0.9)])
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        C.por("quadril", m.objeto("tira", bm, pano2))

    # tronco: coluna, costelas, clavícula, manto, ombreira
    col = [quadril.lerp(peito, t) + Vector((0, 0.05 * math.sin(t * math.pi), 0)) for t in [i / 6 for i in range(1, 7)]]
    col += [peito.lerp(pescoco, t) for t in (0.5, 0.95)]
    for i, c in enumerate(col):
        C.por("tronco", m.objeto("vertebra", s.pedra(0.035, c, (1.3, 1, 0.7), 100 + i, 0.2), osso_esc))
    for i in range(5):
        c = col[3].lerp(peito + Vector((0, 0, 0.08)), i / 4.5)
        r = 0.15 - abs(i - 2) * 0.012
        for lado in (-1, 1):
            arco = [c + Vector((lado * r * 1.05 * math.sin(a), r * 0.85 * math.cos(a) - r * 0.85 + 0.02, -a * 0.035))
                    for a in [0.15 + j * 0.48 for j in range(6)]]
            C.por("tronco", m.objeto("costela", s.tubo(arco, [0.014] * 5 + [0.008], 4, 0.1, 120 + i * 2 + (lado > 0)), osso))
    osso_tubo("tronco", ombros[-1], ombros[1], 0.02, 140)
    manto = []
    for i in range(9):
        a = math.pi * (0.1 + 0.8 * i / 8)
        x, y = -math.cos(a), math.sin(a)
        topo = peito + Vector((x * 0.24, y * 0.2 + 0.05, 0.18))
        comp = 0.85 + random.Random(i).uniform(-0.25, 0.2)
        manto.append((topo, topo + Vector((x * 0.12, y * 0.12 + 0.05, -comp))))
    bm = bmesh.new()
    vs = [(bm.verts.new(t), bm.verts.new(b)) for t, b in manto]
    for i in range(8):
        bm.faces.new((vs[i][0], vs[i + 1][0], vs[i + 1][1], vs[i][1]))
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1)
    rnd = random.Random(3)
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.025
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.015)
    C.por("tronco", m.objeto("manto", s.facetado(bm), pano))
    C.por("tronco", m.objeto("ombreira", s.pedra(0.085, ombros[-1] + Vector((-0.02, 0.01, 0.045)), (1.0, 1.1, 0.55), 191, 0.2), ferrugem))

    # cabeça
    C.por("cabeca", m.objeto("cranio", s.pedra(0.13, cabeca + Vector((0, 0.02, 0.03)), (0.9, 1.15, 1.05), 7, 0.12), osso))
    C.por("cabeca", m.objeto("maxilar", m.bm_caixa((0.13, 0.1, 0.06), cabeca + Vector((0, -0.05, -0.1)), rot_x=0.3), osso_esc))
    for x in (-0.045, 0.045):
        C.por("cabeca", m.objeto("orbita", s.pedra(0.04, cabeca + Vector((x, -0.12, 0.03)), (1, 0.6, 1.1), 9, 0.1), buraco))
        C.por("cabeca", m.objeto("olho", s.pedra(0.021, cabeca + Vector((x, -0.15, 0.03)), (1, 1, 1), 11, 0.0), olho))
    C.por("cabeca", m.objeto("nariz", s.pedra(0.018, cabeca + Vector((0, -0.14, -0.03)), (1, 0.6, 1.4), 12, 0.1), buraco))
    for k in range(5):
        C.por("cabeca", m.objeto("dente", m.bm_caixa((0.014, 0.01, 0.025), cabeca + Vector(((k - 2) * 0.02, -0.13, -0.075))), osso))
    bm = s.pedra(0.19, cabeca + Vector((0, 0.06, 0.05)), (1.05, 1.1, 1.1), 180, 0.12)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < cabeca.y - 0.02], context="VERTS")
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
    C.por("cabeca", m.objeto("capuz", bm, pano))

    # braços e pernas
    for l, lado in ((-1, "e"), (1, "d")):
        o = ombros[l]
        cot = o + Vector((0.05 * l, 0.0, -0.36))
        mao = cot + Vector((0.01 * l, -0.02, -0.32))
        junta("braco_" + lado, o, 0.045, 150 + l)
        osso_tubo("braco_" + lado, o, cot, 0.022, 152 + l)
        junta("antebraco_" + lado, cot, 0.032, 154 + l)
        osso_tubo("antebraco_" + lado, cot, mao, 0.017, 156 + l)
        for d in range(4):
            dp = mao + Vector(((d - 1.5) * 0.015, -0.02, -0.02))
            C.por("antebraco_" + lado, m.objeto("dedo", s.tubo([dp, dp + Vector((0, -0.03, -0.06)), dp + Vector((0, -0.05, -0.1))],
                                                                [0.008, 0.006, 0.003], 3, 0, 160 + d), osso))
        # (a arma agora é separada: o jogo põe na mão, ou deixa de mãos vazias)
        q = quadril + Vector((0.1 * l, 0, -0.04))
        joelho = quadril + Vector((0.11 * l, -0.03, -0.51))
        pe = joelho + Vector((0.01 * l, 0.03, -0.46))
        junta("coxa_" + lado, q, 0.045, 170 + l)
        osso_tubo("coxa_" + lado, q, joelho, 0.03, 172 + l)
        junta("canela_" + lado, joelho, 0.04, 174 + l)
        osso_tubo("canela_" + lado, joelho, pe, 0.024, 176 + l)
        C.por("canela_" + lado, m.objeto("pe", s.pedra(0.05, pe + Vector((0, -0.06, -0.02)), (0.8, 1.9, 0.45), 178 + l, 0.15), osso_esc))

    C.montar("quadril", 1.75 / 2.03)
    exportar("esqueleto")


# ---------------------------------------------------------------- porco
def porco(variante="porco"):
    """variante: "porco" (a fêmea), "javali" (o macho: maior, mais escuro,
    crista de cerdas e presas grandes) ou "leitao" (o filhote: pequeno,
    cabeça grande, listras claras no lombo e sem presas)."""
    m.limpar()
    macho = variante == "javali"
    filhote = variante == "leitao"
    cores_pele = ["#4e3f3b", "#463834", "#55443f", "#3f322f"] if macho else ["#6e5853", "#634f4a", "#77605a", "#5a4743"]
    pele = [s.mat("pele%d" % i, c, 0.9) for i, c in enumerate(cores_pele)]
    listra = s.mat("listra", "#9a7f63", 0.9)
    mancha = s.mat("mancha", "#332a28", 0.95)
    cerda = s.mat("cerda", "#2c2422", 0.95)
    focinho = s.mat("focinho", "#8c605a", 0.8)
    ponta_focinho = s.mat("ponta_focinho", "#a06e66", 0.75)
    narina = s.mat("narina", "#1c1414")
    casco = s.mat("casco", "#2a2321", 0.8)
    presa = s.mat("presa", "#b8ad94", 0.7)
    olho = s.mat("olho", "#0c0a0a", 0.3)
    C = Corpo()
    centro = Vector((0, 0, 0.56))
    C.parte("corpo", centro)
    C.parte("cabeca", Vector((0, -0.5, 0.64)), "corpo")
    patas = {("e", "f"): (-0.17, -0.32), ("d", "f"): (0.17, -0.32), ("e", "t"): (-0.17, 0.33), ("d", "t"): (0.17, 0.33)}
    for (l, ft), (x, y) in patas.items():
        C.parte("pata_%s%s" % (ft, l), Vector((x, y, 0.45)), "corpo")
    C.parte("rabo", Vector((0, 0.6, 0.66)), "corpo")

    # corpo: barril redondo (mais faces, para ler como porco de longe)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.4)
    rnd = random.Random(5)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-0.04, 0.04)
        v.co = Vector((v.co.x * 0.92, v.co.y * 1.42, v.co.z * 0.85))
        if v.co.z < -0.15:  # barriga um pouco caída
            v.co.z -= 0.03
    m.bm_transformar(bm, Matrix.Translation(centro))
    corpo = m.objeto("barril", s.facetado(bm), pele[0])
    for mt in pele[1:] + [mancha]:
        corpo.data.materials.append(mt)
    for p in corpo.data.polygons:
        p.material_index = 4 if (p.center.z > 0.15 and p.center.y > -0.1 and rnd.random() < 0.25) else rnd.randrange(4)
    C.por("corpo", corpo)
    # filhote: listras claras de ponta a ponta no lombo (como o leitão do javali)
    if filhote:
        for x in (-0.24, -0.08, 0.08, 0.24):
            pts = []
            for i in range(7):
                y = -0.5 + i * (1.0 / 6)
                # em cima do barril (elipse 0.37 x 0.57 x 0.34)
                fz = max(0.0, 1 - (x / 0.37) ** 2 - (y / 0.57) ** 2)
                pts.append(Vector((x, y, centro.z + 0.33 * math.sqrt(fz))))
            C.por("corpo", m.objeto("listra", s.tubo(pts, [0.028] * 7, 4, 0, 60 + int(x * 100)), listra))
    # cerdas no lombo (javali): o macho tem uma crista alta, o filhote quase nada
    n_cerdas = 13 if macho else (4 if filhote else 9)
    for i in range(n_cerdas):
        y = -0.45 + i * (0.9 / n_cerdas)
        z = centro.z + 0.34 * math.sqrt(max(0.0, 1 - (y / 0.6) ** 2)) + 0.01
        alto = rnd.uniform(0.12, 0.2) if macho else rnd.uniform(0.06, 0.11)
        bm = m.bm_cilindro(0.04 if macho else 0.035, 0.0, alto, 4, Vector((rnd.uniform(-0.02, 0.02), y, z)), Vector((0, 0.5, 1)))
        C.por("corpo", m.objeto("cerda", s.facetado(bm), cerda))
    # cabeça: redonda, focinho grande e chato (a marca do porco)
    cab = Vector((0, -0.66, 0.6))
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.21 * (1.3 if filhote else 1.0))
    for v in bm.verts:
        v.co = Vector((v.co.x * 1.0, v.co.y * 1.1, v.co.z * 0.95))
    m.bm_transformar(bm, Matrix.Translation(cab))
    C.por("cabeca", m.objeto("cabeca", s.facetado(bm), pele[1]))
    C.por("cabeca", m.objeto("focinho", s.facetado(m.bm_cilindro(0.1, 0.095, 0.15, 8, cab + Vector((0, -0.15, -0.05)), Vector((0, -1, -0.1)))), focinho))
    C.por("cabeca", m.objeto("ponta", s.facetado(m.bm_cilindro(0.097, 0.097, 0.012, 8, cab + Vector((0, -0.3, -0.065)), Vector((0, -1, -0.1)))), ponta_focinho))
    for x in (-0.035, 0.035):
        C.por("cabeca", m.objeto("narina", s.pedra(0.02, cab + Vector((x, -0.315, -0.065)), (1, 0.4, 1.3), 8, 0), narina))
        if macho:
            # presas grandes: saem do canto da boca, para fora e curvadas para cima
            base_p = cab + Vector((x * 2.6, -0.26, -0.1))
            pts = [base_p, base_p + Vector((x * 1.6, -0.06, 0.06)), base_p + Vector((x * 2.2, -0.08, 0.16)), base_p + Vector((x * 1.6, -0.04, 0.24))]
            C.por("cabeca", m.objeto("presa", s.tubo(pts, [0.024, 0.02, 0.014, 0.003], 5, 0, 40 + int(x * 100)), presa))
        elif not filhote:
            C.por("cabeca", m.objeto("presa", s.facetado(m.bm_cilindro(0.013, 0.0, 0.08, 4, cab + Vector((x * 2.4, -0.25, -0.12)), Vector((x * 4, -0.3, 1)))), presa))
    for l in (-1, 1):
        C.por("cabeca", m.objeto("olho", s.pedra(0.022, cab + Vector((0.1 * l, -0.15, 0.06)), (1, 1, 1), 9, 0), olho))
        # orelhas grandes e caídas para a frente
        bm = bmesh.new()
        base = cab + Vector((0.13 * l, -0.02, 0.15))
        v = [bm.verts.new(base + Vector((-0.06, 0.02, 0))), bm.verts.new(base + Vector((0.06, 0.02, 0))),
             bm.verts.new(base + Vector((0.1 * l, -0.13, -0.04)))]
        bm.faces.new(v)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.018)
        C.por("cabeca", m.objeto("orelha", bm, pele[2]))
    # patas
    for (l, ft), (x, y) in patas.items():
        topo = Vector((x, y, 0.5))
        C.por("pata_%s%s" % (ft, l), m.objeto("perna", s.tubo([topo, topo + Vector((0, 0, -0.24)), topo + Vector((0, 0.01, -0.44))],
                                                              [0.085, 0.065, 0.055], 6, 0.1, 20), pele[3]))
        C.por("pata_%s%s" % (ft, l), m.objeto("casco", s.facetado(m.bm_cilindro(0.05, 0.045, 0.06, 5, topo + Vector((0, 0.01, -0.5)))), casco))
    # rabinho enrolado
    pts = [Vector((0, 0.6, 0.66)) + Vector((0.04 * math.sin(a), 0.04 + 0.03 * a, 0.04 * math.cos(a) - 0.03 * a)) for a in [k * 0.9 for k in range(6)]]
    C.por("rabo", m.objeto("rabo", s.tubo(pts, [0.018, 0.016, 0.014, 0.012, 0.009, 0.005], 4, 0, 30), pele[0]))
    C.montar("corpo", 1.22 if macho else (0.5 if filhote else 1.0))
    exportar(variante)


# ---------------------------------------------------------------- bovinos
def bovino(variante="vaca"):
    """variante: "vaca" (malhada de preto e branco, úbere rosa, chifres
    curtos), "boi" (maior, escuro, cupim nas costas e chifres grandes) ou
    "bezerro" (pequeno, castanho claro, cabeça grande, sem chifres). As peças
    têm os mesmos nomes das do porco, para usar as mesmas poses."""
    m.limpar()
    boi = variante == "boi"
    bezerro = variante == "bezerro"
    rnd = random.Random(11)
    if boi:
        pele = [s.mat("pele%d" % i, c, 0.9) for i, c in enumerate(["#3a2f2b", "#332925", "#40342f", "#2c2420"])]
    elif bezerro:
        pele = [s.mat("pele%d" % i, c, 0.9) for i, c in enumerate(["#9a6f4c", "#8f6646", "#a37753", "#7e5a3e"])]
    else:
        pele = [s.mat("pele%d" % i, c, 0.9) for i, c in enumerate(["#d9d4c8", "#cfc9bc", "#e0dbd0", "#c4bdb0"])]
    malha = s.mat("malha", "#2a2423", 0.95)
    focinho = s.mat("focinho", "#b98d86" if not boi else "#4a3c39", 0.8)
    narina = s.mat("narina", "#1c1414")
    casco = s.mat("casco", "#26201e", 0.8)
    chifre = s.mat("chifre", "#cbbf9f", 0.7)
    ponta = s.mat("ponta", "#3a332c", 0.7)
    olho = s.mat("olho", "#0c0a0a", 0.3)
    ubere = s.mat("ubere", "#d6a39b", 0.8)
    tufo = s.mat("tufo", "#231d1b", 0.95)
    C = Corpo()
    centro = Vector((0, 0, 1.0))
    C.parte("corpo", centro)
    C.parte("cabeca", Vector((0, -0.72, 1.18)), "corpo")
    patas = {("e", "f"): (-0.22, -0.5), ("d", "f"): (0.22, -0.5), ("e", "t"): (-0.22, 0.52), ("d", "t"): (0.22, 0.52)}
    for (l, ft), (x, y) in patas.items():
        C.parte("pata_%s%s" % (ft, l), Vector((x, y, 0.82)), "corpo")
    C.parte("rabo", Vector((0, 0.8, 1.18)), "corpo")

    # corpo: comprido e alto, de lombo reto
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-0.03, 0.03)
        v.co = Vector((v.co.x * 0.86, v.co.y * 1.72, v.co.z * 0.8))
        if v.co.z > 0.25:
            v.co.z = 0.25 + (v.co.z - 0.25) * 0.35  # lombo achatado
    m.bm_transformar(bm, Matrix.Translation(centro))
    corpo = m.objeto("caixa", s.facetado(bm), pele[0])
    for mt in pele[1:] + [malha]:
        corpo.data.materials.append(mt)
    for p in corpo.data.polygons:
        p.material_index = rnd.randrange(4)
        # vaca: manchas pretas grandes (a marca da vaca)
        if variante == "vaca":
            c = p.center
            if math.sin(c.x * 6.0 + 1.0) * math.sin(c.y * 4.2 + 0.4) + 0.3 * math.sin(c.z * 9.0) > -0.05:
                p.material_index = 4
    C.por("corpo", corpo)
    if boi:
        # cupim (corcova) no alto do ombro
        C.por("corpo", m.objeto("cupim", s.pedra(0.24, centro + Vector((0, -0.42, 0.3)), (0.9, 1.1, 0.8), 13, 0.15), pele[1]))
    if variante == "vaca":
        C.por("corpo", m.objeto("ubere", s.pedra(0.15, centro + Vector((0, 0.38, -0.4)), (1.1, 1, 0.75), 14, 0.1), ubere))
        for x in (-0.06, 0.06):
            for y in (0.32, 0.44):
                C.por("corpo", m.objeto("teta", s.facetado(m.bm_cilindro(0.022, 0.016, 0.07, 5, centro + Vector((x, y, -0.48)), Vector((0, 0, -1)))), ubere))
    # cabeça: comprida, focinho largo e claro
    cab = Vector((0, -0.95, 1.18))
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.22 * (1.3 if bezerro else 1.0))
    for v in bm.verts:
        v.co = Vector((v.co.x * 0.9, v.co.y * 1.35, v.co.z * 1.0))
    m.bm_transformar(bm, Matrix.Translation(cab))
    C.por("cabeca", m.objeto("cabeca", s.facetado(bm), pele[1] if variante != "vaca" else malha))
    if variante == "vaca":
        # faixa branca no meio da cara
        C.por("cabeca", m.objeto("estrela", s.pedra(0.09, cab + Vector((0, -0.14, 0.12)), (0.9, 1.4, 0.5), 15, 0.1), pele[0]))
    C.por("cabeca", m.objeto("focinho", s.pedra(0.13, cab + Vector((0, -0.3, -0.07)), (1.15, 0.8, 0.85), 16, 0.08), focinho))
    for x in (-0.05, 0.05):
        C.por("cabeca", m.objeto("narina", s.pedra(0.025, cab + Vector((x, -0.41, -0.05)), (1, 0.5, 1.2), 17, 0), narina))
    for l in (-1, 1):
        # (o bezerro tem a cabeça 30% maior: os olhos vão junto para fora)
        k = 1.3 if bezerro else 1.0
        C.por("cabeca", m.objeto("olho", s.pedra(0.028 * (1.3 if bezerro else 1.0), cab + Vector((0.16 * l * k, -0.12 * k, 0.08 * k)), (1, 1, 1), 18, 0), olho))
        # orelhas de lado, quase na horizontal
        bm = bmesh.new()
        base = cab + Vector((0.18 * l * k, 0.06, 0.12 * k))
        v = [bm.verts.new(base + Vector((0, -0.04, 0.03))), bm.verts.new(base + Vector((0, 0.04, -0.03))),
             bm.verts.new(base + Vector((0.16 * l, 0.0, 0.0)))]
        bm.faces.new(v)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.03)
        C.por("cabeca", m.objeto("orelha", bm, pele[2] if variante != "vaca" else malha))
        if not bezerro:
            # chifres: curtos e para cima (vaca); grandes, para os lados e para a frente (boi)
            raiz = cab + Vector((0.12 * l, 0.06, 0.2))
            if boi:
                pts = [raiz, raiz + Vector((0.14 * l, 0.0, 0.03)), raiz + Vector((0.26 * l, -0.06, 0.12)), raiz + Vector((0.3 * l, -0.14, 0.24))]
                raios = [0.05, 0.04, 0.028, 0.006]
            else:
                pts = [raiz, raiz + Vector((0.05 * l, 0, 0.06)), raiz + Vector((0.06 * l, -0.02, 0.13))]
                raios = [0.03, 0.022, 0.006]
            C.por("cabeca", m.objeto("chifre", s.tubo(pts, raios, 6, 0, 50 + l), chifre))
            C.por("cabeca", m.objeto("ponta", s.pedra(raios[-2] * 0.7, pts[-1], (1, 1, 1.4), 51, 0), ponta))
    # pernas compridas e cascos
    for (l, ft), (x, y) in patas.items():
        topo = Vector((x, y, 0.88))
        C.por("pata_%s%s" % (ft, l), m.objeto("perna", s.tubo([topo, topo + Vector((0, 0.02 if ft == "t" else 0, -0.42)), topo + Vector((0, 0.0, -0.8))],
                                                              [0.1, 0.07, 0.06], 6, 0.08, 21), pele[3]))
        C.por("pata_%s%s" % (ft, l), m.objeto("casco", s.facetado(m.bm_cilindro(0.065, 0.06, 0.08, 5, topo + Vector((0, 0, -0.87)))), casco))
    # rabo comprido com tufo na ponta
    r0 = Vector((0, 0.8, 1.18))
    pts = [r0, r0 + Vector((0, 0.06, -0.2)), r0 + Vector((0, 0.07, -0.5)), r0 + Vector((0, 0.06, -0.62))]
    C.por("rabo", m.objeto("rabo", s.tubo(pts, [0.035, 0.025, 0.02, 0.018], 5, 0, 31), pele[0] if variante != "vaca" else malha))
    C.por("rabo", m.objeto("tufo", s.pedra(0.06, r0 + Vector((0, 0.06, -0.7)), (0.8, 0.8, 1.6), 32, 0.2), tufo))
    C.montar("corpo", 1.12 if boi else (0.5 if bezerro else 1.0))
    exportar(variante)


# ---------------------------------------------------------------- galináceos
def galinha(variante="galinha"):
    """variante: "galinha" (castanha, crista pequena), "galo" (pescoço
    laranja, rabo alto de penas escuras em arco, crista e barbelas grandes)
    ou "pintinho" (bolinha amarela). Peças: corpo, cabeca, pata_e, pata_d,
    asa_e, asa_d e rabo (as poses "ave")."""
    m.limpar()
    galo = variante == "galo"
    pinto = variante == "pintinho"
    rnd = random.Random(21)
    if pinto:
        penas = [s.mat("pena%d" % i, c, 0.9) for i, c in enumerate(["#e3c454", "#d9b94a", "#ebcd60", "#cfae40"])]
    elif galo:
        penas = [s.mat("pena%d" % i, c, 0.9) for i, c in enumerate(["#7a3b22", "#6e341e", "#843f25", "#5f2c19"])]
    else:
        penas = [s.mat("pena%d" % i, c, 0.9) for i, c in enumerate(["#9a6a43", "#8f623e", "#a5734a", "#835936"])]
    pescoco = s.mat("pescoco", "#c56a2a" if galo else "#a87650", 0.85)
    rabo_m = s.mat("rabo", "#1f2a26" if galo else "#6e4a30", 0.8)
    crista = s.mat("crista", "#b8262a", 0.75)
    bico = s.mat("bico", "#d8a63a", 0.7)
    perna = s.mat("perna", "#c9952f", 0.8)
    olho = s.mat("olho", "#0c0a0a", 0.3)
    dz = 0.12 if pinto else 0.0  # o pintinho tem perninhas curtas: tudo mais baixo
    C = Corpo()
    centro = Vector((0, 0, 0.34 - dz))
    C.parte("corpo", centro)
    C.parte("cabeca", Vector((0, -0.16, 0.5 - dz)), "corpo")
    for l, x in (("e", -0.07), ("d", 0.07)):
        C.parte("pata_" + l, Vector((x, 0.02, 0.22 - dz)), "corpo")
        C.parte("asa_" + l, Vector((x * 2.1, -0.06, 0.42 - dz)), "corpo")
    C.parte("rabo", Vector((0, 0.18, 0.42 - dz)), "corpo")
    # corpo: gota deitada, de peito estufado
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.17)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-0.04, 0.04)
        v.co = Vector((v.co.x * 0.85, v.co.y * (1.05 if pinto else 1.3), v.co.z * 0.92))
    m.bm_transformar(bm, Matrix.Translation(centro))
    corpo = m.objeto("corpo", s.facetado(bm), penas[0])
    for mt in penas[1:]:
        corpo.data.materials.append(mt)
    for p in corpo.data.polygons:
        p.material_index = rnd.randrange(4)
    C.por("corpo", corpo)
    # pescoço e cabeça
    cab = Vector((0, -0.2, 0.6)) if not pinto else Vector((0, -0.14, 0.5 - dz))
    if not pinto:
        C.por("cabeca", m.objeto("pescoco", s.tubo([centro + Vector((0, -0.1, 0.1)), cab + Vector((0, 0.02, -0.05))], [0.07, 0.05], 6, 0.05, 22), pescoco))
    C.por("cabeca", m.objeto("cabeca", s.pedra(0.07 if not pinto else 0.09, cab, (0.9, 1.05, 1.0), 23, 0.08), pescoco if not pinto else penas[1]))
    C.por("cabeca", m.objeto("bico", s.facetado(m.bm_cilindro(0.025, 0.0, 0.07, 4, cab + Vector((0, -0.06, -0.01)), Vector((0, -1, -0.3)))), bico))
    for l in (-1, 1):
        C.por("cabeca", m.objeto("olho", s.pedra(0.013, cab + Vector((0.058 * l, -0.03, 0.02)), (1, 1, 1), 24, 0), olho))
    if not pinto:
        # crista serrilhada e barbela
        n = 5 if galo else 3
        for i in range(n):
            y = -0.04 + i * 0.03
            alto = (0.08 if galo else 0.04) * (1 - abs(i - (n - 1) / 2) / n)
            C.por("cabeca", m.objeto("crista", s.facetado(m.bm_cilindro(0.02, 0.004, alto, 4, cab + Vector((0, y, 0.055)), Vector((0, 0.2, 1)))), crista))
        C.por("cabeca", m.objeto("barbela", s.pedra(0.028 if galo else 0.016, cab + Vector((0, -0.05, -0.07)), (0.7, 0.8, 1.6), 25, 0.1), crista))
    # asas dobradas dos lados
    for l, x in (("e", -1), ("d", 1)):
        bm = bmesh.new()
        base = Vector((0.145 * x * (0.85 if pinto else 1.0), -0.06, 0.42 if not pinto else 0.38 - dz))
        v = [bm.verts.new(base + Vector((0, -0.04, 0.02))), bm.verts.new(base + Vector((0, 0.2 if not pinto else 0.12, 0.0))),
             bm.verts.new(base + Vector((0.01 * x, 0.16 if not pinto else 0.1, -0.12))), bm.verts.new(base + Vector((0.01 * x, -0.02, -0.08)))]
        bm.faces.new(v)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.025)
        C.por("asa_" + l, m.objeto("asa", bm, penas[2]))
    # rabo: penas em leque (o galo tem um arco alto de penas escuras)
    if not pinto:
        n = 7 if galo else 4
        for i in range(n):
            ang = (i - (n - 1) / 2) * 0.22
            r0 = Vector((0, 0.17, 0.42))
            alto = 0.32 if galo else 0.14
            pts = [r0, r0 + Vector((math.sin(ang) * 0.05, 0.05, alto * 0.6)), r0 + Vector((math.sin(ang) * 0.09, 0.14 + (0.1 if galo else 0), alto)),
                   r0 + Vector((math.sin(ang) * 0.11, 0.24 + (0.12 if galo else 0), alto * (0.6 if galo else 0.9)))]
            C.por("rabo", m.objeto("pena", s.tubo(pts, [0.03, 0.028, 0.02, 0.004], 4, 0, 60 + i), rabo_m))
    else:
        C.por("rabo", m.objeto("rabinho", s.pedra(0.03, Vector((0, 0.17, 0.42 - dz)), (1, 1, 0.7), 26, 0.1), penas[3]))
    # pernas finas com três dedos
    for l, x in (("e", -0.07), ("d", 0.07)):
        topo = Vector((x, 0.02, 0.24 - dz))
        pe = Vector((x, 0.0, 0.01))
        C.por("pata_" + l, m.objeto("perna", s.tubo([topo, pe + Vector((0, 0, 0.04))], [0.018, 0.012], 4, 0, 70), perna))
        for ang in (-0.5, 0.0, 0.5):
            d = Vector((math.sin(ang) * 0.07, -math.cos(ang) * 0.07, 0))
            C.por("pata_" + l, m.objeto("dedo", s.tubo([pe + Vector((0, 0, 0.02)), pe + d], [0.012, 0.007], 3, 0, 71), perna))
    C.montar("corpo", 1.15 if galo else (0.5 if pinto else 1.0))
    exportar(variante)


# ---------------------------------------------------------------- aranha
## As 8 pernas: (lado, número) com o ponto de giro no corpo. 1 é a da frente.
PERNAS_ARANHA = [(l, i) for l in ("e", "d") for i in range(1, 5)]


def aranha():
    """Aranha gigante, do tamanho de uma vaca: cefalotórax baixo, abdômen
    enorme e peludo com a marca vermelha, oito olhos vermelhos que brilham,
    quelíceras (presas) e oito pernas compridas de dois pedaços (coxa e pé,
    o joelho bem alto). Partes: corpo, abdomen, presas, coxa_<l><i>, pe_<l><i>."""
    m.limpar()
    rnd = random.Random(81)
    pele = [s.mat("pele%d" % i, c, 0.85) for i, c in enumerate(["#2a2320", "#231d1b", "#30282a", "#1e1918"])]
    pelo = s.mat("pelo", "#3c312b", 0.95)
    marca = s.mat("marca", "#7a1c18", 0.7)
    junta = s.mat("junta", "#4a3b33", 0.8)
    presa_m = s.mat("presa", "#16110f", 0.4)
    olho = s.brilho("olho", "#ff2a1a", 6.0)
    C = Corpo()
    alto = 0.78  # altura do corpo
    C.parte("corpo", Vector((0, -0.1, alto)))
    C.parte("abdomen", Vector((0, 0.25, alto + 0.05)), "corpo")
    C.parte("presas", Vector((0, -0.72, alto - 0.04)), "corpo")
    rumo_y = {1: -0.55, 2: -0.18, 3: 0.2, 4: 0.55}
    raiz_y = {1: -0.5, 2: -0.36, 3: -0.22, 4: -0.08}
    joelhos = {}
    for l, i in PERNAS_ARANHA:
        lado = -1 if l == "e" else 1
        raiz = Vector((0.24 * lado, raiz_y[i], alto + 0.02))
        joelho = raiz + Vector((0.6 * lado, rumo_y[i] * 0.9, 0.5))
        joelhos[(l, i)] = (raiz, joelho)
        C.parte("coxa_%s%d" % (l, i), raiz, "corpo")
        C.parte("pe_%s%d" % (l, i), joelho, "coxa_%s%d" % (l, i))
    # cefalotórax: oval baixo
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
    for v in bm.verts:
        v.co = Vector((v.co.x * 0.8, v.co.y * 1.05, v.co.z * 0.5))
    m.bm_transformar(bm, Matrix.Translation(Vector((0, -0.38, alto))))
    cefalo = m.objeto("cefalo", s.facetado(bm), pele[0])
    for mt in pele[1:]:
        cefalo.data.materials.append(mt)
    for f in cefalo.data.polygons:
        f.material_index = rnd.randrange(4)
    C.por("corpo", cefalo)
    # oito olhos na frente: dois grandes no meio, os outros em volta
    olhos = [(-0.07, 0.06, 0.05), (0.07, 0.06, 0.05), (-0.15, 0.03, 0.03), (0.15, 0.03, 0.03),
             (-0.1, 0.13, 0.028), (0.1, 0.13, 0.028), (-0.19, 0.09, 0.022), (0.19, 0.09, 0.022)]
    for x, z, r in olhos:
        C.por("corpo", m.objeto("olho", s.pedra(r, Vector((x, -0.82, alto + z)), (1, 0.7, 1), 82, 0), olho))
    # presas: duas quelíceras grossas que terminam em gancho
    for lado in (-1, 1):
        pts = [Vector((0.07 * lado, -0.74, alto - 0.03)), Vector((0.08 * lado, -0.86, alto - 0.12)), Vector((0.06 * lado, -0.9, alto - 0.26)),
               Vector((0.02 * lado, -0.86, alto - 0.34))]
        C.por("presas", m.objeto("queli", s.tubo(pts[:2], [0.07, 0.06], 6, 0.08, 83), pele[1]))
        C.por("presas", m.objeto("gancho", s.tubo(pts[1:], [0.04, 0.025, 0.004], 5, 0.04, 84), presa_m))
    # abdômen: enorme, peludo, com a marca vermelha em cima
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-0.04, 0.04)
        v.co = Vector((v.co.x * 1.25, v.co.y * 1.6, v.co.z * 1.1))
    m.bm_transformar(bm, Matrix.Translation(Vector((0, 0.95, alto + 0.25))))
    abd = m.objeto("abdomen", s.facetado(bm), pele[1])
    for mt in [pele[2], pele[3], marca]:
        abd.data.materials.append(mt)
    for f in abd.data.polygons:
        c = f.center
        f.material_index = rnd.randrange(3)
        # a marca: duas faixas em V nas costas
        if c.z > alto + 0.55 and abs(abs(c.x) - (c.y - 0.55) * 0.35) < 0.09 and 0.6 < c.y < 1.5:
            f.material_index = 3
    C.por("abdomen", abd)
    # tufos de pelo espalhados no abdômen
    for k in range(28):
        a = rnd.uniform(0, math.tau)
        b = rnd.uniform(-0.2, 1.2)
        d = Vector((math.cos(a) * math.cos(b) * 0.62, math.sin(b) * 0.75 + 0.95, math.sin(a) * math.cos(b) * 0.55 + alto + 0.3))
        base_pt = d
        fora = (d - Vector((0, 0.95, alto + 0.25))).normalized()
        C.por("abdomen", m.objeto("pelo", s.tubo([base_pt, base_pt + fora * 0.12], [0.02, 0.002], 3, 0, 90 + k), pelo))
    # fiandeiras atrás
    C.por("abdomen", m.objeto("fiandeira", s.pedra(0.07, Vector((0, 1.73, alto + 0.12)), (1, 1.3, 0.8), 85, 0.1), junta))
    # pernas: coxa sobe até o joelho alto, o pé desce até o chão, com pelos
    for l, i in PERNAS_ARANHA:
        lado = -1 if l == "e" else 1
        raiz, joelho = joelhos[(l, i)]
        chao = joelho + Vector((0.55 * lado, rumo_y[i] * 0.8, -joelho.z))
        meio = raiz.lerp(joelho, 0.5) + Vector((0, 0, 0.06))
        C.por("coxa_%s%d" % (l, i), m.objeto("coxa", s.tubo([raiz, meio, joelho], [0.065, 0.058, 0.05], 6, 0.06, 100 + i * 2 + (l == "d")), pele[2]))
        C.por("coxa_%s%d" % (l, i), m.objeto("joelho", s.pedra(0.065, joelho, (1, 1, 1), 110 + i, 0.1), junta))
        tornozelo = joelho.lerp(chao, 0.72) + Vector((0.04 * lado, 0, 0))
        C.por("pe_%s%d" % (l, i), m.objeto("canela", s.tubo([joelho, tornozelo], [0.048, 0.036], 6, 0.06, 120 + i * 2 + (l == "d")), pele[3]))
        C.por("pe_%s%d" % (l, i), m.objeto("tarso", s.tubo([tornozelo, chao + Vector((0, 0, 0.02))], [0.034, 0.008], 5, 0.04, 130 + i), pele[0]))
        for k in range(3):
            pt = joelho.lerp(tornozelo, 0.2 + k * 0.28)
            C.por("pe_%s%d" % (l, i), m.objeto("pelo", s.tubo([pt, pt + Vector((0.08 * lado, 0, 0.06))], [0.012, 0.001], 3, 0, 140 + k), pelo))
    C.montar("corpo", 0.85)  # do tamanho de uma vaca
    exportar("aranha")


def casulo():
    """O casulo de teia em que a aranha se enrola de dia (cobre a aranha
    encolhida): um bolo branco-acinzentado de fios em volta."""
    m.limpar()
    rnd = random.Random(91)
    fios = [s.mat("t%d" % i, c, 0.6) for i, c in enumerate(["#b8b5ac", "#a6a298", "#c6c3ba", "#949083"])]
    C = Corpo()
    C.parte("casulo", Vector((0, 0, 0.5)))
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-0.06, 0.06)
        v.co = Vector((v.co.x * 1.5, v.co.y * 2.1, v.co.z * 1.05))
    m.bm_transformar(bm, Matrix.Translation(Vector((0, 0.3, 0.52))))
    ob_ = m.objeto("bolo", s.facetado(bm), fios[0])
    for mt in fios[1:]:
        ob_.data.materials.append(mt)
    for f in ob_.data.polygons:
        f.material_index = rnd.randrange(4)
    C.por("casulo", ob_)
    # fios soltos enrolados por fora e grudados no chão
    for k in range(18):
        a = k / 18 * math.tau
        p0 = Vector((math.cos(a) * 0.78, 0.3 + math.sin(a) * 1.05, 0.55 + rnd.uniform(-0.2, 0.25)))
        p1 = Vector((math.cos(a) * 1.15, 0.3 + math.sin(a) * 1.45, 0.02))
        C.por("casulo", m.objeto("fio", s.tubo([p0, p0.lerp(p1, 0.5) + Vector((0, 0, 0.08)), p1], [0.014, 0.01, 0.004], 3, 0, 92 + k), fios[k % 4]))
    C.montar("casulo", 0.85)
    exportar("aranha_casulo")


# ---------------------------------------------------------- armadura do esqueleto (Cb 0.22.0)
def esqueleto_armadura():
    """As peças de couro que o esqueleto pode vestir, uma .glb por parte do
    corpo, cada uma com a origem no ponto de giro da parte (o jogo pendura na
    parte: esqueleto_<peça>_<parte>.glb). Mesmas medidas do esqueleto()."""
    quadril = Vector((0, 0.03, 1.0))
    peito = Vector((0, -0.05, 1.5))
    pescoco = Vector((0, -0.13, 1.72))
    cabeca = Vector((0, -0.18, 1.84))
    ombros = {l: peito + Vector((0.22 * l, -0.02, 0.12)) for l in (-1, 1)}
    giros = {"quadril": quadril, "tronco": quadril + Vector((0, 0, 0.08)), "cabeca": pescoco}
    for l, lado in ((-1, "e"), (1, "d")):
        giros["coxa_" + lado] = quadril + Vector((0.1 * l, 0, -0.04))
        giros["canela_" + lado] = quadril + Vector((0.11 * l, -0.03, -0.51))

    def tons():
        return [s.mat("c0", "#5e4130"), s.mat("c1", "#4f3627"), s.mat("c2", "#6b4b36")]

    def costura():
        return s.mat("costura", "#b9a27c")

    def salvar(nome, parte, obs):
        corpo_m = bpy.data.materials.new("corpo")
        brilho_m = bpy.data.materials.new("brilho")
        ob = m.juntar(nome, obs) if len(obs) > 1 else obs[0]
        _cozinhar_cores(ob, corpo_m, brilho_m)
        for v in ob.data.vertices:
            v.co -= giros[parte]
        ob.location = (0, 0, 0)
        exportar(nome)

    def anel(c, r1, r2, alto, mat, sem, segs=8):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=segs, radius1=r1, radius2=r2, depth=alto)
        rnd = random.Random(sem)
        for v in bm.verts:
            v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.006
        m.bm_transformar(bm, Matrix.Translation(c))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
        return m.objeto("anel", s.facetado(bm), mat)

    # capuz: por cima do pano, deixando o rosto aberto
    m.limpar()
    t = tons()
    bm = s.pedra(0.165, cabeca + Vector((0, 0.04, 0.05)), (1.08, 1.12, 1.12), 300, 0.1)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < cabeca.y - 0.06 and v.co.z < cabeca.z + 0.1], context="VERTS")
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.014)
    obs = [m.objeto("capuz", bm, t[0])]
    obs.append(anel(pescoco + Vector((0, 0.01, -0.02)), 0.12, 0.09, 0.07, t[1], 301))
    salvar("esqueleto_capuz_cabeca", "cabeca", obs)

    # colete: um tubo de couro do peito à cintura, com ombreiras e costura
    m.limpar()
    t = tons()
    obs = [anel(Vector((0, -0.035, 1.37)), 0.225, 0.215, 0.38, t[0], 310, 10)]
    for o in obs:
        for v in o.data.vertices:
            v.co.y = -0.035 + (v.co.y + 0.035) * 0.85
    for l in (-1, 1):
        obs.append(m.objeto("ombro", s.pedra(0.08, ombros[l] + Vector((0.01 * l, 0.0, 0.03)), (1.1, 1.1, 0.5), 311 + (l > 0), 0.15), t[2]))
    obs.append(m.objeto("costura", s.tubo([Vector((0, -0.235, 1.2)), Vector((0, -0.235, 1.52))], [0.006, 0.006], 3, 0, 313), costura()))
    salvar("esqueleto_colete_tronco", "tronco", obs)

    # calças: a cinta no quadril e um tubo em cada coxa
    m.limpar()
    t = tons()
    obs = [anel(quadril + Vector((0, 0, 0.0)), 0.175, 0.19, 0.14, t[0], 320, 10)]
    salvar("esqueleto_calcas_quadril", "quadril", obs)
    for l, lado in ((-1, "e"), (1, "d")):
        m.limpar()
        t = tons()
        q = quadril + Vector((0.1 * l, 0, -0.04))
        joelho = quadril + Vector((0.11 * l, -0.03, -0.51))
        meio = (q + joelho) / 2 + Vector((0, 0, -0.02))
        obs = [anel(meio, 0.07, 0.085, 0.44, t[1], 330 + l, 7)]
        salvar("esqueleto_calcas_coxa_" + lado, "coxa_" + lado, obs)

    # sapatos: bota baixa no pé e na canela
    for l, lado in ((-1, "e"), (1, "d")):
        m.limpar()
        t = tons()
        joelho = quadril + Vector((0.11 * l, -0.03, -0.51))
        pe = joelho + Vector((0.01 * l, 0.03, -0.46))
        obs = [m.objeto("bota", s.pedra(0.065, pe + Vector((0, -0.06, -0.015)), (0.9, 1.75, 0.6), 340 + l, 0.12), t[0])]
        obs.append(anel(pe + Vector((0, 0, 0.08)), 0.05, 0.045, 0.14, t[2], 342 + l, 7))
        salvar("esqueleto_sapatos_canela_" + lado, "canela_" + lado, obs)



# ---------------------------------------------------------------- humanoides (troll, coelhanos)
# Mesmas partes e pontos de giro do esqueleto (o jogo usa as poses dele).
def _esqueleto_base(C, quadril, peito, pescoco, ombros):
    C.parte("quadril", quadril)
    C.parte("tronco", quadril + Vector((0, 0, 0.08)), "quadril")
    C.parte("cabeca", pescoco, "tronco")
    for l, lado in ((-1, "e"), (1, "d")):
        C.parte("braco_" + lado, ombros[l], "tronco")
        C.parte("antebraco_" + lado, ombros[l] + Vector((0.05 * l, 0.0, -0.36)), "braco_" + lado)
        C.parte("coxa_" + lado, quadril + Vector((0.1 * l, 0, -0.04)), "quadril")
        C.parte("canela_" + lado, quadril + Vector((0.11 * l, -0.03, -0.51)), "coxa_" + lado)


def _membro(C, parte, a, b, r, mat, sem, lados=6):
    a, b = Vector(a), Vector(b)
    C.por(parte, m.objeto(parte, s.tubo([a, a.lerp(b, 0.5), b], [r[0], r[1], r[2]], lados, 0.08, sem), mat))


def troll():
    """Troll Rejeitado: baixo e largo, corcunda, braços compridos, pele
    cinza-esverdeada cheia de verrugas, tanga de pele e uma orelha rasgada."""
    m.limpar()
    pele = s.mat("pele", "#5d6b4c", 0.95)
    pele2 = s.mat("pele2", "#4c5a3e", 0.95)
    verruga = s.mat("verruga", "#7a7a52", 0.95)
    unha = s.mat("unha", "#2e2a22")
    olho = s.brilho("olho", "#ffb030", 4.0)
    boca = s.mat("boca", "#2a1612")
    dente = s.mat("dente", "#c9bf94")
    tanga = s.mat("tanga", "#4a3626", 0.98)
    corda = s.mat("corda", "#8a7656")
    C = Corpo()
    quadril = Vector((0, 0.05, 1.0))
    peito = Vector((0, -0.12, 1.45))
    pescoco = Vector((0, -0.3, 1.6))
    ombros = {l: peito + Vector((0.32 * l, 0.0, 0.08)) for l in (-1, 1)}
    _esqueleto_base(C, quadril, peito, pescoco, ombros)
    rnd = random.Random(900)
    # barriga e costas largas, corcunda
    C.por("quadril", m.objeto("bacia", s.facetado(s.pedra(0.24, quadril + Vector((0, 0, 0.05)), (1.35, 1.05, 0.9), 901, 0.15)), pele2))
    C.por("tronco", m.objeto("barriga", s.facetado(s.pedra(0.3, quadril + Vector((0, -0.08, 0.28)), (1.25, 1.1, 1.0), 902, 0.12)), pele))
    C.por("tronco", m.objeto("peito", s.facetado(s.pedra(0.32, peito + Vector((0, 0.02, 0.0)), (1.45, 1.0, 0.85), 903, 0.12)), pele))
    C.por("tronco", m.objeto("corcunda", s.facetado(s.pedra(0.26, peito + Vector((0, 0.22, 0.12)), (1.2, 0.9, 0.8), 904, 0.2)), pele2))
    for i in range(9):
        c = peito + Vector((rnd.uniform(-0.35, 0.35), rnd.uniform(0.0, 0.32), rnd.uniform(-0.25, 0.2)))
        C.por("tronco", m.objeto("verruga", s.facetado(s.pedra(0.035, c, (1, 1, 1), 905 + i, 0.2)), verruga))
    # tanga de pele com corda
    C.por("quadril", m.objeto("corda", s.tubo([quadril + Vector((-0.3, 0, 0.0)), quadril + Vector((0, -0.27, 0.0)), quadril + Vector((0.3, 0, 0.0))], [0.025] * 3, 5, 0.05, 915), corda))
    for i in range(6):
        a = -math.pi / 2 + (i - 2.5) * 0.5
        b0 = quadril + Vector((math.cos(a) * 0.28, math.sin(a) * 0.24, -0.02))
        b1 = b0 + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, -rnd.uniform(0.25, 0.4)))
        bm = bmesh.new()
        lx = Vector((-math.sin(a), math.cos(a), 0)) * 0.08
        bm.faces.new([bm.verts.new(b0 - lx), bm.verts.new(b0 + lx), bm.verts.new(b1 + lx * 0.7), bm.verts.new(b1 - lx * 0.9)])
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
        C.por("quadril", m.objeto("tanga", s.facetado(bm), tanga))
    # cabeça baixa e grande, na frente do peito
    cab = pescoco + Vector((0, -0.12, 0.1))
    C.por("cabeca", m.objeto("cabeca", s.facetado(s.pedra(0.2, cab, (1.1, 1.05, 0.95), 920, 0.15)), pele))
    C.por("cabeca", m.objeto("queixo", s.facetado(s.pedra(0.15, cab + Vector((0, -0.08, -0.12)), (1.3, 1.0, 0.7), 921, 0.15)), pele2))
    C.por("cabeca", m.objeto("testa", s.facetado(s.pedra(0.12, cab + Vector((0, -0.12, 0.07)), (1.5, 0.6, 0.5), 922, 0.15)), pele2))
    C.por("cabeca", m.objeto("nariz", s.facetado(s.pedra(0.06, cab + Vector((0, -0.21, 0.0)), (1.0, 1.2, 1.3), 923, 0.2)), verruga))
    C.por("cabeca", m.objeto("boca", m.bm_caixa((0.16, 0.03, 0.03), cab + Vector((0, -0.19, -0.1))), boca))
    for x in (-0.06, 0.06):
        C.por("cabeca", m.objeto("presa", s.facetado(s.pedra(0.022, cab + Vector((x, -0.2, -0.07)), (0.8, 0.8, 1.8), 924, 0.1)), dente))
        C.por("cabeca", m.objeto("olho", s.pedra(0.022, cab + Vector((x * 1.1, -0.2, 0.04)), (1, 0.6, 0.8), 925, 0.0), olho))
    # orelhas: uma rasgada
    for l in (-1, 1):
        o = cab + Vector((0.2 * l, 0.02, 0.04))
        comp = 0.16 if l > 0 else 0.09
        bm = s.pedra(0.07, o + Vector((comp * 0.6 * l, 0.03, 0.02)), (1.8 if l > 0 else 1.1, 0.4, 0.9), 926 + l, 0.15)
        C.por("cabeca", m.objeto("orelha", s.facetado(bm), pele2))
    # braços compridos e grossos, mãos grandes
    for l, lado in ((-1, "e"), (1, "d")):
        o = ombros[l]
        cot = o + Vector((0.05 * l, 0.0, -0.36))
        mao = cot + Vector((0.02 * l, -0.03, -0.42))
        C.por("braco_" + lado, m.objeto("ombro", s.facetado(s.pedra(0.13, o, (1, 1, 1), 930 + l, 0.15)), pele))
        _membro(C, "braco_" + lado, o, cot, (0.12, 0.1, 0.09), pele, 932 + l)
        _membro(C, "antebraco_" + lado, cot, mao, (0.1, 0.11, 0.08), pele2, 934 + l)
        C.por("antebraco_" + lado, m.objeto("mao", s.facetado(s.pedra(0.09, mao + Vector((0, -0.02, -0.05)), (1.1, 0.9, 1.2), 936 + l, 0.2)), pele))
        for d in range(3):
            dp = mao + Vector(((d - 1) * 0.035, -0.07, -0.1))
            C.por("antebraco_" + lado, m.objeto("unha", s.facetado(s.pedra(0.018, dp, (0.8, 0.8, 1.4), 938 + d, 0.1)), unha))
        q = quadril + Vector((0.1 * l, 0, -0.04))
        joelho = quadril + Vector((0.11 * l, -0.03, -0.51))
        pe = joelho + Vector((0.01 * l, 0.03, -0.46))
        _membro(C, "coxa_" + lado, q + Vector((0.05 * l, 0, 0)), joelho, (0.15, 0.14, 0.11), pele2, 940 + l)
        _membro(C, "canela_" + lado, joelho, pe, (0.11, 0.1, 0.09), pele, 942 + l)
        C.por("canela_" + lado, m.objeto("pe", s.facetado(s.pedra(0.09, pe + Vector((0, -0.07, -0.02)), (1.2, 1.7, 0.5), 944 + l, 0.15)), pele2))
    C.montar("quadril", 1.3 / 1.85)
    exportar("troll")


def coelhano(sexo, oficio):
    """Coelhano: meio coelho, meio gente. Pelo marrom, barriga clara, orelhas
    compridas. O macho é mais forte; a fêmea tem mais busto e quadril. A
    roupa mostra o ofício: fazendeiro (macacão e chapéu de palha), construtor
    (avental de couro e lenço), protetor (colete de couro e capa)."""
    m.limpar()
    macho = sexo == "macho"
    pelo = s.mat("pelo", "#8a6a4e", 0.98)
    pelo2 = s.mat("pelo2", "#7a5c42", 0.98)
    claro = s.mat("claro", "#d8c4a4", 0.98)
    rosa = s.mat("rosa", "#c88a86", 0.9)
    olho = s.mat("olho", "#141012", 0.3)
    brilho_olho = s.brilho("brilho_olho", "#ffffff", 1.5)
    nariz = s.mat("nariz", "#a85a5a", 0.6)
    roupa = {"fazendeiro": ("#4a5c72", "#3c4c60"), "construtor": ("#5e4130", "#4f3627"), "protetor": ("#3c4a32", "#2e3a26")}[oficio]
    r1 = s.mat("roupa", roupa[0], 0.97)
    r2 = s.mat("roupa2", roupa[1], 0.97)
    couro = s.mat("couro", "#5e4130", 0.9)
    palha = s.mat("palha", "#c9a95a", 0.95)
    lenco = s.mat("lenco", "#8e2420", 0.95)
    metal = s.mat("metal", "#6a6d72", 0.5, 0.5)
    C = Corpo()
    quadril = Vector((0, 0.03, 1.0))
    peito = Vector((0, -0.04, 1.5))
    pescoco = Vector((0, -0.08, 1.7))
    largo = 1.12 if macho else 0.92
    ombros = {l: peito + Vector((0.21 * l * largo, -0.01, 0.12)) for l in (-1, 1)}
    _esqueleto_base(C, quadril, peito, pescoco, ombros)
    # quadril (a fêmea mais larga, com nádegas)
    lq = 1.0 if macho else 1.22
    C.por("quadril", m.objeto("bacia", s.facetado(s.pedra(0.17, quadril + Vector((0, 0, 0.04)), (1.15 * lq, 0.95, 0.8), 501, 0.12)), r1 if oficio == "fazendeiro" else r2))
    if not macho:
        for l in (-1, 1):
            C.por("quadril", m.objeto("nadega", s.facetado(s.pedra(0.11, quadril + Vector((0.08 * l, 0.12, 0.0)), (1.0, 0.9, 1.0), 502 + l, 0.1)), r2))
    C.por("quadril", m.objeto("rabo", s.facetado(s.pedra(0.07, quadril + Vector((0, 0.2, 0.08)), (1, 1, 1), 505, 0.25)), claro))
    # tronco
    cintura = 0.85 if macho else 0.72
    C.por("tronco", m.objeto("cintura", s.facetado(s.pedra(0.15, quadril + Vector((0, -0.02, 0.24)), (1.15 * cintura, 0.85, 1.0), 506, 0.1)), r1))
    C.por("tronco", m.objeto("peito", s.facetado(s.pedra(0.19, peito + Vector((0, 0.0, -0.04)), (1.3 * largo, 0.85, 0.95), 507, 0.1)), r1))
    if macho:
        C.por("tronco", m.objeto("peitoral", s.facetado(s.pedra(0.15, peito + Vector((0, -0.07, 0.0)), (1.5, 0.6, 0.7), 508, 0.1)), r1))
    else:
        for l in (-1, 1):
            C.por("tronco", m.objeto("busto", s.facetado(s.pedra(0.085, peito + Vector((0.075 * l, -0.12, -0.04)), (1.0, 0.95, 0.95), 509 + l, 0.08)), r1))
    C.por("tronco", m.objeto("pescoco", s.tubo([peito + Vector((0, 0, 0.1)), pescoco + Vector((0, 0, 0.05))], [0.07, 0.06], 6, 0.05, 512), pelo))
    # roupa por ofício
    if oficio == "fazendeiro":
        for l in (-1, 1):
            C.por("tronco", m.objeto("alca", s.tubo([quadril + Vector((0.08 * l, -0.16, 0.3)), peito + Vector((0.12 * l, -0.12, 0.08)), ombros[l] + Vector((-0.04 * l, 0.06, 0.0))], [0.02] * 3, 4, 0, 513), r2))
        C.por("tronco", m.objeto("bolso", m.bm_caixa((0.12, 0.02, 0.1), quadril + Vector((0, -0.18, 0.32))), r2))
    elif oficio == "construtor":
        bm = m.bm_caixa((0.32 * lq, 0.03, 0.5), quadril + Vector((0, -0.2, 0.12)))
        C.por("tronco", m.objeto("avental", bm, couro))
        C.por("quadril", m.objeto("cinto", s.tubo([quadril + Vector((-0.2 * lq, 0, 0.05)), quadril + Vector((0, -0.19, 0.05)), quadril + Vector((0.2 * lq, 0, 0.05))], [0.025] * 3, 5, 0, 514), couro))
        C.por("quadril", m.objeto("martelo", m.bm_caixa((0.03, 0.03, 0.16), quadril + Vector((0.2 * lq, -0.08, -0.03))), metal))
    else:
        C.por("tronco", m.objeto("colete", s.facetado(s.pedra(0.2, peito + Vector((0, 0.0, -0.06)), (1.4 * largo, 0.95, 1.05), 515, 0.12)), couro))
        capa = []
        for i in range(9):
            a = math.pi * (0.1 + 0.8 * i / 8)
            x, y = -math.cos(a), math.sin(a)
            topo = peito + Vector((x * 0.24 * largo, y * 0.18 + 0.05, 0.14))
            capa.append((topo, topo + Vector((x * 0.1, y * 0.1 + 0.06, -0.9))))
        bm = bmesh.new()
        vs = [(bm.verts.new(t), bm.verts.new(b)) for t, b in capa]
        for i in range(8):
            bm.faces.new((vs[i][0], vs[i + 1][0], vs[i + 1][1], vs[i][1]))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.015)
        C.por("tronco", m.objeto("capa", s.facetado(bm), r2))
        C.por("tronco", m.objeto("ombreira", s.facetado(s.pedra(0.08, ombros[1] + Vector((0.02, 0.0, 0.05)), (1.0, 1.1, 0.55), 516, 0.15)), metal))
    # cabeça de coelho
    cab = pescoco + Vector((0, -0.02, 0.17))
    C.por("cabeca", m.objeto("cabeca", s.facetado(s.pedra(0.13, cab, (0.95, 1.05, 1.0), 520, 0.08)), pelo))
    C.por("cabeca", m.objeto("focinho", s.facetado(s.pedra(0.075, cab + Vector((0, -0.11, -0.05)), (1.15, 0.9, 0.8), 521, 0.08)), claro))
    C.por("cabeca", m.objeto("nariz", s.pedra(0.022, cab + Vector((0, -0.18, -0.02)), (1.2, 0.8, 0.8), 522, 0.0), nariz))
    for x in (-0.06, 0.06):
        C.por("cabeca", m.objeto("olho", s.pedra(0.028, cab + Vector((x, -0.1, 0.04)), (0.8, 0.6, 1.0), 523, 0.0), olho))
        C.por("cabeca", m.objeto("brilho", s.pedra(0.008, cab + Vector((x * 1.05, -0.125, 0.055)), (1, 1, 1), 524, 0.0), brilho_olho))
        C.por("cabeca", m.objeto("bochecha", s.facetado(s.pedra(0.05, cab + Vector((x * 1.2, -0.07, -0.05)), (1, 0.9, 0.8), 525, 0.1)), claro))
    # orelhas compridas, uma um pouco caída
    for l in (-1, 1):
        base = cab + Vector((0.05 * l, 0.02, 0.1))
        tomb = 0.0 if l < 0 else 0.35
        ponta = base + Vector((0.07 * l + 0.1 * l * tomb, 0.04 + 0.1 * tomb, 0.36 - 0.12 * tomb))
        meio = base.lerp(ponta, 0.5)
        C.por("cabeca", m.objeto("orelha", s.tubo([base, meio, ponta], [0.035, 0.05, 0.012], 6, 0.05, 526 + l), pelo2))
        C.por("cabeca", m.objeto("orelha_dentro", s.tubo([base + Vector((0, -0.02, 0.03)), meio + Vector((0, -0.03, 0)), ponta + Vector((0, -0.01, -0.04))], [0.015, 0.03, 0.006], 5, 0.05, 528 + l), rosa))
    if oficio == "fazendeiro":
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=0.26, radius2=0.25, depth=0.015)
        m.bm_transformar(bm, Matrix.Translation(cab + Vector((0, 0.0, 0.1))))
        C.por("cabeca", m.objeto("aba", s.facetado(bm), palha))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.13, radius2=0.1, depth=0.08)
        m.bm_transformar(bm, Matrix.Translation(cab + Vector((0, 0.01, 0.14))))
        C.por("cabeca", m.objeto("copa", s.facetado(bm), palha))
    elif oficio == "construtor":
        C.por("cabeca", m.objeto("lenco", s.tubo([cab + Vector((-0.13, 0.02, 0.05)), cab + Vector((0, -0.12, 0.08)), cab + Vector((0.13, 0.02, 0.05)), cab + Vector((0, 0.13, 0.04))], [0.03] * 4, 5, 0.05, 530), lenco))
    # braços e pernas (pelo), mãos e pés de coelho
    braco = 1.15 if macho else 0.88
    for l, lado in ((-1, "e"), (1, "d")):
        o = ombros[l]
        cot = o + Vector((0.05 * l, 0.0, -0.36))
        mao = cot + Vector((0.01 * l, -0.02, -0.32))
        manga = r1 if oficio != "fazendeiro" else pelo
        _membro(C, "braco_" + lado, o, cot, (0.06 * braco, 0.055 * braco, 0.045 * braco), manga, 540 + l)
        _membro(C, "antebraco_" + lado, cot, mao, (0.045 * braco, 0.045 * braco, 0.035 * braco), pelo, 542 + l)
        C.por("antebraco_" + lado, m.objeto("mao", s.facetado(s.pedra(0.045, mao + Vector((0, -0.01, -0.04)), (0.9, 0.8, 1.2), 544 + l, 0.1)), claro))
        q = quadril + Vector((0.1 * l * lq, 0, -0.04))
        joelho = quadril + Vector((0.11 * l, -0.03, -0.51))
        pe = joelho + Vector((0.01 * l, 0.03, -0.46))
        perna = r1 if oficio == "fazendeiro" else (r2 if oficio == "protetor" else pelo)
        _membro(C, "coxa_" + lado, q, joelho, (0.09 * lq, 0.08, 0.06), perna, 546 + l)
        _membro(C, "canela_" + lado, joelho, pe, (0.06, 0.055, 0.045), pelo, 548 + l)
        C.por("canela_" + lado, m.objeto("pe", s.facetado(s.pedra(0.06, pe + Vector((0, -0.09, -0.02)), (0.9, 2.1, 0.5), 550 + l, 0.1)), claro))
    C.montar("quadril", 1.6 / 2.15)
    exportar("coelhano_%s_%s" % (sexo, oficio))


if __name__ == "__main__":
    if "troll" in sys.argv[2:]:
        troll()
    if "coelhanos" in sys.argv[2:]:
        for _sx in ("macho", "femea"):
            for _of in ("fazendeiro", "construtor", "protetor"):
                coelhano(_sx, _of)
    if "armadura" in sys.argv[2:]:
        esqueleto_armadura()
    if "aranha" in sys.argv[2:]:
        aranha()
    if "casulo" in sys.argv[2:]:
        casulo()
    quais = [q for q in sys.argv[2:] if q not in ("aranha", "casulo", "armadura", "troll", "coelhanos")] if sys.argv[2:] else ["esqueleto", "porco", "javali", "leitao", "vaca", "boi", "bezerro", "galinha", "galo", "pintinho"]
    if "esqueleto" in quais:
        esqueleto()
    for variante in ("porco", "javali", "leitao"):
        if variante in quais:
            porco(variante)
    for variante in ("vaca", "boi", "bezerro"):
        if variante in quais:
            bovino(variante)
    for variante in ("galinha", "galo", "pintinho"):
        if variante in quais:
            galinha(variante)
