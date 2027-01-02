"""Ahşap beşik ve içinde uyuyan kundaklı bebek. Yüz, Microsoft Rocketbox çocuk başından (MIT) bebek oranına getirilir.
python -I tools/make_besik.py models/insan/oglan.glb models/insan/oglan_oglan_head.jpg <geçici klasör> models/mekan/besik.glb"""
import bpy, bmesh, sys, math, numpy as np
from mathutils import Vector as V, Matrix
from PIL import Image, ImageFilter, ImageDraw
GLB, TEX, W, OUT = sys.argv[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = np.random.default_rng(4)
def mat(n, col, rough=.6, img=None, nor=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*[(c / 255) ** 2.2 for c in col], 1); b.inputs["Roughness"].default_value = rough
    if img: t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(img); m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    if nor:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(nor); t.image.colorspace_settings.name = "Non-Color"; k = m.node_tree.nodes.new("ShaderNodeNormalMap"); m.node_tree.links.new(t.outputs[0], k.inputs["Color"]); m.node_tree.links.new(k.outputs[0], b.inputs["Normal"])
    return m
# --- dokular: örgü ve pamuk
def height(h, n, k):
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); d = np.stack([-gx * k, gy * k, np.ones_like(h)], -1); d /= np.linalg.norm(d, axis=-1, keepdims=True); Image.fromarray(((d * .5 + .5) * 255).astype("uint8")).save(f"{W}/{n}"); return f"{W}/{n}"
Y, X = np.mgrid[0:512, 0:512] / 512
u = (X * 24) % 1; v = (Y * 32 + np.abs(u - .5) * 1.1) % 1; knit = np.clip(1 - np.abs(u - .5) * 1.7, 0, 1) ** .5 * np.clip(np.sin(v * np.pi), 0, 1) ** .5
def cloth(n, a, b, h): c = np.array(b) + (np.array(a) - np.array(b)) * h[..., None]; Image.fromarray(np.clip(c + rng.normal(0, 3, c.shape[:2])[..., None], 0, 255).astype("uint8")).save(f"{W}/{n}", quality=90); return f"{W}/{n}"
waf = (np.abs(np.sin(X * np.pi * 28)) * np.abs(np.sin(Y * np.pi * 28))) ** .6
M = {"boya": mat("boya", (241, 238, 230), .42), "mese": mat("mese", (186, 142, 96), .5), "carsaf": mat("carsaf", (238, 240, 240), .9), "bere": mat("bere", (255, 255, 255), .95, cloth("bere.jpg", (246, 232, 190), (206, 182, 126), knit), height(knit, "bere_n.png", 2.2)), "kundak": mat("kundak", (255, 255, 255), .95, cloth("kundak.jpg", (238, 244, 246), (214, 227, 232), waf), height(waf, "kundak_n.png", .8))}
def add(name, bm, m, smooth=40):
    me = bpy.data.meshes.new(name); bm.normal_update(); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(M[m] if isinstance(m, str) else m)
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(smooth)); return o
def box(bm, c, s, b=.006):
    q = bmesh.new(); bmesh.ops.create_cube(q, size=1); bmesh.ops.scale(q, vec=s, verts=q.verts); bmesh.ops.bevel(q, geom=q.edges[:], offset=b, segments=2, affect="EDGES", profile=.5); bmesh.ops.translate(q, vec=c, verts=q.verts); me = bpy.data.meshes.new("t"); q.to_mesh(me); q.free(); bm.from_mesh(me)
