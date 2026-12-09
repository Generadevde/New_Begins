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

# ---------------------------------------------------------------- tronco caído (enfeite do chão da mata)
def tronco_caido():
    m.limpar()
    casca = s.mat("casca", "#3a302c")
    podre = s.mat("podre", "#5a4634")
    musgo = s.mat("musgo", "#4d5a3a")
    fungo = s.brilho("fungo", "#2fd89a", 1.0)
    partes = []
    pts = s.caminho((-2.6, 0, 0.42), (1, 0.08, 0.02), 5.2, 6, 0.08, 201)
    raios = [0.46, 0.44, 0.43, 0.41, 0.4, 0.38, 0.36]
    partes.append(s.variar(m.objeto("tronco", s.tubo(pts, raios[:len(pts)], 7, 0.12, 202), casca), ["#3a302c", "#2c2522", "#433832"], 3))
    # ponta quebrada e oca
    partes.append(m.objeto("oco", s.facetado(s.pedra(0.3, pts[-1] + Vector((0.12, 0, 0)), (0.4, 1, 1), 203, 0.2)), podre))
    rnd = random.Random(204)
    for i in range(7):
        c = pts[rnd.randrange(len(pts))] + Vector((rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), 0.36))
        partes.append(m.objeto("musgo", s.facetado(s.tufo(rnd.uniform(0.18, 0.3), c, (1.4, 1.1, 0.45), 210 + i)), musgo))
    for i in range(4):
        c = pts[1 + i] + Vector((0, 0.42, rnd.uniform(-0.05, 0.15)))
        partes.append(m.objeto("orelha", s.facetado(s.pedra(0.11, c, (1, 0.5, 0.18), 220 + i, 0.1)), fungo if i % 2 else podre))
    # um galho seco espetado
    gp = s.caminho(pts[2], (0.2, -0.4, 1), 1.4, 3, 0.3, 230)
    partes.append(m.objeto("galho", s.tubo(gp, [0.1, 0.06, 0.03, 0.01], 4, 0.1, 231), casca))
    return m.juntar("tronco_caido", partes)


# ---------------------------------------------------------------- cogumelos (alguns brilham fraquinho)
def cogumelos():
    m.limpar()
    pe = s.mat("pe", "#bdb39c")
    chapeus = [s.mat("ch0", "#7a3f2c"), s.mat("ch1", "#8c6a46"), s.brilho("ch2", "#5fd6c0", 0.9)]
    partes = []
    rnd = random.Random(240)
    for i in range(6):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.0, 0.25)
        b = Vector((math.cos(a) * d, math.sin(a) * d, 0))
        alto = rnd.uniform(0.08, 0.28)
        topo = b + Vector((rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), alto))
        partes.append(m.objeto("pe", s.tubo([b, topo], [0.025 + alto * 0.08, 0.018], 5, 0, 250 + i), pe))
        bm = bmesh.new()
        r = 0.05 + alto * 0.35
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=r, radius2=r * 0.25, depth=r * 0.7)
        m.bm_transformar(bm, Matrix.Translation(topo + Vector((0, 0, r * 0.3))))
        partes.append(m.objeto("chapeu", s.facetado(bm), chapeus[0 if i < 2 else (2 if i == 5 else 1)]))
    return m.juntar("cogumelos", partes)


