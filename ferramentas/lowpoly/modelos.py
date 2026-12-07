"""Modelos low poly do New Begins, feitos por código no Blender (bpy).

Três estilos para comparar:
  A facetado       faces retas e cores chapadas
  B blocado        caixas com textura de pixel art (jeito Minecraft/Blockbench)
  C suave          formas arredondadas e cor em degradê

Três peças: carvalho, esqueleto e machado. Cada uma é renderizada sozinha e
exportada em .glb (glTF) para o Godot.

Uso: python3 modelos.py <pasta_de_saida>
"""
import math
import os
import random
import sys

import bpy  # tem que vir antes de bmesh e mathutils
import bmesh
from mathutils import Matrix, Vector
from PIL import Image

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "saida"
os.makedirs(SAIDA, exist_ok=True)


# ---------------------------------------------------------------- básico
def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def objeto(nome, bm, material=None, suave=False):
    malha = bpy.data.meshes.new(nome)
    bm.to_mesh(malha)
    bm.free()
    for p in malha.polygons:
        p.use_smooth = suave
    ob = bpy.data.objects.new(nome, malha)
    bpy.context.scene.collection.objects.link(ob)
    if material:
        malha.materials.append(material)
    return ob


def cor_hex(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def mat_cor(nome, cor, aspereza=0.9):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = cor_hex(cor) if isinstance(cor, str) else cor
    b.inputs["Roughness"].default_value = aspereza
    return m


def mat_vertices(nome):
    """Material que usa a cor de cada vértice (atributo 'cor')."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nos = m.node_tree.nodes
    b = nos["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.85
    attr = nos.new("ShaderNodeAttribute")
    attr.attribute_name = "cor"
    m.node_tree.links.new(attr.outputs["Color"], b.inputs["Base Color"])
    return m


def mat_textura(nome, caminho):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nos = m.node_tree.nodes
    b = nos["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.95
    t = nos.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(caminho)
    t.interpolation = "Closest"  # pixel art
    m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    m.node_tree.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    return m


def bm_transformar(bm, mat):
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)


def bm_cilindro(r1, r2, altura, lados, base=Vector((0, 0, 0)), direcao=Vector((0, 0, 1))):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lados, radius1=r1, radius2=r2, depth=altura)
    bm_transformar(bm, Matrix.Translation((0, 0, altura / 2)))
    rot = Vector((0, 0, 1)).rotation_difference(direcao.normalized()).to_matrix().to_4x4()
    bm_transformar(bm, Matrix.Translation(base) @ rot)
    return bm


def bm_esfera(raio, sub, centro, escala=(1, 1, 1), tremor=0.0, semente=0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=raio)
    rnd = random.Random(semente)
    for v in bm.verts:
        if tremor:
            v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * tremor * raio
        v.co = Vector((v.co.x * escala[0], v.co.y * escala[1], v.co.z * escala[2]))
    bm_transformar(bm, Matrix.Translation(centro))
    return bm


def bm_caixa(tam, centro, rot_z=0.0, rot_x=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm_transformar(bm, Matrix.Diagonal((tam[0], tam[1], tam[2], 1)))
    bm_transformar(bm, Matrix.Rotation(rot_x, 4, "X"))
    bm_transformar(bm, Matrix.Rotation(rot_z, 4, "Z"))
    bm_transformar(bm, Matrix.Translation(centro))
    return bm


def bm_perfil(pontos, espessura):
    """Contorno 2D (x, z) extrudado na espessura (eixo y)."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, -espessura / 2, z)) for x, z in pontos]
    face = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    novos = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, espessura, 0), verts=novos)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def uv_caixa_inteira(ob, repete=(1, 1)):
    """Cada face da caixa recebe a textura inteira (jeito Minecraft)."""
    malha = ob.data
    uv = malha.uv_layers.new(name="UV")
    for p in malha.polygons:
        cantos = [(0, 0), (repete[0], 0), (repete[0], repete[1]), (0, repete[1])]
        for k, li in enumerate(p.loop_indices):
            uv.data[li].uv = cantos[k % 4]


