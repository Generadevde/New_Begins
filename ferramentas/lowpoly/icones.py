"""Ícones dos itens a partir dos modelos 3D (fundo transparente).
Uso: python3 icones.py <pasta_dos_glb> <pasta_de_saida> [tamanho] [ids...]"""
import math, os, sys
import bpy
from mathutils import Vector, Euler
pasta, saida = sys.argv[1], sys.argv[2]
tam = int(sys.argv[3]) if len(sys.argv) > 3 else 128
ids = sys.argv[4:] or [f[:-4] for f in sorted(os.listdir(pasta)) if f.endswith(".glb")]
os.makedirs(saida, exist_ok=True)
# como cada item aparece no ícone (graus): deitado em diagonal, como no Minecraft
GIRO = {"machado_de_pedra": (0, -40, 0), "lanca": (0, -45, 0), "faca": (0, -40, 0), "cabo": (0, -45, 0),
        "linguica": (0, -30, 0), "madeira": (0, -60, 20), "madeira_refinada": (0, -50, 15),
        "bancada": (0, 0, -30), "pedra": (0, 0, 20), "resina": (0, 0, 0),
        "pa": (0, -40, 0), "picareta": (0, -40, 90), "tocha": (0, -35, 0), "terra": (0, 0, 20), "areia": (0, 0, 20),
        "argila": (0, 0, 20), "carvao": (0, 0, 20), "presa": (0, -60, 0), "carne_bovina": (0, 0, 15), "carne_frango": (0, -30, 0), "ovo": (0, 0, 0),
        "cerca": (0, 0, 25), "porteira_inteira": (0, 0, 25),
        "fogueira": (0, 0, 20), "fornalha": (0, 0, 25), "muro": (0, 0, 25), "porta_folha": (0, 0, 25), "espinhos": (0, 0, 20),
        "faca_presa": (0, -40, 0), "teia": (0, 0, 0), "carne_bovina_assada": (0, 0, 15), "carne_frango_assada": (0, -30, 0), "linguica_assada": (0, -30, 0), "ovo_cozido": (0, 0, 0)}
for _peca in ("piso", "parede", "teto", "telhado"):
    for _mat in ("madeira", "pedra"):
        GIRO["%s_%s" % (_peca, _mat)] = (0, 0, 30)
for id_ in ids:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(pasta, id_ + ".glb"))
    cena = bpy.context.scene
    for mt in bpy.data.materials:
        mt.use_nodes = True
        nos = mt.node_tree.nodes
        b = nos.get("Principled BSDF")
        if b is None:
            continue
        a = nos.new("ShaderNodeVertexColor"); a.layer_name = "Color"
        mt.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.9
        if mt.name.startswith("brilho"):
            mt.node_tree.links.new(a.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 2.0
    malhas = [o for o in cena.objects if o.type == "MESH"]
    raiz = bpy.data.objects.new("raiz", None); cena.collection.objects.link(raiz)
    for o in cena.objects:
        if o.parent is None and o is not raiz:
            o.parent = raiz
    g = GIRO.get(id_, (0, -30, 0))
    # no Blender o item está em pé (Z); deita no plano da câmera
    raiz.rotation_euler = Euler((math.radians(g[0]), math.radians(g[1]), math.radians(g[2])))
    bpy.context.view_layer.update()
    pts = []
    for o in malhas:
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centro = (lo + hi) / 2
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"
    co = bpy.data.objects.new("c", cam); cena.collection.objects.link(co)
    d = Vector((0.0, -1.0, 0.35)).normalized()
    co.location = centro + d * 10
    co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    # tamanho da vista: o que o item ocupa visto da câmera
    inv = co.matrix_world.inverted()
    vs = [inv @ p for p in pts]
    larg = max(max(v.x for v in vs) - min(v.x for v in vs), max(v.y for v in vs) - min(v.y for v in vs))
    cam.ortho_scale = larg * 1.12
    cena.camera = co
    cena.render.engine = "CYCLES"; cena.cycles.samples = 32
    cena.render.resolution_x = cena.render.resolution_y = tam
    cena.render.film_transparent = True
    cena.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.45, 0.47, 0.55, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.2
    cena.world = w
    sol = bpy.data.lights.new("s", "SUN"); sol.energy = 3.0; sol.color = (0.85, 0.88, 1.0)
    so = bpy.data.objects.new("s", sol); so.rotation_euler = (0.7, 0.2, -0.5); cena.collection.objects.link(so)
    cena.render.filepath = os.path.join(saida, id_ + ".png")
    bpy.ops.render.render(write_still=True)
    print(id_, "ícone", flush=True)
