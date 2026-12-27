"""Sürüş kumandaları: direksiyon, fren ve gaz pedalı. Blender ile çizilir.
python -I tools/make_kumanda.py ui"""
import bpy, math, sys, os
from mathutils import Vector
OUT = os.path.abspath(sys.argv[1]); FONT = os.path.abspath("fonts/Baloo2.ttf"); os.makedirs(OUT, exist_ok=True)
def start(w, h, span):
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; r = s.render; r.engine = "CYCLES"; s.cycles.samples = 96; s.cycles.use_denoising = True
    r.film_transparent = True; r.resolution_x, r.resolution_y = w, h; r.image_settings.color_mode = "RGBA"; s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); c.location = (0, 0, 10); c.data.type = "ORTHO"; c.data.ortho_scale = span; s.camera = c
    wo = bpy.data.worlds.new("w"); s.world = wo; wo.use_nodes = True; wo.node_tree.nodes["Background"].inputs[0].default_value = (.5, .58, .66, 1); wo.node_tree.nodes["Background"].inputs[1].default_value = .55
    for at, e, z in (((-3, 5, 6), 520, 3), ((4, 2, 5), 160, 1.2), ((0, -6, 4), 90, 4)):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = z; o = bpy.data.objects.new("l", l); s.collection.objects.link(o); o.location = at; o.rotation_euler = (-Vector(at)).to_track_quat("-Z", "Y").to_euler()
def mat(n, col, metal, rough, bump=0, scale=60, stretch=(1, 1, 1)):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    if bump:
        co = t.nodes.new("ShaderNodeTexCoord"); mp = t.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch; no = t.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = scale; no.inputs["Detail"].default_value = 4; bu = t.nodes.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = bump; bu.inputs["Distance"].default_value = .02
        t.links.new(co.outputs["Object"], mp.inputs[0]); t.links.new(mp.outputs[0], no.inputs["Vector"]); t.links.new(no.outputs[0], bu.inputs["Height"]); t.links.new(bu.outputs[0], b.inputs["Normal"])
    return m
def plate(pts, thick, bevel, m, at=(0, 0, 0)):
    """Köşeleri yuvarlatılmış levha; pts sıralı köşe listesi (x, y, yarıçap)."""
    cu = bpy.data.curves.new("p", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"; cu.extrude = thick; cu.bevel_depth = bevel; cu.bevel_resolution = 6; out = []
    for i, (x, y, r) in enumerate(pts):
        a, b = Vector(pts[i - 1][:2]), Vector(pts[(i + 1) % len(pts)][:2]); p = Vector((x, y)); u, v = (a - p).normalized() * r, (b - p).normalized() * r
        for k in range(9):
            t = k / 8; out.append(p + u * (1 - t) ** 2 + v * t ** 2)
    s = cu.splines.new("POLY"); s.points.add(len(out) - 1); s.use_cyclic_u = True
    for q, o in zip(s.points, out): q.co = (*o, 0, 1)
    o = bpy.data.objects.new("p", cu); bpy.context.scene.collection.objects.link(o); o.location = at; cu.materials.append(m); return o
def text(t, size, m, at, deep=.015):
    c = bpy.data.curves.new("t", "FONT"); c.body = t; c.size = size; c.font = bpy.data.fonts.load(FONT); c.align_x = "CENTER"; c.align_y = "CENTER"; c.extrude = deep; c.bevel_depth = .008; c.offset = .004
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location = at; c.materials.append(m)
def save(n):
    bpy.context.scene.render.filepath = f"{OUT}/{n}.png"; bpy.ops.render.render(write_still=True)
box = lambda w, h, r: [(-w, -h, r), (w, -h, r), (w, h, r), (-w, h, r)]
def pedal(n, outline, studs, label, ly, col):
    start(408, 620, 3.1)
    steel = mat("s", (.62, .65, .68), 1, .27, .22, 55, (1, 14, 1)); dark = mat("d", (.045, .05, .055), 0, .55); rub = mat("r", (.012, .013, .014), 0, .62, .25, 40); paint = mat("k", col, .1, .35)
    plate([(x * 1.0, y * 1.0, r) for x, y, r in outline], .05, .05, dark, (0, 0, -.12))
    s = [(x - math.copysign(.075, x), y - math.copysign(.075, y), max(r - .06, .05)) for x, y, r in outline]; plate(s, .035, .035, steel, (0, 0, .06))
    for x, y, w, h in studs:
        plate(box(w + .028, h + .028, min(w, h) * .95), .004, .008, dark, (x, y, .13)); plate(box(w, h, min(w, h) * .95), .03, .035, rub, (x, y, .15))
    for x, y, r in s:                                                  # köşe vidaları
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.05, location=(x - math.copysign(.13, x), y - math.copysign(.13, y), .12), segments=24, ring_count=12); o = bpy.context.object; o.scale = (1, 1, .5); o.data.materials.append(steel); bpy.ops.object.shade_smooth()
    text(label, .38, paint, (0, ly, .15), .02); save(n)
