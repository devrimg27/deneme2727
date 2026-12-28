"""Ön konsol ve direksiyon: bütün arabaların kabininde sürerken görünen ayrıntılı takım. Gölgesi köşe rengine pişer.
python -I tools/make_kokpit.py <çıktı models klasörü> [resim.png]
Eksen (oyun): x ileri, y yukarı, z sağ. Konsolun sıfırı gösterge camının ortası; direksiyonun sıfırı göbeği, x ekseni mil."""
import bpy, sys, math, numpy as np
from mathutils import Vector, Matrix
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]; PIC = sys.argv[2] if len(sys.argv) > 2 else None; P = math.pi
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
G = lambda x, y, z: Vector((x, -z, y))
RENK = {"ust": ((.040, .041, .044), 0, .75), "alt": ((.060, .060, .063), 0, .7), "gece": ((.012, .012, .013), 0, .5), "gumus": ((.62, .63, .65), 1, .3), "piyano": ((.010, .010, .011), .25, .12), "dikis": ((.42, .36, .28), 0, .8), "deri": ((.034, .033, .033), 0, .6), "kirmizi": ((.45, .02, .015), 0, .4)}
PARTS = {}
def emit(node, me, renk):
    c, m, _ = RENK[renk]; me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER").data.foreach_set("color", np.tile((*c, m), len(me.loops)).astype("f4"))
    o = bpy.data.objects.new(node, me); sc.collection.objects.link(o); PARTS.setdefault(node, []).append(o); return o
def mesh(v, f, smooth=True):
    me = bpy.data.meshes.new("m"); me.from_pydata([G(*p) for p in v], [], f); me.validate(); me.update()
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons)); return me
def finish(o, bev=0., seg=2, ang=35, sub=0):
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    if bev:
        q = o.modifiers.new("b", "BEVEL"); q.width = bev; q.segments = seg; q.limit_method = "ANGLE"; q.angle_limit = math.radians(ang); q.harden_normals = True; bpy.ops.object.modifier_apply(modifier="b")
    q = o.modifiers.new("w", "WEIGHTED_NORMAL"); q.keep_sharp = True; bpy.ops.object.modifier_apply(modifier="w"); o.select_set(False); return o
def kutu(node, c, s, renk, bev=.004, seg=2, M=None):
    """c: orta, s: boy; M: oyun ekseninde döndürme (yerel -> dünya)"""
    v = [(a * s[0] / 2, b * s[1] / 2, d * s[2] / 2) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]; M = M or Matrix.Identity(4)
    v = [tuple(Vector(c) + (M @ Vector(p))) for p in v]; return finish(emit(node, mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]), renk), min(bev, min(s) * .45), seg)
def loft(node, rings, renk, close=False, cap=False, bev=0., ang=35, yon=None):
    n = len(rings[0]); v = [p for r in rings for p in r]; f = [(i * n + a, i * n + (a + 1) % n, (i + 1) * n + (a + 1) % n, (i + 1) * n + a) for i in range(len(rings) - 1) for a in range(n if close else n - 1)]
    if cap: f += [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]
    o = finish(emit(node, mesh(v, f), renk), bev, ang=ang)
    if yon:   # açık yüzey: sürücüye bakan tarafı görünsün
        q = G(*yon)
        if sum(p.normal.dot(q) * p.area for p in o.data.polygons) < 0: o.data.flip_normals()
    return o
def dugme(node, c, r, h, renk, M, n=28, ring=None):
    """x eksenine bakan düğme; M ile döner"""
    prof = [(0, r), (-h * .8, r * .96), (-h, r * .82), (-h, 0.0005)]
    if ring: dugme(node, c, r * 1.16, h * .35, ring, M, n)
    loft(node, [[tuple(Vector(c) + M @ Vector((x, math.cos(a * 2 * P / n) * q, math.sin(a * 2 * P / n) * q))) for a in range(n)] for x, q in prof], renk, True)
EG = lambda d: Matrix.Rotation(math.radians(d), 4, "Z")   # yüzü yukarı yatırır (oyun ekseninde z çevresi)
YAZI = []   # (dört köşe, uv dikdörtgeni)
def yazi(c, w, h, uv, M):
    YAZI.append(([tuple(Vector(c) + M @ Vector(p)) for p in ((0, -h / 2, -w / 2), (0, -h / 2, w / 2), (0, h / 2, w / 2), (0, h / 2, -w / 2))], uv))

