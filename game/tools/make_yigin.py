"""Hurdalıktaki ezilmiş araba yığınları: oyunun kendi hafif arabaları preslenir, üst üste konur.
Kullanım: python -I tools/make_yigin.py <oyun klasörü>  ->  models/hurda/yigin.glb (yigin0..yigin3, renk köşelerde)"""
import bpy, bmesh, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix, noise

G = sys.argv[1]
MODELS = ["ruzgar", "poyraz", "karayel", "fistik", "sahin", "toros", "yayla", "firtina", "yoruk", "cekirge", "atmaca", "kafile"]
# Solmuş boya renkleri (sRGB)
TONES = [(.62, .10, .08), (.78, .76, .70), (.16, .25, .42), (.80, .62, .16), (.20, .36, .26), (.52, .54, .56), (.86, .84, .80), (.40, .09, .11), (.30, .50, .62), (.17, .17, .18), (.72, .36, .12)]
RUST = np.array([.50, .27, .15])
lin = lambda c: tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)

def car(model, tone, seed, faces):
    """Ezilmiş tek araba: boyu x, yüksekliği z. Geri dönen nesnenin tabanı 0'da."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(G, "models", model + "_s.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    keep = []
    for o in new:
        if o.type == "MESH" and not o.name.startswith(("kit", "lens")):
            keep.append(o)
    bm = bmesh.new(); col = bm.loops.layers.color.new("Col"); R = random.Random(seed)
    for o in keep:
        kind = o.name.split(".")[0].split("_")[-1]
        base = {"paint": tone, "glass": None, "interior": (.10, .09, .08), "trim": (.12, .12, .12), "trim2": (.34, .33, .31), "lamp": (.30, .26, .20)}.get(kind, (.14, .14, .14))
        if base is None: continue
        t = bmesh.new(); t.from_mesh(o.data); t.transform(o.matrix_world); cl = t.loops.layers.color.get("Col") or t.loops.layers.color.new("Col")
        for f in t.faces:
            for l in f.loops: l[cl] = (*base, 1)
        me = bpy.data.meshes.new("t"); t.to_mesh(me); t.free()
        for a in list(me.color_attributes):
            if a.name != "Col": me.color_attributes.remove(a)
        bm.from_mesh(me)
    for o in new: bpy.data.objects.remove(o, do_unlink=True)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.012)
    me = bpy.data.meshes.new("araba"); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("araba", me); bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    d = ob.modifiers.new("d", "DECIMATE"); d.ratio = min(1, faces / max(1, len(me.polygons)))
    bpy.ops.object.modifier_apply(modifier="d"); ob.select_set(False)
    # Pres: tavan kapı hizasına iner, sac kırışır, burun ve kuyruk eğrilir.
    top = max(v.co.z for v in me.vertices); off = Vector((R.uniform(0, 50), R.uniform(0, 50), R.uniform(0, 50))); k = R.uniform(.0, .12)
    for v in me.vertices:
        p = v.co; z = p.z
        if z > .62: p.z = .62 + (z - .62) * (.16 + k)
        p.z = p.z * .86 - .13
        n = noise.noise_vector(p * 1.1 + off); q = noise.noise_vector(p * 3.1 + off)
        up = max(0, min(1, p.z / .5))
        p.x += n.x * .10 + q.x * .05; p.y += n.y * .09 + q.y * .05; p.z += (n.z * .13 + q.z * .07) * up
        p.z += .05 * math.sin(p.x * 1.3 + seed) * up
    return ob

def paint(ob, seed):
    """Pas, toz ve aralardaki karartı köşe rengine yazılır."""
    me = ob.data; me.update(); col = me.color_attributes["Col"]; off = Vector((seed * 3.1, 7.7, 1.3))
    vs = np.array([v.co[:] for v in me.vertices]); lo, hi = vs[:, 2].min(), vs[:, 2].max()
    for f in me.polygons:
        for li in f.loop_indices:
            p = me.vertices[me.loops[li].vertex_index].co; c = np.array(col.data[li].color[:3])
            r = noise.fractal(p * 1.7 + off, 1.0, 2.0, 4) * .9 + .12 + .25 * (1 - min(1, max(0, (p.z - lo) / .5)))
            r = max(0, min(.85, r * 1.15)); c = c * (1 - r) + RUST * (.8 + .5 * noise.noise(p * 6 + off)) * r
            if f.normal.z > .5: c = c * .8 + np.array([.46, .41, .34]) * .2     # üstünde toz
            if f.normal.z < -.3: c = c * .35
            c = np.clip(c * (.85 + .30 * min(1, max(0, (p.z - lo) / .35))), 0, 1); col.data[li].color = (*lin(c), 1)

bpy.ops.wm.read_factory_settings(use_empty=True)
mt = bpy.data.materials.new("yigin"); mt.use_nodes = True; nt = mt.node_tree; vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"
nt.links.new(vc.outputs[0], nt.nodes["Principled BSDF"].inputs["Base Color"]); nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = .82
for s, high in enumerate([4, 3, 5, 2]):
    R = random.Random(40 + s); parts = []; z = 0
    for i in range(high):
        sd = s * 10 + i; ob = car(R.choice(MODELS), R.choice(TONES), sd, 1500); me = ob.data
        lo = min(v.co.z for v in me.vertices); hi = sorted(v.co.z for v in me.vertices)[int(len(me.vertices) * .9)]
        m = Matrix.Translation((R.uniform(-.25, .25), R.uniform(-.14, .14), z - lo)) @ Matrix.Rotation(R.uniform(-.09, .09) + (math.pi if R.random() < .5 else 0), 4, "Z") @ Matrix.Rotation(R.uniform(-.035, .035), 4, "Y") @ Matrix.Rotation(R.uniform(-.03, .03), 4, "X")
        me.transform(m); paint(ob, sd); z += (hi - lo) * .90; parts.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = o.data.name = "yigin%d" % s
    o.data.materials.clear(); o.data.materials.append(mt)
    o.data.validate()
    for p in o.data.polygons: p.use_smooth = False; p.material_index = 0
    print("YIĞIN", s, len(o.data.polygons), "yükseklik %.2f" % max(v.co.z for v in o.data.vertices), flush=True)
os.makedirs(os.path.join(G, "models/hurda"), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(G, "models/hurda/yigin.glb"), export_format="GLB", export_vertex_color="MATERIAL", export_texcoords=False, export_yup=True)
print("BİTTİ")