# ---------------------------------------------------------------- samambaia (o mato baixo da mata)
def samambaia():
    m.limpar()
    verdes = [s.mat("s%d" % i, c, 0.95) for i, c in enumerate(["#2e4029", "#37492e", "#283a26"])]
    partes = []
    rnd = random.Random(260)
    for i in range(8):
        a = i * 6.28 / 8 + rnd.uniform(-0.2, 0.2)
        dire = Vector((math.cos(a), math.sin(a), 0))
        lado = Vector((-math.sin(a), math.cos(a), 0))
        comp = rnd.uniform(0.7, 1.0)
        # a folha sobe e arqueia para baixo, em 4 segmentos que afinam
        pts = [Vector((0, 0, 0.02))]
        for k in range(1, 5):
            t = k / 4
            pts.append(dire * comp * t + Vector((0, 0, math.sin(t * 2.4) * 0.55 * comp)))
        bm = bmesh.new()
        anterior = None
        for k, p in enumerate(pts):
            larg = 0.16 * (1 - k / 5) + 0.01
            par = (bm.verts.new(p - lado * larg), bm.verts.new(p + lado * larg))
            if anterior:
                bm.faces.new((anterior[0], anterior[1], par[1], par[0]))
            anterior = par
        partes.append(m.objeto("folha", s.facetado(bm), verdes[i % 3]))
    return m.juntar("samambaia", partes)


# ---------------------------------------------------------------- flores do campo (quentes, para os campos floridos)
def flores_campo():
    m.limpar()
    caule = s.mat("caule", "#3f4a2e")
    petalas = [s.mat("q0", "#c9a54a", 0.9), s.mat("q1", "#b8643f", 0.9), s.mat("q2", "#d9cfb4", 0.9), s.mat("q3", "#a1506a", 0.9)]
    miolo = s.mat("miolo", "#4a3424")
    partes = []
    rnd = random.Random(280)
    for i in range(9):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.0, 0.3)
        b = Vector((math.cos(a) * d, math.sin(a) * d, 0))
        alto = rnd.uniform(0.25, 0.6)
        topo = b + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), alto))
        partes.append(m.objeto("caule", s.tubo([b, (b + topo) / 2, topo], [0.01, 0.008, 0.006], 3, 0, 290 + i), caule))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.075, radius2=0.03, depth=0.03)
        m.bm_transformar(bm, Matrix.Rotation(rnd.uniform(-0.3, 0.3), 4, "X"))
        m.bm_transformar(bm, Matrix.Translation(topo))
        partes.append(m.objeto("flor", s.facetado(bm), petalas[i % 4]))
        partes.append(m.objeto("miolo", s.facetado(s.pedra(0.022, topo + Vector((0, 0, 0.02)), (1, 1, 0.6), 300 + i, 0)), miolo))
    return m.juntar("flores_campo", partes)