# Fren: geniş ve alçak. Gaz: uzun, ortası ince, altı geniş.
pedal("fren", [(-.96, -1.0, .24), (.96, -1.0, .24), (.96, .86, .24), (-.96, .86, .24)], [(0, y, .66, .07) for y in (.56, .29, .02, -.25)], "FREN", -.63, (.75, .03, .02))
pedal("gaz", [(-.8, -1.48, .22), (.8, -1.48, .22), (.72, 1.44, .3), (-.72, 1.44, .3)], [(x, y, .075, .3) for x in (-.36, -.12, .12, .36) for y in (.94, .2, -.52)], "GAZ", -1.13, (.02, .42, .1))
# Direksiyon: deri simit, üç parlak kol, ortada göbek
start(720, 720, 2.5); s = bpy.context.scene
leather = mat("l", (.02, .021, .023), 0, .48, .28, 60); steel = mat("s", (.6, .63, .66), 1, .28, .15, 70); hub = mat("h", (.028, .03, .033), 0, .6, .35, 60); gold = mat("g", (.95, .5, .04), .9, .28); thread = mat("t", (.9, .5, .05), 0, .6)
bpy.ops.mesh.primitive_torus_add(major_radius=1.03, minor_radius=.125, major_segments=160, minor_segments=32); o = bpy.context.object; o.data.materials.append(leather); bpy.ops.object.shade_smooth()
for a in (15, 40, 140, 165, 215, 325):                                 # tutma yerlerinin dikişi
    bpy.ops.mesh.primitive_torus_add(major_radius=.127, minor_radius=.007, location=(1.03 * math.cos(math.radians(a)), 1.03 * math.sin(math.radians(a)), 0), rotation=(math.pi / 2, 0, math.radians(a)), major_segments=48, minor_segments=8); bpy.context.object.data.materials.append(thread)
bpy.ops.mesh.primitive_cube_add(size=.09, location=(0, 1.03, .1)); o = bpy.context.object; o.scale = (.8, 2.2, .7); o.data.materials.append(gold)   # tepe işareti
for a in (0, 180, 270):
    w = .13 if a != 270 else .16; p = plate([(.2, -w * 1.5, .05), (.97, -w * .75, .05), (.97, w * .75, .05), (.2, w * 1.5, .05)], .03, .03, steel, (0, 0, .0)); p.rotation_euler[2] = math.radians(a)
    for k in (.52, .7):
        q = plate(box(.05, .034, .03), .02, .008, hub, (k * math.cos(math.radians(a)), k * math.sin(math.radians(a)), .06)); q.rotation_euler[2] = math.radians(a)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.4, segments=64, ring_count=32, location=(0, 0, .02)); o = bpy.context.object; o.scale = (1, 1, .38); o.data.materials.append(hub); bpy.ops.object.shade_smooth()
bpy.ops.mesh.primitive_torus_add(major_radius=.2, minor_radius=.016, major_segments=80, location=(0, 0, .155)); bpy.context.object.data.materials.append(gold); bpy.ops.object.shade_smooth()
text("HZ", .22, gold, (0, -.01, .17)); save("direksiyon")
# Yuvarlak düğme: metal halka, içinde mat kauçuk
start(256, 256, 2.3)
steel = mat("s", (.42, .45, .48), 1, .3, .12, 70); rub = mat("r", (.016, .019, .022), 0, .5, .16, 50); dark = mat("d", (.01, .011, .012), 0, .7)
bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=.075, major_segments=128, minor_segments=24); bpy.context.object.data.materials.append(steel); bpy.ops.object.shade_smooth()
bpy.ops.mesh.primitive_cylinder_add(radius=1, depth=.1, vertices=128, location=(0, 0, -.1)); bpy.context.object.data.materials.append(dark)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.88, segments=96, ring_count=48); o = bpy.context.object; o.scale = (1, 1, .16); o.data.materials.append(rub); bpy.ops.object.shade_smooth()
save("tus")
# Vites yuvası ve topuzu
start(272, 640, 4.0)
steel = mat("s", (.55, .58, .61), 1, .28, .2, 55, (14, 1, 1)); dark = mat("d", (.02, .023, .026), 0, .5, .2, 50); hole = mat("o", (.003, .003, .003), 0, .9)
plate(box(.76, 1.9, .3), .05, .06, steel, (0, 0, -.1)); plate(box(.68, 1.82, .26), .03, .03, dark, (0, 0, .02)); plate(box(.12, 1.5, .11), .005, .012, steel, (-.27, 0, .06)); plate(box(.085, 1.46, .08), .005, .004, hole, (-.27, 0, .075)); save("vites")
start(256, 256, 2.3)
leather = mat("l", (.02, .021, .023), 0, .42, .3, 60); steel = mat("s", (.7, .73, .76), 1, .18); gold = mat("g", (.95, .5, .04), .9, .28)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.98, segments=96, ring_count=48); o = bpy.context.object; o.scale = (1, 1, .7); o.data.materials.append(leather); bpy.ops.object.shade_smooth()
bpy.ops.mesh.primitive_torus_add(major_radius=.9, minor_radius=.08, major_segments=96, location=(0, 0, .2)); bpy.context.object.data.materials.append(steel); bpy.ops.object.shade_smooth()
bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=.1, vertices=96, location=(0, 0, .66)); bpy.context.object.data.materials.append(steel)
text("HZ", .5, gold, (0, -.02, .73)); save("topuz")
