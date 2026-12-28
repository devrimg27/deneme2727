"""Dükkân içleri: 6x4 göz (tabela sırasıyla 24 dükkân), her biri sokaktan bakılınca görünen gerçek oda, Cycles ile çizilir.
python -I tools/make_dukkan.py <Poly Haven modelleri klasörü> <raf.jpg> <çıktı klasörü> <sıra,sıra…> [örnek] [boy]
Modeller Poly Haven (CC0): tools/README yerine liste PLACE çağrılarındadır. Sonra: make_dukkan.py birlestir <çıktı klasörü> <dukkan.jpg> <raf.jpg>"""
import sys, os, math, random
if sys.argv[1] == "birlestir":
    from PIL import Image
    o = Image.new("RGB", (6 * 512, 4 * 512 + 384)); f = Image.open(sys.argv[4]).convert("RGB"); c = f.width // 4   # altta eski sekiz raf: sokaktaki kasalar ve öteki yapılar onları kullanır
    for i in range(8): o.paste(f.crop((i % 4 * c, i // 4 * c, i % 4 * c + c, i // 4 * c + c)).resize((384, 384), Image.LANCZOS), (i * 384, 2048))
    for i in range(24): o.paste(Image.open(f"{sys.argv[2]}/{i}.png").convert("RGB").resize((512, 512), Image.LANCZOS), (i % 6 * 512, i // 6 * 512))
    o.save(sys.argv[3], quality=90); sys.exit()
import bpy
LIB, RAF, OUT = sys.argv[1:4]; TODO = [int(q) for q in sys.argv[4].split(",")]; SPP = int(sys.argv[5]) if len(sys.argv) > 5 else 64; RES = int(sys.argv[6]) if len(sys.argv) > 6 else 640
W, H, NEAR, FAR = 4.2, 2.72, 1.7, 5.4     # vitrin eni, boyu; resim düzlemi camın 1,7 m içindedir, oda onun arkasında sürer
hexc = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))

def room(i):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; R = random.Random(i * 7 + 3); mats = {}
    def mat(c, rough=.6, metal=0., glass=0., emit=0., bump=0.):
        k = (c, rough, metal, glass, emit, bump)
        if k in mats: return mats[k]
        m = bpy.data.materials.new("m"); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*(hexc(c) if isinstance(c, str) else c), 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal; b.inputs["Transmission Weight"].default_value = glass
        if emit: b.inputs["Emission Color"].default_value = (*hexc(c), 1); b.inputs["Emission Strength"].default_value = emit
        if bump or rough > .7:   # düz boya leke leke, cam gibi durmasın
            z = n.new("ShaderNodeTexNoise"); z.inputs["Scale"].default_value = 3; z.inputs["Detail"].default_value = 8; w = n.new("ShaderNodeTexCoord"); l.new(w.outputs["Object"], z.inputs[0])
            x = n.new("ShaderNodeMixRGB"); x.blend_type = "MULTIPLY"; x.inputs[0].default_value = .35; x.inputs[1].default_value = b.inputs["Base Color"].default_value; l.new(z.outputs[0], x.inputs[2]); l.new(x.outputs[0], b.inputs["Base Color"])
            p = n.new("ShaderNodeBump"); p.inputs["Strength"].default_value = bump or .1; p.inputs["Distance"].default_value = .02; l.new(z.outputs[0], p.inputs["Height"]); l.new(p.outputs[0], b.inputs["Normal"])
        mats[k] = m; return m
    def tiles(c1, c2, s, rough=.25, gap="8a8a86"):
        m = bpy.data.materials.new("t"); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = rough
        t = n.new("ShaderNodeTexBrick"); t.offset = 0; t.inputs["Color1"].default_value = (*hexc(c1), 1); t.inputs["Color2"].default_value = (*hexc(c2), 1); t.inputs["Mortar"].default_value = (*hexc(gap), 1); t.inputs["Scale"].default_value = 1; t.inputs["Brick Width"].default_value = s; t.inputs["Row Height"].default_value = s; t.inputs["Mortar Size"].default_value = s * .015
        w = n.new("ShaderNodeUVMap"); l.new(w.outputs[0], t.inputs[0]); l.new(t.outputs[0], b.inputs["Base Color"]); return m
    raf = bpy.data.images.load(RAF)
    def rafmat(k):
        if ("raf", k) in mats: return mats["raf", k]
        m = bpy.data.materials.new("r"); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = next(q for q in n if q.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .6
        t = n.new("ShaderNodeTexImage"); t.image = raf; l.new(t.outputs[0], b.inputs["Base Color"]); l.new(t.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .25; mats["raf", k] = m; return m
    def quad(p, m, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
        me = bpy.data.meshes.new("q"); me.from_pydata(p, [], [(0, 1, 2, 3)]); u = me.uv_layers.new()
        for j in range(4): u.data[j].uv = uv[j]
        me.materials.append(m); o = bpy.data.objects.new("q", me); sc.collection.objects.link(o); return o
    def box(x, y, z, sx, sy, sz, m, rz=0, bev=.006):
        """x, y: orta; z: taban"""
        v = [(a * sx / 2, b * sy / 2, c * sz) for a in (-1, 1) for b in (-1, 1) for c in (0, 1)]; me = bpy.data.meshes.new("b"); me.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        me.materials.append(m); o = bpy.data.objects.new("b", me); o.location = (x, y, z); o.rotation_euler = (0, 0, rz); sc.collection.objects.link(o)
        if bev: q = o.modifiers.new("b", "BEVEL"); q.width = min(bev, sx / 4, sy / 4, sz / 4); q.segments = 2
        return o
    def lathe(prof, x, y, z, m, n=28, rot=(0, 0, 0)):
        v = [(r * math.cos(a * math.tau / n), r * math.sin(a * math.tau / n), h) for r, h in prof for a in range(n)]; f = [(q * n + a, q * n + (a + 1) % n, (q + 1) * n + (a + 1) % n, (q + 1) * n + a) for q in range(len(prof) - 1) for a in range(n)]
        me = bpy.data.meshes.new("l"); me.from_pydata(v, [], f + [tuple(range(n))[::-1], tuple(range((len(prof) - 1) * n, len(prof) * n))]); me.materials.append(m)
        for p in me.polygons: p.use_smooth = len(p.vertices) == 4
        o = bpy.data.objects.new("l", me); o.location = (x, y, z); o.rotation_euler = rot; sc.collection.objects.link(o); return o
    def ball(x, y, z, s, m, rot=(0, 0, 0)):
        o = lathe([(math.sin(t * math.pi / 10) + 1e-4, -math.cos(t * math.pi / 10)) for t in range(11)], x, y, z, m, 18, rot); o.scale = s; return o
    lib = {}
    def put(name, x, y, z=0, rz=0, size=None, axis=2, lay=False):
        """Poly Haven modelini tabanından yere koyar; size: axis yönündeki boyu (m)."""
        if name not in lib:
            old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{LIB}/m/{name}/{name}.gltf"); new = [o for o in bpy.data.objects if o not in old]
            c = bpy.data.collections.new(name)
            if lay:   # dik duran lastik yere yatırılır
                t = bpy.data.objects.new("yatır", None); sc.collection.objects.link(t); t.rotation_euler = (math.pi / 2, 0, 0)
                for o in new:
                    if o.parent is None: o.parent = t
                new.append(t)
            bpy.context.view_layer.update()
            pts = [o.matrix_world @ v.co for o in new if o.type == "MESH" for v in o.data.vertices]; lo = [min(p[a] for p in pts) for a in range(3)]; hi = [max(p[a] for p in pts) for a in range(3)]
            for o in new:
                for q in list(o.users_collection): q.objects.unlink(o)
                c.objects.link(o)
            lib[name] = (c, lo, hi)
        c, lo, hi = lib[name]; k = 1 if size is None else size / (hi[axis] - lo[axis]); e = bpy.data.objects.new(name, None); e.instance_type = "COLLECTION"; e.instance_collection = c; cs, sn = math.cos(rz), math.sin(rz); mx, my = (lo[0] + hi[0]) / 2 * k, (lo[1] + hi[1]) / 2 * k
        e.scale = (k, k, k); e.rotation_euler = (0, 0, rz); e.location = (x - cs * mx + sn * my, y - sn * mx - cs * my, z - lo[2] * k); sc.collection.objects.link(e); return e
    def shelf(x, y, w, h, k, face=0, z=0, wood="6e5238"):
        """Resimli raf: face 0 arka duvar (bize bakar), 1 sol duvar, 2 sağ duvar."""
        u0, v0 = k % 4 / 4 + .004, 1 - (k // 4 + 1) / 2 + .006; n = max(1, round(w / 1.15)); m = mat(wood, .5)
        for a in range(n):
            t0, t1 = -w / 2 + a * w / n, -w / 2 + (a + 1) * w / n
            P = lambda t, zz, d=0: {0: (x + t, y + d, zz), 1: (x - d, y + t, zz), 2: (x + d, y - t, zz)}[face]
            uv = ((u0, v0), (u0 + .242, v0), (u0 + .242, v0 + .488), (u0, v0 + .488))
            quad([P(t0, z), P(t1, z), P(t1, z + h), P(t0, z + h)], rafmat(k), uv)
        for zz in (z - .02, z + h): box(x, y - .02 if face == 0 else y, zz, w + .04 if face == 0 else .1, .1 if face == 0 else w + .04, .05, m)
    lightk = {}
    def lamp(x, y, sx=1.2, sy=.3, e=60, c=(1, .93, .82), show=True):
        L = bpy.data.lights.new("a", "AREA"); L.shape = "RECTANGLE"; L.size = sx; L.size_y = sy; L.energy = e; L.color = c; o = bpy.data.objects.new("a", L); o.location = (x, y, H + .02); sc.collection.objects.link(o)
        if show: box(x, y, H + .03, sx, sy, .03, mat("fff6e4", .5, emit=5.), bev=0)
    def pend(x, y, z=1.95, c="2a2a2a"):
        lathe([(.02, .2), (.05, .18), (.16, .0)], x, y, z, mat(c, .4)); ball(x, y, z + .02, (.05, .05, .05), mat("ffdca0", .5, emit=25.)); box(x, y, z + .2, .01, .01, H - z, mat("222222"))
        L = bpy.data.lights.new("p", "POINT"); L.energy = 22; L.color = (1, .78, .5); L.shadow_soft_size = .06; o = bpy.data.objects.new("p", L); o.location = (x, y, z - .06); sc.collection.objects.link(o)
    def shell(wall, floor, ceil="e8e4da", side=None, dado=None):
        x = W / 2; Y0 = -.5; f = mat(floor, .35) if isinstance(floor, str) else tiles(*floor); w = mat(wall, .8) if isinstance(wall, str) else tiles(*wall); s = mat(side, .8) if isinstance(side, str) else w
        U = lambda a, b: ((0, 0), (a, 0), (a, b), (0, b)); D = FAR - Y0; T = H + .06
        quad([(-x, Y0, 0), (x, Y0, 0), (x, FAR, 0), (-x, FAR, 0)], f, U(W, D)); quad([(-x, FAR, 0), (x, FAR, 0), (x, FAR, T), (-x, FAR, T)], w, U(W, T)); quad([(-x, Y0, 0), (-x, FAR, 0), (-x, FAR, T), (-x, Y0, T)], s, U(D, T)); quad([(x, FAR, 0), (x, Y0, 0), (x, Y0, T), (x, FAR, T)], s, U(D, T)); quad([(-x, FAR, T), (x, FAR, T), (x, Y0, T), (-x, Y0, T)], mat(ceil, .9), U(W, D))
        o = quad([(-9, -1, -1), (9, -1, -1), (9, -1, 6), (-9, -1, 6)], mat("b8aa98", .9, emit=.35)); o.visible_camera = False; o.visible_shadow = False   # ayna boş göğü değil karşı duvarı gösterir
        if dado: box(0, FAR - .01, 0, W, .03, .95, mat(dado, .5)); [box(q * (x - .01), 2.7, 0, .03, 6, .95, mat(dado, .5)) for q in (-1, 1)]
    glass = lambda: mat((.9, .97, .96), .02, glass=1.)
    def counter(x, y, w, top="c9b28a", body="5b4030", d=.55, h=.95, rz=0, vit=False):
        box(x, y, 0, w, d, h * (.45 if vit else 1), mat(body, .5), rz); box(x, y, h, w + .06, d + .06, .04, mat(top, .25), rz)
        if vit:
            box(x, y, h * .45, w, d, h * .55, mat("eef6f5", .05, glass=1.), rz, 0); box(x, y, h * .72, w - .04, d - .08, .012, mat("eef8f8", .05, glass=1.), rz, 0); L = bpy.data.lights.new("v", "AREA"); L.shape = "RECTANGLE"; L.size = w * .9; L.size_y = .05; L.energy = 7; o = bpy.data.objects.new("v", L); o.location = (x, y - d * .3, h - .03); sc.collection.objects.link(o); L = L.copy(); L.energy = 5; o = bpy.data.objects.new("v", L); o.location = (x, y - d * .42, h * .7); o.rotation_euler = (-.5, 0, 0); sc.collection.objects.link(o)
    def frame(x, z, w, h, c1, c2, wall=0):
        """Duvarda resimli çerçeve."""
        P = (lambda a, zz, d: (a, FAR - d, zz)) if wall == 0 else (lambda a, zz, d: ((-1 if wall == 1 else 1) * (W / 2 - d), a, zz)); y = FAR - .03 if wall == 0 else x
        if wall == 0: box(x, FAR - .02, z, w, .04, h, mat("2b2119", .4)); quad([(x - w / 2 + .03, FAR - .045, z + .03), (x + w / 2 - .03, FAR - .045, z + .03), (x + w / 2 - .03, FAR - .045, z + h - .03), (x - w / 2 + .03, FAR - .045, z + h - .03)], mat(c1, .5)); box(x, FAR - .05, z + h * .3, w * .5, .01, h * .3, mat(c2, .5), bev=0)
    def mirror(x, z, w, h): box(x, FAR - .03, z, w + .06, .04, h + .06, mat("d9d4c8", .3)); box(x, FAR - .06, z + .03, w, .02, h, mat((.9, .92, .92), .02, 1.), bev=0)
    def screen(x, y, z, w, rz=0, c="4fa3d8"): box(x, y, z, w, .03, w * .6, mat("15171a", .3), rz); box(x - math.sin(-rz) * -.02, y - .02, z + .02, w - .04, .01, w * .6 - .04, mat(c, .3, emit=1.2), rz, 0)
    X = W / 2; pal = lambda *a: R.choice(a)
    lamp(-.9, 3.2); lamp(.9, 3.2); lamp(0, 1.2, e=35, show=False)
    # --- dükkânlar: tabela sırası (tools/make_town_art.py SIGNS) ---
    if i in (0, 18):      # market, tütün gazete
        shell("e6dfcf", ("d8d2c4", "cfc8b8", .45)); shelf(0, FAR - .35, 4.0, 2.2, 0, 0, .05); shelf(-X + .28, 3.4, 3.2, 2.1, 0 if i == 0 else 4, 1, .05); shelf(X - .28, 3.4, 3.2, 2.1, 3 if i == 0 else 0, 2, .05)
        if i == 0:
            shelf(-.55, 4.0, 1.5, 1.45, 3, 0, .05, "c9ccd0"); put("plastic_crate_02", -.9, 2.35, 0, .1, .55, 0); put("plastic_crate_02", -.25, 2.3, 0, -.1, .55, 0)
            for k in range(14): put("food_apple_01", -1.08 + k % 5 * .09, 2.25 + k // 5 * .09, .26, k, .085)
            for k in range(3): put("bananas", -.4 + k * .16, 2.3, .26, k * .6, .2, 0)
        counter(1.1, 2.7, 1.3, body="7a2f22" if i == 0 else "3c3b39", h=.9); put("CashRegister_01", 1.3, 2.7, .94, math.pi, .4, 0)
        if i == 18:
            for k in range(3):
                box(-.8 + k * .5, 2.6 + k * .15, 0, .42, .3, .75, mat("7c7f84", .3, .6))
                for q in range(3): box(-.8 + k * .5 + (q - 1) * .1, 2.52 + k * .15 + q * .05, .75, .3, .22, .015 + .02 * q, mat(pal("efeae0", "d9d3c4", "e8dcc0"), .8), .05 * q); box(-.8 + k * .5, 2.44 + k * .15, .4, .34, .03, .28, mat(pal("b02a24", "20558c", "e2b72c"), .6, emit=.25), bev=0)
    elif i == 1:          # fırın
        shell("e9d9ba", ("b98f63", "a97f55", .5), dado="6b4326"); shelf(0, FAR - .3, 3.6, 1.45, 1, 0, .95); counter(0, 3.1, 3.0, vit=True, body="6b4326"); put("CashRegister_01", 1.1, 3.1, .99, math.pi, .4, 0)
        for k in range(16): put("croissant", -1.3 + k % 8 * .33, 2.98 + k // 8 * .2, .7, k, .19, 0)
        for k in range(7): ball(-1.2 + k * .33, 3.1, .5, (.15, .1, .07), mat("c08040", .8, bump=.5))
        put("wicker_basket_01", -1.5, 2.3, 0, 0, .45, 0); [ball(-1.62 + k * .08, 2.3, .42, (.03, .03, .3), mat("b9742f", .8, bump=.4), (.2 * k - .3, .1 * k, 0)) for k in range(4)]; pend(-.8, 2.7); pend(.8, 2.7)
    elif i in (2, 22):    # kıraathane, çay bahçesi
        g = i == 22; shell("cfc49e" if not g else "a9b58c", ("9a6b44", "8a5d3a", .4), dado="5a3b22" if not g else "3f5a34")
        for x, y in ((-1.05, 2.5), (.95, 2.9), (-.3, 4.2)):
            put("round_wooden_table_01", x, y, 0, x, .74)
            for a in range(3): t = a * 2.1 + x * 2; put("WoodenChair_01" if not g else "painted_wooden_chair_01", x + .68 * math.cos(t), y + .68 * math.sin(t), 0, t + math.pi / 2, .88)
            for a in range(3): t = a * 2.1 + 1; X1, Y1 = x + .25 * math.cos(t), y + .25 * math.sin(t); lathe([(.05, 0), (.055, .008)], X1, Y1, .745, mat("f2f0ea", .2)); lathe([(.022, .01), (.017, .04), (.026, .085)], X1, Y1, .745, mat("a83a12", .1, glass=.5))
        counter(1.35, 4.8, 1.3, body="4a3020"); put("brass_pot_01", 1.2, 4.8, .99, 0, .36); put("tea_set_01", 1.7, 4.75, .99, 0, .4, 0); put("television_02", -1.5, 5.1, 1.75, .3, .5, 0) if not g else put("potted_plant_01", -1.6, 4.9, 0, 0, 1.3); put("wall_clock", .2, 5.35, 1.8, 0, .35); frame(-.6, 1.35, .6, .75, "b8a680", "3a5a7a"); pend(-1.05, 2.5); pend(.95, 2.9)
    elif i == 3:          # eczane
        shell("eef2f2", ("e8ebea", "dfe4e3", .5), "f4f6f6"); [shelf(x, FAR - .35, 1.9, 2.15, 2, 0, .1, "dfe4e6") for x in (-1.0, 1.0)]; shelf(-X + .28, 3.5, 3.0, 2.0, 2, 1, .1, "dfe4e6"); shelf(X - .28, 3.5, 3.0, 2.0, 2, 2, .1, "dfe4e6"); counter(.1, 3.7, 2.2, "f6f8f8", "e3eaea"); box(.1, 3.41, .3, .32, .01, .1, mat("1f9d55", .4, emit=1.)); box(.1, 3.41, .19, .1, .01, .32, mat("1f9d55", .4, emit=1.)); put("CashRegister_01", .8, 3.7, .99, math.pi, .36, 0); screen(-.5, 3.65, 1.0, .42, math.pi); put("potted_plant_04", 1.5, 2.3, 0, 0, .8)
        for k in range(5): box(-1.5 + k * .16, 2.4, .8, .1, .1, .16 + .03 * (k % 3), mat(pal("f4f6f7", "bfe0d0", "cfe0f0"), .3)); 
        box(-1.2, 2.4, 0, 1.0, .4, .8, mat("e9eef0", .3))
    elif i in (4, 10):    # berber, kuaför
        k = i == 10; shell("e8c9cf" if k else "c8cdd0", ("e9e6e2", "3a3a3d" if not k else "d8cfd0", .42), dado="b56a7c" if k else "2c3b49")
        for a in range(3):
            x = -1.3 + a * 1.3; mirror(x, 1.05, .85, 1.1); box(x, FAR - .25, .82, 1.05, .4, .05, mat("f0ece6" if k else "3b2a1e", .3)); put("BarberShopChair_01", x, 3.9, 0, math.pi + (a - 1) * .3, 1.15)
            for q in range(5): lathe([(.028, 0), (.03, .1), (.012, .13), (.012, .17)], x - .3 + q * .13, FAR - .2, .87, mat(pal("d85a8a", "4aa3c0", "e8b84a", "f2f2f2", "7a4ab0") if k else pal("2a6a4a", "b08030", "e8e8e8", "305080"), .2))
        put("sofa_02", -1.35, 2.35, 0, math.pi / 2 + .1, .75); put("potted_plant_02", 1.7, 2.3, 0, 0, .9); put("wall_clock", 1.95, 4.6, 1.9, 0, .02) if False else None; lamp(0, 4.8, 3, .15, 40, (1, .97, .95))
        for a in range(4): ball(-1.95 + a * 1.3, FAR - .12, 1.75, (.05, .05, .05), mat("fff2d8", .4, emit=14.))
    elif i == 5:          # kasap
        shell(("f4f4f0", "eeeeea", .2, .15), ("c9c4ba", "b9b4aa", .35)); counter(0, 3.3, 3.4, "f0f0ee", "b9bdbf", vit=True); box(0, 4.6, 2.2, 3.6, .04, .04, mat("b8bcc0", .2, 1.))
        for a in range(9): x = -1.6 + a * .4; s = R.uniform(.8, 1.2); ball(x, 4.6, 1.72, (.12 * s, .1, .4 * s), mat(pal("8a2a22", "a03a30", "7a221c"), .35, bump=.5), (0, 0, a)); ball(x + .05, 4.55, 1.55, (.07, .08, .22), mat("e2c8b4", .4, bump=.5)); box(x, 4.6, 2.1, .01, .01, .12, mat("c0c0c0", .2, 1.))
        for a in range(12): ball(-1.5 + a % 6 * .58, 3.2 + a // 6 * .22, .73, (.2, .1, .055), mat(pal("9c2f28", "b04a3c", "c9705c"), .3, bump=.4), (0, 0, a))
        for a in range(6): box(-1.45 + a * .58, 3.25, .44, .46, .4, .03, mat("e8ecec", .2)); [ball(-1.6 + a * .58 + q * .1, 3.25, .5, (.06, .14, .05), mat("a8382c", .3, bump=.4)) for q in range(4)]
        put("CashRegister_01", 1.3, 3.3, .99, math.pi, .4, 0)
    elif i in (6, 21):    # lokanta, döner
        d = i == 21; shell(("f2ede2", "ece6d8", .2, .2) if d else "e8d3ae", ("c7a982", "b99a72", .45), dado=None if d else "7a3f22")
        for x, y in ((-1.1, 2.6), (1.15, 2.6)) + (() if d else ((-1.1, 4.1),)):
            box(x, y, .72, .95, .7, .035, mat("e9dfc9" if d else "8a5a34", .35)); box(x, y, 0, .08, .08, .72, mat("333333", .4, .8)); box(x, y, 0, .5, .4, .03, mat("333333", .4, .8)); [put("dining_chair_02", x + q * .75, y, 0, -q * math.pi / 2, .9) for q in (-1, 1)]
            lathe([(.03, 0), (.035, .1), (.02, .14)], x, y + .15, .755, mat("f4f4f4", .3)); lathe([(.028, 0), (.028, .15), (.012, .2)], x + .1, y + .15, .755, mat("b02018", .2)); box(x - .15, y + .15, .755, .12, .08, .09, mat("d8d8d8", .2, .9)); [lathe([(.08, 0), (.12, .015)], x + q * .25, y - .1, .755, mat("fafafa", .15)) for q in (-1, 1)]
        counter(.5, 4.3, 3.0, "e8e8e6", "8c1f1a" if d else "6b3a20", vit=True)
        if d:
            for x in (-.35, .75):
                lathe([(.03, 0), (.09, .02), (.13, .15), (.17, .4), (.2, .62), (.19, .75), (.1, .82), (.03, .84)], x, 4.75, 1.05, mat("8a4a22", .5, bump=1.)); [lathe([(.10 + .1 * q / 9 + .03, 0), (.10 + .1 * q / 9 + .035, .03), (.10 + .1 * q / 9 + .02, .05)], x, 4.75, 1.12 + q * .07, mat(pal("a8602c", "7a3a18", "c07838"), .4, bump=1.)) for q in range(9)]; box(x, 5.1, 1.0, .5, .1, 1.0, mat("ff7a30", .4, emit=2.2)); box(x, 5.0, .98, .6, .5, .04, mat("c8ccd0", .2, 1.)); box(x, 4.75, .95, .02, .02, 1.05, mat("c8ccd0", .2, 1.))
        else: [lathe([(.16, 0), (.17, .18), (.15, .2)], -.6 + q * .5, 4.3, .99, mat("c8ccd0", .2, 1.)) for q in range(4)]; frame(-1.3, 1.5, .7, .5, "c8b890", "4a6a4a"); frame(.4, 1.5, .5, .6, "a0b8c8", "7a5a3a")
        put("CashRegister_01", 1.7, 4.3, .99, math.pi, .36, 0); pend(-1.1, 2.6); pend(1.15, 2.6); shelf(1.2, FAR - .1, 1.2, .55, 0, 0, 1.9) if not d else None
    elif i in (7, 8):     # nalbur, yedek parça
        shell("b9b4a8", ("8f8b84", "87837c", .6)); shelf(0, FAR - .3, 4.0, 2.2, 3, 0, .05, "59626b"); shelf(-X + .28, 3.4, 3.2, 2.1, 3, 1, .05, "59626b"); counter(.8, 3.3, 1.9, "8a6a48", "4a4f55"); put("CashRegister_01", 1.3, 3.3, .99, math.pi, .38, 0)
        if i == 7: put("wooden_ladder", 1.75, 4.3, 0, .2, 2.2); [put("cement_bag", -1.2 + (q % 2) * .1, 2.5, q * .13, .1 * q, .6, 0) for q in range(3)]; put("metal_tool_chest", 1.6, 2.35, 0, math.pi, .8); put("watering_can_metal_01", -.4, 2.3, 0, 0, .35); [lathe([(.13, 0), (.16, .3)], -.1 + q * .02, 2.5, q * .06, mat(pal("2a62a0", "c23a2a"), .4)) for q in range(4)]
        else:
            for q in range(4): put("old_tyre", -1.0, 2.6, q * .2, q, .66, 0, True)
            put("rusted_wheel_rim_01", .1, 2.4, 0, .4, .5, 0); put("metal_tool_chest", 1.6, 2.35, 0, math.pi, .8)
            for q in range(5): lathe([(.05, 0), (.055, .02), (.055, .2), (.02, .24)], .1 + q * .13, 3.3, .99, mat(pal("d8a020", "222222", "b02a20"), .3))
    elif i == 9:          # kırtasiye
        shell("e6e2d6", ("c9b08a", "bfa47c", .5)); [shelf(x, FAR - .3, 1.95, 2.2, 4, 0, .05) for x in (-1.0, 1.0)]; shelf(-X + .28, 3.5, 3.0, 2.1, 4, 1, .05); shelf(X - .28, 3.5, 3.0, 2.1, 4, 2, .05); box(-.5, 3.0, 0, 1.5, .8, .75, mat("8a6a48", .5)); put("book_encyclopedia_set_01", -.8, 3.0, .75, 0, .4, 0)
        for q in range(9): box(-.5 + q % 3 * .3, 2.8 + q // 3 * .2, .75, .24, .17, .03 + .02 * (q % 4), mat(pal("c0392b", "2a6fb0", "e8b82a", "3a8a55", "f0ece0"), .5), .1 * (q % 3 - 1))
        for q in range(3): lathe([(.05, 0), (.05, .11)], .25 + q * .13, 2.75, .75, mat(pal("d04a7a", "3a8ab0", "e09030"), .4)); [box(.25 + q * .13 + .02 * (z - 2), 2.75, .8, .008, .008, .15, mat(pal("e8c020", "c02a2a", "2a60c0", "2a9a50"), .5), z, 0) for z in range(5)]
        counter(1.1, 3.6, 1.2); put("CashRegister_01", 1.2, 3.6, .99, math.pi, .38, 0); ball(.8, 3.55, 1.16, (.13, .13, .13), mat("3a7ab8", .3)); put("standing_chalkboard_01", 1.6, 2.4, 0, -.3, .95)
    elif i == 11:         # terzi
        shell("d9cbb0", ("8a6242", "7c5638", .35), dado="6a4a30"); shelf(-.9, FAR - .3, 2.1, 2.1, 6, 0, .1); box(1.2, FAR - .25, .5, 1.5, .4, .03, mat("6e5238")); box(1.2, FAR - .25, 1.2, 1.5, .4, .03, mat("6e5238"))
        for q in range(18): lathe([(.055, 0), (.055, .62)], .55 + q % 9 * .155, FAR - .27, .54 + q // 9 * .7, mat(pal("7a2a30", "2a3a5a", "8a7a5a", "3a5a48", "c0a878", "555a60", "a85a3a"), .9))
        box(.2, 3.3, .74, 1.7, .8, .04, mat("9a7048", .4)); [box(.2 + a * .8, 3.3 + b * .35, 0, .06, .06, .74, mat("6a4a30")) for a in (-1, 1) for b in (-1, 1)]; box(.1, 3.3, .78, .4, .18, .06, mat("1c1c1e", .2)); box(.24, 3.3, .84, .08, .1, .2, mat("1c1c1e", .2)); box(.08, 3.3, 1.02, .4, .09, .09, mat("1c1c1e", .2)); box(-.08, 3.3, .84, .05, .07, .2, mat("1c1c1e", .2)); box(.6, 3.2, .78, .5, .4, .02, mat("7a2a30", .9), .3); put("WoodenChair_01", .1, 2.6, 0, math.pi, .88)
        for x in (-1.45, 1.55): lathe([(.02, 0), (.02, .85), (.12, .88), (.17, 1.0), (.13, 1.18), (.19, 1.38), (.17, 1.48), (.05, 1.54), (.05, 1.62)], x, 2.5, 0, mat("d8c8a8", .9)); lathe([(.18, 0), (.02, .06)], x, 2.5, 0, mat("5a4030")); lathe([(.24, .55), (.19, .95), (.15, 1.19), (.21, 1.39), (.18, 1.49), (.1, 1.52)], x, 2.5, 0, mat("2c3a55" if x < 0 else "6a2a35", .9, bump=.2))
        pend(.2, 3.3)
    elif i == 12:         # telefoncu
        shell("e8edf2", ("d8dde2", "ccd2d8", .6), side="2a3340"); 
        for r in range(4):
            box(0, FAR - .18, .7 + r * .45, 3.9, .32, .025, mat("f4f6f8", .2))
            for q in range(13): box(-1.75 + q * .29, FAR - .24, .725 + r * .45, .1, .02, .2, mat("101216", .15)); box(-1.75 + q * .29, FAR - .255, .735 + r * .45, .088, .005, .18, mat(pal("3a8ad8", "7a4ad0", "e05a7a", "2ab0a0", "f0b040"), .2, emit=.8), bev=0)
        for x in (-1.1, 1.1): counter(x, 3.0, 1.5, "f4f6f8", "39424e", vit=True); [box(x - .55 + q * .16, 2.95, .7, .08, .16, .012, mat(pal("16181c", "e8e8ea", "3a5a9a", "c8a878"), .1)) for q in range(8)]; [box(x - .5 + q * .26, 3.0, .43, .16, .2, .06, mat(pal("f4f4f4", "1c1e22", "2a62a0"), .4)) for q in range(5)]
        screen(-1.95, 3.2, 1.3, .02) if False else None; put("bar_chair_round_01", 0, 4.0, 0, 0, .7); box(-X + .03, 3.4, 1.4, .02, 1.6, .7, mat("2a9ad8", .3, emit=1.)); box(X - .03, 3.4, 1.4, .02, 1.6, .7, mat("7ad0f0", .3, emit=1.))
    elif i == 13:         # manav
        shell("cdd8b8", ("a8a298", "9c968c", .5)); shelf(0, FAR - .3, 4.0, 1.9, 5, 0, .3); shelf(-X + .28, 3.4, 3.0, 1.9, 5, 1, .3); shelf(X - .28, 3.4, 3.0, 1.9, 5, 2, .3)
        for a in range(6):
            x, y = -1.35 + a % 3 * 1.0, 2.35 + a // 3 * .75; put("plastic_crate_02", x, y, .3 + a // 3 * .25, 0, .8, 0); box(x, y, 0, .8, .5, .3 + a // 3 * .25, mat("7a5a3a")); z = .52 + a // 3 * .25
            n = ("food_apple_01", "lemon", "yellow_onion", "sweet_potato", "bananas", "food_apple_01")[a]; s = (.085, .06, .08, .16, .2, .085)[a]
            for q in range(24 if a != 4 else 8): put(n, x + R.uniform(-.32, .32), y + R.uniform(-.18, .18), z + R.uniform(0, .1), q, s, 0)
        counter(1.5, 3.9, .9); box(1.4, 3.9, .99, .3, .3, .12, mat("d8dcdf", .3)); box(1.4, 3.9, 1.11, .34, .3, .02, mat("c0c4c8", .15, 1.))
    elif i in (14, 23):   # emlak, banka
        b = i == 23; shell("dfe4ea" if b else "e6e2da", ("b8bcc2", "aeb2b8", .6) if b else "8a6848", dado="1a3f78" if b else None)
        for x in ((-1.0, 1.0) if b else (.6,)):
            put("metal_office_desk", x, 3.9, 0, math.pi, .76); screen(x + .2, 3.95, .8, .5, math.pi, "3a6aa8"); box(x - .3, 3.75, .77, .24, .3, .02, mat("f4f2ea", .8)); put("modern_arm_chair_01" if not b else "dining_chair_02", x, 4.7, 0, 0, .9); [put("dining_chair_02", x + q * .4, 3.0, 0, math.pi + q * .2, .88) for q in (-1, 1)]
        if b: box(0, FAR - .05, 1.5, 2.6, .05, .6, mat("0b3b7a", .4, emit=.4)); box(0, FAR - .09, 1.68, 1.6, .02, .22, mat("f4f6fa", .4, emit=1.2)); [(lathe([(.14, 0), (.14, .02), (.02, .04), (.02, .92)], x, 2.3, 0, mat("c8ccd0", .2, 1.))) for x in (-1.2, -.2, .8)]; box(-.7, 2.3, .82, 1.0, .01, .05, mat("1a3f78")); box(.3, 2.3, .82, 1.0, .01, .05, mat("1a3f78"))
        else:
            for q in range(10): x, z = -1.65 + q % 5 * .5, 1.2 + q // 5 * .62; box(x, FAR - .03, z, .42, .02, .54, mat("f8f8f4", .6)); box(x, FAR - .05, z + .2, .36, .01, .28, mat(pal("8ab0c8", "c8a888", "a8b890", "d0b8a0"), .5), bev=0); box(x, FAR - .05, z + .06, .28, .01, .05, mat("1e3a8a", .5), bev=0)
            put("sofa_02", -1.4, 3.3, 0, math.pi / 2, .75); put("modern_coffee_table_01", -.55, 2.9, 0, 0, .36)
        put("pachira_aquatica_01", 1.75, 2.4, 0, 0, 1.6); put("desk_lamp_arm_01", .2, 3.8, .77, 0, .4) if not b else None
    elif i == 15:         # kuru temizleme
        shell("e4eef2", ("dfe6e8", "d4dcdf", .5)); [shelf(x, 4.7, 1.8, 1.9, 6, 0, .6, "9aa4aa") for x in (-1.1, .8)]; counter(-.7, 3.2, 2.3, "f4f6f6", "2a7aa0"); put("CashRegister_01", -.1, 3.2, .99, math.pi, .38, 0)
        for q in range(3): x = 1.45; y = 2.5 + q * .8; box(x, y, 0, .7, .7, .95, mat("f2f4f5", .25)); lathe([(.24, 0), (.24, .03), (.19, .05)], x - .36, y, .5, mat("aab4ba", .2, .9), 32, (0, -math.pi / 2, 0)); lathe([(.18, .03), (.17, .06)], x - .36, y, .5, mat("1a2a34", .05), 32, (0, -math.pi / 2, 0)); lathe([(.24, 0), (.24, .03)], x, y - .36, .5, mat("aab4ba", .2, .9), 32, (math.pi / 2, 0, 0)); lathe([(.18, .0), (.17, .05)], x, y - .36, .5, mat("1a2a34", .05), 32, (math.pi / 2, 0, 0))
        [box(-1.4 + q * .4, 3.2, .99, .3, .24, .04 + .03 * (q % 3), mat(pal("f4f4f2", "a8c8e0", "e8d8c0"), .9)) for q in range(3)]
    elif i == 16:         # balıkçı
        shell(("d8e8f0", "c8dce8", .2, .15), ("8fa0a8", "84959d", .35), dado="1f5f86"); box(0, 2.9, .0, 3.6, 1.1, .55, mat("e8ecee", .3)); o = box(0, 2.9, .72, 3.5, 1.15, .06, mat("eef6fa", .25, bump=1.)); o.rotation_euler = (.5, 0, 0)
        for q in range(40): x, y = -1.6 + q % 10 * .355, 2.55 + q // 10 * .23; c = mat(pal("9aa8b0", "b8c4ca", "788a94", "d89a80") if q // 10 != 2 else "e0805a", .18, .5, bump=.3); ball(x, y, .8 + (y - 2.9) * .54, (.15, .045, .04), c, (0, 0, .25)); lathe([(.045, 0), (.004, .07)], x + .14, y + .035, .8 + (y - 2.9) * .54, c, 8, (0, -math.pi / 2, .25))
        for q in range(7): box(-1.6 + q * .53, 2.36, .56, .16, .01, .11, mat("f4f0d8", .6))
        counter(1.0, 4.6, 1.8, "e8ecee", "1f5f86"); frame(-1.0, 1.4, .9, .6, "4a90b8", "e8e0c8"); put("wall_clock", .6, 5.35, 1.75, 0, .35); pend(-1, 2.9, 1.9, "e8e8e8"); pend(0, 2.9, 1.9, "e8e8e8"); pend(1, 2.9, 1.9, "e8e8e8")
    elif i == 17:         # pastane
        shell("f0dcd4", ("e8ddd0", "c89a94", .4), dado="b88478"); counter(.4, 3.6, 3.2, "f6ece4", "a86a70", vit=True); shelf(1.0, FAR - .3, 2.0, 1.3, 1, 0, 1.05)
        for q in range(6): put(("strawberry_chocolate_cake", "carrot_cake")[q % 2], -.95 + q * .52, 3.5, .7, q, .3, 0); 
        for q in range(12): lathe([(.05, 0), (.06, .06), (.035, .09), (.01, .11)], -1.0 + q * .25, 3.5, .43, mat(pal("e8a0b0", "6a3a20", "f4ead8", "c8d8a0"), .5))
        put("strawberry_chocolate_cake", -.7, 3.6, .99, 0, .34, 0); put("CashRegister_01", 1.6, 3.6, .99, math.pi, .38, 0); put("round_wooden_table_01", -1.35, 2.4, 0, 0, .74); put("painted_wooden_chair_01", -.75, 2.4, 0, -math.pi / 2, .88); put("tea_set_01", -1.35, 2.4, .74, 0, .35, 0); frame(-1.2, 1.4, .7, .9, "f4e4d8", "c0707a"); pend(-1.35, 2.5, 1.9, "e8c0a0"); pend(.3, 3.4, 1.9, "e8c0a0")
    elif i == 19:         # spor salonu
        shell("3a3d42", "2a2b2e", "55585c", side="b3261e"); mirror(-.95, .4, 1.8, 1.7); mirror(.95, .4, 1.8, 1.7)
        for r in range(2):
            box(0, 4.75, .35 + r * .45, 3.4, .35, .04, mat("1a1b1d", .4, .8))
            for q in range(9): x = -1.5 + q * .37; box(x, 4.7, .46 + r * .45, .04, .2, .035, mat("c8ccd0", .2, 1.)); [lathe([(.075, 0), (.075, .08)], x, 4.7 + s * .13 + .04, .48 + r * .45, mat("141416", .5), 6, (math.pi / 2, 0, 0)) for s in (-1, 1)]
        for x in (-1.0, 1.0): box(x, 3.0, .42, .32, 1.2, .09, mat("9a1a18", .4)); [box(x, y, 0, .4, .06, .42, mat("d8dadc", .3, .8)) for y in (2.55, 3.45)]; [box(x + s * .42, 3.55, 0, .06, .06, 1.15, mat("d8dadc", .3, .8)) for s in (-1, 1)]; lathe([(.014, -.85), (.014, .85)], x, 3.52, 1.17, mat("c8ccd0", .2, 1.), 12, (0, math.pi / 2, 0)); [lathe([(r, 0), (r, .05)], x + s * (.62 + t * .06), 3.52, 1.17, mat("17181a", .5), 28, (0, math.pi / 2, 0)) for s in (-1, 1) for t, r in ((0, .22), (1, .17))]
        lathe([(.16, 0), (.17, .1), (.17, .95), (.12, 1.05)], 0, 2.6, .75, mat("a8201a", .4)); box(0, 2.6, 1.8, .015, .015, 1, mat("888888", .3, 1.)); lamp(0, 4.4, 3.4, .1, 45, (.95, .97, 1))
    elif i == 20:         # lastikçi
        shell("c8c0a8", "6f6d68", dado="c8a020"); put("tool_cart", .1, 4.6, 0, math.pi, .9); put("metal_tool_chest", 1.5, 4.7, 0, math.pi, 1.0); put("drill_press_01", 1.7, 3.6, 0, math.pi, 1.6)
        for x in (-1.6, -.9): [put("old_tyre", x, 4.8, q * .19, q * .7 + x, .66, 0, True) for q in range(7)]
        for x, n in ((-1.3, 5), (-.45, 3), (.9, 4)): [put("old_tyre", x + R.uniform(-.02, .02), 2.7 if x < 0 else 2.5, q * .19, q * .9 + x, .66, 0, True) for q in range(n)]
        [put("rusted_wheel_rim_01", -.2 + q * .5, FAR - .15, 1.5, q, .4, 0) for q in range(3)]; frame(1.3, 1.6, .9, .6, "e8c020", "1a1a1a")
    cam = bpy.data.cameras.new("c"); D = NEAR + 4.6; cam.lens = 36 * D / W; cam.sensor_width = 36; cam.sensor_fit = "HORIZONTAL"; co = bpy.data.objects.new("c", cam); co.location = (0, NEAR - D, 1.5); co.rotation_euler = (math.pi / 2, 0, 0); sc.collection.objects.link(co); sc.camera = co
    a = H / W; cam.shift_y = (H / 2 - 1.5) / W; cam.clip_start = D - NEAR + .6
    sc.render.resolution_x = RES; sc.render.resolution_y = round(RES * a); w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.75, .85, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .25
    sc.render.engine = "CYCLES"; sc.cycles.samples = SPP; sc.cycles.max_bounces = 6; sc.cycles.use_denoising = True; sc.cycles.caustics_reflective = False; sc.cycles.caustics_refractive = False; sc.cycles.sample_clamp_indirect = 4; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .35
    sc.render.filepath = f"{OUT}/{i}.png"; bpy.ops.render.render(write_still=True)
os.makedirs(OUT, exist_ok=True)
for i in TODO:
    try: room(i); print("TAMAM", i, flush=True)
    except Exception as e: import traceback; traceback.print_exc(); print("HATA", i, e, flush=True)