# ---------------------------------------------------------------- árvore anciã (gigante, no meio da clareira)
def arvore_ancia():
    m.limpar()
    casca = s.mat("casca", "#2c2523")
    casca2 = s.mat("casca2", "#3d3431")
    folhas = [s.mat("a%d" % i, c, 0.95) for i, c in enumerate(["#25362a", "#2d4030", "#1f2e25", "#34452f", "#3a4a33"])]
    musgo = s.mat("musgo", "#4d5a3a")
    fungo = s.brilho("fungo", "#2fd89a", 1.6)
    partes = []
    # tronco grosso, torcido, com raízes enormes
    pts = s.caminho((0, 0, 0), (0.05, 0.08, 1), 9.0, 8, 0.15, 401)
    raios = [1.7 - 0.13 * i for i in range(len(pts))]
    raios[0] = 2.2
    partes.append(s.variar(m.objeto("tronco", s.tubo(pts, raios, 9, 0.22, 402), casca), ["#2c2523", "#3a302c", "#241f1d"], 4))
    pontas = []
    rnd = random.Random(403)
    for i in range(9):
        a = i * 6.28 / 9 + rnd.uniform(-0.3, 0.3)
        bi = rnd.randint(4, len(pts) - 1)
        d = (math.cos(a), math.sin(a), rnd.uniform(0.25, 0.7))
        gp = s.caminho(pts[bi], d, rnd.uniform(5.0, 7.5), 5, 0.3, 410 + i)
        gr = [raios[bi] * 0.42 * (1 - j / 6) + 0.06 for j in range(len(gp))]
        partes.append(m.objeto("galho", s.tubo(gp, gr, 6, 0.15, 420 + i), casca2))
        pontas += [gp[-1], gp[-3]]
    pontas.append(pts[-1])
    for i, c in enumerate(pontas):
        for j in range(3):
            off = Vector((rnd.uniform(-1.6, 1.6), rnd.uniform(-1.6, 1.6), rnd.uniform(-0.4, 1.0)))
            partes.append(m.objeto("copa", s.tufo(rnd.uniform(1.3, 2.1), c + off, (1.2, 1.2, 0.75), 440 + i * 3 + j),
                                   folhas[(i + j) % len(folhas)]))
    for k in range(7):
        a = k * 6.28 / 7 + 0.2
        rp = s.caminho((0, 0, 1.6), (math.cos(a), math.sin(a), -0.45), 4.5, 4, 0.25, 500 + k)
        rp[-1].z = min(rp[-1].z, -0.1)
        partes.append(m.objeto("raiz", s.tubo(rp, [0.9, 0.6, 0.38, 0.2, 0.06], 6, 0.2, 510 + k), casca))
    # musgo pendurado e fungos que acendem no escuro
    for i, c in enumerate(pontas[:10]):
        x = c + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), -1.0))
        comp = rnd.uniform(1.2, 2.6)
        partes.append(m.objeto("musgo", s.tubo([x, x + Vector((0.05, 0, -comp * 0.5)), x + Vector((0, 0.03, -comp))],
                                               [0.09, 0.05, 0.015], 4, 0.1, 530 + i), musgo))
    for i in range(10):
        k = rnd.randint(0, 3)
        a = rnd.uniform(0, 6.28)
        c = pts[k] + Vector((math.cos(a) * raios[k], math.sin(a) * raios[k], rnd.uniform(0, 0.8)))
        partes.append(m.objeto("fungo", s.facetado(s.pedra(0.2, c, (1, 1, 0.3), 560 + i, 0.1)), fungo))
    return m.juntar("arvore_ancia", partes)


# ---------------------------------------------------------------- arco de pedra (formação natural)
def arco_de_pedra():
    m.limpar()
    tons = ["#6f6a66", "#7d7873", "#5f5a57", "#86807a"]
    mats = [s.mat("r%d" % i, c, 0.9) for i, c in enumerate(tons)]
    musgo = s.mat("musgo", "#56603f")
    partes = []
    # o arco: uma sequência de pedras grandes num semicírculo achatado
    largura, altura = 7.0, 8.5
    n = 22
    rnd = random.Random(600)
    for i in range(n):
        t = i / (n - 1)
        a = math.pi * t
        x = -math.cos(a) * largura
        z = math.sin(a) * altura
        grosso = 2.9 - 1.3 * math.sin(a)   # pernas grossas, topo fino
        c = Vector((x, 0, z + 0.2))
        bm = s.pedra(grosso, c, (1.25, 1.5, 1.05), 610 + i, 0.3)
        ob = m.objeto("bloco", s.facetado(bm), mats[i % 4])
        ob.data.materials.append(musgo)
        for p in ob.data.polygons:
            if p.normal.z > 0.75 and rnd.random() < 0.5:
                p.material_index = 1
        partes.append(ob)
    # pé das pernas
    for lado in (-1, 1):
        for j in range(3):
            c = Vector((lado * largura + rnd.uniform(-1.6, 1.6), rnd.uniform(-1.6, 1.6), 0.3))
            partes.append(m.objeto("pe", s.facetado(s.pedra(rnd.uniform(0.9, 1.5), c, (1.2, 1, 0.7), 640 + j + lado * 5, 0.3)), mats[j]))
    return m.juntar("arco_de_pedra", partes)


