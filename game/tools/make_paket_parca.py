"""Mağaza resimleri için motor, yükseltme parçaları ve reklamsız simgesi. Saydam zeminde çizilir, make_paket.py birleştirir.
python -I tools/make_paket_parca.py <ara dizin> [motor|yukseltme|reklamsiz]"""
import bpy, math, sys, os
from mathutils import Vector
OUT = sys.argv[1]; ONLY = sys.argv[2:]; FONT = os.path.abspath("fonts/Baloo2.ttf"); pi = math.pi
def start():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 64; s.cycles.use_denoising = True; s.cycles.max_bounces = 6
    s.render.film_transparent = True; s.render.resolution_x, s.render.resolution_y = 1400, 778; s.render.image_settings.color_mode = "RGBA"; s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - High Contrast"; s.view_settings.exposure = .35
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.1, .13, .17, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .7
    for at, e, z, c in (((-4, -5, 6), 700, (3.5, 1.2), (1, .96, .9)), ((5, -4, 5), 420, (1.2, 4), (1, .97, .93)), ((-6, 3, 3), 500, (1, 4), (1, .5, .16)), ((5, 5, 4), 420, (1, 4), (.35, .65, 1)), ((0, -7, 1.2), 90, (6, .6), (1, 1, 1))):
        l = bpy.data.lights.new("l", "AREA"); l.shape = "RECTANGLE"; l.energy = e; l.size, l.size_y = z; l.color = c; o = bpy.data.objects.new("l", l); s.collection.objects.link(o); o.location = at; o.rotation_euler = (-Vector(at)).to_track_quat("-Z", "Y").to_euler()
def mat(n, col, metal, rough, bump=0, scale=40, glow=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    if glow: b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = glow
    if bump:
        co = t.nodes.new("ShaderNodeTexCoord"); no = t.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = scale; bu = t.nodes.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = bump; bu.inputs["Distance"].default_value = .01
        t.links.new(co.outputs["Object"], no.inputs["Vector"]); t.links.new(no.outputs[0], bu.inputs["Height"]); t.links.new(bu.outputs[0], b.inputs["Normal"])
    return m
def mats():
    global cast, steel, dark, red, gold, rub, blue
    cast = mat("c", (.5, .52, .54), 1, .42, .5, 90); steel = mat("s", (.8, .82, .84), 1, .14); dark = mat("d", (.03, .032, .036), .6, .38, .2, 80); red = mat("r", (.6, .012, .01), .25, .3, .35, 160); gold = mat("g", (1, .55, .1), 1, .2); rub = mat("u", (.012, .012, .013), 0, .6); blue = mat("b", (.2, .26, .62), 1, .2)
def put(o, m, smooth=True, bevel=0.0, rot=None):
    o.data.materials.append(m)
    if rot: o.rotation_euler = rot
    if bevel: k = o.modifiers.new("b", "BEVEL"); k.width = bevel; k.segments = 4; k.limit_method = "ANGLE"
    if smooth: bpy.ops.object.shade_auto_smooth(angle=.6)
    return o
def box(at, size, m, bevel=.03, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at); o = bpy.context.object; o.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); return put(o, m, True, bevel, rot)
def cyl(at, r, h, m, axis="Z", bevel=.012, r2=None, rot=None):
    bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r if r2 is None else r2, depth=h, location=at, vertices=64); return put(bpy.context.object, m, True, bevel, rot or {"Z": (0, 0, 0), "X": (0, pi / 2, 0), "Y": (pi / 2, 0, 0)}[axis])
def tor(at, R, r, m, axis="Z", rot=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=at, major_segments=80, minor_segments=20); return put(bpy.context.object, m, True, 0, rot or {"Z": (0, 0, 0), "X": (0, pi / 2, 0), "Y": (pi / 2, 0, 0)}[axis])
def tube(ps, r, m, radii=None):
    cu = bpy.data.curves.new("t", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = r; cu.bevel_resolution = 10; cu.use_fill_caps = True; sp = cu.splines.new("NURBS"); sp.points.add(len(ps) - 1); sp.order_u = 3; sp.use_endpoint_u = True; cu.resolution_u = 16
    for i, p in enumerate(ps): sp.points[i].co = (*p, 1); sp.points[i].radius = radii[i] if radii else 1
    cu.materials.append(m); o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o); return o
def text(t, size, m, at, rot):
    c = bpy.data.curves.new("t", "FONT"); c.body = t; c.size = size; c.font = bpy.data.fonts.load(FONT); c.align_x = "CENTER"; c.align_y = "CENTER"; c.extrude = .012; c.bevel_depth = .006; c.offset = .003; o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location = at; o.rotation_euler = rot; c.materials.append(m)
