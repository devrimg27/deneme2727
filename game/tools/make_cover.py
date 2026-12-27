"""Açılış ve yüklenme görselleri: oyunun arabaları gerçek mekân fotoğraflarının (Poly Haven, CC0) içinde, Cycles ile çizilir.
python -I tools/make_cover.py <araba glb klasörü> <hdr klasörü> <hedef> <sahne> [ölçek] [örnek]"""
import bpy, sys, math, os
from mathutils import Vector, Matrix
FONT = os.path.dirname(os.path.abspath(__file__)) + "/../fonts/Baloo2.ttf"
CARS, HDR, OUT, WHICH = sys.argv[1:5]; SC = float(sys.argv[5]) if len(sys.argv) > 5 else 1; SPP = int(sys.argv[6]) if len(sys.argv) > 6 else 96
# sahne: mekân, ortam dönüşü (derece), ışık gücü, pozlama, kamera (yer, bakılan, mm), arabalar [(model, x, y, dönüş, renk, pas, boya parlaklığı)], güneş [(yön, güç, renk)]
SCENES = {
 "hurda": ("auto_service", 24, 1.2, -.7, ((4.3, -5.6, 1.35), (.1, 0, .95), 34), [("cekirge", 0, 0, -20, (.05, .17, .10), .75)], [((.6, -.7, -1), 1.4, (1, .9, .78))]),
 "zirve": ("camdeboo_road", -190, 1.2, -.35, ((5.4, -5.6, .95), (-.1, .3, 1.0), 32), [("simsek", .5, -.4, -18, (.60, .012, .01), 0), ("yoruk", -4.6, 4.6, -18, (.30, .06, .03), .4)], [((.5, -.8, -.35), 1.6, (1, .72, .42))]),
 "galeri": ("autoshop_01", -32, 1.2, -.75, ((5.0, -6.4, 1.35), (-.5, .5, .95), 32), [("firtina", .7, -.5, -20, (.85, .30, .008), 0), ("makam", -3.8, 3.4, -20, (.008, .009, .011), 0)], []),
 "gece": ("cobblestone_street_night", -107, 1.6, -.35, ((5.0, -5.4, .95), (0, 0, .8), 32), [("kasirga", 0, 0, -20, (.50, .012, .01), 0)], []),
 "yol": ("cedar_bridge_sunset_1", 52, 1.2, -.5, ((4.9, -5.2, 1.45), (-.2, .2, 1.15), 32), [("atmaca", 0, 0, -20, (.012, .07, .34), 0)], []),
}
place, turn, gain, ev, view, cars, suns = SCENES[WHICH]
if len(sys.argv) > 7: turn = float(sys.argv[7])
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def nodes(m): m.use_nodes = True; t = m.node_tree; t.nodes.clear(); return t.nodes, t.links
def paint(m, tex, col, rust):
    n, l = nodes(m); o = n.new("ShaderNodeOutputMaterial"); b = n.new("ShaderNodeBsdfPrincipled"); l.new(b.outputs[0], o.inputs[0])
    t = n.new("ShaderNodeTexImage"); t.image = tex; tex.colorspace_settings.name = "Non-Color"; s = n.new("ShaderNodeSeparateColor"); l.new(t.outputs[0], s.inputs[0])
    c = n.new("ShaderNodeMix"); c.data_type = "RGBA"; c.blend_type = "MULTIPLY"; c.inputs[0].default_value = 1; c.inputs[6].default_value = (*col, 1); l.new(s.outputs[0], c.inputs[7])
    g = n.new("ShaderNodeMix"); g.data_type = "RGBA"; l.new(s.outputs[1], g.inputs[0]); l.new(s.outputs[2], g.inputs[6]); l.new(c.outputs[2], g.inputs[7]); col_out = g.outputs[2]
    b.inputs["Metallic"].default_value = .25; b.inputs["Roughness"].default_value = .32; b.inputs["Coat Weight"].default_value = 1 if rust < .1 else .25; b.inputs["Coat Roughness"].default_value = .03 if rust < .1 else .3
    if rust > 0:
        w = n.new("ShaderNodeTexCoord"); z = n.new("ShaderNodeTexNoise"); z.inputs["Scale"].default_value = 2.6; z.inputs["Detail"].default_value = 12; z.inputs["Roughness"].default_value = .68; l.new(w.outputs["Object"], z.inputs[0])
        r = n.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .74 - rust * .24; r.color_ramp.elements[1].position = .80 - rust * .24; l.new(z.outputs[0], r.inputs[0])
        z2 = n.new("ShaderNodeTexNoise"); z2.inputs["Scale"].default_value = 22; z2.inputs["Detail"].default_value = 8; l.new(w.outputs["Object"], z2.inputs[0])
        rc = n.new("ShaderNodeValToRGB"); rc.color_ramp.elements[0].color = (.035, .012, .006, 1); rc.color_ramp.elements[1].color = (.30, .10, .03, 1); rc.color_ramp.elements[0].position = .3; rc.color_ramp.elements[1].position = .7; l.new(z2.outputs[0], rc.inputs[0])
        mk = n.new("ShaderNodeMath"); mk.operation = "MULTIPLY"; l.new(r.outputs[0], mk.inputs[0]); l.new(s.outputs[1], mk.inputs[1])
        x = n.new("ShaderNodeMix"); x.data_type = "RGBA"; l.new(mk.outputs[0], x.inputs[0]); l.new(col_out, x.inputs[6]); l.new(rc.outputs[0], x.inputs[7])
        # toz
        dz = n.new("ShaderNodeMix"); dz.data_type = "RGBA"; dz.inputs[0].default_value = .28; dz.inputs[7].default_value = (.22, .18, .13, 1); l.new(x.outputs[2], dz.inputs[6]); col_out = dz.outputs[2]
        rr = n.new("ShaderNodeMath"); rr.operation = "MULTIPLY_ADD"; rr.inputs[1].default_value = .45; rr.inputs[2].default_value = .45; l.new(mk.outputs[0], rr.inputs[0]); l.new(rr.outputs[0], b.inputs["Roughness"])
        cw = n.new("ShaderNodeMath"); cw.operation = "MULTIPLY_ADD"; cw.inputs[1].default_value = -.25; cw.inputs[2].default_value = .25; l.new(mk.outputs[0], cw.inputs[0]); l.new(cw.outputs[0], b.inputs["Coat Weight"])
    l.new(col_out, b.inputs["Base Color"])
