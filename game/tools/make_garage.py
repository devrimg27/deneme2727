"""Garaj eşyaları: Poly Haven modelleri (CC0) telefona göre sadeleştirilir.
python -I tools/make_garage.py <model klasörü> <hedef> [ad ...]"""
import bpy, sys, os
SRC, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True)
#            ad: (kaynak, üçgen, doku)
L = {"celik_raf": ("steel_frame_shelves_01", 1800, 512), "pasli_raf": ("worn_metal_rack", 1600, 512), "lastik": ("old_tyre", 700, 512), "koli": ("cardboard_box_01", 420, 256), "alet_canta": ("metal_toolbox", 1200, 256),
     "varil": ("barrel_03", 900, 512), "bidon": ("metal_jerrycan", 900, 256), "alet_arabasi": ("tool_cart", 3200, 512), "el_arabasi": ("hand_truck", 1500, 256), "merdiven": ("wooden_ladder", 1100, 256),
     "kaynak": ("portable_welding_cart", 3600, 512), "matkap": ("drill_press_01", 3600, 512), "mengene": ("bench_vice_01", 1500, 256), "boru_anahtar": ("pipe_wrench", 500, 256), "anahtar": ("adjustable_wrench", 400, 256),
     "kova": ("wooden_bucket_01", 900, 256), "yagdanlik": ("small_oil_can_01", 700, 256), "yangin_tupu": ("korean_fire_extinguisher_01", 1200, 256), "cekmece": ("metal_tool_chest", 2600, 512),
     "tabure": ("metal_stool_01", 900, 256), "sprey": ("spray_paint_bottles", 900, 256), "kompresor": ("old_military_compressor", 4200, 512), "saat": ("wall_clock", 900, 256)}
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
