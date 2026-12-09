"""Braços em primeira pessoa e itens do New Begins, no estilo sombrio.

Braços: braco_esquerdo.glb e braco_direito.glb, cada um com três partes:
"antebraco" (com a manga), "aberta" e "fechada" (a mão). A origem é o meio
do punho fechado; o antebraço vai para trás (-Y no Blender = para a câmera).

Itens: cada um com a pega na origem e o cabo em pé (Z no Blender). O que
corta (gume, ponta) fica para cima ou para a frente (+Y).

Uso: python3 itens_sombrios.py <pasta_de_saida> [peças...]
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
from seres_sombrios import Corpo

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "itens"
os.makedirs(SAIDA, exist_ok=True)

PELE = ["#9a7b68", "#8a6d5c", "#a58671"]
MANGA = "#3b3530"


def exportar_tudo(nome):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_apply=True)
    print(nome, "pronto", flush=True)


def caixa(tam, centro, rx=0.0, ry=0.0, rz=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    m.bm_transformar(bm, Matrix.Diagonal((tam[0], tam[1], tam[2], 1)))
    m.bm_transformar(bm, Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z"))
    m.bm_transformar(bm, Matrix.Translation(Vector(centro)))
    return s.facetado(bm)


# ---------------------------------------------------------------- braços
def braco(lado):
    """lado = 1: braço esquerdo (o polegar fica do lado de dentro, +X)."""
    m.limpar()
    pele = [s.mat("pele%d" % i, c, 0.85) for i, c in enumerate(PELE)]
    manga = s.mat("manga", MANGA, 0.98)
    unha = s.mat("unha", "#b39a8a", 0.7)
    C = Corpo()
    C.parte("antebraco", (0, 0, 0))
    C.parte("aberta", (0, 0, 0), "antebraco")
    C.parte("fechada", (0, 0, 0), "antebraco")
    L = lado
    # antebraço: do pulso para trás, com a manga no fim
    pulso = Vector((-0.005 * L, -0.06, -0.005))
    cotovelo = Vector((-0.04 * L, -0.42, -0.07))
    C.por("antebraco", m.objeto("braco", s.tubo([pulso, pulso.lerp(cotovelo, 0.5), cotovelo], [0.036, 0.046, 0.05], 6, 0.06, 1), pele[0]))
    C.por("antebraco", m.objeto("manga", s.tubo([pulso.lerp(cotovelo, 0.45), pulso.lerp(cotovelo, 0.5), cotovelo + Vector((0, -0.25, -0.04))],
                                                [0.058, 0.062, 0.07], 7, 0.12, 2), manga))
    # mão fechada: punho em volta da pega (a origem), dedos dobrados na frente
    C.por("fechada", m.objeto("palma", caixa((0.075, 0.09, 0.1), (-0.035 * L, -0.025, 0.0)), pele[0]))
    for i in range(4):
        z = 0.035 - i * 0.024
        C.por("fechada", m.objeto("dedo", caixa((0.05, 0.03, 0.022), (0.002 * L, 0.03, z), rz=0.15 * L), pele[(i + 1) % 3]))
        C.por("fechada", m.objeto("dobra", caixa((0.03, 0.028, 0.02), (0.03 * L, 0.012, z)), pele[i % 3]))
    C.por("fechada", m.objeto("polegar", s.tubo([Vector((0.0, -0.05, 0.05)), Vector((0.03 * L, -0.01, 0.055)), Vector((0.035 * L, 0.025, 0.045))],
                                               [0.017, 0.015, 0.012], 5, 0.05, 3), pele[1]))
    # mão aberta: relaxada, dedos para a frente, curvados de leve
    C.por("aberta", m.objeto("palma", caixa((0.03, 0.1, 0.09), (-0.01 * L, -0.02, 0.0), rz=0.1 * L), pele[0]))
    for i in range(4):
        z = 0.034 - i * 0.023
        comp = [0.075, 0.085, 0.08, 0.065][i]
        a = Vector((-0.005 * L, 0.03, z))
        b = a + Vector((0.012 * L, comp * 0.55, -0.004))
        c = b + Vector((0.022 * L, comp * 0.45, -0.012))
        C.por("aberta", m.objeto("dedo", s.tubo([a, b, c], [0.011, 0.0095, 0.008], 5, 0.05, 10 + i), pele[(i + 1) % 3]))
        C.por("aberta", m.objeto("unha", s.pedra(0.006, c + Vector((0.004 * L, 0, 0.004)), (1, 1.2, 0.5), 20 + i, 0), unha))
    C.por("aberta", m.objeto("polegar", s.tubo([Vector((0.01 * L, -0.04, 0.035)), Vector((0.035 * L, -0.005, 0.045)), Vector((0.045 * L, 0.03, 0.04))],
                                              [0.016, 0.013, 0.01], 5, 0.05, 30), pele[1]))
    C.montar("antebraco")
    exportar_tudo("braco_" + ("esquerdo" if L > 0 else "direito"))


# ---------------------------------------------------------------- itens
def junta_e_cozinha(nome, partes):
    ob = m.juntar(nome, partes)
    cozinhar(ob, None, nome)


def faca():
    m.limpar()
    madeira = s.mat("cabo", "#4a3a2e")
    pedra = s.mat("lasca", "#3e4045", 0.8)
    fio = s.mat("fio", "#62656b", 0.6)
    couro = s.mat("couro", "#3a3028")
    p = []
    p.append(m.objeto("cabo", s.tubo([(0, 0, -0.07), (0, 0, 0.0), (0, 0, 0.06)], [0.016, 0.018, 0.017], 6, 0.08, 1), madeira))
    for z in (0.03, 0.05):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.021, radius2=0.021, depth=0.012)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
        p.append(m.objeto("amarra", s.facetado(bm), couro))
    lamina = [(-0.022, 0.0), (0.024, 0.0), (0.028, 0.06), (0.02, 0.1), (0.024, 0.14), (0.012, 0.19), (0.0, 0.23), (-0.012, 0.17), (-0.02, 0.09)]
    bm = m.bm_perfil(lamina, 0.012)
    rnd = random.Random(2)
    for v in bm.verts:
        v.co.y *= 0.5 + 0.5 * abs(v.co.x) / 0.03
        v.co += Vector((rnd.uniform(-1, 1), 0, rnd.uniform(-1, 1))) * 0.002
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.055)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    p.append(m.objeto("lamina", s.facetado(bm), pedra))
    bm = m.bm_perfil([(0.018, 0.02), (0.026, 0.06), (0.018, 0.1), (0.022, 0.14), (0.011, 0.19), (0.0, 0.225), (0.008, 0.18), (0.014, 0.1)], 0.006)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.055)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    p.append(m.objeto("fio", s.facetado(bm), fio))
    junta_e_cozinha("faca", p)


def espada():
    """Espada enferrujada (a do esqueleto): cabo na origem, lâmina para cima."""
    m.limpar()
    ferro = s.mat("ferro", "#77736c", 0.6, 0.25)
    ferrugem = s.mat("ferrugem", "#5e3a26", 0.9)
    couro = s.mat("couro", "#2e2620")
    p = []
    p.append(m.objeto("cabo", s.tubo([(0, 0, -0.1), (0, 0, 0.0), (0, 0, 0.08)], [0.018, 0.02, 0.019], 6, 0.08, 31), couro))
    p.append(m.objeto("pomo", s.facetado(s.pedra(0.028, (0, 0, -0.115), (1, 1, 0.8), 32, 0.15)), ferrugem))
    p.append(m.objeto("guarda", m.bm_caixa((0.16, 0.035, 0.03), (0, 0, 0.095)), ferrugem))
    gume = [(-0.035, 0.0), (0.035, 0.0), (0.04, 0.2), (0.028, 0.26), (0.038, 0.32), (0.034, 0.55), (0.024, 0.6),
            (0.03, 0.66), (0.0, 0.78), (-0.032, 0.62), (-0.036, 0.4), (-0.026, 0.36), (-0.038, 0.3)]
    bm = m.bm_perfil(gume, 0.014)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.1)))
    p.append(m.objeto("lamina", s.facetado(bm), ferro))
    rnd = random.Random(33)
    for i in range(4):
        z = rnd.uniform(0.2, 0.7)
        p.append(m.objeto("mancha", m.bm_caixa((0.05, 0.03, rnd.uniform(0.03, 0.07)), (rnd.uniform(-0.01, 0.01), 0, 0.1 + z)), ferrugem))
    junta_e_cozinha("espada", p)


def machado():
    ob = s.machado()  # o machado aprovado (cabo de 0 a 0,98 m)
    # pega: a mão direita fica perto do fim do cabo; o gume vira para a frente
    for v in ob.data.vertices:
        v.co.z -= 0.12
        v.co = Matrix.Rotation(math.pi / 2, 3, "Z") @ v.co
    cozinhar(ob, None, "machado_de_pedra")


def lanca():
    m.limpar()
    madeira = s.mat("haste", "#4f3e30")
    madeira2 = s.mat("haste2", "#5d4a39")
    pedra = s.mat("ponta", "#3b3d42", 0.8)
    fio = s.mat("fio", "#5f6268", 0.6)
    couro = s.mat("couro", "#3a3028")
    resina = s.brilho("resina", "#4fd86a", 0.9)
    p = []
    pts = [(0, 0, -0.35), (0.006, 0, 0.3), (-0.004, 0.003, 0.9), (0.005, 0, 1.45), (0, 0, 1.75)]
    p.append(m.objeto("haste", s.tubo(pts, [0.022, 0.021, 0.02, 0.019, 0.018], 6, 0.08, 1), madeira))
    for i, z in enumerate((0.2, 0.75, 1.2)):
        p.append(m.objeto("no", s.pedra(0.011, (0.019, 0, z), (1, 1, 1.5), 2 + i, 0.2), madeira2))
    ponta = [(-0.04, 0.0), (0.04, 0.0), (0.05, 0.08), (0.036, 0.14), (0.042, 0.2), (0.016, 0.3), (0.0, 0.34), (-0.02, 0.27), (-0.044, 0.15), (-0.034, 0.09)]
    bm = m.bm_perfil(ponta, 0.03)
    rnd = random.Random(5)
    for v in bm.verts:
        v.co.y *= max(0.15, 1 - abs(v.co.x) / 0.05)
        v.co += Vector((rnd.uniform(-1, 1), 0, rnd.uniform(-1, 1))) * 0.003
    m.bm_transformar(bm, Matrix.Translation((0, 0, 1.7)))
    p.append(m.objeto("ponta", s.facetado(bm), pedra))
    bm = m.bm_perfil([(0.032, 0.05), (0.05, 0.08), (0.036, 0.14), (0.042, 0.2), (0.016, 0.3), (0.0, 0.34), (0.006, 0.28), (0.022, 0.2), (0.026, 0.12)], 0.012)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 1.7)))
    p.append(m.objeto("fio", s.facetado(bm), fio))
    for i, z in enumerate((1.68, 1.71, 1.74)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.03, radius2=0.03, depth=0.02)
        m.bm_transformar(bm, Matrix.Rotation(0.2 * (1 if i % 2 else -1), 4, "X") @ Matrix.Translation((0, 0, 0)))
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        p.append(m.objeto("amarra", s.facetado(bm), couro))
    p.append(m.objeto("resina", s.pedra(0.013, (0.03, -0.02, 1.69), (1, 0.6, 1.5), 9, 0.2), resina))
    junta_e_cozinha("lanca", p)


def linguica():
    m.limpar()
    tons = [s.mat("l0", "#6b3a30"), s.mat("l1", "#5a3028"), s.mat("l2", "#7a4436")]
    barbante = s.mat("barbante", "#8a7d68")
    p = []
    pts = [Vector((0.06 * math.sin(a), 0.0, -0.09 + 0.06 * a)) for a in (0.0, 0.7, 1.4, 2.1, 2.9)]
    ob = m.objeto("gomo", s.tubo(pts, [0.02, 0.028, 0.03, 0.028, 0.02], 7, 0.08, 1), tons[0])
    for mt in tons[1:]:
        ob.data.materials.append(mt)
    rnd = random.Random(3)
    for f in ob.data.polygons:
        f.material_index = rnd.randrange(3)
    p.append(ob)
    for pt in (pts[0], pts[-1]):
        p.append(m.objeto("no", s.pedra(0.01, pt + Vector((0, 0, -0.012 if pt.z < 0 else 0.012)), (1, 1, 1.2), 4, 0.2), barbante))
    junta_e_cozinha("linguica", p)


def tora():
    m.limpar()
    casca = s.mat("casca", "#3a302b")
    miolo = s.mat("miolo", "#8a7458")
    anel = s.mat("anel", "#6e5a44")
    p = []
    p.append(m.objeto("tora", s.tubo([(0, 0, -0.17), (0.005, 0, 0.0), (0, 0, 0.17)], [0.07, 0.075, 0.068], 7, 0.12, 1, fechar=False), casca))
    for z, r in ((-0.17, 0.07), (0.17, 0.068)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=r * 0.95, radius2=r * 0.95, depth=0.004)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        p.append(m.objeto("ponta", s.facetado(bm), miolo))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=r * 0.45, radius2=r * 0.45, depth=0.006)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        p.append(m.objeto("anel", s.facetado(bm), anel))
    p.append(m.objeto("galho", s.tubo([(0.06, 0, 0.05), (0.1, 0.01, 0.09), (0.12, 0.0, 0.12)], [0.015, 0.01, 0.004], 4, 0.1, 5), casca))
    junta_e_cozinha("madeira", p)


def pedra_item():
    m.limpar()
    tons = [s.mat("r%d" % i, c, 0.9) for i, c in enumerate(["#45474b", "#3a3c40", "#505256"])]
    ob = m.objeto("pedra", s.facetado(s.pedra(0.055, (0, 0, 0.0), (1.1, 0.9, 0.85), 61, 0.3)), tons[0])
    for mt in tons[1:]:
        ob.data.materials.append(mt)
    rnd = random.Random(62)
    for f in ob.data.polygons:
        f.material_index = rnd.randrange(3)
    cozinhar(ob, None, "pedra")


def tabua():
    m.limpar()
    tons = [s.mat("t0", "#6b5440"), s.mat("t1", "#5c4836"), s.mat("t2", "#76604a")]
    p = []
    for i, x in enumerate((-0.035, 0.0, 0.035)):
        p.append(m.objeto("tabua", caixa((0.032, 0.018, 0.32), (x, 0.0, 0.0), ry=0.03 * (i - 1)), tons[i]))
    junta_e_cozinha("madeira_refinada", p)


def cabo():
    m.limpar()
    madeira = s.mat("cabo", "#5d4a39")
    p = [m.objeto("cabo", s.tubo([(0, 0, -0.16), (0.004, 0, 0.0), (-0.003, 0, 0.16)], [0.014, 0.016, 0.013], 6, 0.08, 1), madeira)]
    junta_e_cozinha("cabo", p)


def resina():
    m.limpar()
    brilho = s.brilho("resina", "#4fd86a", 1.4)
    escura = s.mat("casca", "#2c4a30")
    p = [m.objeto("gota", s.facetado(s.pedra(0.035, (0, 0, 0.0), (1, 0.9, 1.3), 71, 0.25)), brilho),
         m.objeto("gota2", s.facetado(s.pedra(0.02, (0.03, 0.01, -0.025), (1, 1, 1.2), 72, 0.25)), brilho),
         m.objeto("casca", s.facetado(s.pedra(0.024, (-0.025, -0.01, -0.03), (1.2, 1, 0.6), 73, 0.3)), escura)]
    junta_e_cozinha("resina", p)


def bancada():
    m.limpar()
    tampo = [s.mat("b0", "#5c4a3a"), s.mat("b1", "#4e3f31"), s.mat("b2", "#665240")]
    perna = s.mat("perna", "#3e3229")
    corda = s.mat("corda", "#6e6250")
    pedra_m = s.mat("pedra", "#45474b")
    resina_m = s.brilho("resina", "#4fd86a", 1.0)
    p = []
    for i, y in enumerate((-0.2, 0.0, 0.2)):
        p.append(m.objeto("tabua", caixa((1.15, 0.19, 0.07), (0.0, y, 0.84), rx=0.01 * (i - 1)), tampo[i]))
    for x in (-0.48, 0.48):
        for y in (-0.22, 0.22):
            p.append(m.objeto("perna", s.tubo([(x, y, 0.8), (x + 0.03 * math.copysign(1, x), y + 0.02 * math.copysign(1, y), 0.4), (x + 0.06 * math.copysign(1, x), y + 0.04 * math.copysign(1, y), 0.0)],
                                              [0.045, 0.042, 0.048], 6, 0.12, int(10 + x * 10 + y * 10)), perna))
    for x in (-0.48, 0.48):
        p.append(m.objeto("travessa", s.tubo([(x + 0.03 * math.copysign(1, x), -0.24, 0.35), (x + 0.03 * math.copysign(1, x), 0.24, 0.35)], [0.025, 0.025], 5, 0.1, 30), perna))
        for z in (0.78, 0.82):
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.055, radius2=0.055, depth=0.02)
            m.bm_transformar(bm, Matrix.Translation((x, 0.22, z)))
            bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.01)
            p.append(m.objeto("corda", s.facetado(bm), corda))
    # em cima: uma pedra de bater, lascas e um potinho de resina
    p.append(m.objeto("bigorna", s.facetado(s.pedra(0.13, (0.3, 0.05, 0.95), (1.3, 1, 0.6), 41, 0.25)), pedra_m))
    for i in range(3):
        p.append(m.objeto("lasca", s.facetado(s.pedra(0.03, (0.05 + i * 0.07, -0.15, 0.89), (1.3, 1, 0.5), 50 + i, 0.3)), pedra_m))
    p.append(m.objeto("pote", s.tubo([(-0.35, 0.1, 0.875), (-0.35, 0.1, 0.93), (-0.35, 0.1, 0.98)], [0.06, 0.065, 0.055], 6, 0.1, 60), perna))
    p.append(m.objeto("resina", s.facetado(s.pedra(0.045, (-0.35, 0.1, 0.975), (1, 1, 0.4), 61, 0.1)), resina_m))
    junta_e_cozinha("bancada", p)


def tocha_apagada():
    tocha(apagada=True)


def tocha(apagada=False):
    m.limpar()
    madeira = s.mat("cabo", "#4f3d2e")
    pano = s.mat("pano", "#3e3326")
    resina_m = s.mat("resina", "#3c5a34")
    chama_fora = s.brilho("chama", "#ff6a1a", 3.0)
    chama_meio = s.brilho("chama2", "#ffc03a", 4.0)
    chama_dentro = s.brilho("chama3", "#fff2c0", 5.0)
    p = []
    p.append(m.objeto("cabo", s.tubo([(0, 0, -0.32), (0.004, 0, 0.0), (-0.003, 0, 0.32)], [0.016, 0.018, 0.022], 6, 0.08, 1), madeira))
    # pano enrolado e encharcado de resina na ponta
    for i, z in enumerate((0.27, 0.31, 0.35)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.036 - i * 0.002, radius2=0.034 - i * 0.002, depth=0.045)
        m.bm_transformar(bm, Matrix.Rotation(0.25 * (1 if i % 2 else -1), 4, "X"))
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        p.append(m.objeto("pano", s.facetado(bm), resina_m if i == 1 else pano))
    if apagada:
        # pano queimado e encharcado, sem fogo: a ponta preta com brasa nenhuma
        queimado = s.mat("queimado", "#1e1b19")
        p.append(m.objeto("ponta", s.facetado(s.pedra(0.034, (0, 0, 0.385), (1, 1, 0.9), 9, 0.2)), queimado))
        junta_e_cozinha("tocha_apagada", p)
        return
    # chama: línguas de fogo de alturas diferentes, laranjas e amarelas
    # alternadas, em volta de um miolo quase branco (lê como fogo, não cone)
    rnd = random.Random(7)
    p.append(m.objeto("miolo", s.facetado(s.pedra(0.034, (0, 0, 0.405), (1, 1, 1.2), 9, 0.15)), chama_dentro))
    linguas = [(0.0, 0.0, 0.2, chama_fora, 0.034), (0.022, 0.4, 0.13, chama_meio, 0.024), (0.024, 1.7, 0.16, chama_fora, 0.026),
               (0.02, 3.0, 0.11, chama_meio, 0.022), (0.024, 4.3, 0.14, chama_fora, 0.024), (0.018, 5.4, 0.09, chama_dentro, 0.018)]
    for k, (d, a, alto, mt, raio) in enumerate(linguas):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=raio, radius2=0.0, depth=alto)
        m.bm_transformar(bm, Matrix.Translation((0, 0, alto / 2)))
        # inclina um pouco para fora e torce, como fogo dançando
        m.bm_transformar(bm, Matrix.Rotation(0.25 * (d > 0), 4, "X"))
        m.bm_transformar(bm, Matrix.Rotation(a, 4, "Z"))
        m.bm_transformar(bm, Matrix.Translation((math.cos(a) * d, math.sin(a) * d, 0.37)))
        p.append(m.objeto("chama", s.facetado(bm), mt))
    junta_e_cozinha("tocha", p)


def torrao(nome, tons, escala=(1.1, 1.0, 0.8), raio=0.06, semente=80, extra=None):
    """Torrão de material (terra, areia, argila, carvão): bolas facetadas juntas."""
    m.limpar()
    mats = [s.mat("%s%d" % (nome, i), c, 0.9) for i, c in enumerate(tons)]
    rnd = random.Random(semente)
    p = []
    for k in range(3):
        c = (rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), rnd.uniform(-0.02, 0.02))
        ob = m.objeto("parte", s.facetado(s.pedra(raio * rnd.uniform(0.6, 1.0), c, escala, semente + k, 0.3)), mats[0])
        for mt in mats[1:]:
            ob.data.materials.append(mt)
        for f in ob.data.polygons:
            f.material_index = rnd.randrange(len(mats))
        p.append(ob)
    if extra:
        p += extra()
    junta_e_cozinha(nome, p)


def terra():
    torrao("terra", ["#6b533e", "#5c4634", "#77604a"], semente=81)


def areia():
    m.limpar()
    tons = [s.mat("a%d" % i, c, 0.95) for i, c in enumerate(["#c9b88c", "#b8a67a", "#d6c79e"])]
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=0.08, radius2=0.012, depth=0.07)
    rnd = random.Random(90)
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.3))) * 0.008
    ob = m.objeto("monte", s.facetado(bm), tons[0])
    for mt in tons[1:]:
        ob.data.materials.append(mt)
    for f in ob.data.polygons:
        f.material_index = rnd.randrange(3)
    cozinhar(ob, None, "areia")


def argila():
    torrao("argila", ["#9a6a52", "#8a5a44", "#a8765c"], escala=(1.2, 1.0, 0.7), raio=0.065, semente=91)


def carvao():
    torrao("carvao", ["#26262a", "#1c1c20", "#34343a", "#2c2a30"], escala=(1.0, 0.9, 1.0), raio=0.055, semente=95)


def pa():
    m.limpar()
    madeira = s.mat("cabo", "#5a4633")
    lamina = s.mat("lamina", "#4a4c51", 0.8)
    fio = s.mat("fio", "#6a6d72", 0.6)
    couro = s.mat("couro", "#3a3028")
    resina = s.brilho("resina", "#4fd86a", 0.9)
    p = [m.objeto("cabo", s.tubo([(0, 0, -0.3), (0.004, 0, 0.2), (-0.003, 0, 0.62)], [0.02, 0.019, 0.018], 6, 0.08, 1), madeira)]
    # cabo em T no fim, para a outra mão
    p.append(m.objeto("punho", s.tubo([(-0.06, 0, -0.32), (0.06, 0, -0.32)], [0.016, 0.016], 5, 0.05, 2), madeira))
    # lâmina de pedra chata, larga e lascada, presa na ponta
    perfil = [(-0.075, 0.0), (0.075, 0.0), (0.085, 0.09), (0.07, 0.17), (0.035, 0.22), (0.0, 0.24), (-0.04, 0.215), (-0.072, 0.16), (-0.088, 0.08)]
    bm = m.bm_perfil(perfil, 0.018)
    rnd = random.Random(3)
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-1, 1), 0, rnd.uniform(-1, 1))) * 0.004
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.6)))
    p.append(m.objeto("lamina", s.facetado(bm), lamina))
    bm = m.bm_perfil([(0.07, 0.14), (0.085, 0.09), (0.07, 0.17), (0.035, 0.22), (0.0, 0.24), (-0.04, 0.215), (-0.072, 0.16), (-0.06, 0.15), (0.0, 0.225)], 0.008)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.6)))
    p.append(m.objeto("fio", s.facetado(bm), fio))
    for i, z in enumerate((0.58, 0.62)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.028, radius2=0.028, depth=0.02)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        p.append(m.objeto("amarra", s.facetado(bm), couro))
    p.append(m.objeto("resina", s.pedra(0.012, (0.025, -0.02, 0.6), (1, 0.6, 1.5), 9, 0.2), resina))
    junta_e_cozinha("pa", p)


def picareta():
    m.limpar()
    madeira = s.mat("cabo", "#4f3d2e")
    pedra = s.mat("ponta", "#45474c", 0.85)
    fio = s.mat("fio", "#6a6d72", 0.6)
    couro = s.mat("couro", "#3a3028")
    resina = s.brilho("resina", "#4fd86a", 0.9)
    p = [m.objeto("cabo", s.tubo([(0, 0, -0.12), (0.005, 0, 0.25), (-0.003, 0, 0.62)], [0.022, 0.021, 0.024], 6, 0.08, 1), madeira)]
    # cabeça: duas pontas de pedra curvas saindo do topo, para a frente e para trás
    for lado in (1, -1):
        pts = [Vector((0, 0, 0.6)), Vector((0, lado * 0.12, 0.62)), Vector((0, lado * 0.22, 0.58)), Vector((0, lado * 0.29, 0.5))]
        p.append(m.objeto("ponta", s.tubo(pts, [0.035, 0.03, 0.02, 0.004], 5, 0.12, 4 + (lado > 0)), pedra))
        pts2 = [Vector((0, lado * 0.2, 0.585)), Vector((0, lado * 0.29, 0.5))]
        p.append(m.objeto("fio", s.tubo(pts2, [0.012, 0.004], 4, 0.05, 7), fio))
    for i, (rx, z) in enumerate(((0.5, 0.6), (-0.5, 0.6), (0.0, 0.565))):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.032, radius2=0.032, depth=0.022)
        m.bm_transformar(bm, Matrix.Rotation(rx, 4, "X"))
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        p.append(m.objeto("amarra", s.facetado(bm), couro))
    p.append(m.objeto("resina", s.pedra(0.013, (0.03, 0.0, 0.59), (1, 0.6, 1.5), 9, 0.2), resina))
    junta_e_cozinha("picareta", p)


def presa():
    """Presa de javali: dente curvo, grosso na raiz e fino na ponta, com a raiz escura."""
    m.limpar()
    marfim = s.mat("marfim", "#c9bea3", 0.7)
    raiz = s.mat("raiz", "#6e5a44", 0.85)
    pts = [(0, 0, 0.0), (0.01, 0, 0.05), (0.03, 0, 0.1), (0.065, 0, 0.14), (0.11, 0, 0.16)]
    p = [m.objeto("presa", s.tubo(pts, [0.022, 0.02, 0.016, 0.01, 0.002], 6, 0.05, 3), marfim)]
    p.append(m.objeto("raiz", s.tubo([(0, 0, -0.02), (0, 0, 0.012)], [0.023, 0.022], 6, 0.05, 4), raiz))
    junta_e_cozinha("presa", p)


def carne_bovina():
    """Bife cru: pedaço achatado vermelho com uma beira de gordura clara."""
    m.limpar()
    carne = [s.mat("c0", "#8e2f2a"), s.mat("c1", "#7d2824"), s.mat("c2", "#9c3a32")]
    gordura = s.mat("gordura", "#d9c7a8")
    osso = s.mat("osso", "#e4dccb")
    bife = m.objeto("bife", s.pedra(0.11, Vector((0, 0, 0)), (1.2, 0.35, 0.9), 41, 0.18), carne[0])
    for mt in carne[1:]:
        bife.data.materials.append(mt)
    rnd = random.Random(4)
    for f in bife.data.polygons:
        f.material_index = rnd.randrange(3)
    pts = [Vector((-0.1, 0.0, 0.06)), Vector((-0.02, 0.0, 0.1)), Vector((0.08, 0.0, 0.08)), Vector((0.13, 0.0, 0.0))]
    beira = m.objeto("gordura", s.tubo(pts, [0.02, 0.025, 0.022, 0.012], 5, 0.1, 5), gordura)
    o = m.objeto("osso", s.facetado(m.bm_cilindro(0.018, 0.018, 0.06, 6, Vector((-0.02, -0.03, -0.01)), Vector((0, 1, 0)))), osso)
    junta_e_cozinha("carne_bovina", [bife, beira, o])


def carne_frango():
    """Coxa de frango crua: carne rosada em gota e o ossinho saindo."""
    m.limpar()
    carne = [s.mat("f0", "#d79a86"), s.mat("f1", "#c98a77"), s.mat("f2", "#e2a894")]
    osso = s.mat("osso", "#ece4d2")
    coxa = m.objeto("coxa", s.pedra(0.07, Vector((0, 0, -0.03)), (1.0, 0.9, 1.35), 42, 0.15), carne[0])
    for mt in carne[1:]:
        coxa.data.materials.append(mt)
    rnd = random.Random(6)
    for f in coxa.data.polygons:
        f.material_index = rnd.randrange(3)
    o = m.objeto("osso", s.facetado(m.bm_cilindro(0.014, 0.014, 0.09, 6, Vector((0, 0, 0.05)))), osso)
    ponta = m.objeto("ponta", s.pedra(0.022, Vector((0, 0, 0.14)), (1.2, 1, 0.9), 43, 0.1), osso)
    junta_e_cozinha("carne_frango", [coxa, o, ponta])


def ovo():
    """Ovo de galinha: oval, creme, com pintinhas."""
    m.limpar()
    casca = [s.mat("o0", "#e6dcc4"), s.mat("o1", "#ddd2b8"), s.mat("o2", "#c9b99a")]
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.05)
    for v in bm.verts:
        z = v.co.z
        v.co = Vector((v.co.x * (1.0 - 0.18 * z / 0.05), v.co.y * (1.0 - 0.18 * z / 0.05), z * 1.3))
    o = m.objeto("ovo", s.facetado(bm), casca[0])
    for mt in casca[1:]:
        o.data.materials.append(mt)
    rnd = random.Random(8)
    for f in o.data.polygons:
        f.material_index = 2 if rnd.random() < 0.12 else rnd.randrange(2)
    junta_e_cozinha("ovo", [o])


def ninho():
    """Ninho de grama: um anel baixo e fofo de palha, com o fundo forrado."""
    m.limpar()
    palha = [s.mat("p0", "#8a7a45"), s.mat("p1", "#7a6b3c"), s.mat("p2", "#9b8a52"), s.mat("p3", "#6a5c33")]
    p = []
    rnd = random.Random(9)
    for i in range(16):
        a = i / 16 * math.tau
        c = Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05))
        p.append(m.objeto("tufo", s.pedra(0.075, c, (1.3, 0.8, 0.7), 90 + i, 0.3), palha[i % 4]))
        # fios de palha soltos
        d = Vector((math.cos(a + 0.3), math.sin(a + 0.3), 0))
        pts = [c + Vector((0, 0, 0.03)), c + d * 0.09 + Vector((0, 0, 0.07 + rnd.uniform(0, 0.04)))]
        p.append(m.objeto("fio", s.tubo(pts, [0.008, 0.003], 3, 0, 120 + i), palha[(i + 1) % 4]))
    fundo = bmesh.new()
    bmesh.ops.create_circle(fundo, cap_ends=True, segments=10, radius=0.2)
    m.bm_transformar(fundo, Matrix.Translation(Vector((0, 0, 0.01))))
    p.append(m.objeto("fundo", s.facetado(fundo), palha[3]))
    junta_e_cozinha("ninho", p)


# ---------------------------------------------------------------- 0.13.0
def faca_presa():
    """Faca de presa: a lâmina é uma presa de javali curva, presa num cabo de
    lascas de pedra amarradas com resina (2 presas, 4 resinas, 2 pedras)."""
    m.limpar()
    marfim = s.mat("marfim", "#d2c6a8", 0.65)
    marfim2 = s.mat("marfim2", "#bfb291", 0.7)
    raiz = s.mat("raiz", "#6e5a44", 0.85)
    pedra_m = s.mat("pedra", "#4a4c52", 0.8)
    resina_m = s.mat("resina", "#8a5a1e", 0.35)
    p = []
    # cabo: duas lascas de pedra lado a lado
    for x in (-0.012, 0.012):
        p.append(m.objeto("lasca", s.pedra(0.022, Vector((x, 0, -0.02)), (0.6, 0.7, 2.6), 60 + int(x * 1000), 0.12), pedra_m))
    # amarras de resina, cor de mel
    for z in (-0.06, -0.02, 0.02):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.03, radius2=0.03, depth=0.014)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.007)
        p.append(m.objeto("amarra", s.facetado(bm), resina_m))
    # lâmina: a presa curva, de raiz grossa e ponta fina, com o gume para a frente
    pts = [(0, 0, 0.04), (0.004, 0, 0.1), (0.016, 0, 0.16), (0.036, 0, 0.21), (0.065, 0, 0.245)]
    p.append(m.objeto("lamina", s.tubo(pts, [0.02, 0.018, 0.014, 0.008, 0.001], 6, 0.04, 61), marfim))
    # a segunda presa, menor, como guarda
    pts2 = [(0, 0, 0.035), (-0.03, 0, 0.045), (-0.055, 0, 0.065)]
    p.append(m.objeto("guarda", s.tubo(pts2, [0.012, 0.009, 0.002], 5, 0.04, 62), marfim2))
    p.append(m.objeto("raiz", s.tubo([(0, 0, 0.03), (0, 0, 0.05)], [0.022, 0.021], 6, 0.04, 63), raiz))
    ob = m.juntar("faca_presa", p)
    for v in ob.data.vertices:
        v.co = Matrix.Rotation(math.pi / 2, 3, "Z") @ v.co
    cozinhar(ob, None, "faca_presa")


def teia():
    """Teia: um chumaço de fios brancos emaranhados."""
    m.limpar()
    fios = [s.mat("t0", "#e8e6e0", 0.6), s.mat("t1", "#cfccc4", 0.6), s.mat("t2", "#f4f2ec", 0.5)]
    p = []
    rnd = random.Random(71)
    p.append(m.objeto("bolo", s.pedra(0.05, Vector((0, 0, 0)), (1.3, 1.0, 0.8), 72, 0.35), fios[1]))
    for i in range(14):
        a = rnd.uniform(0, math.tau)
        b = rnd.uniform(-0.6, 0.6)
        d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
        pts = [d * 0.03, d * 0.07 + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.02, d * rnd.uniform(0.1, 0.14)]
        p.append(m.objeto("fio", s.tubo(pts, [0.006, 0.004, 0.0015], 3, 0, 73 + i), fios[i % 3]))
    junta_e_cozinha("teia", p)


def _assado(ob, tons):
    """Pinta as faces de um modelo de carne com os tons de assado (casca
    dourada e marcas de brasa)."""
    malha = ob.data
    malha.materials.clear()
    for mt in tons:
        malha.materials.append(mt)
    rnd = random.Random(5)
    for f in malha.polygons:
        f.material_index = rnd.randrange(len(tons) - 1) if rnd.random() > 0.12 else len(tons) - 1
    return ob


def carne_bovina_assada():
    m.limpar()
    tons = [s.mat("a0", "#6a3a22"), s.mat("a1", "#7c4528"), s.mat("a2", "#5a301c"), s.mat("brasa", "#2a1a12")]
    bife = _assado(m.objeto("bife", s.pedra(0.105, Vector((0, 0, 0)), (1.2, 0.33, 0.9), 41, 0.18), tons[0]), tons)
    pts = [Vector((-0.1, 0.0, 0.06)), Vector((-0.02, 0.0, 0.1)), Vector((0.08, 0.0, 0.08)), Vector((0.13, 0.0, 0.0))]
    beira = m.objeto("gordura", s.tubo(pts, [0.02, 0.024, 0.021, 0.012], 5, 0.1, 5), s.mat("gordura", "#b98a52"))
    junta_e_cozinha("carne_bovina_assada", [bife, beira])


def carne_frango_assada():
    m.limpar()
    tons = [s.mat("a0", "#a8642c"), s.mat("a1", "#b97434"), s.mat("a2", "#93552a"), s.mat("brasa", "#3a2414")]
    osso = s.mat("osso", "#ece4d2")
    coxa = _assado(m.objeto("coxa", s.pedra(0.07, Vector((0, 0, -0.03)), (1.0, 0.9, 1.35), 42, 0.15), tons[0]), tons)
    o = m.objeto("osso", s.facetado(m.bm_cilindro(0.014, 0.014, 0.09, 6, Vector((0, 0, 0.05)))), osso)
    ponta = m.objeto("ponta", s.pedra(0.022, Vector((0, 0, 0.14)), (1.2, 1, 0.9), 43, 0.1), osso)
    junta_e_cozinha("carne_frango_assada", [coxa, o, ponta])


def linguica_assada():
    m.limpar()
    tons = [s.mat("a0", "#5a2c1e"), s.mat("a1", "#6a3622"), s.mat("a2", "#4a2418"), s.mat("brasa", "#1e120c")]
    barbante = s.mat("barbante", "#6a5d48")
    pts = [Vector((0.06 * math.sin(a), 0.0, -0.09 + 0.06 * a)) for a in (0.0, 0.7, 1.4, 2.1, 2.9)]
    ob = _assado(m.objeto("gomo", s.tubo(pts, [0.019, 0.026, 0.028, 0.026, 0.019], 7, 0.08, 1), tons[0]), tons)
    p = [ob]
    for pt in (pts[0], pts[-1]):
        p.append(m.objeto("no", s.pedra(0.01, pt + Vector((0, 0, -0.012 if pt.z < 0 else 0.012)), (1, 1, 1.2), 4, 0.2), barbante))
    junta_e_cozinha("linguica_assada", p)


def ovo_cozido():
    """Ovo cozido, aberto ao meio: clara branca e gema amarela."""
    m.limpar()
    clara = s.mat("clara", "#f0ece0", 0.6)
    gema = s.mat("gema", "#e8a628", 0.5)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.05)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > 0.005], context="VERTS")
    for v in bm.verts:
        v.co = Vector((v.co.x, v.co.y * 1.3, v.co.z))
    bmesh.ops.holes_fill(bm, edges=bm.edges[:], sides=0)
    p = [m.objeto("clara", s.facetado(bm), clara)]
    p.append(m.objeto("gema", s.pedra(0.024, Vector((0, 0, 0.004)), (1, 1, 0.45), 44, 0.05), gema))
    junta_e_cozinha("ovo_cozido", p)


# ======================================================================= Cb 0.22.0

# --- versão de ferro das ferramentas: troca as cores de pedra por ferro --------------
_PEDRA_PARA_FERRO = {
    "#3b3d42": "#5b5e62", "#45474c": "#64676c", "#4a4c51": "#5a5d62", "#5e6166": "#8d9196", "#6a6d72": "#979ba0",
    "#5f6268": "#95999e", "#3e4045": "#5f6267", "#62656b": "#999da2", "#2f3135": "#5d6064", "#34363a": "#64676b",
    "#3f3b38": "#6a6c70", "#45484d": "#7a7d81",
}
_mat_original = s.mat
_brilho_original = s.brilho
_FERRO = [False]


def _mat_ferro(nome, cor, aspereza=0.92, metal=0.0):
    if _FERRO[0] and cor.lower() in _PEDRA_PARA_FERRO:
        return _mat_original(nome, _PEDRA_PARA_FERRO[cor.lower()], 0.45, 0.55)
    return _mat_original(nome, cor, aspereza, metal)


def _brilho_ferro(nome, cor, forca):
    if _FERRO[0] and cor.lower() == "#4fd86a":  # a resina verde vira rebite escuro
        return _mat_original(nome, "#3a3530", 0.7, 0.3)
    return _brilho_original(nome, cor, forca)


s.mat = _mat_ferro
s.brilho = _brilho_ferro
_NOME = [None]
_cozinhar_original = cozinhar


def cozinhar(ob, a, nome):  # noqa: F811
    _cozinhar_original(ob, a, _NOME[0] or nome)


def em_ferro(fazer, nome):
    def f():
        _FERRO[0] = True
        _NOME[0] = nome
        try:
            fazer()
        finally:
            _FERRO[0] = False
            _NOME[0] = None
    return f


def arco(corda=True, nome="arco"):
    """Arco de madeira: pega na origem, pontas para cima e para baixo (Z),
    a barriga para a frente (+Y). A corda vai de ponta a ponta em y = -0,1
    (o jogo desenha a corda sozinho quando puxa: arco_sem_corda)."""
    m.limpar()
    madeira = s.mat("madeira", "#5a432f")
    madeira2 = s.mat("madeira2", "#6b5038")
    couro = s.mat("couro", "#3a2c22")
    fio = s.mat("fio", "#cfc8b4")
    p = []
    pts = []
    for k in range(9):
        t = -1 + 2 * k / 8
        pts.append(Vector((0, -0.1 * t * t, 0.6 * t)))  # a pega em y = 0; as pontas vão para trás (y = -0,1)
    raios = [0.012, 0.016, 0.02, 0.024, 0.026, 0.024, 0.02, 0.016, 0.012]
    p.append(m.objeto("vara", s.tubo(pts, raios, 6, 0.06, 71), madeira))
    for k in (0, 8):
        p.append(m.objeto("ponta", s.facetado(s.pedra(0.016, pts[k], (1, 1, 1.4), 72 + k, 0.1)), madeira2))
    for z in (-0.06, -0.02, 0.02, 0.06):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.03, radius2=0.03, depth=0.04)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
        p.append(m.objeto("pega", s.facetado(bm), couro))
    if corda:
        p.append(m.objeto("corda", s.tubo([pts[0], Vector((0, -0.1, 0)), pts[8]], [0.003, 0.003, 0.003], 4, 0, 79), fio))
    junta_e_cozinha(nome, p)


def flecha():
    """Flecha: cabo em pé (Z), ponta em cima, penas embaixo. 0,7 m."""
    m.limpar()
    haste = s.mat("haste", "#7a6248")
    ponta = s.mat("ponta", "#45474c", 0.8)
    pena = [s.mat("pena0", "#d9d2c0"), s.mat("pena1", "#8a2f24")]
    p = [m.objeto("haste", s.tubo([(0, 0, -0.35), (0, 0, 0.0), (0, 0, 0.33)], [0.006, 0.006, 0.006], 5, 0, 81), haste)]
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.014, radius2=0.0, depth=0.06)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.36)))
    p.append(m.objeto("ponta", s.facetado(bm), ponta))
    for k in range(3):
        a = k * 2 * math.pi / 3
        bm = bmesh.new()
        dx, dy = math.cos(a), math.sin(a)
        vs = [bm.verts.new((dx * 0.004, dy * 0.004, -0.33)), bm.verts.new((dx * 0.03, dy * 0.03, -0.3)),
              bm.verts.new((dx * 0.025, dy * 0.025, -0.2)), bm.verts.new((dx * 0.004, dy * 0.004, -0.19))]
        bm.faces.new(vs)
        p.append(m.objeto("pena", s.facetado(bm), pena[k == 0]))
    junta_e_cozinha("flecha", p)


def linha():
    """Meada de linha de teia: um carretelzinho de fios claros."""
    m.limpar()
    fio = [s.mat("l0", "#e6e1d3"), s.mat("l1", "#d2ccbb")]
    madeira = s.mat("carretel", "#5a432f")
    p = [m.objeto("eixo", s.tubo([(0, 0, -0.05), (0, 0, 0.05)], [0.012, 0.012], 6, 0, 91), madeira)]
    for z in (-0.045, 0.045):
        p.append(m.objeto("aba", s.tubo([(0, 0, z - 0.006), (0, 0, z + 0.006)], [0.04, 0.04], 8, 0, 92), madeira))
    rnd = random.Random(93)
    for k in range(9):
        z = -0.035 + k * 0.009
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=8, radius1=0.028 + rnd.uniform(0, 0.004), radius2=0.028, depth=0.009)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
        p.append(m.objeto("fio", s.facetado(bm), fio[k % 2]))
    junta_e_cozinha("linha", p)


def couro():
    """Couro: um pedaço dobrado de pele curtida."""
    m.limpar()
    tons = [s.mat("c0", "#6b4a32"), s.mat("c1", "#5a3d29"), s.mat("c2", "#7a5739")]
    p = []
    rnd = random.Random(101)
    for k in range(3):
        bm = bmesh.new()
        bmesh.ops.create_grid(bm, x_segments=3, y_segments=3, size=0.11 - k * 0.012)
        for v in bm.verts:
            v.co.z += rnd.uniform(-0.008, 0.008) + k * 0.02
            v.co.x += rnd.uniform(-0.012, 0.012)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.01)
        m.bm_transformar(bm, Matrix.Rotation(k * 0.4, 4, "Z"))
        p.append(m.objeto("pele", s.facetado(bm), tons[k]))
    junta_e_cozinha("couro", p)


def minerio_ferro():
    torrao("minerio_ferro", ["#5d5a58", "#6a6563", "#4f4c4a", "#8a5232", "#5a5654"], semente=130)


def lingote_ferro():
    m.limpar()
    tons = [s.mat("f0", "#6e7176", 0.45, 0.6), s.mat("f1", "#55585c", 0.45, 0.6)]
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= 0.16 if v.co.z < 0 else 0.12
        v.co.y *= 0.07 if v.co.z < 0 else 0.05
        v.co.z = v.co.z * 0.07 + 0.035
    p = [m.objeto("barra", s.facetado(bm), tons[0])]
    p.append(m.objeto("marca", caixa((0.05, 0.004, 0.008), (0, -0.026, 0.035)), tons[1]))
    junta_e_cozinha("lingote_ferro", p)


def cabo_ferro():
    m.limpar()
    ferro = s.mat("ferro", "#64676c", 0.45, 0.6)
    couro_m = s.mat("couro", "#3a2c22")
    p = [m.objeto("barra", s.tubo([(0, 0, -0.2), (0, 0, 0.0), (0, 0, 0.22)], [0.014, 0.014, 0.013], 6, 0, 111), ferro)]
    for z in (-0.05, -0.02, 0.01, 0.04):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.019, radius2=0.019, depth=0.028)
        m.bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.005)
        p.append(m.objeto("pega", s.facetado(bm), couro_m))
    junta_e_cozinha("cabo_ferro", p)


def chapa_ferro():
    m.limpar()
    ferro = s.mat("ferro", "#6a6d72", 0.4, 0.6)
    ferro2 = s.mat("ferro2", "#72757a", 0.5, 0.5)
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=2, y_segments=2, size=0.12)
    rnd = random.Random(121)
    for v in bm.verts:
        v.co.z += rnd.uniform(-0.004, 0.004)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
    p = [m.objeto("chapa", s.facetado(bm), ferro)]
    for x in (-0.09, 0.09):
        for y in (-0.09, 0.09):
            p.append(m.objeto("rebite", s.facetado(s.pedra(0.008, (x, y, 0.008), (1, 1, 0.5), 122, 0)), ferro2))
    junta_e_cozinha("chapa_ferro", p)


def bancada_pedra():
    """Bancada de pedra (de ferreiro): mesa de lajes, bigorna e fole."""
    m.limpar()
    lajes = [s.mat("p0", "#5f6064"), s.mat("p1", "#6c6d71"), s.mat("p2", "#55565a")]
    ferro = s.mat("ferro", "#3e4045", 0.5, 0.6)
    madeira = s.mat("madeira", "#4e3f31")
    couro_m = s.mat("couro", "#4a3324")
    brasa = s.brilho("brasa", "#ff7a2a", 2.0)
    p = []
    for x in (-0.45, 0.45):
        p.append(m.objeto("pe", caixa((0.28, 0.55, 0.8), (x, 0, 0.4)), lajes[0 if x < 0 else 2]))
    p.append(m.objeto("tampo", caixa((1.3, 0.68, 0.12), (0, 0, 0.86)), lajes[1]))
    # bigorna
    p.append(m.objeto("bigorna_pe", caixa((0.12, 0.1, 0.14), (0.25, 0.02, 0.99)), ferro))
    bm = m.bm_perfil([(-0.16, 0.0), (0.12, 0.0), (0.22, 0.02), (0.12, 0.07), (-0.16, 0.07)], 0.12)
    m.bm_transformar(bm, Matrix.Translation((0.22, 0.02, 1.06)))
    p.append(m.objeto("bigorna", s.facetado(bm), ferro))
    # martelo deitado, pinça e um lingote
    p.append(m.objeto("cabo_m", s.tubo([(-0.2, -0.18, 0.94), (0.05, -0.2, 0.94)], [0.014, 0.014], 5, 0, 131), madeira))
    p.append(m.objeto("cabeca_m", caixa((0.05, 0.1, 0.05), (0.06, -0.2, 0.94)), ferro))
    # caixinha de brasa num canto
    p.append(m.objeto("braseiro", caixa((0.26, 0.26, 0.1), (-0.42, 0.1, 0.97)), lajes[2]))
    for k in range(5):
        p.append(m.objeto("brasa", s.facetado(s.pedra(0.035, (-0.42 + (k - 2) * 0.04, 0.1 + (k % 2) * 0.04, 1.03), (1, 1, 0.6), 140 + k, 0.2)), brasa))
    p.append(m.objeto("fole", s.facetado(s.pedra(0.09, (-0.55, -0.2, 1.0), (1.4, 1, 0.5), 150, 0.2)), couro_m))
    junta_e_cozinha("bancada_pedra", p)


def _peca_de_couro(nome, formas, costura_em=(0.0, -0.12, 0.05)):
    m.limpar()
    tons = [s.mat("c0", "#6b4a32"), s.mat("c1", "#5a3d29"), s.mat("c2", "#7a5739")]
    costura = s.mat("costura", "#c9b48e")
    p = []
    for k, f in enumerate(formas):
        p.append(m.objeto("parte", s.facetado(f), tons[k % 3]))
    if costura_em:
        x, y, z = costura_em
        p.append(m.objeto("costura", s.tubo([(x - 0.05, y, z), (x + 0.05, y, z)], [0.004, 0.004], 3, 0, 160), costura))
    junta_e_cozinha(nome, p)


def capuz_couro():
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=0.13)
    for v in bm.verts:
        if v.co.y < -0.05 and v.co.z > -0.06:
            v.co.y = -0.05  # a abertura do rosto
        v.co.z *= 1.15
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.12)))
    capa = s.pedra(0.12, (0, 0.03, 0.0), (1.3, 1.1, 0.4), 161, 0.15)
    _peca_de_couro("capuz_couro", [bm, capa])


def colete_couro():
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=8, radius1=0.17, radius2=0.15, depth=0.34)
    m.bm_transformar(bm, Matrix.Translation((0, 0, 0.17)))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.02)
    ombro = s.pedra(0.08, (0.13, 0, 0.34), (1, 1, 0.5), 162, 0.15)
    ombro2 = s.pedra(0.08, (-0.13, 0, 0.34), (1, 1, 0.5), 163, 0.15)
    _peca_de_couro("colete_couro", [bm, ombro, ombro2])


def calcas_couro():
    formas = []
    for x in (-0.07, 0.07):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=0.055, radius2=0.065, depth=0.42)
        m.bm_transformar(bm, Matrix.Translation((x, 0, 0.21)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.015)
        formas.append(bm)
    formas.append(caixa((0.27, 0.15, 0.08), (0, 0, 0.44)))
    _peca_de_couro("calcas_couro", formas)


def sapatos_couro():
    formas = []
    for x in (-0.07, 0.07):
        formas.append(s.pedra(0.06, (x, -0.03, 0.04), (0.8, 1.7, 0.6), 165 + int(x > 0), 0.15))
    _peca_de_couro("sapatos_couro", formas, None)



PECAS = {"bracos": lambda: (braco(1), braco(-1)), "faca": faca, "machado": machado, "lanca": lanca, "linguica": linguica,
         "madeira": tora, "pedra": pedra_item, "madeira_refinada": tabua, "cabo": cabo, "resina": resina, "bancada": bancada, "tocha": tocha, "espada": espada, "tocha_apagada": tocha_apagada,
         "terra": terra, "areia": areia, "argila": argila, "carvao": carvao, "pa": pa, "picareta": picareta, "presa": presa,
          "carne_bovina": carne_bovina, "carne_frango": carne_frango, "ovo": ovo, "ninho": ninho,
         "faca_presa": faca_presa, "teia": teia, "carne_bovina_assada": carne_bovina_assada, "carne_frango_assada": carne_frango_assada,
         "linguica_assada": linguica_assada, "ovo_cozido": ovo_cozido,
         "arco": arco, "arco_sem_corda": lambda: arco(False, "arco_sem_corda"), "flecha": flecha, "linha": linha, "couro": couro,
         "minerio_ferro": minerio_ferro, "lingote_ferro": lingote_ferro, "cabo_ferro": cabo_ferro, "chapa_ferro": chapa_ferro,
         "bancada_pedra": bancada_pedra, "capuz_couro": capuz_couro, "colete_couro": colete_couro, "calcas_couro": calcas_couro,
         "sapatos_couro": sapatos_couro,
         "faca_ferro": em_ferro(faca, "faca_ferro"), "machado_ferro": em_ferro(machado, "machado_ferro"),
         "picareta_ferro": em_ferro(picareta, "picareta_ferro"), "pa_ferro": em_ferro(pa, "pa_ferro"),
         "lanca_ferro": em_ferro(lanca, "lanca_ferro"), "espada_ferro": em_ferro(espada, "espada_ferro")}

if __name__ == "__main__":
    for nome in sys.argv[2:] or list(PECAS):
        PECAS[nome]()