# ---------------------------------------------------------------- konsol
L, R = -.36, 1.08; K = "konsol"
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
def kesit(z):
    """Gövdenin yandan görünüşü: camdan başlar, yumuşak dudakla sürücüye döner, dizlerin üstünde içeri girer."""
    orta = ss(.17, .24, z) * (1 - ss(.52, .59, z)); yolcu = ss(.5, .7, z); uc = max(ss(-.26, -.36, -z) if False else ss(.26, .36, -z), ss(1.0, 1.08, z)); t = .005 * yolcu - .03 * uc
    y0, x0 = -.052 + t, -.045 - .018 * orta + .012 * uc
    return [(.36, .012 + t * .5), (.24, .012 + t), (.12, .004 + t), (.05, -.008 + t), (.015 + x0 * .3, -.018 + t), (x0 + .012, -.028 + t), (x0 + .001, -.040 + t), (x0, y0), (x0 + .006, y0 - .012), (x0 + .02, y0 - .02), (x0 + .024, y0 - .028), (x0 + .02 - .006 * orta, y0 - .07), (x0 + .012 - .004 * orta, y0 - .13), (x0 + .02, y0 - .16), (x0 + .034, y0 - .172), (x0 + .05, y0 - .19), (x0 + .075, y0 - .25), (x0 + .12, y0 - .3), (x0 + .2, y0 - .31)]
zs = np.concatenate([np.linspace(L, .16, 17), np.linspace(.18, .25, 7), np.linspace(.29, .5, 6), np.linspace(.525, .6, 7), np.linspace(.66, R, 12)])
A = [kesit(z) for z in zs]
loft(K, [[(x, y, z) for x, y in q[:9]] for z, q in zip(zs, A)], "ust", yon=(-.3, 1, 0)); loft(K, [[(x, y, z) for x, y in q[8:]] for z, q in zip(zs, A)], "alt", yon=(-1, 0, 0))
yuz = lambda z, t: (lambda q: (q[11][0] + (q[12][0] - q[11][0]) * t, q[11][1] + (q[12][1] - q[11][1]) * t))(kesit(z))   # ön yüzde bir nokta
# dudak boyunca dikiş
for z in np.arange(L + .02, R - .02, .0135):
    if abs(z) < .185: continue
    q = kesit(z); kutu(K, (q[6][0] - .0004, q[6][1] + .004, z), (.0022, .0022, .0085), "dikis", 0)
# yolcu tarafı: parlak şerit, torpido kapağı, mandal
def serit(z0, z1, t0, t1, renk, out=.0025, dik=2):
    z = np.linspace(z0, z1, 14); r = []
    for q in z:
        a, b = yuz(q, t0), yuz(q, t1); r.append([(a[0] + .004, a[1], q), (a[0] - out, a[1] - .001, q), (b[0] - out, b[1] + .001, q), (b[0] + .004, b[1], q)])
    loft(K, r, renk, True, True, .0012)
serit(.6, R - .015, .02, .18, "gumus"); serit(.6, R - .015, -.32, .0, "piyano", .0015)
serit(.63, 1.0, .3, 1.35, "alt", .005); a = yuz(.81, .42); kutu(K, (a[0] - .008, a[1], .81), (.008, .012, .1), "gumus", .003)
serit(L + .015, -.2, .02, .18, "gumus")
# havalandırma ızgaraları
def izgara(z, w, h, t=-.02, eg=6):
    a = yuz(z, t); c = Vector((a[0] - .004, a[1], z)); M = EG(-eg)
    kutu(K, c + M @ Vector((.004, 0, 0)), (.014, h, w), "gumus", .006, 3, M); kutu(K, c + M @ Vector((-.0032, 0, 0)), (.002, h - .012, w - .012), "gece", .001, 1, M)
    n = max(3, int(h / .011))
    for i in range(n): kutu(K, c + M @ Vector((-.0052, (i - (n - 1) / 2) * (h - .016) / (n - 1) * .92, 0)), (.0062, .0026, w - .014), "ust", .0008, 1, M @ EG(14))
    kutu(K, c + M @ Vector((-.009, 0, 0)), (.006, h * .3, .007), "piyano", .002, 2, M)