def pintar_degrade(ob, baixo, cima, ruido=0.0, semente=0):
    """Cor de vértice do mais escuro (embaixo) ao mais claro (em cima)."""
    malha = ob.data
    atr = malha.color_attributes.new(name="cor", type="FLOAT_COLOR", domain="POINT")
    zs = [v.co.z for v in malha.vertices]
    z0, z1 = min(zs), max(zs)
    rnd = random.Random(semente)
    b, c = cor_hex(baixo), cor_hex(cima)
    for v in malha.vertices:
        t = (v.co.z - z0) / max(z1 - z0, 1e-6)
        t = min(max(t + rnd.uniform(-ruido, ruido), 0), 1)
        atr.data[v.index].color = tuple(b[i] * (1 - t) + c[i] * t for i in range(3)) + (1.0,)


def juntar(nome, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = nome
    return objs[0]


# ---------------------------------------------------------------- texturas
def texturas_pixel():
    """Texturas de 16x16 em pixel art, geradas aqui mesmo."""
    pasta = os.path.join(SAIDA, "texturas")
    os.makedirs(pasta, exist_ok=True)
    rnd = random.Random(7)

    def salvar(nome, img):
        caminho = os.path.join(pasta, nome + ".png")
        img.save(caminho)
        return caminho

    def ruidosa(base, variacoes, semente):
        r = random.Random(semente)
        img = Image.new("RGBA", (16, 16))
        for y in range(16):
            for x in range(16):
                img.putpixel((x, y), cor_px(r.choice(variacoes) if r.random() < 0.55 else base))
        return img

    def cor_px(h):
        h = h.lstrip("#")
        return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

    t = {}
    # casca: listras verticais
    casca = Image.new("RGBA", (16, 16))
    for y in range(16):
        for x in range(16):
            tons = ["#5a3a22", "#6b4428", "#7a5232", "#4a2f1c"]
            k = (x // 3 + (y // 5) * (x % 2)) % 4
            if rnd.random() < 0.15:
                k = rnd.randrange(4)
            casca.putpixel((x, y), cor_px(tons[k]))
    t["casca"] = salvar("casca", casca)
    t["folha"] = salvar("folha", ruidosa("#4f7a2a", ["#3f6a22", "#6d9a35", "#5f8f30", "#86b046", "#355c1c"], 3))
    # osso: claro com sombra nas bordas
    osso = Image.new("RGBA", (16, 16))
    for y in range(16):
        for x in range(16):
            borda = min(x, y, 15 - x, 15 - y)
            c = "#b9aa82" if borda == 0 else ("#d8cba3" if borda == 1 else ("#e8ddbb" if rnd.random() < 0.8 else "#cfc197"))
            osso.putpixel((x, y), cor_px(c))
    t["osso"] = salvar("osso", osso)
    # tronco do esqueleto: costelas
    peito = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y in range(16):
        for x in range(16):
            if 6 <= x <= 9:
                peito.putpixel((x, y), cor_px("#e3d6b0" if y % 2 else "#c9bb92"))
            elif y % 3 == 0 and 2 <= x <= 13:
                peito.putpixel((x, y), cor_px("#e3d6b0"))
            elif y % 3 == 1 and 2 <= x <= 13:
                peito.putpixel((x, y), cor_px("#a99a72"))
            else:
                peito.putpixel((x, y), cor_px("#2a2420"))
    t["peito"] = salvar("peito", peito)
    # cabeça do esqueleto: olhos e dentes
    cabeca = Image.open(t["osso"]).copy()
    for (x, y) in [(3, 6), (4, 6), (3, 7), (4, 7), (11, 6), (12, 6), (11, 7), (12, 7)]:
        cabeca.putpixel((x, y), cor_px("#15100c"))
    for x in range(4, 12):
        cabeca.putpixel((x, 12), cor_px("#15100c" if x % 2 else "#e8ddbb"))
    cabeca.putpixel((7, 9), cor_px("#3a2e26"))
    cabeca.putpixel((8, 9), cor_px("#3a2e26"))
    t["cabeca"] = salvar("cabeca", cabeca)
    t["pedra"] = salvar("pedra", ruidosa("#8a8d92", ["#6f7277", "#a3a6ab", "#7b7e83", "#5f6267"], 5))
    t["cabo"] = salvar("cabo", ruidosa("#8a5a32", ["#7a4c28", "#9c6a3c", "#6b4022"], 9))
    t["pano"] = salvar("pano", ruidosa("#6e2a22", ["#5a1f19", "#82352b", "#4a1913"], 11))
    t["amarra"] = salvar("amarra", ruidosa("#6b7a3a", ["#5a682e", "#7e8f45", "#4b5726"], 13))
    return t


# ---------------------------------------------------------------- árvore
def arvore(estilo):
    limpar()
    partes = []
    if estilo == "B":
        tx = texturas_pixel()
        casca, folha = mat_textura("casca", tx["casca"]), mat_textura("folha", tx["folha"])
        tronco = objeto("tronco", bm_caixa((0.6, 0.6, 3.6), (0, 0, 1.8)), casca)
        uv_caixa_inteira(tronco, (1, 4))
        partes.append(tronco)
        for tam, c in [((3.4, 3.4, 1.4), (0, 0, 3.7)), ((2.6, 2.6, 1.2), (0, 0, 4.9)), ((1.4, 1.4, 0.8), (0, 0, 5.8)),
                       ((1.2, 1.2, 1.0), (1.6, 0.4, 3.4)), ((1.0, 1.0, 1.0), (-1.5, -0.6, 3.5))]:
            o = objeto("copa", bm_caixa(tam, c), folha)
            uv_caixa_inteira(o, (max(1, round(tam[0] / 0.9)), max(1, round(tam[2] / 0.9))))
            partes.append(o)
        return juntar("carvalho_B", partes)

    suave = estilo == "C"
    lados = 10 if suave else 6
    sub = 2 if suave else 1
    if suave:
        mat_t, mat_f = mat_vertices("tronco"), mat_vertices("copa")
    else:
        mat_t = mat_cor("tronco", "#6b4428")
        verdes = [mat_cor("f%d" % i, c) for i, c in enumerate(["#4f7a2a", "#5f8f30", "#6d9a35", "#557f2c", "#7aa63c"])]
    t = objeto("tronco", bm_cilindro(0.42, 0.26, 3.4, lados), mat_t, suave)
    galhos = [objeto("galho", bm_cilindro(0.16, 0.08, 1.8, lados, Vector((0.1, 0, 2.6)), Vector((1, 0.2, 1.1))), mat_t, suave),
              objeto("galho", bm_cilindro(0.15, 0.07, 1.6, lados, Vector((-0.1, 0, 2.8)), Vector((-1, -0.3, 1.2))), mat_t, suave)]
    # raízes
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        galhos.append(objeto("raiz", bm_cilindro(0.16, 0.05, 0.8, lados, Vector((0, 0, 0.25)),
                                                 Vector((math.cos(a), math.sin(a), -0.35))), mat_t, suave))
    if suave:
        for o in [t] + galhos:
            pintar_degrade(o, "#4a2f1c", "#7a5232")
    partes += [t] + galhos
    copas = [((0, 0, 4.5), 1.9), ((1.5, 0.3, 3.9), 1.35), ((-1.5, -0.2, 4.0), 1.4), ((0.3, 1.3, 3.8), 1.2),
             ((-0.2, -1.3, 3.9), 1.25), ((0.4, 0.1, 5.6), 1.2)]
    for i, (c, r) in enumerate(copas):
        bm = bm_esfera(r, sub, Vector(c), (1.0, 1.0, 0.85), tremor=0.12 if not suave else 0.05, semente=i)
        o = objeto("copa", bm, mat_f if suave else verdes[i % len(verdes)], suave)
        if suave:
            pintar_degrade(o, "#3c6420", "#9cc452", ruido=0.08, semente=i)
        partes.append(o)
    return juntar("carvalho_" + estilo, partes)


# ---------------------------------------------------------------- esqueleto
def esqueleto(estilo):
    limpar()
    partes = []
    if estilo == "B":
        tx = texturas_pixel()
        osso, peito, cab, pano, ferro = (mat_textura("osso", tx["osso"]), mat_textura("peito", tx["peito"]),
                                         mat_textura("cabeca", tx["cabeca"]), mat_textura("pano", tx["pano"]),
                                         mat_textura("pedra", tx["pedra"]))
        cabeca = objeto("cabeca", bm_caixa((0.42, 0.42, 0.42), (0, 0, 1.55)), cab)
        corpo = objeto("corpo", bm_caixa((0.42, 0.2, 0.62), (0, 0, 1.03)), peito)
        uv_caixa_inteira(cabeca)
        uv_caixa_inteira(corpo)
        partes += [cabeca, corpo]
        for x in (-0.3, 0.3):
            braco = objeto("braco", bm_caixa((0.12, 0.12, 0.64), (x, 0, 1.02)), osso)
            uv_caixa_inteira(braco, (1, 4))
            perna = objeto("perna", bm_caixa((0.13, 0.13, 0.72), (x * 0.38, 0, 0.36)), osso)
            uv_caixa_inteira(perna, (1, 4))
            partes += [braco, perna]
        saia = objeto("saia", bm_caixa((0.46, 0.24, 0.22), (0, 0, 0.72)), pano)
        uv_caixa_inteira(saia)
        ombro = objeto("ombro", bm_caixa((0.2, 0.24, 0.1), (-0.3, 0, 1.37)), ferro)
        uv_caixa_inteira(ombro)
        lamina = objeto("espada", bm_caixa((0.05, 0.03, 0.8), (0.3, -0.12, 0.6)), ferro)
        uv_caixa_inteira(lamina, (1, 5))
        partes += [saia, ombro, lamina]
        return juntar("esqueleto_B", partes)

    suave = estilo == "C"
    lados = 10 if suave else 6
    sub = 2 if suave else 1
    osso = mat_cor("osso", "#e3d6b0", 0.7)
    escuro = mat_cor("buraco", "#15100c")
    pano = mat_cor("pano", "#6e2a22")
    ferro = mat_cor("ferro", "#7a7f86", 0.5)
    ferrugem = mat_cor("ferrugem", "#8a4b2a")

    def osso_entre(a, b, r):
        a, b = Vector(a), Vector(b)
        o = objeto("osso", bm_cilindro(r, r * 0.85, (b - a).length, lados, a, b - a), osso, suave)
        partes.append(o)

    def junta(c, r):
        partes.append(objeto("junta", bm_esfera(r, 1, Vector(c)), osso, suave))

    # cabeça (frente = -Y)
    partes.append(objeto("cranio", bm_esfera(0.14, sub, Vector((0, 0, 1.6)), (0.95, 1.05, 1.1), tremor=0.04), osso, suave))
    partes.append(objeto("queixo", bm_caixa((0.17, 0.12, 0.07), (0, -0.04, 1.46)), osso, suave))
    for x in (-0.05, 0.05):
        partes.append(objeto("olho", bm_esfera(0.035, 1, Vector((x, -0.12, 1.62))), escuro, suave))
    partes.append(objeto("nariz", bm_esfera(0.02, 1, Vector((0, -0.14, 1.56))), escuro, suave))
    # coluna e costelas
    osso_entre((0, 0.03, 0.95), (0, 0.03, 1.45), 0.03)
    for i in range(4):
        z = 1.36 - i * 0.08
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=lados + 2, radius1=0.15 - i * 0.012,
                              radius2=0.15 - i * 0.012, depth=0.025)
        bm_transformar(bm, Matrix.Diagonal((1.0, 0.7, 1.0, 1.0)))
        bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.02)
        partes.append(objeto("costela", bm, osso, suave))
    osso_entre((-0.2, 0, 1.42), (0.2, 0, 1.42), 0.022)  # clavícula
    partes.append(objeto("bacia", bm_cilindro(0.12, 0.15, 0.12, lados, Vector((0, 0, 0.86))), osso, suave))
    partes.append(objeto("pano", bm_cilindro(0.2, 0.25, 0.3, lados + 2, Vector((0, 0, 0.62))), pano, suave))
    # braços e pernas
    for lado in (-1, 1):
        osso_entre((0.21 * lado, 0, 1.4), (0.25 * lado, 0, 1.12), 0.028)
        junta((0.25 * lado, 0, 1.12), 0.035)
        osso_entre((0.25 * lado, 0, 1.12), (0.27 * lado, -0.08, 0.86), 0.022)
        partes.append(objeto("mao", bm_caixa((0.05, 0.06, 0.09), (0.27 * lado, -0.09, 0.8)), osso, suave))
        osso_entre((0.09 * lado, 0, 0.84), (0.1 * lado, 0, 0.47), 0.034)
        junta((0.1 * lado, 0, 0.47), 0.04)
        osso_entre((0.1 * lado, 0, 0.47), (0.1 * lado, 0, 0.07), 0.028)
        partes.append(objeto("pe", bm_caixa((0.08, 0.16, 0.05), (0.1 * lado, -0.05, 0.03)), osso, suave))
    # ombreira enferrujada e espada
    partes.append(objeto("ombreira", bm_esfera(0.11, 1, Vector((-0.23, 0, 1.43)), (1.1, 1.1, 0.55)), ferrugem, suave))
    partes.append(objeto("lamina", bm_perfil([(-0.03, 0.0), (0.03, 0.0), (0.035, 0.72), (0.0, 0.82), (-0.035, 0.72)], 0.015), ferro, suave))
    lam = partes[-1]
    lam.location = (0.27, -0.12, 0.7)
    lam.rotation_euler = (0.0, 0.0, 0.0)
    partes.append(objeto("guarda", bm_caixa((0.16, 0.03, 0.03), (0.27, -0.12, 0.71)), ferrugem, suave))
    partes.append(objeto("punho", bm_cilindro(0.018, 0.018, 0.13, lados, Vector((0.27, -0.12, 0.58))), ferrugem, suave))
    ob = juntar("esqueleto_" + estilo, partes)
    if suave:
        bpy.context.view_layer.objects.active = ob
    return ob