def turbo(at, s=1.0, d=1):
    """Salyangoz: büyüyen boru, ortada yatak, ağızda pervane. Ağzı -y yönüne bakar."""
    x, y, z = at; n = 22; P = []; R = []
    for i in range(n): a = -pi / 2 + i / (n - 1) * 1.85 * pi * d; r = s * (.33 + .05 * i / n); P.append((x + r * math.cos(a), y, z + r * math.sin(a))); R.append(.45 + .75 * i / n)
    a = -pi / 2 + 1.85 * pi * d; e = P[-1]; t = (-math.sin(a) * d, 0, math.cos(a) * d); P += [(e[0] + t[0] * .3 * s, y, e[2] + t[2] * .3 * s), (e[0] + t[0] * .62 * s, y, e[2] + t[2] * .62 * s)]; R += [1.2, 1.2]
    tube(P, .17 * s, cast, R); e = P[-1]; tor(e, .2 * s, .03 * s, steel, rot=Vector(t).to_track_quat("Z", "Y").to_euler())
    cyl((x, y, z), .36 * s, .3 * s, cast, "Y"); cyl((x, y - .24 * s, z), .27 * s, .24 * s, steel, "Y"); tor((x, y - .36 * s, z), .25 * s, .028 * s, steel, "Y"); cyl((x, y - .345 * s, z), .225 * s, .05 * s, rub, "Y")
    for k in range(12): box((x + .11 * s * math.cos(k * pi / 6), y - .375 * s, z + .11 * s * math.sin(k * pi / 6)), (.2 * s, .012, .05 * s), steel, .002, (.5, -k * pi / 6, 0))
    cyl((x, y - .4 * s, z), .05 * s, .1 * s, gold, "Y", r2=.03 * s)
    cyl((x, y + .36 * s, z), .2 * s, .36 * s, dark, "Y"); cyl((x, y + .66 * s, z), .36 * s, .3 * s, dark, "Y")
    for k in range(8): cyl((x + .31 * s * math.cos(k * pi / 4 + .2), y - .16 * s, z + .31 * s * math.sin(k * pi / 4 + .2)), .022 * s, .05 * s, gold, "Y", .004)
def shoot(n, at, to, lens):
    s = bpy.context.scene; c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); c.data.lens = lens; s.camera = c
    for k, tag in ((1, "on"), (-1, "ayna")):
        a, b = Vector((at[0], at[1], at[2] * k)), Vector((to[0], to[1], to[2] * k)); c.location = a; c.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler(); s.cycles.samples = 64 if k > 0 else 24
        s.render.filepath = f"{OUT}/{n}_{tag}.png"; bpy.ops.render.render(write_still=True)
def motor():
    # V8: blok, iki silindir sırası, üstte emme, önde kasnaklar, yanda iki turbo
    box((0, 0, .62), (2.3, .9, .7), cast, .07); box((0, 0, .17), (2.1, .7, .32), dark, .07)
    for i in range(9): box((-1 + i * .25, 0, .17), (.05, .76, .28), dark, .015)
    for s in (-1, 1):
        A = s * .72; d = Vector((0, math.sin(A), math.cos(A))); e = Vector((0, math.cos(A), -math.sin(A))); c = Vector((0, 0, .72))
        box(c + d * .42, (2.2, .66, .62), cast, .05, (-A, 0, 0)); q = c + d * .84; box(q, (2.24, .6, .26), red, .1, (-A, 0, 0)); box(c + d * .715, (2.3, .7, .05), steel, .015, (-A, 0, 0))
        for i in range(5): box(q + d * .135 + e * (-.2 + i * .1), (1.1, .035, .05), red if i % 4 else steel, .012, (-A, 0, 0)) if i != 2 else None
        if s < 0: text("HZ", .3, steel, q + d * .165 + Vector((.84, 0, 0)), (-A, 0, 0)); text("V8", .26, steel, q + d * .165 - Vector((.84, 0, 0)), (-A, 0, 0))
        for x in (-1, -.36, .36, 1):
            for k in (-.25, .25): cyl(q + d * .11 + e * k + Vector((x, 0, 0)), .035, .09, steel, rot=(-A, 0, 0))
        for i in range(4):
            x = -.84 + i * .56; p = c + d * .5 + e * (s * .33) + Vector((x, 0, 0)); tube([p, p + Vector((0, s * .22, -.06)), (x * .6 - .1, s * 1.0, .52), (-.12 + .05 * i, s * 1.02, .4)], .075, gold if 0 else cast)
            r = c + d * .5 - e * (s * .3) + Vector((x, 0, 0)); tube([r, (x, s * .2, 1.52), (x, s * .05, 1.66)], .1, steel)
    box((0, 0, 1.76), (2.1, .42, .3), dark, .12); box((0, 0, 1.92), (1.7, .2, .03), red, .01); cyl((1.16, 0, 1.76), .17, .24, steel, "X"); tor((1.28, 0, 1.76), .16, .025, steel, "X"); cyl((1.27, 0, 1.76), .14, .03, rub, "X")
    for y, z, r, m in ((0, .42, .34, steel), (-.44, .86, .2, dark), (.44, .9, .22, steel), (0, 1.12, .17, dark), (-.5, .34, .15, steel)):
        cyl((1.27, y, z), r, .13, m, "X"); tor((1.335, y, z), r * .82, .018, steel, "X"); cyl((1.35, y, z), r * .35, .06, dark, "X"); cyl((1.39, y, z), .05, .04, gold, "X")
    belt = [(0, .05), (.3, .2), (.7, .84), (.5, 1.14), (.2, 1.06), (0, 1.32), (-.2, 1.06), (-.5, 1.1), (-.68, .8), (-.68, .3), (-.3, .12)]
    o = tube([(1.27, y, z) for y, z in belt + belt[:1]], .035, rub)
    turbo((.75, -1.15, .5), .78); turbo((-.95, -1.1, .5), .78)
    shoot("motor", (4.6, -6.0, 2.9), (.05, -.3, .88), 55)