def lathe(bm, x, y, prof, n=18):
    rows = [[bm.verts.new((x + r * math.cos(i * math.tau / n), y + r * math.sin(i * math.tau / n), z)) for i in range(n)] for r, z in prof]
    for a, b in zip(rows, rows[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rows[-1]); bm.faces.new(rows[0][::-1])
# --- beşik: 124 x 66 cm, yatak 50 cm yüksekte
L, D = .60, .31; bm = bmesh.new()
for sx in (-1, 1):
    for sy in (-1, 1): box(bm, (sx * L, sy * D, .50), (.045, .045, .84), .008)
    top = .96; box(bm, (sx * L, 0, top), (.05, .66, .05), .012); box(bm, (sx * L, 0, .40), (.03, .58, .07))
    for i in range(7): box(bm, (sx * L, -.24 + i * .08, .68), (.012, .032, .52), .004)
for sy in (-1, 1):
    box(bm, (0, sy * D, .89), (1.16, .036, .05), .012); box(bm, (0, sy * D, .40), (1.16, .03, .07))
    for i in range(14): lathe(bm, -.52 + i * .08, sy * D, [(.009, .43), (.009, .87)], 10)
box(bm, (0, 0, .395), (1.16, .58, .02)); add("besik", bm, "boya")
bm = bmesh.new()
for sx in (-1, 1):
    for sy in (-1, 1):
        lathe(bm, sx * L, sy * D, [(.016, 0), (.019, .01), (.024, .085)]); lathe(bm, sx * L, sy * D, [(.014, .915 if 0 else .98), (.012, .995), (.022, 1.008), (.027, 1.026), (.022, 1.044), (.008, 1.053)])
add("besik_mese", bm, "mese", 60)
bm = bmesh.new(); box(bm, (0, 0, .455), (1.14, .57, .10), .03); add("besik_yatak", bm, "carsaf", 80)
bm = bmesh.new() # yastık
G = 20; P = {}
for s in (1, -1):
    for i in range(G + 1):
        for j in range(G + 1):
            a, b = i / G * 2 - 1, j / G * 2 - 1; e = max(0, (1 - a ** 4) * (1 - b ** 4)) ** .5; d = math.exp(-((a * .17 - .01) ** 2 + (b * .22) ** 2) / .006) * .022
            k = (i, j, 0 if e == 0 else s); P.setdefault(k, None)
            if P[k] is None: P[k] = bm.verts.new((-.385 + a * .15 * (1 - .05 * b * b), b * .21 * (1 - .05 * a * a), .527 + s * e * .024 - (d if s > 0 else 0)))
for s in (1, -1):
    g = lambda i, j: P.get((i, j, s)) or P.get((i, j, 0))
    for i in range(G):
        for j in range(G): f = [g(i, j), g(i + 1, j), g(i + 1, j + 1), g(i, j + 1)]; bm.faces.new(f if s > 0 else f[::-1])
add("besik_yastik", bm, "carsaf", 80)
# --- bebeğin başı
im = Image.open(TEX).convert("RGB"); a = np.asarray(im).astype(float); skin = a[int(1024 * .33), int(1024 * .40)]
soft = np.asarray(im.filter(ImageFilter.GaussianBlur(14))).astype(float)
def paint(cx, cy, rx, ry, col, k=1.0):
    m = np.clip(1.5 - 1.5 * np.sqrt(((np.arange(1024)[None] - cx * 1024) / (rx * 1024)) ** 2 + ((np.arange(1024)[:, None] - cy * 1024) / (ry * 1024)) ** 2), 0, 1)[..., None] * k; a[:] = a * (1 - m) + np.array(col) * m
lum = np.asarray(Image.fromarray(a.astype("uint8")).convert("L").filter(ImageFilter.GaussianBlur(5))).astype(float); hm = np.clip((128 - lum) / 30, 0, 1); hm[int(.232 * 1024):int(.46 * 1024), int(.345 * 1024):int(.655 * 1024)] = 0; hm[int(.60 * 1024):] = 0
hm = np.asarray(Image.fromarray((hm * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(5))).astype(float)[..., None] / 255; a = a * (1 - hm) + skin * hm # saç yok
up = a[int(1024 * .235), int(1024 * .5)]
for cx in (.43, .571):
    paint(cx, .262, .075, .034, skin * .5 + up * .5) # kaş ve göz çukuru tenle dolar
    for i in range(70): # kirpik: aşağı kıvrık ince çizgi
        t = i / 69 * 2 - 1; paint(cx + t * .027, .2865 + .0065 * (1 - t * t), .0036, .0022, (104, 62, 48), .8)
    paint(cx, .305, .05, .012, skin * .96, .5)
paint(.263, .932, .12, .12, (skin * .5 + up * .5) * .97) # göz yuvarlağı: kapalı kapak
for cx in (.40, .60): paint(cx, .365, .05, .035, (226, 128, 112), .32) # al yanak
paint(.5, .406, .04, .014, (206, 104, 98), .35)
a = a * .8 + 255 * .2 * np.array([1, .9, .86]); Image.fromarray(np.clip(a, 0, 255).astype("uint8")).resize((512, 512), Image.LANCZOS).save(W + "/bebek.jpg", quality=92)
bpy.ops.import_scene.gltf(filepath=GLB); kid = next(o for o in bpy.data.objects if o.name.startswith("Govde")); hi = [m.name for m in kid.data.materials].index("bas")
bm = bmesh.new(); bm.from_mesh(kid.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != hi], context="FACES")
for o in list(bpy.data.objects):
    if o.parent or o.type == "ARMATURE" or o.name.startswith("Ico"): bpy.data.objects.remove(o)
uv = bm.loops.layers.uv.active
def where(f): return sum((l[uv].uv for l in f.loops), V((0, 0)).xy * 0) / len(f.loops)
inside = [f for f in bm.faces if where(f).x < .22 and where(f).y < .42]; bmesh.ops.delete(bm, geom=inside, context="FACES") # ağız içi
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < 1.185], context="FACES")
def shape(p):
    x, y, z = p; e = 1.318 # göz hizası
    if z < e: z = e + (z - e) * .80
    else: z = e + (z - e) * 1.05
    ch = math.exp(-((z - 1.292) / .022) ** 2) * min(1, max(0, (-y + .02) / .05)); x *= 1.06 + .13 * ch; y = y - .007 * ch * min(1, abs(x) / .03)
    n = math.exp(-((x / .016) ** 2 + ((z - 1.305) / .02) ** 2)) * max(0, (-y - .085) / .03); y += .011 * n; y = -.01 + (y + .01) * .97
    return V((x, y, z))
