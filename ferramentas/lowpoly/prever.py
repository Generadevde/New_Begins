"""Foto rápida de um .glb (todas as partes). Uso: python3 prever.py arquivo.glb saida.png [giro_graus]"""
import math, sys
import bpy
from mathutils import Vector
arq, saida = sys.argv[1], sys.argv[2]
giro = math.radians(float(sys.argv[3])) if len(sys.argv) > 3 else 0.0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=arq)
cena = bpy.context.scene
# material que mostra a cor dos vértices
for mt in bpy.data.materials:
    mt.use_nodes = True
    nos = mt.node_tree.nodes
    b = nos.get("Principled BSDF")
    if b is None:
        continue
    a = nos.new("ShaderNodeVertexColor"); a.layer_name = "Color"
    mt.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    if mt.name.startswith("brilho"):
        mt.node_tree.links.new(a.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 3.0
pts = []
for o in cena.objects:
    if o.type == "MESH":
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
centro = (lo + hi) / 2
alto = max((hi - lo).z, (hi - lo).y, (hi - lo).x)
cena.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "CYCLES"
cena.render.engine = "CYCLES"; cena.cycles.samples = 24
cena.render.resolution_x = cena.render.resolution_y = 400
cena.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("w"); w.use_nodes = True
w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.08, 0.09, 0.12, 1)
w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.5
cena.world = w
sol = bpy.data.lights.new("s", "SUN"); sol.energy = 4
so = bpy.data.objects.new("s", sol); so.rotation_euler = (0.9, 0, 0.6); cena.collection.objects.link(so)
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); cena.collection.objects.link(co)
d = alto * 2.0
co.location = centro + Vector((math.sin(giro) * d, -math.cos(giro) * d, alto * 0.35))
co.rotation_euler = (centro - co.location).to_track_quat("-Z", "Y").to_euler()
cena.camera = co
cena.render.filepath = saida
bpy.ops.render.render(write_still=True)