def yukseltme():
    turbo((-1.5, .1, .72), 1.35)
    # Fren: delikli disk, altı pistonlu kaliper
    R = .95; x0 = .45; cyl((x0, 0, R), R, .06, steel, "Y", .01); cyl((x0, .1, R), R, .06, cast, "Y", .01); cyl((x0, -.02, R), .48, .16, dark, "Y", .03); cyl((x0, -.1, R), .2, .06, steel, "Y")
    for k in range(10): a = k * pi / 5; cyl((x0 + .34 * math.cos(a), -.11, R + .34 * math.sin(a)), .032, .05, gold, "Y")
    for k in range(36):
        for j in range(3): a = k * pi / 18 + j * .09; r = .58 + j * .135; cyl((x0 + r * math.cos(a), -.028, R + r * math.sin(a)), .024, .012, rub, "Y", 0)
    for k in range(7): a = .55 - k * .17 - .05; box((x0 + .8 * math.cos(a), -.06, R + .8 * math.sin(a)), (.5, .34, .2), red, .05, (0, -a, 0))
    for k in (-1, 0, 1): a = -.01 + k * .32; cyl((x0 + .8 * math.cos(a), -.24, R + .8 * math.sin(a)), .1, .06, steel, "Y", .02)
    text("HZ", .2, steel, (x0 + .66, -.235, R - .02), (pi / 2, pi / 2, 0)) if 0 else None
    # Amortisör: yay ve gövde
    x = 2.0; cyl((x, 0, .5), .17, .9, gold, "Z", .02); cyl((x, 0, 1.3), .06, 1.0, steel); cyl((x, 0, .9), .31, .07, red); cyl((x, 0, 1.86), .31, .08, red); cyl((x, 0, 1.96), .16, .14, steel); tor((x, 0, .09), .1, .05, dark, "Y")
    n = 90; tube([(x + .25 * math.cos(i * 2 * pi * 5.5 / n), .25 * math.sin(i * 2 * pi * 5.5 / n), .96 + .84 * i / n) for i in range(n + 1)], .04, red)
    # Titanyum egzoz ucu
    for k, y in ((0, -.75), (1, -.35)): cyl((-.35 + k * .1, y - .25, .2), .19, .8, blue, "Y", .01, rot=(pi / 2, 0, .35)); tor((-.35 + k * .1 + .137, y - .625, .2), .18, .025, gold, rot=(pi / 2, 0, .35)); cyl((-.35 + k * .1 + .14, y - .635, .2), .165, .02, rub, "Y", 0, rot=(pi / 2, 0, .35))
    shoot("yukseltme", (1.2, -8.2, 2.5), (.1, 0, .98), 54)
def reklamsiz():
    scr = mat("e", (.03, .13, .34), 0, .5, glow=.5); play = mat("p", (1, .74, .1), 0, .3, glow=.25); stop = mat("x", (.8, .01, .01), .1, .22)
    box((0, 0, 1.15), (3.1, .18, 1.75), steel, .09); box((0, -.09, 1.15), (2.9, .05, 1.57), dark, .02); box((0, -.115, 1.15), (2.7, .03, 1.38), scr, .01)
    bpy.ops.mesh.primitive_cylinder_add(vertices=3, radius=.5, depth=.12, location=(-.06, -.16, 1.15), rotation=(pi / 2, pi / 2, 0)); put(bpy.context.object, play, True, .05)
    tor((0, -.42, 1.15), .8, .09, stop, "Y"); cyl((0, -.42, 1.15), .085, 1.56, stop, rot=(0, -pi / 4, 0))
    shoot("reklamsiz", (2.3, -7.4, 1.9), (0, 0, 1.08), 62)
for f in (motor, yukseltme, reklamsiz):
    if not ONLY or f.__name__ in ONLY: start(); mats(); f()