for v in bm.verts: v.co = shape(v.co)
bm.normal_update(); C = V((0, -.01, 1.318)); R = Matrix(((0, 0, -1), (1, 0, 0), (0, -1, 0))); K = .82; PUT = V((-.375, 0, .603)); T = Matrix.Rotation(.34, 3, "X") @ Matrix.Rotation(.10, 3, "Y")
place = lambda p: PUT + T @ (R @ (p - C)) * K
cap = bmesh.new(); cu = cap.loops.layers.uv.new("UVMap"); seen = {} # bere: saçın olduğu her yer
def is_hair(p): return p.z > 1.350 + max(0, -p.y - .02) * .12 or (p.y > .028 and p.z > 1.285)
for f in bm.faces:
    if where(f).x < .36 and where(f).y < .22: continue # göz yuvarlağı
    if all(is_hair(v.co) for v in f.verts):
        vs = []
        for v in f.verts:
            if v not in seen: seen[v] = cap.verts.new(v.co)
            vs.append(seen[v])
        try: g = cap.faces.new(vs)
        except ValueError: continue
        for l in g.loops: q = l.vert.co - C; l[cu].uv = (math.atan2(q.x, -q.y) / math.tau * 3, q.z * 9)
bmesh.ops.remove_doubles(cap, verts=cap.verts, dist=.0012)
bmesh.ops.recalc_face_normals(cap, faces=cap.faces); cap.normal_update()
for v in cap.verts: v.co += v.normal * .008
for _ in range(6): bmesh.ops.smooth_vert(cap, verts=[v for v in cap.verts if v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
for _ in range(3): bmesh.ops.smooth_vert(cap, verts=[v for v in cap.verts if not v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
for f in cap.faces:
    us = [l[cu].uv.x for l in f.loops]
    if max(us) - min(us) > 1.5:
        for l in f.loops: l[cu].uv.x += 3 * (l[cu].uv.x < 0)
e = bmesh.ops.extrude_edge_only(cap, edges=[e for e in cap.edges if e.is_boundary]) # berenin kalın kenarı
for v in (x for x in e["geom"] if isinstance(x, bmesh.types.BMVert)): q = (v.co - C); q.z *= .3; v.co -= q.normalized() * .010
for v in cap.verts: v.co = place(v.co)
for v in bm.verts: v.co = place(v.co)
pom = bmesh.new(); bmesh.ops.create_icosphere(pom, subdivisions=4, radius=.019); tip = place(V((0, .03, 1.455)))
for v in pom.verts: v.co = v.co * (1 + .10 * math.sin(v.co.x * 900) * math.sin(v.co.y * 900 + 1) * math.sin(v.co.z * 900 + 2)) + tip
me = bpy.data.meshes.new("t"); pom.to_mesh(me); cap.from_mesh(me)
add("bebek_bas", bm, mat("bebek", (255, 255, 255), .55, W + "/bebek.jpg"), 180); add("bebek_bere", cap, "bere", 180)
# --- kundak: çapraz sarılmış battaniye
bm = bmesh.new(); ul = bm.loops.layers.uv.new("UVMap"); N, Q = 70, 72; rows = []
for i in range(N + 1):
    t = i / N; x = -.335 + t * .52; r = np.interp(t, [0, .06, .2, .42, .7, .9, .97, 1], [.050, .066, .088, .090, .074, .058, .040, .004]); row = []
    for j in range(Q):
        h = j / Q * math.tau; c, s = math.cos(h), math.sin(h); flat = .80 if s < 0 else .96
        w1 = math.sin(h * 1 - t * 7.5); fold = .0045 * max(0, math.sin((h - t * 6.2) * 3)) ** 3 + .003 * math.sin(h * 5 + t * 21 + 2 * math.sin(t * 9)) * (1 - .5 * t) + .006 * (1 / (1 + math.exp(-w1 * 26)))
        k = r + fold * min(1, (1 - t) * 8); z = .512 + .072 + s * k * flat; row.append(bm.verts.new((x + .014 * math.cos(h - 1.57) * (1 - t) ** 3, c * k * 1.12, max(z, .5065))))
    rows.append(row)
for i in range(N):
    for j in range(Q):
        f = bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][(j + 1) % Q], rows[i][(j + 1) % Q]))
        for l, (p, q) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))): l[ul].uv = (p / N * 6, q / Q * 6)
