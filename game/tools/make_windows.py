"""Pencereler: 8x2 göz, her biri 512x512; gerçek doğrama, tül, panjur ve oda Cycles ile çizilir.
0-11 pencere (4-7 ahşap giyotin, eski evler), 12-15 balkon ve apartman kapısı. Alfa: 255 doğrama, 40 cam.
python -I tools/make_windows.py <hedef pencere.png> [örnek] [göz boyu]"""
import bpy, sys, math, random, os, tempfile
import numpy as np
from PIL import Image
OUT = sys.argv[1]; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 48; PX = int(sys.argv[3]) if len(sys.argv) > 3 else 512
TMP = tempfile.mkdtemp(); R = random.Random(5)
hexc = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
WHITE, CREAM, BROWN, GREY, RED, GREEN = [hexc(h) for h in ("e4e4e0", "dcd5c2", "5a3a24", "4a4f54", "7d2a22", "2f4a3c")]
# tür, çerçeve rengi, tül, kalın perde, panjur (0-1 inik), saksı, üst cam
CELLS = [("pvc", WHITE, .8, None, 0, 0, 0), ("pvc", WHITE, .8, "b9a98a", .28, 0, 0), ("pvc", BROWN, .75, None, 0, 1, 0), ("pvc", WHITE, .85, None, .55, 0, 0),
         ("ahsap", WHITE, .8, None, 0, 0, 1), ("ahsap", RED, .8, None, 0, 1, 1), ("ahsap", BROWN, .7, "8b4a3a", 0, 0, 0), ("ahsap", GREEN, .8, None, 0, 1, 0),
         ("pvc", GREY, 0, "6f7a80", 0, 0, 0), ("pvc", WHITE, 0, None, .97, 0, 0), ("pvc", CREAM, .8, "a88f5e", 0, 1, 0), ("pvc", GREY, .8, None, .4, 0, 0),
         ("kapi", WHITE, .8, None, 0, 0, 0), ("kapi", WHITE, .75, None, .35, 0, 0), ("kapi", BROWN, .8, "9a7a52", 0, 0, 0), ("demir", GREY, 0, None, 0, 0, 0)]