def rim(m):
    n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED"); o = next(q for q in n if q.type == "OUTPUT_MATERIAL")
    k = n.new("ShaderNodeBsdfPrincipled"); k.inputs["Base Color"].default_value = (.62, .63, .65, 1); k.inputs["Metallic"].default_value = 1; k.inputs["Roughness"].default_value = .2
    t = n.new("ShaderNodeBsdfPrincipled"); t.inputs["Base Color"].default_value = (.012, .012, .013, 1); t.inputs["Roughness"].default_value = .75
    u = n.new("ShaderNodeUVMap"); x = n.new("ShaderNodeSeparateXYZ"); l.new(u.outputs[0], x.inputs[0]); c = n.new("ShaderNodeMath"); c.operation = "GREATER_THAN"; c.inputs[1].default_value = 5; l.new(x.outputs[1], c.inputs[0])
    f = n.new("ShaderNodeMixShader"); l.new(c.outputs[0], f.inputs[0]); l.new(b.outputs[0], f.inputs[1]); l.new(k.outputs[0], f.inputs[2]); l.new(f.outputs[0], o.inputs[0])
def glass(m):
    n, l = nodes(m); o = n.new("ShaderNodeOutputMaterial"); g = n.new("ShaderNodeBsdfGlossy"); g.inputs["Roughness"].default_value = .01; t = n.new("ShaderNodeBsdfTransparent"); t.inputs[0].default_value = (.42, .46, .46, 1)
    f = n.new("ShaderNodeFresnel"); f.inputs[0].default_value = 1.6; x = n.new("ShaderNodeMixShader"); l.new(f.outputs[0], x.inputs[0]); l.new(t.outputs[0], x.inputs[1]); l.new(g.outputs[0], x.inputs[2]); l.new(x.outputs[0], o.inputs[0])
