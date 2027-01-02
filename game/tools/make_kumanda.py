"""Sürüşteki yuvarlak düğmenin tabanı. Blender ile çizilir. Direksiyon, pedal ve vites: make_takim.py.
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
def ring(r, w, m, at, seg=64):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=w, location=at, major_segments=seg, minor_segments=16); o = bpy.context.object; o.data.materials.append(m); bpy.ops.object.shade_smooth(); return o
def dome(r, m, at, flat=.5):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=at, segments=48, ring_count=24); o = bpy.context.object; o.scale = (1, 1, flat); o.data.materials.append(m); bpy.ops.object.shade_smooth(); return o
# Yuvarlak düğme: füme cam, ince parlak çerçeve, üstünde ışık
start(256, 256, 2.3)
rim_ = mat("s", (.55, .6, .64), 1, .22); glass = mat("r", (.03, .042, .05), .2, .16); dark = mat("d", (.01, .012, .014), 0, .6)
bpy.ops.mesh.primitive_cylinder_add(radius=1.02, depth=.1, vertices=128, location=(0, 0, -.1)); bpy.context.object.data.materials.append(dark)
ring(1.03, .034, rim_, (0, 0, 0), 128); dome(.99, glass, (0, 0, -.02), .2); save("tus")
