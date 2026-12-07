"""Vegetação e pedras do New Begins no estilo sombrio facetado.

Cada peça sai em .glb com a cor gravada nos vértices (atributo "Color") e só
dois materiais: "corpo" (cor normal) e "brilho" (acende; a força vai no alfa
da cor, dividida por 10). No Godot um shader só pinta tudo.

Uso: python3 flora_sombria.py <pasta_de_saida> [peças...]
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

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "flora"
os.makedirs(SAIDA, exist_ok=True)


# ---------------------------------------------------------------- exportar
CLAREAR = 1.45  # no jogo a luz é mais fraca que na foto do Blender
def cozinhar(ob, altura=None, nome=None):
    """Passa a cor de cada face para os vértices e deixa só corpo/brilho."""
    malha = ob.data
    if altura:
        zs = [v.co.z for v in malha.vertices]
        k = altura / (max(zs) - min(0.0, min(zs)))
        for v in malha.vertices:
            v.co *= k
    atr = malha.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    corpo = bpy.data.materials.new("corpo")
    brilho = bpy.data.materials.new("brilho")
    info = []
    for mt in malha.materials:
        b = mt.node_tree.nodes["Principled BSDF"]
        cor = tuple(b.inputs["Base Color"].default_value)[:3]
        forca = b.inputs["Emission Strength"].default_value
        info.append((cor, forca))
    for p in malha.polygons:
        cor, forca = info[p.material_index]
        a = min(forca / 10.0, 1.0) if forca > 0 else 1.0
        if forca == 0:
            cor = tuple(min(c * CLAREAR, 1.0) for c in cor)
        for li in p.loop_indices:
            atr.data[li].color = cor + (a,)
        p.material_index = 1 if forca > 0 else 0
    usa_brilho = any(f > 0 for _, f in info)
    malha.materials.clear()
    malha.materials.append(corpo)
    if usa_brilho:
        malha.materials.append(brilho)
    malha.color_attributes.active_color = atr
    ob.name = nome or ob.name
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    caminho = os.path.join(SAIDA, ob.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=caminho, use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_apply=True)
    print(ob.name, len(malha.polygons), "faces", flush=True)
    return ob


def versao_de_longe(ob, proporcao):
    """Mesma peça com bem menos faces, para as árvores distantes."""
    d = ob.modifiers.new("menos", "DECIMATE")
    d.ratio = proporcao
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="menos")
    caminho = os.path.join(SAIDA, ob.name + "_longe.glb")
    bpy.ops.export_scene.gltf(filepath=caminho, use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_apply=True)
    print(ob.name, "longe", len(ob.data.polygons), "faces", flush=True)


# ---------------------------------------------------------------- pinheiro
def pinheiro():
    m.limpar()
    casca = s.mat("casca", "#2b2422")
    folhas = ["#1d2a25", "#22312a", "#1a2420", "#283629"]
    mats = [s.mat("p%d" % i, c, 0.95) for i, c in enumerate(folhas)]
    partes = []
    pts = s.caminho((0, 0, 0), (0.05, 0.02, 1), 7.0, 6, 0.06, 4)
    raios = [0.32 - 0.045 * i for i in range(len(pts))]
    raios[0] = 0.42
    partes.append(m.objeto("tronco", s.tubo(pts, raios, 5, 0.15, 1), casca))
    rnd = random.Random(8)
    andares = 6
    for i in range(andares):
        t = i / (andares - 1)
        z = 1.6 + t * 4.9
        c = Vector((pts[0].x + (pts[-1].x - pts[0].x) * (z / 7), pts[0].y + (pts[-1].y - pts[0].y) * (z / 7), z))
        r = 1.9 * (1 - t) + 0.45
        h = 1.7 - 0.5 * t
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=r, radius2=0.05, depth=h)
        for v in bm.verts:
            if v.co.z < 0:  # pontas da saia caem e tremem
                v.co.z -= rnd.uniform(0.1, 0.45)
                v.co.x *= rnd.uniform(0.85, 1.15)
                v.co.y *= rnd.uniform(0.85, 1.15)
        m.bm_transformar(bm, Matrix.Rotation(rnd.uniform(0, 6.28), 4, "Z"))
        m.bm_transformar(bm, Matrix.Translation(c + Vector((0, 0, h / 2))))
        partes.append(m.objeto("andar", s.facetado(bm), mats[i % len(mats)]))
    # galhos secos lá embaixo
    for k in range(3):
        a = k * 2.1 + 0.5
        b = pts[1] + Vector((0, 0, 0.3 * k))
        gp = s.caminho(b, (math.cos(a), math.sin(a), 0.1), 1.1, 3, 0.3, 30 + k)
        partes.append(m.objeto("seco", s.tubo(gp, [0.06, 0.04, 0.025, 0.01], 4, 0.1, 40 + k), casca))
    for k in range(4):
        a = k * 1.7
        rp = s.caminho((0, 0, 0.3), (math.cos(a), math.sin(a), -0.6), 0.8, 2, 0.2, 50 + k)
        partes.append(m.objeto("raiz", s.tubo(rp, [0.16, 0.08, 0.03], 4, 0.2, 60 + k), casca))
    return m.juntar("pinheiro", partes)


# ---------------------------------------------------------------- árvore de outono (meio morta)
def outono():
    m.limpar()
    casca = s.mat("casca", "#3a3330")
    casca2 = s.mat("casca2", "#4b4440")
    folhas = [s.mat("o%d" % i, c, 0.95) for i, c in enumerate(["#5b3a28", "#4a2e22", "#6b4a2c", "#3f2a20"])]
    partes = []
    pts = s.caminho((0, 0, 0), (-0.1, 0.1, 1), 3.6, 6, 0.25, 11)
    raios = [0.42 - 0.05 * i for i in range(len(pts))]
    raios[0] = 0.55
    partes.append(m.objeto("tronco", s.tubo(pts, raios, 6, 0.2, 2), casca))
    pontas = []
    for i, (bi, d, comp) in enumerate([(3, (1, 0.2, 0.9), 2.4), (4, (-1, 0.3, 0.8), 2.3), (5, (0.2, -1, 0.9), 2.0),
                                       (5, (-0.2, 1, 1.0), 2.1), (6, (0.3, 0.2, 1), 1.6), (2, (1, -0.6, 0.4), 1.8)]):
        gp = s.caminho(pts[bi], d, comp, 4, 0.35, 70 + i)
        gr = [raios[bi] * 0.5 * (1 - j / 5) + 0.02 for j in range(len(gp))]
        partes.append(m.objeto("galho", s.tubo(gp, gr, 5, 0.15, 80 + i), casca2))
        for j in range(2):
            sp = s.caminho(gp[-2], Vector(d) + Vector((0.4 * (j - 0.5), 0.3, 0.6)), 0.8, 2, 0.5, 90 + i * 2 + j)
            partes.append(m.objeto("ponta", s.tubo(sp, [0.05, 0.03, 0.01], 4, 0.1, 100 + i), casca2))
            pontas.append(sp[-1])
    rnd = random.Random(12)
    # folhas ralas: só alguns tufos, a árvore está perdendo as folhas
    for i, c in enumerate(pontas):
        if rnd.random() < 0.55:
            off = Vector((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), rnd.uniform(-0.2, 0.2)))
            partes.append(m.objeto("tufo", s.tufo(rnd.uniform(0.45, 0.75), c + off, (1.15, 1.15, 0.85), 110 + i),
                                   folhas[i % len(folhas)]))
    for k in range(4):
        a = k * 1.6 + 0.2
        rp = s.caminho((0, 0, 0.4), (math.cos(a), math.sin(a), -0.5), 1.1, 3, 0.2, 120 + k)
        rp[-1].z = min(rp[-1].z, -0.05)
        partes.append(m.objeto("raiz", s.tubo(rp, [0.22, 0.14, 0.07, 0.03], 5, 0.2, 130 + k), casca))
    return m.juntar("arvore_outono", partes)


# ---------------------------------------------------------------- arbusto (dá resina)
def arbusto():
    m.limpar()
    folhas = [s.mat("a%d" % i, c, 0.95) for i, c in enumerate(["#2f4430", "#3a5236", "#28392a", "#456040", "#34492f"])]
    galho = s.mat("galho", "#3a2e28")
    resina = s.brilho("resina", "#4fd86a", 1.2)
    partes = []
    rnd = random.Random(21)
    # muitas folhas pequenas em leque (lê como planta, não como pedra)
    for i in range(26):
        a = rnd.uniform(0, 6.28)
        alto = rnd.uniform(0.25, 0.95)
        d = rnd.uniform(0.15, 0.55) * (1.0 - alto * 0.35)
        c = Vector((math.cos(a) * d, math.sin(a) * d, alto))
        tam = rnd.uniform(0.16, 0.26)
        fora = Vector((math.cos(a), math.sin(a), 0.6)).normalized()
        lado = Vector((-math.sin(a), math.cos(a), 0)) * tam * 0.45
        bm = bmesh.new()
        v = [bm.verts.new(c - fora * tam * 0.4), bm.verts.new(c + lado), bm.verts.new(c + fora * tam + Vector((0, 0, -0.05))), bm.verts.new(c - lado)]
        bm.faces.new(v)
        partes.append(m.objeto("folha", s.facetado(bm), folhas[i % len(folhas)]))
    for i in range(4):
        a = i * 1.6 + 0.3
        c = Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.45))
        partes.append(m.objeto("miolo", s.tufo(0.22, c, (1.1, 1.1, 1.0), 200 + i, 0.25), folhas[2]))
    for k in range(5):
        a = k * 1.3 + 0.6
        gp = s.caminho((0, 0, 0.05), (math.cos(a), math.sin(a), 1.6), 1.05, 3, 0.3, 220 + k)
        partes.append(m.objeto("graveto", s.tubo(gp, [0.03, 0.022, 0.014, 0.006], 4, 0.1, 230 + k), galho))
    for k in range(5):
        a = rnd.uniform(0, 6.28)
        c = Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, rnd.uniform(0.4, 0.8)))
        partes.append(m.objeto("gota", s.pedra(0.045, c, (1, 1, 1.4), 240 + k, 0.2), resina))
    return m.juntar("arbusto", partes)


# ---------------------------------------------------------------- capim
def capim():
    m.limpar()
    mats = [s.mat("c%d" % i, c, 0.95) for i, c in enumerate(["#3c4630", "#4a5136", "#565638", "#343f2c"])]
    partes = []
    rnd = random.Random(31)
    for i in range(9):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.0, 0.18)
        b = Vector((math.cos(a) * d, math.sin(a) * d, 0))
        alto = rnd.uniform(0.55, 1.0)
        curva = Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(0.1, 0.3)
        lado = Vector((-math.sin(a), math.cos(a), 0)) * rnd.uniform(0.025, 0.04)
        bm = bmesh.new()
        v = [bm.verts.new(b - lado), bm.verts.new(b + lado),
             bm.verts.new(b + curva * 0.4 + Vector((0, 0, alto * 0.55)) + lado * 0.6),
             bm.verts.new(b + curva * 0.4 + Vector((0, 0, alto * 0.55)) - lado * 0.6),
             bm.verts.new(b + curva + Vector((0, 0, alto)))]
        bm.faces.new((v[0], v[1], v[2], v[3]))
        bm.faces.new((v[3], v[2], v[4]))
        partes.append(m.objeto("folha", s.facetado(bm), mats[i % len(mats)]))
    return m.juntar("capim", partes)


# ---------------------------------------------------------------- flores
def flores():
    m.limpar()
    caule = s.mat("caule", "#3a4430")
    petalas = [s.mat("pet0", "#8a7fa0", 0.9), s.mat("pet1", "#b9b3a4", 0.9), s.mat("pet2", "#6f6a8c", 0.9)]
    miolo = s.brilho("miolo", "#c8d8ff", 0.6)
    partes = []
    rnd = random.Random(41)
    for i in range(5):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.0, 0.16)
        b = Vector((math.cos(a) * d, math.sin(a) * d, 0))
        alto = rnd.uniform(0.3, 0.55)
        topo = b + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), alto))
        partes.append(m.objeto("caule", s.tubo([b, (b + topo) / 2 + Vector((0.02, 0, 0)), topo], [0.01, 0.008, 0.006], 3, 0, 300 + i), caule))
        # flor caidinha: pétalas num cone virado
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=5, radius1=0.07, radius2=0.012, depth=0.06)
        m.bm_transformar(bm, Matrix.Rotation(rnd.uniform(0.3, 0.7), 4, "X"))
        m.bm_transformar(bm, Matrix.Translation(topo))
        partes.append(m.objeto("flor", s.facetado(bm), petalas[i % 3]))
        partes.append(m.objeto("miolo", s.pedra(0.014, topo, (1, 1, 1), 310 + i, 0), miolo))
    # folhas na base
    for k in range(3):
        a = k * 2.1
        bm = bmesh.new()
        v = [bm.verts.new((0, 0, 0.01)), bm.verts.new((math.cos(a + 0.3) * 0.08, math.sin(a + 0.3) * 0.08, 0.06)),
             bm.verts.new((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.04)), bm.verts.new((math.cos(a - 0.3) * 0.08, math.sin(a - 0.3) * 0.08, 0.06))]
        bm.faces.new(v)
        partes.append(m.objeto("folha", s.facetado(bm), caule))
    return m.juntar("flores", partes)


# ---------------------------------------------------------------- pedra
def pedra_chao():
    m.limpar()
    # cinza-claro de pedra, bem diferente do chão (como o ícone do inventário)
    tons = ["#8c8e92", "#7a7c81", "#9b9da1", "#83807c"]
    mats = [s.mat("r%d" % i, c, 0.9) for i, c in enumerate(tons)]
    musgo = s.mat("musgo", "#5a6644")
    partes = []
    bm = s.pedra(0.42, (0, 0, 0.12), (1.3, 1.0, 0.65), 51, 0.28)
    ob = m.objeto("pedra", s.facetado(bm), mats[0])
    for i in range(1, 4):
        ob.data.materials.append(mats[i])
    ob.data.materials.append(musgo)
    rnd = random.Random(52)
    for p in ob.data.polygons:
        if p.normal.z > 0.8 and rnd.random() < 0.2:
            p.material_index = 4
        else:
            p.material_index = rnd.randrange(4)
    partes.append(ob)
    partes.append(m.objeto("lasca", s.facetado(s.pedra(0.16, (0.48, 0.18, 0.04), (1.2, 1, 0.6), 53, 0.3)), mats[1]))
    return m.juntar("pedra", partes)


# ---------------------------------------------------------------- carvalho (a árvore aprovada)
def carvalho():
    return s.arvore()


PECAS = {
    # nome: (função, altura em metros, fica no chão)
    "carvalho": (carvalho, 11.0),
    "pinheiro": (pinheiro, 14.0),
    "arvore_outono": (outono, 12.0),
    "arbusto": (arbusto, 1.3),
    "capim": (capim, 0.8),
    "flores": (flores, 0.55),
    "pedra": (pedra_chao, 0.45),
}

if __name__ == "__main__":
    quais = sys.argv[2:] or list(PECAS)
    for nome in quais:
        f, alto = PECAS[nome]
        ob = f()
        cozinhar(ob, alto, nome)
        if nome in ("carvalho", "pinheiro", "arvore_outono"):
            versao_de_longe(ob, 0.3)
