"""Vitrin rafları: 4x2 göz, her biri 512x512, gerçek raflar Cycles ile çizilir. python -I tools/make_shelves.py <hedef raf.jpg> [örnek]"""
import bpy, sys, math, random, os, tempfile
from mathutils import Vector
OUT = sys.argv[1]; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 40; R = random.Random(12); TMP = tempfile.mkdtemp()
KINDS = ["market", "ekmek", "ilac", "alet", "kitap", "manav", "giysi", "cam"]; ROWS = {"giysi": 1, "manav": 3, "cam": 4, "kitap": 5}
hexc = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def scene(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mats = {}
    def mat(c, rough=.5, metal=0., glass=0., bump=0., spots=None):
        k = (c, rough, metal, glass, bump, spots)
        if k in mats: return mats[k]
        m = bpy.data.materials.new("m"); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
        if glass: b.inputs["Transmission Weight"].default_value = glass
        if bump or spots:
            z = n.new("ShaderNodeTexNoise"); z.inputs["Scale"].default_value = 9; z.inputs["Detail"].default_value = 6; w = n.new("ShaderNodeTexCoord"); l.new(w.outputs["Object"], z.inputs[0])
            if bump: p = n.new("ShaderNodeBump"); p.inputs["Strength"].default_value = bump; p.inputs["Distance"].default_value = .02; l.new(z.outputs[0], p.inputs["Height"]); l.new(p.outputs[0], b.inputs["Normal"])
            if spots: r = n.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].color = (*c, 1); r.color_ramp.elements[1].color = (*spots, 1); r.color_ramp.elements[0].position = .4; r.color_ramp.elements[1].position = .65; l.new(z.outputs[0], r.inputs[0]); l.new(r.outputs[0], b.inputs["Base Color"])
        mats[k] = m; return m
    def add(me, loc, rot=(0, 0, 0), sc_=(1, 1, 1)): o = bpy.data.objects.new("o", me); o.location = loc; o.rotation_euler = rot; o.scale = sc_; sc.collection.objects.link(o); return o
    cache = {}
    def box(x0, x1, y0, y1, z0, z1, m, bev=.004, rz=0):
        w, d, h = x1 - x0, y1 - y0, z1 - z0; me = bpy.data.meshes.new("b"); v = [(sx * w / 2, sy * d / 2, sz * h / 2) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        me.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]); me.materials.append(m); o = add(me, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (0, 0, rz))
        if bev: q = o.modifiers.new("b", "BEVEL"); q.width = min(bev, w / 4, h / 4); q.segments = 2
        return o
    def lathe(prof, x, y, z, m, n=20):   # prof: [(yarıçap, yükseklik)]
        v = [(r * math.cos(a * math.tau / n), r * math.sin(a * math.tau / n), h) for r, h in prof for a in range(n)]; f = [(i * n + a, i * n + (a + 1) % n, (i + 1) * n + (a + 1) % n, (i + 1) * n + a) for i in range(len(prof) - 1) for a in range(n)]
        me = bpy.data.meshes.new("l"); me.from_pydata(v, [], f + [tuple(range(n))[::-1], tuple(range((len(prof) - 1) * n, len(prof) * n))]); me.materials.append(m)
        for p in me.polygons: p.use_smooth = len(p.vertices) == 4
        return add(me, (x, y, z))
    def ball(x, y, z, r, m, s=(1, 1, 1), rot=(0, 0, 0)):
        if "b" not in cache:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1); o = bpy.context.object; cache["b"] = o.data; [setattr(p, "use_smooth", True) for p in o.data.polygons]; bpy.data.objects.remove(o)
        me = cache["b"].copy(); me.materials.clear(); me.materials.append(m); return add(me, (x, y, z), rot, tuple(r * q for q in s))
    wood = mat(hexc("8a6a48"), .55, bump=.15, spots=hexc("6e5238")) if kind not in ("ilac", "alet", "cam") else mat(hexc("c9ccd0"), .4)
    back = mat(hexc({"ilac": "dfe7ea", "giysi": "cdbfae", "cam": "4a5560", "alet": "59626b"}.get(kind, "7d6a55")), .8)
    D = .34; box(-.03, 1.03, D, D + .02, -.02, 1.02, back, 0); box(-.02, .012, 0, D, 0, 1, wood); box(.988, 1.02, 0, D, 0, 1, wood); box(-.02, 1.02, 0, D, .978, 1.0, wood)
    rows = ROWS.get(kind, 6); h = .978 / rows if kind != "manav" else .4   # manavda sandık kadar yüksek iki buçuk sıra: sokaktaki kasalar da bu resmi kullanır
    for r in range(rows):
        z = r * h if kind != "manav" else .6 - r * h; box(.0, 1., 0, D, z, z + .014, wood); z += .014; top = h - .03; x = .025
        if kind != "giysi":
            L = bpy.data.lights.new("s", "AREA"); L.shape = "RECTANGLE"; L.size = .95; L.size_y = .03; L.energy = 1.5 * h * 5; L.color = (1, .87, .7) if kind not in ("ilac", "alet") else (.95, .98, 1); add(L, (.5, .03, min(z + top + .012, .962)), (math.radians(18), 0, 0))
        if kind in ("market", "alet", "ilac"):
            P = {"market": ["c62a24", "e9b92a", "1f62ad", "3d8b3f", "f1efe6", "dd6b1f", "7a2c86"], "alet": ["c9332a", "e0a31c", "24508f", "2f3236", "8b9096"], "ilac": ["f4f6f7", "f4f6f7", "e6eef2", "cfe6dc", "f8f3e4"]}[kind]
            while x < .955:
                t = R.random(); c = hexc(R.choice(P)); lab = hexc(R.choice(["f6f2e6", "1c2a3a", "f2c22e", "b72a22"] if kind != "ilac" else ["2c8f5a", "2a6fb0", "c23b34", "e08a1e"]))
                if t < .5 or kind == "ilac":
                    w = R.uniform(.045, .10) if kind != "ilac" else R.uniform(.035, .08); hh = top * R.uniform(.55, .93)
                    for i in range(R.randint(1, 4)):
                        if x + w > .975: break
                        j = R.uniform(-.004, .004); box(x, x + w - .004, .03 + j, .2, z, z + hh, mat(c, .35)); box(x + .004, x + w - .008, .0285 + j, .05, z + hh * .42, z + hh * .72, mat(lab, .35), 0)
                        if R.random() < .5: box(x + .008, x + w * .6, .028 + j, .05, z + hh * .78, z + hh * .84, mat(lab, .35), 0)
                        x += w
                elif t < .78:
                    q = R.uniform(.024, .034); hh = min(top * .8, q * R.uniform(2.4, 3.4)); metal = mat((.62, .63, .65), .25, 1.)
                    for i in range(R.randint(2, 5)):
                        if x + 2 * q > .975: break
                        lathe([(q * .94, 0), (q, .004), (q, hh - .004), (q * .94, hh)], x + q, .06 + R.uniform(0, .01), z, metal); lathe([(q * 1.01, hh * .1), (q * 1.01, hh * .9)], x + q, .06, z, mat(c, .3)); lathe([(q * 1.02, hh * .38), (q * 1.02, hh * .66)], x + q, .06, z, mat(lab, .3)); x += 2 * q + .003
                else:
                    q = R.uniform(.02, .028); hh = top * .93
                    for i in range(R.randint(2, 4)):
                        if x + 2 * q > .975: break
                        lathe([(q, 0), (q, hh * .58), (q * .35, hh * .8), (q * .35, hh * .93)], x + q, .06, z, mat(c, .12)); lathe([(q * 1.02, hh * .15), (q * 1.02, hh * .45)], x + q, .06, z, mat(lab, .4)); lathe([(q * .42, hh * .92), (q * .42, hh)], x + q, .06, z, mat(hexc("f0ece0"), .4)); x += 2 * q + .004
                x += R.uniform(.002, .012)
        elif kind == "ekmek":
            while x < .93:
                c = hexc(R.choice(["c98a46", "b9742f", "d9a45c", "a8622a"])); m = mat(c, .75, bump=.5, spots=hexc("8f5522")); t = R.random()
                if t < .4:
                    w = R.uniform(.07, .10)
                    for i in range(2):
                        if x + w > .97: break
                        ball(x + w / 2, .12, z + top * .36, 1, m, (w * .5, .11, top * .36)); ball(x + w / 2 + .01, .13, z + top * .72, 1, m, (w * .48, .10, top * .26)); x += w + .004
                elif t < .75:
                    w = R.uniform(.05, .06)
                    for i in range(3):
                        if x + w > .97: break
                        for k in range(3): ball(x + w / 2 + R.uniform(-.004, .004), .07 + k * .01, z + top * (.17 + .27 * k), 1, m, (w * .52, .055, top * .17))
                        x += w
                else:
                    w = .16
                    if x + w > .97: x += .02; continue
                    box(x, x + w, .02, .2, z, z + top * .25, mat(hexc("9a7446"), .8, bump=.6))
                    for i in range(8): ball(x + .02 + i % 4 * .04, .06 + i // 4 * .05, z + top * .42 + i // 4 * .02, 1, m, (.024, .03, .022))
                    x += w
                x += .008
        elif kind == "kitap":
            while x < .96:
                c = hexc(R.choice(["8c2f2c", "2f4f7f", "3f6b4c", "d9cdb0", "c08a2a", "25282c", "6b3a5c", "b9b3a4"])); hh = top * R.uniform(.62, .93); m = mat(c, .55)
                for i in range(R.randint(1, 6)):
                    w = R.uniform(.014, .034)
                    if x + w > .975: break
                    lean = R.uniform(-.01, .01); box(x, x + w - .0015, .03 + lean, .2, z, z + hh, m, .003); g = mat(hexc(R.choice(["d8b45a", "efe8d6", "1a1c20"])), .4)
                    box(x + .002, x + w - .0035, .0285 + lean, .04, z + hh * .72, z + hh * .8, g, 0); box(x + .002, x + w - .0035, .0285 + lean, .04, z + hh * .14, z + hh * .18, g, 0); x += w
                x += R.uniform(0, .02)
        elif kind == "manav":
            for i in range(4):
                x0 = .02 + i * .242; crate = mat(hexc("a8834f"), .8, bump=.4); box(x0, x0 + .232, .0, .016, z, z + top * .2, crate); box(x0, x0 + .01, 0, .3, z, z + top * .2, crate); box(x0 + .222, x0 + .232, 0, .3, z, z + top * .2, crate)
                k = [("b5231a", 1, .021, "8e1812"), ("e07a16", 1, .024, "d06a10"), ("e8c21f", 1.25, .02, "d8a818"), ("3f7a2a", 2.2, .014, "2c5c1e"), ("3c1a3c", 1.9, .018, "2a102c"), ("6fa02f", 1, .022, "5a8a24"), ("d9571c", 1, .024, "c98a20")][(i * 2 + r * 3) % 7]; m = mat(hexc(k[0]), .28, spots=hexc(k[3]))
                for a in range(110):
                    lx = x0 + R.uniform(.02, .212); ly = R.uniform(.03, .26); ball(lx, ly, z + top * .16 + ly * .92 + R.uniform(0, .02), k[2] * R.uniform(1.25, 1.5), m, (k[1], 1, 1), (0, R.uniform(-.3, .3), R.uniform(-.6, .6)))
        elif kind == "giysi":
            box(.02, .98, .12, .135, .9, .915, mat((.7, .7, .72), .2, 1.)); L = bpy.data.lights.new("s", "AREA"); L.size = .9; L.energy = 9; L.color = (1, .88, .74); add(L, (.5, -.25, .95), (math.radians(35), 0, 0))
            for i in range(17):
                cx = .06 + i * .055; c = hexc(R.choice(["2f3d57", "7c2f38", "d6cbb4", "56684f", "26282c", "b78a4a", "8794a3", "c9707a"])); ln = R.uniform(.42, .68); n, k = 14, 16; v = []; ph = R.uniform(0, 6)
                for a in range(k + 1):
                    f = a / k; wd = .05 + .055 * min(1, f * 5) + .02 * f
                    for b in range(n + 1): u = b / n * 2 - 1; v.append((cx + .012 * math.sin(u * 9 + ph) * (.3 + f), .13 + u * wd, .885 - f * ln - .05 * abs(u) * (1 - f)))
                me = bpy.data.meshes.new("g"); me.from_pydata(v, [], [(a * (n + 1) + b, a * (n + 1) + b + 1, (a + 1) * (n + 1) + b + 1, (a + 1) * (n + 1) + b) for a in range(k) for b in range(n)]); me.materials.append(mat(c, .9, bump=.3)); [setattr(p, "use_smooth", True) for p in me.polygons]
                o = add(me, (0, 0, 0)); o.location.x = cx; o.rotation_euler = (0, 0, 0); q = R.uniform(.5, .9)
                for vv in me.vertices: dx, dy = vv.co.x - cx, vv.co.y - .13; vv.co.x = dx * math.cos(q) + dy * math.sin(q); vv.co.y = .13 + dy * math.cos(q) - dx * math.sin(q)
                s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .006
            for i in range(5): box(.08 + i * .18, .2 + i * .18, .03, .2, .014, .06 + R.uniform(0, .05), mat(hexc(R.choice(["c9b08a", "3b4a66", "8c3b3b", "e4ddd0"])), .8, bump=.3), .01)
        else:
            while x < .9:
                t = R.random(); c = hexc(R.choice(["e8e2d4", "2c5f74", "b5532f", "d3a23c", "20262c", "7f9a8a"]))
                if t < .35: q = R.uniform(.035, .055); hh = top * R.uniform(.6, .9); lathe([(q * .55, 0), (q, hh * .35), (q * .9, hh * .55), (q * .4, hh * .85), (q * .52, hh)], x + q, .1, z, mat(c, .12), 28); x += 2 * q + .02
                elif t < .7: w = R.uniform(.09, .15); hh = top * .85; box(x, x + w, .10, .115, z, z + hh, mat(hexc("2a2320"), .4)); box(x + .01, x + w - .01, .097, .11, z + .01, z + hh - .01, mat(c, .5, spots=hexc("5b7f8f")), 0); x += w + .02
                else: w = R.uniform(.07, .12); box(x, x + w, .04, .18, z, z + top * .45, mat(c, .3)); box(x + .01, x + w - .015, .06, .17, z + top * .45, z + top * .7, mat(hexc("d8d2c4"), .4)); x += w + .02
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; next(q for q in w.node_tree.nodes if q.type == "BACKGROUND").inputs[0].default_value = (.5, .55, .62, 1); next(q for q in w.node_tree.nodes if q.type == "BACKGROUND").inputs[1].default_value = .35
    cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = 1.0; sc.camera = add(cd, (.5, -2, .5), (math.pi / 2, 0, 0))
    sc.render.engine = "CYCLES"; sc.cycles.samples = SPP; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.render.resolution_x = sc.render.resolution_y = 512; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .75
    sc.render.filepath = f"{TMP}/{kind}.png"; bpy.ops.render.render(write_still=True)
ONLY = sys.argv[3:]   # yalnız bu gözler yenilenir
for k in ONLY or KINDS: scene(k)
from PIL import Image
o = Image.open(OUT).convert("RGB") if ONLY else Image.new("RGB", (2048, 1024))
for i, k in enumerate(KINDS):
    if ONLY and k not in ONLY: continue
    o.paste(Image.open(f"{TMP}/{k}.png").convert("RGB"), (i % 4 * 512, i // 4 * 512))
o.save(OUT, quality=90)