lip = []
for j in range(Q): p = rows[0][j].co; lip.append(bm.verts.new((p.x + .012, p.y * .66, .584 + (p.z - .584) * .66)))
for j in range(Q):
    f = bm.faces.new((lip[j], rows[0][j], rows[0][(j + 1) % Q], lip[(j + 1) % Q]))
    for l in f.loops: l[ul].uv = (l.vert.co.x * 12, l.vert.co.y * 12)
bm.faces.new(lip)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); add("bebek_kundak", bm, "kundak", 180)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="JPEG", export_apply=True)
print("TAMAM", {o.name: len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"})
# deneme görüntüsü
if "/scratchpad/" in W:
    import os
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.render.resolution_x = 900; sc.render.resolution_y = 640; sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.75, .8, .85, 1)
    s = bpy.data.objects.new("s", bpy.data.lights.new("s", "AREA")); s.data.energy = 30; s.data.size = 1.5; s.location = (-1.2, -1.3, 2.3); s.rotation_euler = (V((0, 0, .5)) - s.location).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(s)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); sc.camera = cam
    for n, at, to, ln in (("a", (-1.0, -1.5, 1.6), (0, 0, .6), 38), ("b", (-.16, -.22, 1.2), (-.27, 0, .58), 42)):
        cam.location = at; cam.rotation_euler = (V(to) - V(at)).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = ln; sc.render.filepath = f"{W}/_{n}.png"; bpy.ops.render.render(write_still=True)