for model, x, y, rot, col, rust in cars:
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{CARS}/{model}.glb"); new = [o for o in bpy.data.objects if o not in old]
    root = bpy.data.objects.new(model, None); sc.collection.objects.link(root)
    for o in new:
        if o.parent is None: o.parent = root
        if o.type != "MESH": continue
        for p in o.data.polygons: p.use_smooth = True
        for i, m in enumerate(o.data.materials):
            if m is None: continue
            k = m.name.split(".")[0].rstrip("0123456789")
            if k == "boya":
                tex = next((q.image for q in m.node_tree.nodes if q.type == "TEX_IMAGE"), None)
                if tex: paint(m, tex, col, rust)
            elif k == "jant": rim(m)
            elif k == "cam": glass(m)
            elif k == "sil": o.hide_render = True
    for o in new:
        if o.name.startswith("yazi"):
            c = bpy.data.curves.new("y", "FONT"); c.body = "34 USTA 34"; c.size = .098; c.align_x = "CENTER"; c.align_y = "CENTER"; c.font = bpy.data.fonts.load(FONT); q = bpy.data.objects.new("y", c); sc.collection.objects.link(q); q.parent = o; q.rotation_euler = (math.pi / 2, 0, 0); q.location = (.02, -.004, 0)
            k = bpy.data.materials.new("y"); kn, kl = nodes(k); a = kn.new("ShaderNodeOutputMaterial"); d = kn.new("ShaderNodeBsdfDiffuse"); d.inputs[0].default_value = (.01, .01, .01, 1); kl.new(d.outputs[0], a.inputs[0]); c.materials.append(k)
    root.rotation_euler = (0, 0, math.radians(rot)); root.location = (x, y, 0)
# Zemin: yalnız gölge ve hafif yansıma alır.
bpy.ops.mesh.primitive_circle_add(vertices=48, radius=7.5, fill_type="NGON"); fl = bpy.context.object; fl.is_shadow_catcher = True
w = bpy.data.worlds.new("w"); sc.world = w; n, l = nodes(w); o = n.new("ShaderNodeOutputWorld"); co = n.new("ShaderNodeTexCoord"); mp = n.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value[2] = math.radians(turn); l.new(co.outputs["Generated"], mp.inputs[0])
def env(path, g):
    e = n.new("ShaderNodeTexEnvironment"); e.image = bpy.data.images.load(path); l.new(mp.outputs[0], e.inputs[0]); b = n.new("ShaderNodeBackground"); b.inputs[1].default_value = g; l.new(e.outputs[0], b.inputs[0]); return b
l.new(env(f"{HDR}/{place}.hdr", gain).outputs[0], o.inputs[0])
for d, p, c in suns:
    s = bpy.data.lights.new("s", "SUN"); s.energy = p; s.color = c; s.angle = .15; so = bpy.data.objects.new("s", s); so.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(so)
(ex, ta, mm) = view; cd = bpy.data.cameras.new("c"); cd.lens = mm; cam = bpy.data.objects.new("c", cd); cam.location = ex; cam.rotation_euler = (Vector(ta) - Vector(ex)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(cam); sc.camera = cam
sc.render.engine = "CYCLES"; sc.cycles.samples = SPP; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 8; sc.cycles.transparent_max_bounces = 16; sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .03
sc.render.resolution_x = int(2048 * SC); sc.render.resolution_y = int(1024 * SC); sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Punchy"; sc.view_settings.exposure = ev
sc.render.image_settings.file_format = "PNG"
# İki kat: önce araba ve gölge (saydam), sonra keskin arka plan fotoğrafı.
sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = f"{OUT}/{WHICH}_on.png"; bpy.ops.render.render(write_still=True)
sc.view_settings.view_transform = "Standard"; sc.view_settings.look = "None"; sc.view_settings.exposure = 0; sc.render.film_transparent = False; sc.cycles.samples = 4; sc.cycles.use_denoising = False
for ob in bpy.data.objects:
    if ob.type == "MESH": ob.hide_render = True
l.new(env(f"{HDR}/{place}.jpg", 1).outputs[0], o.inputs[0]); sc.render.filepath = f"{OUT}/{WHICH}_arka.png"; bpy.ops.render.render(write_still=True)
