"""Rocketbox insanlarını (MIT) oyunun küçük GLB dosyalarına çevirir. Blender'ın bpy paketi ister.
python -I tools/make_people.py <Rocketbox/Assets> <hedef> insan <oyundaki_ad>=<Klasör>[:çözünürlük] ...
python -I tools/make_people.py <Rocketbox/Assets> <hedef> hareket erkek|kadin
"""
import bpy, sys, os, glob, math
from mathutils import Matrix, Vector
A, OUT, MODE, *ARGS = sys.argv[1:]
FACE = ("Eye", "Mouth", "Lip", "Tongue", "Masseter", "Caninus", "Cheek", "brow", "Nose")

def fbx(p):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=p)
    return next(o for o in bpy.data.objects if o.type == "ARMATURE")

def small(p, size, out, q=88):
    im = bpy.data.images.load(p)
    if max(im.size) > size:
        im.scale(size, size)
    alpha = out.endswith(".png")
    s = bpy.context.scene.render.image_settings
    s.file_format = "PNG" if alpha else "JPEG"
    s.color_mode = "RGBA" if alpha else "RGB"
    s.quality = q
    bpy.context.scene.view_settings.view_transform = "Standard"
    im.save_render(out)
    bpy.data.images.remove(im)
    r = bpy.data.images.load(out)
    return r

