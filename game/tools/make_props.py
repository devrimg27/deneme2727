"""Sokak eşyaları ve ağaç kabuğu: Poly Haven modelleri (CC0) telefona göre sadeleştirilir.
python -I tools/make_props.py <model klasörü> <kabuk dokusu klasörü> <hedef>"""
import bpy, sys, os, math, random
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
SRC, BARK, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True)
R = random.Random(9)
def load(n):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{n}/{n}.gltf")
    for im in bpy.data.images: im.pack()
    return {o.name: o for o in bpy.data.objects if o.type == "MESH"}
def finish(parts, name, tris, tex=512, fix=Matrix()):
    """parts: [(nesne, dönüşüm)]"""
    obs = []
    for o, m in parts:
        q = o.copy(); q.data = o.data.copy(); bpy.context.scene.collection.objects.link(q); q.parent = None; q.matrix_world = Matrix(); q.data.transform(fix @ m); obs.append(q)
    for o in list(bpy.data.objects):
        if o not in obs: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > tris:
        d = o.modifiers.new("d", "DECIMATE"); d.ratio = tris / n; bpy.ops.object.modifier_apply(modifier="d")
    for im in bpy.data.images:
        if im.size[0] > tex: im.scale(tex, tex)
        im.pack()
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", use_selection=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=88, export_animations=False)
    print("EŞYA", name, sum(len(p.vertices) - 2 for p in o.data.polygons), [round(v, 2) for v in o.dimensions], os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB", flush=True)
Tr = Matrix.Translation; Rz = lambda a: Matrix.Rotation(a, 4, "Z")
q = load("exterior_aircon_unit"); finish([(q["exterior_aircon_unit"], Tr((0, -.22, 0)))], "klima", 260, 256)
q = load("outdoor_table_chair_set_01")
ch = q["outdoor_table_chair_set_01_chair_01"]; bb = [Vector(v) for v in ch.bound_box]; ctr = sum(bb, Vector()) / 8; ch.data.transform(Tr((-ctr.x, -ctr.y, 0)))
turn = 0 if ctr.y > 0 else math.pi   # sandalye masaya baksın
finish([(q["outdoor_table_chair_set_01_table"], Matrix())] + [(q["outdoor_table_chair_set_01_chair_01"], Rz(a) @ Tr((0, .66, 0)) @ Rz(turn)) for a in (.2, math.pi + .1, math.pi / 2)], "masa", 1170, 512)
q = load("street_lamp_01"); finish([(q["street_lamp_01"], Matrix.Scale(1.32, 4))], "lamba", 930, 512)
q = load("metal_trash_can"); finish([(q[k], Tr((-.5, 0, 0))) for k in ("metal_trash_can", "metal_trash_can_handle_left", "metal_trash_can_handle_right")], "cop", 700, 256)
q = load("trashbag"); finish([(q["trashbag"], Matrix()), (q["trashbag"], Tr((.5, .1, 0)) @ Rz(2) @ Matrix.Scale(.85, 4))], "poset", 700, 256)
q = load("utility_box_02"); finish([(q["utility_box_02"], Matrix())], "kutu", 420, 512)
q = load("modular_street_seating"); x = 1.16
finish([(q["seat"], Tr((0, 0, .45))), (q["seat_back"], Tr((1.16, 0, 0)) @ q["seat_back"].matrix_world), (q["legs_single"], Tr((-x + .06, 0, 0))), (q["legs_single"], Tr((x - .06, 0, 0)) @ Rz(math.pi)), (q["back_support_l"], Tr((x - .22, 0, .45))), (q["back_support_r"], Tr((-x + .22, 0, .45))), (q["arm_rest_01"], Tr((-x + .06, 0, .55))), (q["arm_rest_01"], Tr((x - .06, 0, .55)))], "bank", 1100, 512)
q = load("old_tyre"); t = q["old_tyre"]; finish([(t, Tr((.02 * (i % 2), 0, .09 + i * .17)) @ (Matrix() if min(t.dimensions) == t.dimensions[2] else Matrix.Rotation(math.pi / 2, 4, "X"))) for i in range(3)], "lastik", 900, 256)

Image.open(BARK + "/Diffuse.jpg").resize((512, 512)).save(OUT + "/kabuk.jpg", quality=88)
