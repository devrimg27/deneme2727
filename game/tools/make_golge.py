"""Her arabanın altındaki temas gölgesi: gökten gelen ışığın arabanın altına ne kadar girdiği Cycles ile pişirilir.
Kullanım: python -I tools/make_golge.py <çıkış resmi>   ->  models/golge.png (4 sütun, CarGolge.ORDER sırası)"""
import bpy, sys, os, re, json
import numpy as np
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
src = open(GAME + '/scripts/car_meta.gd').read()
M = json.loads(re.sub(r',(\s*[}\]])', r'\1', src[src.index('{'):src.rindex('}') + 1]))
IDS = sorted(M) + ['ambulans']
W, H, C = 256, 128, 4
R = (len(IDS) + C - 1) // C
out = np.ones((R * H, C * W))
for n, k in enumerate(IDS):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 96; s.cycles.max_bounces = 2
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    bpy.ops.import_scene.gltf(filepath=f'{GAME}/models/{k}_s.glb')
    grey = bpy.data.materials.new('g'); grey.use_nodes = True
    grey.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.1, .1, .1, 1)
    for o in bpy.data.objects:
        if o.type == 'MESH':
            if o.name.startswith('kit'): o.hide_render = True
            o.data.materials.clear(); o.data.materials.append(grey)
    d = M[k if k in M else 'minibus']
    for p in d['wheels']:
        bpy.ops.mesh.primitive_cylinder_add(radius=d['tyre'][0], depth=d['tyre'][1], location=(p[0], -p[2], p[1]), rotation=(1.5708, 0, 0), vertices=32)
        bpy.context.object.data.materials.append(grey)
    a, b = d['front'] + .8, d['side'] + .8
    bpy.ops.mesh.primitive_plane_add(size=2, location=(0, 0, 0)); g = bpy.context.object; g.scale = (a, b, 1)
    m = bpy.data.materials.new('yer'); m.use_nodes = True; g.data.materials.append(m)
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.8, .8, .8, 1)
    im = bpy.data.images.new('i', W, H, float_buffer=True); im.colorspace_settings.name = 'Non-Color'
    t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im; m.node_tree.nodes.active = t
    bpy.ops.object.select_all(action='DESELECT'); g.select_set(True); bpy.context.view_layer.objects.active = g
    s.render.bake.use_pass_direct = True; s.render.bake.use_pass_indirect = True; s.render.bake.use_pass_color = False; s.render.bake.margin = 0
    bpy.ops.object.bake(type='DIFFUSE')
    v = np.array(im.pixels[:]).reshape(H, W, 4)[..., 0]
    # Kenarda tam 1'e otursun: gölgenin karesi yerde seçilmesin.
    x = np.abs(np.linspace(-1, 1, W))[None]; y = np.abs(np.linspace(-1, 1, H))[:, None]
    e = np.clip((1 - np.maximum(1 - (1 - x) * a / .5, 1 - (1 - y) * b / .5)), 0, 1); e = e * e * (3 - 2 * e)
    v = 1 - (1 - np.clip(v, 0, 1)) * e
    r, c = divmod(n, C)
    out[r * H:(r + 1) * H, c * W:(c + 1) * W] = v[::-1]
    print('gölge', k, round(float(v.min()), 3), flush=True)
from PIL import Image
Image.fromarray((np.clip(out, 0, 1) ** .5 * 255).astype('uint8')).save(sys.argv[1], optimize=True)
print('ORDER', IDS)