def person(name, folder, size):
    d = glob.glob(f"{A}/Avatars/*/{folder}")[0]
    a = fbx(f"{d}/Export/{folder}.fbx")
    ms = [o for o in bpy.data.objects if o.type == "MESH"]
    hi = next((o for o in ms if "hipoly" in o.name), ms[0])
    for o in list(bpy.data.objects):
        if o not in (a, hi):
            bpy.data.objects.remove(o)
    a.animation_data_clear()
    for o in (a, hi):
        o.select_set(True)
    bpy.context.view_layer.objects.active = a
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    a.name = "Kemik"
    hi.name = "Govde"
    tmp = os.path.join("/tmp", f"rb_{name}"); os.makedirs(tmp, exist_ok=True)
    tx = {os.path.basename(p).lower(): p for p in glob.glob(f"{d}/Textures/*")}
    for m in hi.data.materials:
        key = m.name.lower().split(".")[0]
        base = key.split("_")[0]
        kind = "head" if "head" in key else "opacity" if "opac" in key else "body"
        col = next((p for n, p in tx.items() if kind in n and "color" in n and n.startswith(base)), None) or next(p for n, p in tx.items() if kind in n and "color" in n)
        nor = next((p for n, p in tx.items() if kind in n and "normal" in n), None)
        m.use_nodes = True
        t = m.node_tree; t.nodes.clear()
        o = t.nodes.new("ShaderNodeOutputMaterial"); b = t.nodes.new("ShaderNodeBsdfPrincipled")
        t.links.new(b.outputs[0], o.inputs[0])
        b.inputs["Roughness"].default_value = {"head": 0.6, "body": 0.82, "opacity": 0.6}[kind]
        b.inputs["Metallic"].default_value = 0
        i = t.nodes.new("ShaderNodeTexImage")
        i.image = small(col, 512 if kind == "opacity" else size, f"{tmp}/{name}_{kind}." + ("png" if kind == "opacity" else "jpg"))
        t.links.new(i.outputs[0], b.inputs["Base Color"])
        if kind == "opacity":
            t.links.new(i.outputs[1], b.inputs["Alpha"])
            m.blend_method = "HASHED"
        elif nor:
            n = t.nodes.new("ShaderNodeTexImage"); n.image = small(nor, size // 2, f"{tmp}/{name}_{kind}_n.jpg"); n.image.colorspace_settings.name = "Non-Color"
            k = t.nodes.new("ShaderNodeNormalMap")
            t.links.new(n.outputs[0], k.inputs[1]); t.links.new(k.outputs[0], b.inputs["Normal"])
        m.name = {"head": "bas", "body": "govde", "opacity": "sac"}[kind]
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_animations=False, export_yup=True, export_tangents=False, export_skins=True, export_all_influences=False, export_image_format="AUTO", export_apply=False)
    print("INSAN", name, folder, len(hi.data.polygons), [m.name for m in hi.data.materials], round(a.data.bones["Bip01 Pelvis"].head_local.z, 3), os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB")

# oyundaki ad: (kaynak, en çok saniye, ilerler mi)
CLIPS = {
    "erkek": {"yuru": "m_walk_neutral_01", "yuru2": "m_walk_neutral_02", "gez": "m_walk_stroll_01", "kos": "m_run_neutral_01", "dur": "m_idle_neutral_01", "dur2": "m_idle_neutral_03", "dur3": "m_idle_neutral_05",
              "bak": "m_idle_look_around_01", "bekle": "m_idle_waiting_01", "konus": "m_gestic_talk_neutral_01", "konus2": "m_gestic_talk_neutral_02", "kiz": "m_gestic_talk_excited_01",
              "dinle": "m_gestic_listen_neutral_01", "hayir": "m_gestic_listen_deny_01", "evet": "m_gestic_listen_accept_01", "sinir": "m_gestic_listen_angry_01", "ara": "m_cell_phone_talk_01", "mesaj": "m_cell_phone_textmessage",
              "comel": "m_crouch_idle", "dusun": "m_gestic_thoughtful_01", "otur": "m_sit_chair_idle_neutral_01", "calis": "m_work_mid", "omuz": "m_gestic_shrug_01"},
    "kadin": {"yuru": "f_walk_neutral_01", "yuru2": "f_walk_neutral_02", "kos": "f_run_neutral_01", "dur": "f_idle_neutral_01", "dur2": "f_idle_neutral_03", "bak": "f_idle_look_around_01", "konus": "f_gestic_talk_neutral_01", "konus2": "f_gestic_talk_neutral_02",
              "kiz": "f_gestic_talk_angry_01", "dinle": "f_gestic_listen_neutral_01", "hayir": "f_gestic_listen_deny_01", "evet": "f_gestic_listen_accept_01", "mesaj": "f_cell_phone_textmessage", "dusun": "f_gestic_thoughtful_01", "comel": "f_crouch_idle"},
    # Düğün, ev ve kutlama: gerektiğinde yüklenir.
    "sen_erkek": {"alkis": "m_claphands_01", "alkis2": "m_claphands_02", "sevin": "m_cheer_01", "sevin2": "m_cheer_03", "dans": "m_dancing_neutral", "dans2": "m_dancing_cool", "dans3": "m_dancing_silly", "gul": "m_gestic_laugh_low", "salla": "m_wave_01"},
    "sen_kadin": {"alkis": "f_claphands_01", "alkis2": "f_claphands_02", "sevin": "f_cheer_01", "sevin2": "f_cheer_03", "dans": "f_dancing_neutral", "dans2": "f_dancing_affective", "dans3": "f_dancing_silly", "gul": "f_gestic_laugh_low", "salla": "f_wave_01"},
}

def moves(sex):
    got = {}
    for name, src in CLIPS[sex].items():
        p = glob.glob(f"{A}/Animations/*/{src}.max.fbx")
        p = sorted(p, key=lambda q: "_xy/" not in q)[0]
        a = fbx(p)
        act = next(x for x in bpy.data.actions if x.name.startswith("Bip01|"))
        f0, f1 = act.frame_range
        go = name in ("yuru", "yuru2", "gez", "kos")
        f1 = min(f1, f0 + 30 * (30 if go else 12 if name.startswith("dans") else 8))
        step = 1 if go else 2
        fr = []
        bones = [b for b in a.pose.bones if not any(k in b.name for k in FACE)]
        f = f0
        while f <= f1 + 0.01:
            bpy.context.scene.frame_set(int(f))
            W = a.matrix_world
            row = {}
            for b in bones:
                M = W @ b.matrix
                if b.parent:
                    M = (W @ b.parent.matrix).inverted() @ M
                row[b.name] = (M.to_translation() if not b.parent else None, M.to_quaternion())
            fr.append(row); f += step
        h = bpy.data.objects.get("MotionExtractionHelper")
        got[name] = (fr, step / 30.0)
        a0, a1 = fr[0]["Bip01 Pelvis"][0], fr[-1]["Bip01 Pelvis"][0]
        print(name, len(fr), "yol", tuple(round(x, 2) for x in (a1 - a0)), "yuk", round(a0.z, 3), flush=True)
    # Kaynak iskelet: aynı cinsiyetten bir insan.
    base = "Male_Adult_20" if sex.endswith("erkek") else "Female_Adult_09"
    a = fbx(glob.glob(f"{A}/Avatars/*/{base}")[0] + f"/Export/{base}.fbx")
    for o in list(bpy.data.objects):
        if o != a:
            bpy.data.objects.remove(o)
    a.select_set(True); bpy.context.view_layer.objects.active = a
    a.animation_data_clear()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    a.name = "Kemik"
    a.animation_data_create()
    bpy.context.scene.render.fps = 30
    rest = {b.name: (b.matrix_local if not b.parent else b.parent.matrix_local.inverted() @ b.matrix_local) for b in a.data.bones}
    for b in a.pose.bones:
        b.rotation_mode = "QUATERNION"
    for name, (fr, dt) in got.items():
        p = [x["Bip01 Pelvis"][0].copy() for x in fr]
        speed = 0.0
        n = len(fr) - 1
        if name in ("yuru", "yuru2", "gez", "kos"):
            # Yürüyüşün ilerlemesini çıkar, tam bir adım döngüsünü al.
            D = (p[-1] - p[0]); D.z = 0
            speed = D.length / (n * dt)
            q0 = fr[0]
            best, bi = 9e9, n
            for i in range(int(0.5 / dt), n + 1):
                e = sum(1 - abs(q0[k][1].dot(fr[i][k][1])) for k in ("Bip01 L Thigh", "Bip01 R Thigh", "Bip01 L Calf", "Bip01 R Calf", "Bip01 L UpperArm"))
                if e < best * 0.8:
                    best, bi = e, i
            n = bi
            fr = fr[:n + 1]; p = p[:n + 1]
            d = (p[n] - p[0]); d.z = 0
            p = [v - d * (i / n) for i, v in enumerate(p)]
        else:
            # Başı ve sonu yumuşakça birleşsin.
            w = min(10, n // 4)
            for i in range(w):
                k = (i + 1) / (w + 1) * 0.5
                j = n - w + 1 + i
                for b in fr[0]:
                    fr[j][b] = (None, fr[j][b][1].slerp(fr[0][b][1], k * 2))
                p[j] = p[j].lerp(p[0], k * 2)
        c = p[0].copy() if name in ("yuru", "yuru2", "gez", "kos") else sum(p, Vector()) / len(p)
        act = bpy.data.actions.new(name)
        a.animation_data.action = act
        for i, row in enumerate(fr):
            t = i * dt * 30
            for bn, (_, q) in row.items():
                pb = a.pose.bones.get(bn)
                if pb is None:
                    continue
                r = rest[bn]
                v = r.to_quaternion().inverted() @ q
                # q ile -q aynı dönüştür; işaret değişirse ara kareler saçmalar (bacak havaya fırlar).
                if i and v.dot(pb.rotation_quaternion) < 0:
                    v.negate()
                pb.rotation_quaternion = v
                if not pb.parent:
                    v = p[i] - Vector((c.x, c.y, 0))
                    pb.location = r.to_quaternion().inverted() @ (v - r.to_translation())
                    pb.keyframe_insert("location", frame=t)
                pb.keyframe_insert("rotation_quaternion", frame=t)
        tr = a.animation_data.nla_tracks.new(); tr.name = name
        st = tr.strips.new(name, 0, act)
        if act.slots: st.action_slot = act.slots[0]
        a.animation_data.action = None
        print("HAREKET", sex, name, round(n * dt, 2), "sn", "hız %.2f" % speed, flush=True)
    me = bpy.data.meshes.new("x"); me.from_pydata([(0, 0, 0), (0, 0, 0.01), (0, 0.01, 0)], [], [(0, 1, 2)])
    o = bpy.data.objects.new("x", me); bpy.context.collection.objects.link(o); o.parent = a
    g = o.vertex_groups.new(name="Bip01 Pelvis"); g.add([0, 1, 2], 1, "REPLACE")
    o.modifiers.new("a", "ARMATURE").object = a
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/hareket_{sex}.glb", export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_optimize_animation_size=True, export_yup=True, export_skins=True)
    print("BOYUT", os.path.getsize(f"{OUT}/hareket_{sex}.glb") // 1024, "KB")

if MODE == "insan":
    for q in ARGS:
        n, f = q.split("=")
        f, s = (f.split(":") + ["1024"])[:2]
        person(n, f, int(s))
else:
    moves(ARGS[0])
