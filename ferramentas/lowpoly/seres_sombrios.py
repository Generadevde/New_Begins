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
        if l > 0:
            # espada na mão direita, apontando para a frente e para baixo
            gume = [(-0.035, 0.0), (0.035, 0.0), (0.04, 0.2), (0.028, 0.26), (0.038, 0.32), (0.034, 0.55), (0.024, 0.6),
                    (0.03, 0.66), (0.0, 0.78), (-0.032, 0.62), (-0.036, 0.4), (-0.026, 0.36), (-0.038, 0.3)]
            bm = m.bm_perfil(gume, 0.014)
            m.bm_transformar(bm, Matrix.Translation(mao + Vector((0, -0.04, -0.03))) @ Matrix.Rotation(1.37, 4, "X") @ Matrix.Rotation(math.pi / 2, 4, "Z"))
            C.por("antebraco_d", m.objeto("lamina", s.facetado(bm), ferro))
            C.por("antebraco_d", m.objeto("guarda", m.bm_caixa((0.03, 0.035, 0.16), mao + Vector((0, -0.04, -0.03))), ferrugem))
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


if __name__ == "__main__":
    quais = sys.argv[2:] or ["esqueleto", "porco", "javali", "leitao"]
    if "esqueleto" in quais:
        esqueleto()
    for variante in ("porco", "javali", "leitao"):
        if variante in quais:
            porco(variante)
