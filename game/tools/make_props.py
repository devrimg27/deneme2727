"""Sokak eşyaları ve ağaç: Poly Haven modelleri (CC0) telefona göre sadeleştirilir.
python -I tools/make_props.py <model klasörü> <yaprak png öneki> <kabuk dokusu klasörü> <hedef>"""
import bpy, sys, os, math, random
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
SRC, LEAF, BARK, OUT = sys.argv[1:5]; os.makedirs(OUT, exist_ok=True)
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
PROPS = len(sys.argv) < 6   # 5. sayı verilirse yalnız ağaçlar
Tr = Matrix.Translation; Rz = lambda a: Matrix.Rotation(a, 4, "Z")
if PROPS:
    q = load("exterior_aircon_unit"); finish([(q["exterior_aircon_unit"], Tr((0, -.22, 0)))], "klima", 260, 256)
    q = load("outdoor_table_chair_set_01")
    ch = q["outdoor_table_chair_set_01_chair_01"]; bb = [Vector(v) for v in ch.bound_box]; ctr = sum(bb, Vector()) / 8; ch.data.transform(Tr((-ctr.x, -ctr.y, 0)))
    turn = 0 if ctr.y > 0 else math.pi   # sandalye masaya baksın
    finish([(q["outdoor_table_chair_set_01_table"], Matrix())] + [(q["outdoor_table_chair_set_01_chair_01"], Rz(a) @ Tr((0, .66, 0)) @ Rz(turn)) for a in (.2, math.pi + .1, math.pi / 2)], "masa", 2600, 512)
    q = load("street_lamp_01"); finish([(q["street_lamp_01"], Matrix.Scale(1.32, 4))], "lamba", 1700, 512)
    q = load("metal_trash_can"); finish([(q[k], Tr((-.5, 0, 0))) for k in ("metal_trash_can", "metal_trash_can_handle_left", "metal_trash_can_handle_right")], "cop", 700, 256)
    q = load("trashbag"); finish([(q["trashbag"], Matrix()), (q["trashbag"], Tr((.5, .1, 0)) @ Rz(2) @ Matrix.Scale(.85, 4))], "poset", 700, 256)
    q = load("utility_box_02"); finish([(q["utility_box_02"], Matrix())], "kutu", 420, 512)
    q = load("modular_street_seating"); x = 1.16
    finish([(q["seat"], Tr((0, 0, .45))), (q["seat_back"], Tr((1.16, 0, 0)) @ q["seat_back"].matrix_world), (q["legs_single"], Tr((-x + .06, 0, 0))), (q["legs_single"], Tr((x - .06, 0, 0)) @ Rz(math.pi)), (q["back_support_l"], Tr((x - .22, 0, .45))), (q["back_support_r"], Tr((-x + .22, 0, .45))), (q["arm_rest_01"], Tr((-x + .06, 0, .55))), (q["arm_rest_01"], Tr((x - .06, 0, .55)))], "bank", 1100, 512)
    q = load("old_tyre"); t = q["old_tyre"]; finish([(t, Tr((.02 * (i % 2), 0, .09 + i * .17)) @ (Matrix() if min(t.dimensions) == t.dimensions[2] else Matrix.Rotation(math.pi / 2, 4, "X"))) for i in range(3)], "lastik", 900, 256)

