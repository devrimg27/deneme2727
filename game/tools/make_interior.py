"""Kafe ve kuaför eşyaları: Poly Haven modelleri (CC0) telefona göre sadeleştirilir.
python -I tools/make_interior.py <model klasörü> <hedef> [ad ...]"""
import bpy, sys, os
SRC, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True)
#            ad: (kaynak, üçgen, doku)
L = {"kuafor_koltuk": ("BarberShopChair_01", 2600, 512), "kahve_arabasi": ("CoffeeCart_01", 5200, 512), "cay_takimi": ("tea_set_01", 3600, 512),
     "pasta_havuc": ("carrot_cake", 1200, 512), "pasta_cilek": ("strawberry_chocolate_cake", 1500, 512), "kruvasan": ("croissant", 420, 256), "saksi_buyuk": ("potted_plant_04", 2600, 512),
     "sarkit": ("modern_ceiling_lamp_01", 900, 256), "kanepe": ("sofa_02", 1500, 512), "yuvarlak_masa": ("round_wooden_table_01", 900, 512), "sandalye": ("dining_chair_02", 1300, 512),
     "vazo": ("ceramic_vase_01", 600, 256), "antoryum": ("anthurium_botany_01", 1800, 512), "raf_ahsap": ("wooden_display_shelves_01", 1500, 512), "saksi_uzun": ("planter_box_01", 1600, 512)}
for name in sys.argv[3:] or L:
    src, tris, tex = L[name]
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{src}/{src}.gltf")
    obs = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in obs:
        m = o.matrix_world.copy(); o.parent = None; o.data = o.data.copy(); o.data.transform(m); o.matrix_world.identity()
    for o in list(bpy.data.objects):
        if o not in obs: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="SELECT"); bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = name
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > tris:
        d = o.modifiers.new("d", "DECIMATE"); d.ratio = tris / n; bpy.ops.object.modifier_apply(modifier="d")
    # Tabanı yere, ortası sıfıra.
    c = [v.co for v in o.data.vertices]; lo = [min(v[i] for v in c) for i in range(3)]; hi = [max(v[i] for v in c) for i in range(3)]
    for v in o.data.vertices: v.co.x -= (lo[0] + hi[0]) / 2; v.co.y -= (lo[1] + hi[1]) / 2; v.co.z -= lo[2]
    for im in bpy.data.images:
        if im.size[0] > tex: im.scale(tex, tex)
        im.pack()
    alpha = any(m.blend_method != "OPAQUE" for m in bpy.data.materials if hasattr(m, "blend_method"))
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", use_selection=True, export_yup=True, export_image_format="AUTO" if alpha else "JPEG", export_jpeg_quality=86, export_animations=False)
    print("EŞYA", name, n, "->", sum(len(p.vertices) - 2 for p in o.data.polygons), [round(v, 2) for v in o.dimensions], os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB", flush=True)
