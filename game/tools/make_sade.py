"""Trafikteki arabaların hafif hâli: models/<ad>_s.glb dosyalarını ~HEDEF üçgene indirir.
Kullanım: python -I tools/make_sade.py kaynak_klasör hedef_klasör ad [ad...]
"jant_<ad>" verilirse kaynak jant_<ad>.glb, sonuç jant_<ad>_s.glb olur (teker başına ~JANT üçgen).
Kaynak olarak hep tam ayrıntılı _s dosyaları verilir (git geçmişinden), iki kere sadeleştirilmez."""
import sys, math, json, struct, bpy, bmesh

SRC, OUT, NAMES = sys.argv[1], sys.argv[2], sys.argv[3:]
HEDEF = 9000
JANT = 900
COK = {"simsek": 15000}  # sivri hatlı, az üçgende bozulan
# Cam, far gibi yüzeyler az üçgenle de düzgün kalsın diye önce korunur; iç mekân ancak camdan seçilir.
PAY = {"interior": 0.35, "engine": 0.2, "under": 0.3}


def read(p):
    b = open(p, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[20 + n:]


def textures(src, out):
    """Malzeme ve dokular aynen kaynaktan: dokular dışarıda ortak dosyalardır, yeniden kodlanmaz."""
    a, _ = read(src)
    if any("uri" not in i for i in a.get("images", [])):
        return  # doku dosyanın içindeyse Blender kendisi yazar
    j, rest = read(out)
    by = {m["name"]: m for m in a["materials"]}
    j["materials"] = [by[m["name"].split(".")[0]] for m in j["materials"]]
    for k in ["textures", "images", "samplers"]:
        j.pop(k, None)
        if k in a:
            j[k] = a[k]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    open(out, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(t) + len(rest)) + struct.pack("<I4s", len(t), b"JSON") + t + rest)


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


for name in NAMES:
    # "ad=üçgen": klasördeki <ad>.glb aynı adla, verilen üçgen sayısına iner.
    fix = int(name.split("=")[1]) if "=" in name else 0
    name = name.split("=")[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    jant = name.startswith("jant_")
    src = f"{SRC}/{name}.glb" if jant or fix else f"{SRC}/{name}_s.glb"
    bpy.ops.import_scene.gltf(filepath=src)
    obs = [o for o in bpy.data.objects if o.type == "MESH"]
    count = {o: tris(o) for o in obs}
    weight = {}
    for o in obs:
        kind = (o.data.materials[0].name if o.data.materials else o.name).split("_")[0].split(".")[0]
        weight[o] = next((v for k, v in PAY.items() if o.name.startswith(k) or kind == k), 1.0)
    # Pay: üçgen sayısının kareköküyle; küçük parçalar fazla ezilmez.
    share = {o: math.sqrt(count[o]) * weight[o] * (1.0 + 2.0 * o.name.startswith("paint")) for o in obs}
    want = {}
    left, pool = fix or JANT * 2 if jant or fix else COK.get(name, HEDEF), set(obs)
    while pool:
        total = sum(share[o] for o in pool)
        full = [o for o in pool if count[o] <= left * share[o] / total]
        if not full:
            for o in pool:
                want[o] = left * share[o] / total
            break
        for o in full:
            want[o] = count[o]
            left -= count[o]
            pool.discard(o)
    for o in obs:
        if want[o] >= count[o] * 0.98:
            continue
        bpy.context.view_layer.objects.active = o
        me = o.data
        if me.has_custom_normals:
            with bpy.context.temp_override(object=o, active_object=o):
                bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0006)
        bm.to_mesh(me)
        bm.free()
        ratio = want[o] / max(1, tris(o))
        if ratio < 1:
            d = o.modifiers.new("d", "DECIMATE")
            d.ratio = ratio
            d.use_collapse_triangulate = True
            dg = bpy.context.evaluated_depsgraph_get()
            new = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
            o.modifiers.clear()
            o.data = new
            me = new
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(38))
    out = f"{OUT}/{name}.glb" if fix else f"{OUT}/{name}_s.glb"
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True)
    textures(src, out)
    print("SADE", name, sum(count.values()), "->", sum(tris(o) for o in obs), len(obs), sorted((tris(o), o.name) for o in obs)[-4:])