izgara(L + .075, .1, .062, .12); izgara(R - .085, .1, .056, -.0)
# orta blok: iki ızgara, teyp, klima
eg = 8; M = EG(-eg); a = yuz(.375, .5); C = Vector((a[0] - .008, a[1] - .035, .375))
Q = lambda x, y, z: C + M @ Vector((x, y, z))
kutu(K, Q(.012, 0, 0), (.05, .29, .285), "ust", .014, 4, M); kutu(K, Q(-.0125, .0, 0), (.004, .268, .262), "piyano", .0018, 2, M)
for q in (-.067, .067):
    kutu(K, Q(-.015, .1, q), (.006, .05, .118), "gumus", .0028, 2, M); kutu(K, Q(-.0178, .1, q), (.002, .04, .108), "gece", .0008, 1, M)
    for i in range(4): kutu(K, Q(-.0195, .1 + (i - 1.5) * .0098, q), (.006, .0025, .106), "ust", .0008, 1, M @ EG(14))
    kutu(K, Q(-.0225, .1, q), (.005, .013, .007), "piyano", .002, 2, M)
kutu(K, Q(-.0155, .1, 0), (.004, .02, .014), "kirmizi", .0015, 2, M)   # dörtlü
kutu(K, Q(-.015, .022, 0), (.003, .078, .24), "gece", .003, 3, M); yazi(Q(-.0170, .028, 0), .164, .054, (0, 0, .75, .5), M)   # ekran
for q in (-.102, .102): dugme(K, Q(-.0155, .03, q), .0135, .014, "ust", M, ring="gumus")
for i in range(6): kutu(K, Q(-.0165, -.012, (i - 2.5) * .029), (.004, .01, .025), "alt", .0016, 2, M)
for q in (-.082, 0, .082):
    dugme(K, Q(-.0145, -.075, q), .024, .017, "ust", M, 36, "gumus"); kutu(K, Q(-.0318, -.062, q), (.002, .014, .0025), "gumus", .0006, 1, M); yazi(Q(-.01465, -.075, q), .072, .072, (.75, .0, 1, .5), M)
for q in (-.041, .041): kutu(K, Q(-.0155, -.108, q), (.004, .012, .024), "alt", .0016, 2, M)
# gösterge siperi: camın çevresini saran, öne doğru konsola gömülen kemer. Cam 22 derece yatıktır.
T = EG(-21); W, H = .176, .076
def kemer(x, k, w, h, n=30):
    r = []
    for i in range(n + 1):
        a = P * i / n; c, s = math.cos(a), math.sin(a); e = .52; r.append(Vector((x, h * abs(s) ** e - .5 * 0, -w * math.copysign(abs(c) ** e, c))))
    return r
def siper(lst, renk):
    rr = []
    for x, w, h, dy, tilt in lst:
        rr.append([tuple((T if tilt else Matrix.Identity(4)) @ (p + Vector((0, dy - .028, 0)))) for p in kemer(x, 1, w, h)])
    loft(K, rr, renk, yon=(0, 1, 0))
siper([(.004, W - .004, H + .016, 0, 1), (-.05, W - .001, H + .019, 0, 1), (-.064, W + .004, H + .024, 0, 1), (-.066, W + .010, H + .030, 0, 1), (-.058, W + .015, H + .034, 0, 1), (-.02, W + .02, H + .035, 0, 1), (.05, W + .022, H + .022, 0, 1), (.13, W + .014, H - .01, 0, 1), (.2, W, H * .55, 0, 1), (.27, W * .9, H * .2, 0, 1)], "ust")
for z in np.arange(-W + .03, W - .03, .0135): p = T @ Vector((-.0485, H + .0055 - .028 + .034 - .0045, z)); kutu(K, p, (.0085 * .3, .0018, .0085), "dikis", 0, 1, T)
kutu(K, T @ Vector((.012, 0, 0)), (.012, .15, W * 2 - .006), "gece", .002, 1, T)   # camın arkası
kutu(K, T @ Vector((-.022, -.078, 0)), (.06, .024, W * 2 + .02), "ust", .009, 3, T)   # alt dudak
# direksiyon kolonu ve kollar
Z = Vector((-.13, -.078, 0))
loft(K, [[tuple(Z + Vector((x, math.sin(a) * q * .8 - (x + .05) * .3, math.cos(a) * q))) for a in np.linspace(0, 2 * P, 24, endpoint=False)] for x, q in ((-.03, .02), (-.03, .04), (-.02, .047), (.1, .052), (.2, .056))], "ust", True)
for s in (-1, 1):
    a = Z + Vector((.02, -.01, s * .045)); b = a + Vector((-.012, .02, s * .13)); d = (b - a).normalized(); u = d.cross(Vector((1, 0, 0))).normalized(); w = d.cross(u)
    loft(K, [[tuple(a + (b - a) * t + (u * math.cos(q) + w * math.sin(q) * .7) * r) for q in np.linspace(0, 2 * P, 12, endpoint=False)] for t, r in ((0, .007), (.6, .006), (.64, .0105), (.95, .010), (1, .006), (1.005, .0004))], "ust", True)

