"""Bütün ağaçlar ve çalı, uzaktan görünen hafif hâlleriyle (_u). Yaprak kartları make_yaprak.py, kabuk make_props.py ile hazırlanır.
python -I tools/make_trees.py <hedef>"""
import bpy, sys, math, random
from mathutils import Vector
OUT = sys.argv[1]; R = random.Random(31)
def tree(name, h, crown, n, size, squash, tint, taper=0.0, lean=.2, limbs=5, sides=6):
    bpy.ops.wm.read_factory_settings(use_empty=True); V, F, U, N, M, C = [], [], [], [], [], []
    def quad(p, uv, nn, m, c): b = len(V); V.extend(p); F.append((b, b + 1, b + 2, b + 3)); U.extend(uv); N.extend(nn); M.append(m); C.extend(c)
    def limb(a, b, r0, r1, k):
        d = (b - a).normalized(); s = d.cross(Vector((0, 1, .1))).normalized(); t = d.cross(s); L = (b - a).length
        for i in range(k):
            e = [s * math.cos(w * math.tau / k) + t * math.sin(w * math.tau / k) for w in (i, i + 1)]
            quad([a + e[0] * r0, a + e[1] * r0, b + e[1] * r1, b + e[0] * r1], [(i / k, 0), ((i + 1) / k, 0), ((i + 1) / k, L / 1.2), (i / k, L / 1.2)], [e[0], e[1], e[1], e[0]], 0, [(.42, .95, .30, 1) if taper and r0 > .2 or taper and r1 > .2 else (.75, .6, .5, 1)] * 4)
    cc = Vector((0, 0, h + crown * squash * .8)); k1 = Vector((lean * .5, 0, h * .5)); k2 = Vector((lean, lean * .3, h)); w = .1 + h * .018
    limb(Vector((0, 0, -.2)), k1, w * 1.2, w, sides); limb(k1, k2, w, w * .8, sides)
    for i in range(limbs): a = i * math.tau / limbs + R.uniform(-.3, .3); limb(k2 - Vector((0, 0, R.uniform(0, .6))), cc + Vector((math.cos(a) * crown * .7, math.sin(a) * crown * .7, -crown * squash * .25)), .09, .03, 4)
    if taper:   # selvinin içi dolu görünsün
        z0, z1 = cc.z - crown * squash * .93, cc.z + crown * squash * .9
        for i in range(4):
            f0, f1 = i / 4, (i + 1) / 4; g = lambda f: crown * .3 * min(1, f * 3 + .35) * (1 - f ** 2.2 * .93)
            limb(Vector((0, 0, z0 + (z1 - z0) * f0)), Vector((0, 0, z0 + (z1 - z0) * f1)), g(f0), g(f1), max(sides, 5))
    lumps = [Vector((0, 0, 0))] + [Vector((math.cos(i * math.tau / 6) * .55, math.sin(i * math.tau / 6) * .55, R.uniform(-.2, .3))) for i in range(6)]
    for i in range(n):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized(); r = R.uniform(.35, .62); q = (lumps[i % 7] + d * r) if not taper else Vector((d.x * .8, d.y * .8, -1 + 2 * ((i + .5) / n)))
        if taper: f = (1 - taper * max(0, (q.z + .55) / 1.55) ** 1.4) * min(1, (q.z + 1.25) * 1.8); q.x *= f; q.y *= f
        p = cc + Vector((q.x * crown, q.y * crown, q.z * crown * squash)); out = Vector((q.x, q.y, (q.z + .25) if not taper else .25)).normalized()
        f = (out + Vector((R.gauss(0, .5), R.gauss(0, .5), R.gauss(0, .5)))).normalized(); s = f.cross(Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)))).normalized(); t = f.cross(s); z = size * R.uniform(.8, 1.2) / 2; c = R.randrange(4)
        u0, v0 = c % 2 * .5, 1 - (c // 2 + 1) * .5; e = .004; ao = min(1, max(.32, .5 + .4 * (q.length - .35) + .28 * q.z)) if not taper else R.uniform(.6, .95); tn = tint * R.uniform(.9, 1.1)
        pts = [p - s * z - t * z, p + s * z - t * z, p + s * z + t * z, p - s * z + t * z]
        quad(pts, [(u0 + e, v0 + e), (u0 + .5 - e, v0 + e), (u0 + .5 - e, v0 + .5 - e), (u0 + e, v0 + .5 - e)], [((x - cc).normalized() * (.7 if not taper else 0) + out * .5).normalized() for x in pts], 1, [(ao, tn, 0, 1)] * 4)
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], F); uv = me.uv_layers.new(name="u"); ca = me.color_attributes.new("c", "FLOAT_COLOR", "CORNER")
    for i in range(len(V)): uv.data[i].uv = U[i]; ca.data[i].color = C[i]
    me.materials.append(bpy.data.materials.new("kabuk")); me.materials.append(bpy.data.materials.new("yaprak")); me.polygons.foreach_set("material_index", M); me.polygons.foreach_set("use_smooth", [True] * len(F)); me.normals_split_custom_set([tuple(v) for v in N])
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_yup=True, export_vertex_color="ACTIVE", export_animations=False); print("AĞAÇ", name, len(F) * 2, flush=True)
tree("agac", 2.7, 2.5, 210, 1.42, .8, 1.0); tree("agac2", 3.1, 2.1, 190, 1.32, 1.2, .97); tree("cali", .3, .75, 46, .72, .7, .98, limbs=0, sides=3)
tree("cam", 5.6, 3.2, 110, 1.6, .42, .6); tree("cam_u", 5.6, 3.2, 26, 3.2, .42, .6, limbs=0, sides=3)
tree("selvi", .55, .8, 230, .95, 5.6, .5, taper=.85, lean=0, limbs=0, sides=5); tree("selvi_u", .55, .8, 34, 1.7, 5.6, .5, taper=.8, lean=0, limbs=0, sides=3)
tree("agac_u", 2.7, 2.5, 30, 3.1, .8, 1.0, limbs=0, sides=3)