# ---------------------------------------------------------------- pedra do mirante (laje plana para sentar e olhar)
def mirante():
    m.limpar()
    tons = ["#77726d", "#6a6561", "#827c76"]
    mats = [s.mat("r%d" % i, c, 0.9) for i, c in enumerate(tons)]
    musgo = s.mat("musgo", "#56603f")
    partes = []
    partes.append(m.objeto("laje", s.facetado(s.pedra(2.2, (0, 0, 0.35), (1.4, 1.0, 0.32), 700, 0.15)), mats[0]))
    partes.append(m.objeto("laje2", s.facetado(s.pedra(1.3, (1.9, 0.9, 0.7), (1.2, 1.0, 0.45), 701, 0.2)), mats[1]))
    partes.append(m.objeto("pedra", s.facetado(s.pedra(0.8, (-2.4, -0.8, 0.5), (1, 1, 0.8), 702, 0.25)), mats[2]))
    partes.append(m.objeto("musgo", s.facetado(s.tufo(0.6, (0.5, -0.6, 0.98), (1.6, 1.2, 0.2), 703)), musgo))
    return m.juntar("mirante", partes)


# ---------------------------------------------------------------- muda (árvore pequena plantada) e muda seca
def muda(seca=False):
    m.limpar()
    caule = s.mat("caule", "#6b5a3e" if seca else "#4f4030")
    terra = s.mat("terra", "#4a3a2c")
    folhas = [s.mat("f%d" % i, c, 0.95) for i, c in enumerate(["#7a6440", "#8a7048", "#5e4c34"] if seca else ["#3d5a2e", "#4a6b35", "#34502a"])]
    partes = []
    partes.append(m.objeto("monte", s.facetado(s.pedra(0.2, (0, 0, -0.04), (1.3, 1.3, 0.35), 900, 0.15)), terra))
    pts = s.caminho((0, 0, 0), (0.05, 0.02, 1), 0.55, 4, 0.12 if not seca else 0.3, 901)
    partes.append(m.objeto("caule", s.tubo(pts, [0.025, 0.02, 0.016, 0.012, 0.008], 5, 0.1, 902), caule))
    rnd = random.Random(903)
    for i in range(6 if not seca else 3):
        k = rnd.randint(1, len(pts) - 1)
        a = i * 6.28 / 6 + rnd.uniform(-0.3, 0.3)
        c = pts[k] + Vector((math.cos(a) * 0.09, math.sin(a) * 0.09, 0.02))
        bm = s.pedra(0.07 if not seca else 0.05, c, (1.4, 0.7, 0.25) if not seca else (1.2, 0.6, 0.2), 910 + i, 0.15)
        m.bm_transformar(bm, Matrix.Translation(-c))
        m.bm_transformar(bm, Matrix.Rotation(a, 4, "Z"))
        m.bm_transformar(bm, Matrix.Rotation(-0.5 if seca else 0.35, 4, "Y"))
        m.bm_transformar(bm, Matrix.Translation(c))
        partes.append(m.objeto("folha", s.facetado(bm), folhas[i % 3]))
    return m.juntar("muda_seca" if seca else "muda", partes)


PECAS = {
    # nome: (função, altura em metros, fica no chão)
    "carvalho": (carvalho, 11.0),
    "pinheiro": (pinheiro, 14.0),
    "arvore_outono": (outono, 12.0),
    "arbusto": (arbusto, 1.3),
    "capim": (capim, 0.8),
    "flores": (flores, 0.55),
    "pedra": (pedra_chao, 0.45),
    "tronco_caido": (tronco_caido, None),
    "cogumelos": (cogumelos, 0.35),
    "samambaia": (samambaia, 0.75),
    "flores_campo": (flores_campo, 0.6),
    "arvore_ancia": (arvore_ancia, 30.0),
    "arco_de_pedra": (arco_de_pedra, None),
    "mirante": (mirante, None),
    "muda": (muda, None),
    "muda_seca": (lambda: muda(True), None),
}

if __name__ == "__main__":
    quais = sys.argv[2:] or list(PECAS)
    for nome in quais:
        f, alto = PECAS[nome]
        ob = f()
        cozinhar(ob, alto, nome)
        if nome in ("carvalho", "pinheiro", "arvore_outono", "arvore_ancia", "arco_de_pedra"):
            versao_de_longe(ob, 0.3)