# ---------------------------------------------------------------- direksiyon: yüzü -x'e bakar
D = "direksiyon"; RR = .186
def cember(R0, prof, renk, a0=0, a1=2 * P, n=72):
    cl = abs(a1 - a0 - 2 * P) < 1e-6; an = np.linspace(a0, a1, n + (0 if cl else 1), endpoint=not cl); rg = []
    for a in an:
        q = prof(a); rg.append([(x, math.cos(a) * (R0 + r), math.sin(a) * (R0 + r)) for x, r in q])
    if cl: rg.append(rg[0])
    return loft(D, rg, renk, True, not cl)
def tutma(a):   # 10'a 10 başparmak çıkıntısı
    d = min(abs(((a - g + P) % (2 * P)) - P) for g in (P * .3, -P * .3)); k = 1 + .22 * math.exp(-(d / .16) ** 2); return [(-math.sin(q) * .0165 * k, math.cos(q) * .0142 * k) for q in np.linspace(0, 2 * P, 16, endpoint=False)]
cember(RR, tutma, "deri")
for i in range(150):
    a = 2 * P * i / 150; r = RR - .0142; kutu(D, (0, math.cos(a) * r, math.sin(a) * r), (.0085 if i % 2 else .004, .0012, .0018), "dikis", 0, 1, Matrix.Rotation(a, 4, "X"))
def kol(a, w0, w1, r0=.052, r1=.176):
    M = Matrix.Rotation(a, 4, "X"); rg = []
    for t in np.linspace(0, 1, 9):
        r = r0 + (r1 - r0) * t; w = w0 + (w1 - w0) * t + .012 * (1 - 4 * t * (1 - t)) ; x = .016 * (1 - t) ** 1.5 * 1.4; rg.append([tuple(M @ Vector(p)) for p in ((x - .009, r, -w), (x - .011, r, -w * .7), (x - .011, r, w * .7), (x - .009, r, w), (x + .006, r, w * .9), (x + .006, r, -w * .9))])
    loft(D, rg, "ust", True, True, .0015)
    rg = [[tuple(M @ Vector((x - .0150 + .016 * (1 - t) ** 1.5 * 1.4 + (.004 if k in (0, 3) else 0), r0 + .012 + (r1 - r0 - .02) * t, (w0 + (w1 - w0) * t) * q))) for k, (x, q) in enumerate(((0, -.62), (0, -.58), (0, .58), (0, .62)))] for t in np.linspace(0, 1, 7)]
    loft(D, rg, "gumus", yon=(-1, 0, 0))
kol(P / 2, .027, .017); kol(-P / 2, .027, .017); kol(P, .03, .016)
# göbek: yastık gibi, köşeleri yuvarlak
def gobek(x, k): return [(x, (math.copysign(abs(math.cos(a)) ** .62, math.cos(a)) * .056 - .004) * k, math.copysign(abs(math.sin(a)) ** .62, math.sin(a)) * .068 * k) for a in np.linspace(0, 2 * P, 40, endpoint=False)]
loft(D, [gobek(*q) for q in ((.03, .8), (.012, .98), (-.002, 1.0), (-.012, .97), (-.019, .88), (-.0225, .7), (-.024, .4), (-.0245, .01))], "deri", True)
dugme(D, (-.0242, 0, 0), .021, .0035, "gumus", Matrix.Identity(4), 36); yazi((-.0300, 0, 0), .034, .034, (.75, .5, 1, 1), Matrix.Identity(4)); YAZI_D = YAZI.pop()
for s in (-1, 1):
    for i in range(3): kutu(D, (-.0085, .013 - .013 * i, s * .092), (.006, .0095, .019), "piyano", .002, 2)