# ---------------------------------------------------------------- machado
def machado(estilo):
    limpar()
    partes = []
    if estilo == "B":
        tx = texturas_pixel()
        cabo, pedra, amarra = mat_textura("cabo", tx["cabo"]), mat_textura("pedra", tx["pedra"]), mat_textura("amarra", tx["amarra"])
        c = objeto("cabo", bm_caixa((0.06, 0.06, 0.9), (0, 0, 0.45)), cabo)
        uv_caixa_inteira(c, (1, 8))
        partes.append(c)
        for tam, cen in [((0.16, 0.05, 0.22), (0.1, 0, 0.8)), ((0.1, 0.05, 0.3), (0.21, 0, 0.8)), ((0.05, 0.05, 0.36), (0.28, 0, 0.8))]:
            o = objeto("lamina", bm_caixa(tam, cen), pedra)
            uv_caixa_inteira(o)
            partes.append(o)
        a = objeto("amarra", bm_caixa((0.09, 0.08, 0.16), (0, 0, 0.8)), amarra)
        uv_caixa_inteira(a)
        partes.append(a)
        return juntar("machado_B", partes)

    suave = estilo == "C"
    lados = 10 if suave else 6
    cabo = mat_cor("cabo", "#8a5a32")
    pedra = mat_cor("pedra", "#8a8d92", 0.8)
    amarra = mat_cor("amarra", "#6b7a3a")
    partes.append(objeto("cabo", bm_cilindro(0.028, 0.024, 0.92, lados), cabo, suave))
    if suave:
        perfil = []
        for i in range(13):
            a = -1.1 + i * 2.2 / 12
            perfil.append((0.06 + 0.22 * math.cos(a) ** 0.7 * (1 if math.cos(a) > 0 else 0), 0.8 + 0.19 * math.sin(a)))
        perfil = [(0.02, 0.86), (0.02, 0.74)] + [(0.06 + 0.2 * math.cos(a) ** 0.8, 0.8 + 0.2 * math.sin(a))
                                                    for a in [(-1.2 + k * 0.2) for k in range(13)]]
        perfil = [(0.02, 0.74)] + [(0.06 + 0.2 * math.cos(a) ** 0.8, 0.8 + 0.2 * math.sin(a))
                                   for a in [(-1.2 + k * 0.2) for k in range(13)]] + [(0.02, 0.86)]
    else:
        perfil = [(0.0, 0.72), (0.1, 0.71), (0.2, 0.64), (0.27, 0.62), (0.3, 0.8), (0.27, 0.98), (0.2, 0.96), (0.1, 0.89), (0.0, 0.88)]
    bm = bm_perfil(perfil, 0.07)
    # o gume afina: os vértices longe do cabo encostam no meio
    for v in bm.verts:
        v.co.y *= max(0.15, 1.0 - v.co.x / 0.32)
    lamina = objeto("lamina", bm, pedra, suave)
    if suave:
        mod = lamina.modifiers.new("chanfro", "BEVEL")
        mod.width = 0.008
        mod.segments = 2
    partes.append(lamina)
    for z in (0.74, 0.8, 0.86):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=lados, radius1=0.04, radius2=0.04, depth=0.025)
        bm_transformar(bm, Matrix.Translation((0, 0, z)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
        partes.append(objeto("amarra", bm, amarra, suave))
    return juntar("machado_" + estilo, partes)


# ---------------------------------------------------------------- foto
def fotografar(ob, nome, distancia=1.0, alvo_z=None, lado=1.0):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.samples = 48
    cena.cycles.device = "CPU"
    cena.render.resolution_x = 420
    cena.render.resolution_y = 420
    cena.render.film_transparent = False
    cena.view_settings.view_transform = "Standard"  # cores como foram escolhidas
    cena.view_settings.look = "None"
    mundo = bpy.data.worlds.new("mundo")
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs["Color"].default_value = cor_hex("#9cc3e6")
    mundo.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    cena.world = mundo
    # chão
    chao = objeto("chao", bm_caixa((400, 400, 0.02), (0, 0, -0.01)), mat_cor("grama", "#5f8f30"))
    # sol quente
    sol = bpy.data.lights.new("sol", "SUN")
    sol.energy = 4.0
    sol.color = (1.0, 0.93, 0.8)
    s = bpy.data.objects.new("sol", sol)
    s.rotation_euler = (math.radians(50), 0, math.radians(35))
    cena.collection.objects.link(s)
    # câmera enquadrando a peça
    caixa = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    zmin = min(c.z for c in caixa)
    zmax = max(c.z for c in caixa)
    alto = zmax - zmin
    centro = Vector((sum(c.x for c in caixa) / 8, sum(c.y for c in caixa) / 8, (zmin + zmax) / 2 if alvo_z is None else alvo_z))
    cam = bpy.data.cameras.new("cam")
    cam.lens = 50
    c = bpy.data.objects.new("cam", cam)
    d = alto * 1.7 * distancia
    c.location = centro + Vector((0.55 * d * lado, -d, alto * 0.25))
    olhar = centro - c.location
    c.rotation_euler = olhar.to_track_quat("-Z", "Y").to_euler()
    cena.collection.objects.link(c)
    cena.camera = c
    cena.render.filepath = os.path.join(SAIDA, nome + ".png")
    bpy.ops.render.render(write_still=True)
    # exporta só a peça
    bpy.data.objects.remove(chao)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), use_selection=True, export_format="GLB")


if __name__ == "__main__":
    for estilo in "ABC":
        fotografar(arvore(estilo), "carvalho_" + estilo)
        fotografar(esqueleto(estilo), "esqueleto_" + estilo)
        fotografar(machado(estilo), "machado_" + estilo, lado=0.3)
        print("estilo", estilo, "pronto", flush=True)