def cell(i):
    kind, fc, tul, drape, blind, pot, stain = CELLS[i]
    W, H = (1.7, 2.2) if kind in ("kapi", "demir") else (1.4, 1.45)
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; glassy = []
    def mat(c, rough=.5, trans=0., alpha=1., wood=False):
        m = bpy.data.materials.new("m"); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Alpha"].default_value = alpha
        if trans:   # kumaş: ışığı biraz geçirir
            o = next(q for q in n if q.type == "OUTPUT_MATERIAL"); t = n.new("ShaderNodeBsdfTranslucent"); t.inputs[0].default_value = (*c, 1); x = n.new("ShaderNodeMixShader"); x.inputs[0].default_value = trans; l.new(b.outputs[0], x.inputs[1]); l.new(t.outputs[0], x.inputs[2]); l.new(x.outputs[0], o.inputs[0])
        if wood:   # yıpranmış boya
            tc = n.new("ShaderNodeTexCoord"); mp = n.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (18, 18, 3); z = n.new("ShaderNodeTexNoise"); z.inputs["Scale"].default_value = 3; z.inputs["Detail"].default_value = 8
            r = n.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .24; r.color_ramp.elements[1].position = .34; r.color_ramp.elements[0].color = (*[v * .45 + .03 for v in c], 1); r.color_ramp.elements[1].color = (*c, 1)
            l.new(tc.outputs["Object"], mp.inputs[0]); l.new(mp.outputs[0], z.inputs[0]); l.new(z.outputs[0], r.inputs[0]); l.new(r.outputs[0], b.inputs["Base Color"]); p = n.new("ShaderNodeBump"); p.inputs["Strength"].default_value = .25; l.new(z.outputs[0], p.inputs["Height"]); l.new(p.outputs[0], b.inputs["Normal"])
        return m
    def mesh(v, f, m, smooth=False, solid=True):
        me = bpy.data.meshes.new("m"); me.from_pydata(v, [], f); me.materials.append(m); o = bpy.data.objects.new("o" if solid else "ic", me); sc.collection.objects.link(o)
        if smooth: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        return o
    def box(x0, x1, y0, y1, z0, z1, m, bev=.006, solid=True):
        v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; o = mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, solid=solid)
        if bev: q = o.modifiers.new("b", "BEVEL"); q.width = bev; q.segments = 3
        return o
    old = kind == "ahsap"; fr = mat(fc, .35 if not old else .6, wood=old); gasket = mat((.02, .02, .02), .8)
    def frame(x0, x1, z0, z1, t, y, d, m=fr):   # dört çıta
        box(x0, x1, y, y + d, z1 - t, z1, m); box(x0, x1, y, y + d, z0, z0 + t, m); box(x0 + .0007, x0 + t, y + .0012, y + d, z0 + t * .6, z1 - t * .6, m); box(x1 - t, x1 - .0007, y + .0012, y + d, z0 + t * .6, z1 - t * .6, m)
    # y=0 dış yüz, içeri doğru artar
    frame(0, W, 0, H, .055, 0, .07)
    def sash(x0, x1, z0, z1, y=.012, t=.058):
        frame(x0, x1, z0, z1, t, y, .05); frame(x0 + t - .004, x1 - t + .004, z0 + t - .004, z1 - t + .004, .007, y + .008, .02, gasket)
    top = H - .05
    if kind == "pvc":
        m = W * (.5 if i % 3 else .62); sash(.05, m + .02, .05, top); sash(m - .02, W - .05, .05, top, .022); handle = mat((.75, .75, .75), .3); blind > .5 or box(m - .02, m, -.012, .02, H * .42, H * .42 + .11, handle, .004)
    elif old:   # giyotin: üst kanat camı küçük bölmeli
        h = H * .62; sash(.05, W / 2 + .02, .05, h, .03); sash(W / 2 - .02, W - .05, .05, h, .03); sash(.05, W / 2 + .02, h - .05, top, .012); sash(W / 2 - .02, W - .05, h - .05, top, .012); box(W / 2 - .035, W / 2 + .035, -.01, .06, 0, H, fr)
        box(.09, W / 2 - .03, .02, .05, h * .5, h * .5 + .022, fr, .003); box(W / 2 + .03, W - .09, .02, .05, h * .5, h * .5 + .022, fr, .003)
        for a in (.25, .75): box(W * a - .011, W * a + .011, .02, .05, h, top - .05, fr, .003)
    elif kind == "kapi":
        for a, b in ((.05, W / 2 + .02), (W / 2 - .02, W - .05)): sash(a, b, .04, top, .012 if a < .1 else .017, .075); box(a + .07, b - .07, .02, .05, .1, .52, fr, .012); box(a + .05, b - .05, .015, .055, .52, .6, fr)
        box(W / 2 + .03, W / 2 + .055, -.03, .03, 1.0, 1.16, mat((.75, .75, .75), .3), .006)
    else:   # apartman kapısı: demir parmaklıklı cam
        for a, b in ((.05, W * .66), (W * .66, W - .05)):
            sash(a, b, .04, top, t=.07); k = a + .13
            while k < b - .08: box(k - .008, k + .008, -.005, .012, .12, top - .08, fr, .002); k += .11
            for z in (.7, 1.45): box(a + .06, b - .06, -.008, .012, z, z + .025, fr, .002)
            box(a + .06, b - .06, .0, .05, .06, .42, fr, .01)
        box(W * .60, W * .625, -.05, .0, .85, 1.35, mat((.8, .78, .7), .25), .008)
    # panjur: üstten iner
    if blind:
        z1 = H - .05; z0 = z1 - (H - .1) * blind; s = mat(hexc(R.choice(["e6e4dc", "d8d6cf", "c9c4b6"])), .55); box(.03, W - .03, -.02, .012, H - .07, H, s)
        z = z1
        while z > z0:
            box(.05, W - .05, -.012, .004, max(z - .043, z0), z - .003, s, .007); z -= .045
        box(.05, W - .05, -.016, .008, z0 - .03, z0, fr)
    # oda
    room = mat(hexc("6f675c"), .9); D = 1.6
    mesh([(-.4, D, -.6), (W + .4, D, -.6), (W + .4, D, H + .4), (-.4, D, H + .4)], [(0, 1, 2, 3)], room, solid=False)
    mesh([(-.4, .1, -.6), (W + .4, .1, -.6), (W + .4, D, -.6), (-.4, D, -.6)], [(0, 1, 2, 3)], mat(hexc("4a3a2a"), .6), solid=False)
    mesh([(-.4, .1, -.6), (-.4, D, -.6), (-.4, D, H + .4), (-.4, .1, H + .4)], [(0, 1, 2, 3)], room, solid=False); mesh([(W + .4, .1, -.6), (W + .4, D, -.6), (W + .4, D, H + .4), (W + .4, .1, H + .4)], [(0, 1, 2, 3)], room, solid=False)
    for q in range(R.randint(1, 3)): a = R.uniform(.0, W * .7); box(a, a + R.uniform(.3, .6), 1.1, 1.5, -.6, R.uniform(.4, 1.5), mat(hexc(R.choice(["3a2a1c", "5c4a38", "2c3440"])), .6), .01, False)
    def curtain(x0, x1, y, m, k, amp, z0=-.05):
        n, r = 260, 14; v, f = [], []; ph = R.uniform(0, 6)
        for b in range(r + 1):
            t = b / r; z = H + .1 - (H + .1 - z0) * t
            for a in range(n + 1):
                x = x0 + (x1 - x0) * a / n; w = math.sin(x * k + ph + .9 * math.sin(x * k * .23 + ph)) + .4 * math.sin(x * k * 2.1 + 1.7 * ph)
                v.append((x + .008 * math.sin(t * 3 + x * 9), y + amp * w * (.55 + .45 * t), z))
        for b in range(r):
            for a in range(n): q = b * (n + 1) + a; f.append((q, q + 1, q + n + 2, q + n + 1))
        mesh(v, f, m, True, False)
    if tul: curtain(-.05, W + .05, .17, mat(hexc("f4f2ea"), .9, .55, tul), 52, .017)
    if drape:
        dm = mat(hexc(drape), .9, .15); g = W * R.uniform(.2, .3); curtain(-.05, g, .25 if tul else .2, dm, 46, .03); curtain(W - g, W + .05, .25 if tul else .2, dm, 46, .03)
    if pot:   # içeride pervazda sardunya
        for q in range(R.randint(2, 3)):
            x = W * (.18 + .3 * q) + R.uniform(-.03, .03); box(x - .055, x + .055, .085, .15, .05, .16, mat(hexc("a5553a"), .8), .01, False); lf = mat(hexc(R.choice(["3f6b2c", "4d7a35", "35592a"])), .6, .2); fl = mat(hexc(R.choice(["c92a35", "d9486e", "f0e6e6"])), .6)
            for _ in range(70):
                a, e, rr = R.uniform(0, math.tau), R.uniform(.1, 1.4), R.uniform(.04, .15); c = (x + math.cos(a) * math.cos(e) * rr, .115 + math.sin(a) * .03, .17 + math.sin(e) * rr); s = R.uniform(.012, .024); u = R.uniform(0, 3); isf = R.random() < .18 and e > .6
                mesh([(c[0] + s * math.cos(u + b * math.tau / 6), c[1] + R.uniform(-.008, .008), c[2] + s * math.sin(u + b * math.tau / 6)) for b in range(6)], [(0, 1, 2, 3, 4, 5)], fl if isf else lf, solid=False)
    if stain:   # üst camlar vitray
        cs = ["2c4478", "7d2a2c", "2f5c42", "a57f35"]
        for k in range(4): x0 = W * k / 4; box(x0, x0 + W / 4, .055, .058, H * .62, top - .05, mat(hexc(cs[(k + i) % 4]), .15, 0, .55), 0, False)
    # ışık: açık gök + yumuşak güneş
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; next(q for q in w.node_tree.nodes if q.type == "BACKGROUND").inputs[0].default_value = (.86, .92, 1, 1); next(q for q in w.node_tree.nodes if q.type == "BACKGROUND").inputs[1].default_value = .62
    L = bpy.data.lights.new("s", "SUN"); L.energy = 1.35; L.angle = .5; L.color = (1, .95, .87); o = bpy.data.objects.new("s", L); o.rotation_euler = (math.radians(52), 0, math.radians(-28)); sc.collection.objects.link(o)
    # duvarın kendi gölgesi: pencere girintide
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = max(W, H); co = bpy.data.objects.new("c", cam); co.location = (W / 2, -4, H / 2); co.rotation_euler = (math.pi / 2, 0, 0); sc.collection.objects.link(co); sc.camera = co
    r = sc.render; r.engine = "CYCLES"; sc.cycles.samples = SPP; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 8; sc.cycles.transparent_max_bounces = 16; sc.view_settings.view_transform = "Standard"
    if W >= H: r.resolution_x, r.resolution_y = PX, int(PX * H / W)
    else: r.resolution_x, r.resolution_y = int(PX * W / H), PX
    r.filepath = TMP + "/a.png"; bpy.ops.render.render(write_still=True)
    # maske: doğrama ve panjur beyaz, cam siyah
    for b in list(bpy.data.objects):
        if b.name.startswith("ic"): bpy.data.objects.remove(b)
    e = bpy.data.materials.new("e"); e.use_nodes = True; n = e.node_tree.nodes; n.clear(); q = n.new("ShaderNodeEmission"); z = n.new("ShaderNodeOutputMaterial"); e.node_tree.links.new(q.outputs[0], z.inputs[0])
    for b in bpy.data.objects:
        if b.type == "MESH": b.data.materials.clear(); b.data.materials.append(e)
    next(q for q in w.node_tree.nodes if q.type == "BACKGROUND").inputs[1].default_value = 0; sc.cycles.samples = 16; sc.cycles.use_denoising = False; r.filepath = TMP + "/b.png"; bpy.ops.render.render(write_still=True)
    a = Image.open(TMP + "/a.png").convert("RGB").resize((PX, PX), Image.LANCZOS); b = np.asarray(Image.open(TMP + "/b.png").convert("L").resize((PX, PX), Image.LANCZOS)).astype(float) / 255
    a.putalpha(Image.fromarray((40 + b * 215).astype("uint8"))); return a

ONLY = [int(v) for v in os.environ["GOZ"].split(",")] if "GOZ" in os.environ else range(16)
sheet = Image.open(OUT).convert("RGBA") if "GOZ" in os.environ and os.path.exists(OUT) else Image.new("RGBA", (PX * 8, PX * 2))
for i in ONLY: R.seed(100 + i); sheet.paste(cell(i), (i % 8 * PX, i // 8 * PX)); print("göz", i, flush=True)
sheet.save(OUT)