# --- Yaprak atlası ---
at = Image.new("RGBA", (1024, 1024))
for i in range(4):
    a = np.asarray(Image.open(f"{LEAF}{i}.png").convert("RGBA")).astype(float); A = (a[..., 3] > 128) & (a[..., :3].max(2) > 44)
    yy, xx = np.nonzero(A); H, W = A.shape
    # en dolu 330 piksellik kareyi al
    S = 340; ii = np.pad(A.cumsum(0).cumsum(1), ((1, 0), (1, 0))); s = ii[S:, S:] - ii[:-S, S:] - ii[S:, :-S] + ii[:-S, :-S]; y, x_ = np.unravel_index(s.argmax(), s.shape)
    a, A = a[y:y + S, x_:x_ + S], A[y:y + S, x_:x_ + S]
    g = np.random.default_rng(i); nz = np.asarray(Image.fromarray((g.random((22, 22)) * 255).astype("uint8")).resize((S, S), Image.BICUBIC)) / 255.
    Y, X = np.mgrid[0:S, 0:S] / S * 2 - 1; A &= np.hypot(X, Y) < .72 + .5 * (nz - .3)
    rgb = a[..., :3] * A[..., None]; w = A.astype(float)
    ker = np.exp(-np.linspace(-2.5, 2.5, 41) ** 2 / 2)
    B = lambda v, r: np.apply_along_axis(np.convolve, 1, np.apply_along_axis(np.convolve, 0, v, ker, "same"), ker, "same")
    ww = B(w, 9) + 1e-4; fill = np.stack([B(rgb[..., k], 9) / ww for k in range(3)], 2); rgb = np.where(A[..., None], a[..., :3], fill)
    if w.sum() < 100: raise SystemExit("yaprak boş %d" % i)
    rgb = np.where((ww < .001)[..., None], [70, 92, 40], rgb) * [1.12, 1.28, .95]
    im = Image.fromarray(np.dstack([rgb.clip(0, 255), A * 255]).astype("uint8")).resize((512, 512), Image.LANCZOS)
    at.paste(im, (i % 2 * 512, i // 2 * 512))
at.save(OUT + "/yaprak.png"); Image.open(BARK + "/Diffuse.jpg").resize((512, 512)).save(OUT + "/kabuk.jpg", quality=88)
def tree(name, h, crown, n, size, trunk=True, squash=.8):
    bpy.ops.wm.read_factory_settings(use_empty=True); V, F, U, N, M, C = [], [], [], [], [], []
    def quad(p, uv, nn, m, c):
        b = len(V); V.extend(p); F.append((b, b + 1, b + 2, b + 3)); U.extend(uv); N.extend(nn); M.append(m); C.extend(c)
    def limb(a, b, r0, r1, k=7):
        d = (b - a).normalized(); s = d.cross(Vector((0, 1, .1))).normalized(); t = d.cross(s); L = (b - a).length
        for i in range(k):
            e = [s * math.cos(w * math.tau / k) + t * math.sin(w * math.tau / k) for w in (i, i + 1)]
            quad([a + e[0] * r0, a + e[1] * r0, b + e[1] * r1, b + e[0] * r1], [(i / k, 0), ((i + 1) / k, 0), ((i + 1) / k, L / 1.2), (i / k, L / 1.2)], [e[0], e[1], e[1], e[0]], 0, [(.7, .7, .7, 1)] * 4)
    cc = Vector((0, 0, h + crown * squash * .75)) if trunk else Vector((0, 0, h))
    if trunk:
        k1 = Vector((R.uniform(-.1, .1), R.uniform(-.1, .1), h * .55)); k2 = Vector((R.uniform(-.2, .2), R.uniform(-.2, .2), h)); limb(Vector((0, 0, -.1)), k1, .19, .15); limb(k1, k2, .15, .12)
        for i in range(6): a = i * math.tau / 6 + R.uniform(-.3, .3); limb(k2 - Vector((0, 0, R.uniform(0, .5))), cc + Vector((math.cos(a) * crown * .6, math.sin(a) * crown * .6, R.uniform(-.2, .6))), .075, .02, 5)
        limb(k2, cc + Vector((0, 0, crown * .4)), .1, .02, 5)
    # taç: birkaç kümeden oluşan, dışa dönük yaprak kartları
    lumps = [Vector((0, 0, 0))] + [Vector((math.cos(a := i * math.tau / 5 + R.uniform(-.4, .4)) * .55, math.sin(a) * .55, R.uniform(-.25, .45))) for i in range(5)]
    for i in range(n):
        l = lumps[i % len(lumps)]; d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized(); r = R.uniform(.35, .62)
        q = l + d * r; p = cc + Vector((q.x * crown, q.y * crown, q.z * crown * squash)); out = Vector((q.x, q.y, q.z + .25)).normalized()
        f = (out + Vector((R.gauss(0, .5), R.gauss(0, .5), R.gauss(0, .5)))).normalized(); s = f.cross(Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)))).normalized(); t = f.cross(s); z = size * R.uniform(.8, 1.2) / 2; c = R.randrange(4)
        u0, v0 = c % 2 * .5, 1 - (c // 2 + 1) * .5; e = .004
        ao = min(1, max(.3, .42 + .5 * (q.length - .35) + .28 * q.z)); tint = R.uniform(.88, 1.1)
        pts = [p - s * z - t * z, p + s * z - t * z, p + s * z + t * z, p - s * z + t * z]
        quad(pts, [(u0 + e, v0 + e), (u0 + .5 - e, v0 + e), (u0 + .5 - e, v0 + .5 - e), (u0 + e, v0 + .5 - e)], [((x_ - cc).normalized() * .7 + out * .5).normalized() for x_ in pts], 1, [(ao, tint, 0, 1)] * 4)
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], F); uv = me.uv_layers.new(name="u"); ca = me.color_attributes.new("c", "FLOAT_COLOR", "CORNER")
    for i in range(len(V)): uv.data[i].uv = U[i]; ca.data[i].color = C[i]
    me.materials.append(bpy.data.materials.new("kabuk")); me.materials.append(bpy.data.materials.new("yaprak")); me.polygons.foreach_set("material_index", M); me.polygons.foreach_set("use_smooth", [True] * len(F)); me.normals_split_custom_set([tuple(v) for v in N]); me.color_attributes.active_color = ca
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_yup=True, export_vertex_color="ACTIVE", export_animations=False); print("AĞAÇ", name, len(F) * 2, flush=True)
tree("agac", 2.7, 2.5, 120, 1.75); tree("agac2", 3.1, 2.1, 105, 1.6, squash=1.2); tree("cali", .45, .75, 26, .95, trunk=False, squash=.7)