# ---------------------------------------------------------------- yazılar
im = Image.new("RGBA", (1024, 512), (0, 0, 0, 0)); d = ImageDraw.Draw(im); F = lambda n: ImageFont.truetype(f"{OUT}/../fonts/Baloo2.ttf", n)
d.rectangle((0, 256, 767, 511), fill=(6, 12, 16, 255)); A1 = (120, 225, 235, 255); W1 = (235, 242, 245, 255)
d.text((28, 280), "88.8", font=F(120), fill=W1); d.text((300, 340), "FM", font=F(50), fill=A1); d.text((30, 432), "Hurda FM", font=F(44), fill=A1); d.text((560, 290), "22°", font=F(64), fill=W1)
for i in range(22): h = 16 + int(60 * abs(math.sin(i * 1.7) * math.cos(i * .6))); d.rectangle((430 + i * 14, 486 - h, 438 + i * 14, 486), fill=A1)
for i in range(11):
    a = math.radians(-225 + i * 27); c = 896; y = 384; d.line((c + math.cos(a) * 92, y + math.sin(a) * 92, c + math.cos(a) * 104, y + math.sin(a) * 104), fill=(230, 235, 238, 255) if i < 6 else (235, 120, 80, 255), width=5)
d.text((896, 128), "HZ", font=F(104), fill=(20, 22, 26, 255), anchor="mm"); im.save(f"{OUT}/kokpit.png")
def yazilar(node, L):
    me = bpy.data.meshes.new(node); v, f = [], []
    for q, _ in L: f.append(tuple(range(len(v), len(v) + 4))); v += [G(*p) for p in q]
    me.from_pydata(v, [], f); u = me.uv_layers.new()
    for i, (_, (a, b, c, e)) in enumerate(L):
        for j, t in enumerate(((a, b), (c, b), (c, e), (a, e))): u.data[i * 4 + j].uv = t
    o = bpy.data.objects.new(node, me); sc.collection.objects.link(o); m = bpy.data.materials.new("yazi"); me.materials.append(m); return o

# ---------------------------------------------------------------- birleştir, gölgeyi pişir
sc.render.engine = "CYCLES"; sc.cycles.samples = 48; w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = .16
son = []
for node, os_ in PARTS.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = node
    me = o.data; m = bpy.data.materials.new("govde"); m.use_nodes = True; me.materials.clear(); me.materials.append(m); son.append(o)
son[0].hide_render = False; son[1].location = G(0, 5, 0)
for o in son:
    me = o.data; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    ao = me.color_attributes.new("AO", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = ao; me.attributes.active_color_name = "AO"
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    n = len(me.loops); q = np.zeros(n * 4, "f4"); me.color_attributes["AO"].data.foreach_get("color", q); c = np.zeros(n * 4, "f4"); me.color_attributes["Col"].data.foreach_get("color", c); q, c = q.reshape(-1, 4), c.reshape(-1, 4)
    c[:, :3] *= .12 + .88 * q[:, :1] ** 1.2; me.color_attributes["Col"].data.foreach_set("color", c.ravel()); me.color_attributes.remove(me.color_attributes["AO"]); me.attributes.active_color_name = "Col"; me.color_attributes.render_color_index = 0
son[1].location = (0, 0, 0)
y1 = yazilar("konsol_yazi", YAZI); y2 = yazilar("direksiyon_yazi", [YAZI_D])
print("ÜÇGEN", [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in son])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=f"{OUT}/kokpit.glb", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False, export_texcoords=True)

if PIC:   # sürücünün gözünden deneme resmi
    for o in son:
        m = o.data.materials[0]; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED"); t = n.new("ShaderNodeVertexColor"); t.layer_name = "Col"; l.new(t.outputs[0], b.inputs["Base Color"]); l.new(t.outputs[1], b.inputs["Metallic"]); b.inputs["Roughness"].default_value = .45
    im = bpy.data.images.load(f"{OUT}/kokpit.png"); m = y1.data.materials[0]; m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED"); t = n.new("ShaderNodeTexImage"); t.image = im; l.new(t.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1; l.new(t.outputs[1], b.inputs["Alpha"]); y2.data.materials[0] = m
    for o in (son[1], y2): o.matrix_world = Matrix.Translation(G(-.13, -.078, 0)) @ Matrix.Rotation(math.radians(20), 4, "Y")
    w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.7, .8, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.4
    c = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); co.location = G(-.68, .3, .1); co.rotation_euler = (G(.2, -.1, .2) - co.location).to_track_quat("-Z", "Y").to_euler(); c.lens_unit = "FOV"; c.angle = math.radians(82); c.clip_start = .01; sc.camera = co
    sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.render.resolution_x, sc.render.resolution_y = 1300, 700; sc.render.filepath = PIC; bpy.ops.render.render(write_still=True)
