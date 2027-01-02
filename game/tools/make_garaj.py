"""Garajın içi: altı basamağın salonu Blender'da kurulur, ışığı Cycles ile pişirilir.
Kullanım: python -I tools/make_garaj.py <poly haven klasörü> <çalışma klasörü> <basamak|atlas> [örnek]
Klasörde m/<ad>/<ad>.gltf ve t/<ad>_d.jpg, _n.jpg (Poly Haven, CC0) durur.
Çıkan: models/garaj/salon_N.glb + .png (RGB lamba, A kapıdan giren gün), env/salon_N.hdr, env/yansima_salon_N.jpg, scripts/salon_data.gd satırları."""
import bpy, bmesh, sys, os, json, math, glob
import numpy as np
from mathutils import Matrix, Vector
SRC, OUT, WHAT = sys.argv[1:4]
SPP = int(sys.argv[4]) if len(sys.argv) > 4 else 160
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
os.makedirs(OUT, exist_ok=True)

# --- Eşya atlası ---
# ad: (üçgen payı, göz boyu)
PROPS = {'Barrel_01': (500, 512), 'barrel_03': (500, 512), 'bench_vice_01': (900, 256), 'cardboard_box_01': (260, 512), 'cement_bag': (300, 256), 'hand_truck': (1100, 256),
	'hanging_industrial_lamp': (700, 256), 'korean_fire_extinguisher_01': (900, 512), 'metal_jerrycan_green': (700, 256), 'metal_office_desk': (900, 512), 'metal_stool_01': (900, 256), 'metal_tool_chest': (1400, 512),
	'metal_toolbox': (900, 256), 'metal_trash_can': (900, 256), 'old_tyre': (700, 512), 'plastic_crate_01': (900, 256), 'plastic_broom': (700, 256), 'portable_welding_cart': (2600, 512),
	'power_box_01': (900, 512), 'rusted_wheel_rim_01': (900, 256), 'security_camera_01': (500, 256), 'small_lpg_tank': (900, 256), 'sofa_03': (1800, 512), 'steel_frame_shelves_03': (1500, 512),
	'tool_cart': (2600, 512), 'trashbag': (500, 512), 'utility_box_01': (700, 512), 'vintage_day_bed': (2600, 512), 'wall_clock': (400, 256), 'wooden_crate_01': (900, 512), 'wooden_ladder': (900, 256),
	'worn_metal_rack': (1500, 512), 'old_military_compressor': (4200, 512), 'drill_press_01': (2600, 512), 'boombox': (900, 256), 'oil_tin': (400, 256), 'lubricant_spray': (400, 256), 'spray_paint_bottles': (700, 256),
	'combination_wrench': (300, 256), 'cross_pein_hammer': (300, 256), 'screwdriver': (260, 256), 'handsaw_wood': (300, 256), 'pliers': (400, 256), 'pipe_wrench': (400, 256), 'adjustable_wrench': (400, 256),
	'garden_hose_wall_mounted_01': (1600, 256), 'wooden_stool_01': (500, 256), 'exterior_aircon_unit': (900, 512), 'plastic_monobloc_chair_01': (900, 256)}
AW, AH = 4096, 2560
ESYA, ATLAS, YER = '/models/garaj/esya.jpg', 'atlas', '/models/garaj/' # tools/make_mekan.py değiştirir
# Düz renkler: atlasın son gözünde 8x8 kare.
FLAT = {'celik': '9aa0a4', 'koyu': '2a2e31', 'siyah': '141618', 'kirmizi': 'a8261c', 'sari': 'd99f16', 'turuncu': 'c65a16', 'mavi': '1f4f80', 'yesil': '2f5a48', 'krem': 'd8cfb8', 'beyaz': 'e4e4e0',
	'ahsap': '7c5a38', 'ahsap2': '5a4029', 'pas': '6e3d22', 'lastik': '1b1b1c', 'galvaniz': 'b4b8ba', 'camgobegi': '2f6b73', 'gri': '6a7074', 'antrasit': '31373c', 'tahta': '21362d', 'bakir': '9a5a34', 'kumas': '4a4f55', 'deri': '5a2a1e'}

def lin(h):
	c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
	return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]

def clean():
	bpy.ops.wm.read_factory_settings(use_empty=True)

def arr(im, size=None):
	if size:
		im = im.copy(); im.scale(size, size)
	a = np.empty(im.size[0] * im.size[1] * 4, 'f4'); im.pixels.foreach_get(a)
	return a.reshape(im.size[1], im.size[0], 4)

def save(a, path, alpha=False, q=88):
	h, w = a.shape[:2]
	im = bpy.data.images.new('x', w, h, alpha=alpha)
	b = np.ones((h, w, 4), 'f4'); b[..., :a.shape[2]] = a
	im.pixels.foreach_set(np.clip(b, 0, 1).ravel())
	im.alpha_mode = 'CHANNEL_PACKED'
	s = bpy.context.scene.render.image_settings
	im.file_format = 'PNG' if path.endswith('png') else 'JPEG'
	im.filepath_raw = path
	im.save(quality=q) if im.file_format == 'JPEG' else im.save()

def base_image(mat):
	for n in mat.node_tree.nodes:
		if n.type == 'BSDF_PRINCIPLED':
			s = n.inputs['Base Color']
			todo = [l.from_node for l in s.links]
			while todo:
				k = todo.pop()
				if k.type == 'TEX_IMAGE':
					return k.image
				todo += [l.from_node for i in k.inputs for l in i.links]
			return tuple(s.default_value)[:3]

def atlas():
	clean()
	A = np.zeros((AH, AW, 3), 'f4')
	x = y = 0
	small = []
	def cell(s):
		nonlocal x, y
		if s == 256:
			if small: return small.pop()
			a, b = cell(512); small.extend([(a, b), (a + 256, b), (a, b + 256)]); return a + 256, b + 256
		p = (x, y); x += 512
		if x >= AW: x = 0; y += 512
		assert p[1] + 512 <= AH, 'atlas doldu'
		return p
	i = 0
	fx, fy = cell(512)
	r = np.random.default_rng(3)
	for i, (n, h) in enumerate(FLAT.items()):
		c = np.array([int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)])
		noise = r.normal(0, .022, (64, 64, 1)); noise = noise + np.roll(noise, 1, 0) + np.roll(noise, 1, 1)
		A[fy + i // 8 * 64:fy + i // 8 * 64 + 64, fx + i % 8 * 64:fx + i % 8 * 64 + 64] = np.clip(c * (1 + noise), 0, 1)
	meta = {'flat': [fx / AW, fy / AH]}
	for name, (budget, size) in sorted(PROPS.items(), key=lambda q: -q[1][1]):
		before = set(bpy.data.objects)
		bpy.ops.import_scene.gltf(filepath=f'{SRC}/m/{name}/{name}.gltf')
		new = [o for o in bpy.data.objects if o not in before]
		ms = [o for o in new if o.type == 'MESH']
		for o in ms:
			o.data = o.data.copy(); o.data.transform(o.matrix_world); 
			if o.data.shape_keys: o.shape_key_clear()
		for o in ms: o.parent = None; o.matrix_world = Matrix()
		if name in ('metal_trash_can', 'exterior_aircon_unit'): # yan yana iki çeşit: biri yeter
			mid = lambda o: float(np.mean([[w.co.x] for w in o.data.vertices])); big = mid(max(ms, key=lambda o: len(o.data.vertices)))
			for o in [o for o in ms if abs(mid(o) - big) > .4]: ms.remove(o); bpy.data.objects.remove(o)
		bpy.ops.object.select_all(action='DESELECT')
		for o in ms: o.select_set(True)
		bpy.context.view_layer.objects.active = ms[0]
		if len(ms) > 1: bpy.ops.object.join()
		o = bpy.context.view_layer.objects.active
		me = o.data
		# Malzeme başına bir göz: en çok yer kaplayan tam boy, ötekiler 256.
		area = np.zeros(len(me.materials))
		for p in me.polygons: area[p.material_index] += p.area
		order = np.argsort(-area); slot = {}
		for k, mi in enumerate(order):
			if area[mi] <= 0: continue
			s = size if k == 0 else 256
			im = base_image(me.materials[mi])
			cx, cy = cell(s)
			A[cy:cy + s, cx:cx + s] = arr(im, s)[..., :3] if not isinstance(im, tuple) and im else (np.array(im) ** .4545 if im else .5)
			slot[mi] = (cx, cy, s)
		uv = me.uv_layers[0].data
		for p in me.polygons:
			cx, cy, s = slot[p.material_index]
			q = np.array([uv[l].uv for l in p.loop_indices]); q -= np.floor(q.mean(0))
			q = np.clip(q, .003, .997)
			for l, w in zip(p.loop_indices, q): uv[l].uv = ((cx + w[0] * s) / AW, (cy + w[1] * s) / AH)
			p.material_index = 0
		tris = sum(len(p.vertices) - 2 for p in me.polygons)
		if tris > budget:
			bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0002); bpy.ops.object.mode_set(mode='OBJECT')
			d = o.modifiers.new('d', 'DECIMATE'); d.ratio = budget / tris
			bpy.ops.object.modifier_apply(modifier='d')
		me.materials.clear()
		for l in list(me.uv_layers)[1:]: me.uv_layers.remove(l)
		me.uv_layers[0].name = 'UV'
		for a in list(me.color_attributes): me.color_attributes.remove(a)
		v = np.array([w.co for w in me.vertices]); lo, hi = v.min(0), v.max(0)
		me.transform(Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))
		o.name = me.name = 'P_' + name; me.use_fake_user = True
		for q in list(bpy.data.objects):
			if q != o and not q.name.startswith('P_'): bpy.data.objects.remove(q)
		meta[name] = [round(float(hi[0] - lo[0]), 3), round(float(hi[2] - lo[2]), 3), round(float(hi[1] - lo[1]), 3)]
		print(name, tris, '->', sum(len(p.vertices) - 2 for p in me.polygons), meta[name], flush=True)
	save(A, GAME + ESYA, q=86)
	for im in list(bpy.data.images): bpy.data.images.remove(im)
	json.dump(meta, open(OUT + f'/{ATLAS}.json', 'w'))
	bpy.ops.wm.save_as_mainfile(filepath=OUT + f'/{ATLAS}.blend')

# --- Kaplamalar: rengin içine kabartmanın gölgesi işlenir (telefonda kabartma hesabı yoktur) ---
# ad: (dosya, renk çarpanı, doygunluk, kaç metrede bir tekrar)
TEX = {'siva_yikik': ('damaged_plaster', (1.05, 1.03, 1.0), .85, 3.0), 'siva': ('painted_plaster_wall', (1.2, 1.2, 1.17), .5, 3.0), 'tugla': ('red_brick_plaster_patch_02', (1.2, 1.15, 1.1), .8, 2.6),
	'beyaztugla': ('whitewashed_brick', (1.2, 1.2, 1.2), .55, 2.4), 'beton': ('concrete_layers_02', (1.15, 1.15, 1.15), .6, 3.2), 'zemin_eski': ('concrete_floor_damaged_01', (1.95, 1.93, 1.9), .4, 3.4),
	'zemin': ('garage_floor', (1.2, 1.27, 1.36), .14, 3.4), 'zemin_koyu': ('hangar_concrete_floor', (1.35, 1.38, 1.45), .4, 3.4), 'sac_pas': ('rusty_corrugated_iron', (1.5, 1.5, 1.5), .6, 2.2), 'sac': ('corrugated_iron_02', (1.6, 1.62, 1.65), .3, 2.2),
	'ahsap': ('rough_wood', (.95, .8, .62), .9, 1.6), 'kepenk_pas': ('rusted_shutter', (1.7, 1.6, 1.5), .75, 2.0), 'kepenk': ('painted_metal_shutter', (1.15, 1.15, 1.15), .15, 2.0)}

def textures():
	clean()
	for n, (f, k, sat, _) in TEX.items():
		c = arr(bpy.data.images.load(f'{SRC}/t/{f}_d.jpg'))[..., :3]
		m = arr(bpy.data.images.load(f'{SRC}/t/{f}_n.jpg'))[..., :3] * 2 - 1
		g = c.mean(2, keepdims=True)
		c = (g + (c - g) * sat) * np.array(k)
		sh = 1 + .55 * m[..., 1:2] + .22 * m[..., :1]   # ışık yukarıdan ve biraz soldan
		save(np.clip(c * np.clip(sh, .45, 1.5), 0, 1).astype('f4'), f'{GAME}/models/garaj/kap_{n}.jpg', q=84)

# --- Salon ---
W = [2.0, 2.0, 5.2, 6.8, 9.8, 12.0]; H = [3.9, 3.9, 4.4, 4.6, 4.8, 5.0]
L, F = -12.0, 7.2
OPEN = [(-9.0, 1.97), (-4.0, 1.97)]; OH = 3.36; DX = -.2
G = lambda x, y, z: Vector((x, -z, y))
TINT = {}

class Mesh:
	"""Köşe rengi: boya (rgb) ve cila (a)."""
	def __init__(s): s.v = []; s.f = []; s.uv = []; s.c = []; s.m = []
	def quad(s, a, b, c, d, mat, tint=(1, 1, 1), gloss=0.0, uv=None):
		i = len(s.v); P = [np.array(q, float) for q in (a, b, c, d)]
		s.v += P; s.f.append((i, i + 1, i + 2, i + 3)); s.m.append(mat); s.c.append((*tint, gloss))
		k = TEX[mat][3] if mat in TEX else 2.0
		n = np.cross(P[1] - P[0], P[3] - P[0]); ax = int(np.argmax(abs(n)))
		if uv is None:
			uv = [{0: (q[2] / k, -q[1] / k), 1: (q[0] / k, q[2] / k), 2: (q[0] / k, -q[1] / k)}[ax] for q in P]
		s.uv.append(uv)
	def box(s, lo, hi, mat, tint=(1, 1, 1), gloss=0.0, skip=''):
		(x, y, z), (X, Y, Z) = lo, hi
		F6 = {'s': ((x, y, Z), (X, y, Z), (X, Y, Z), (x, Y, Z)), 'n': ((X, y, z), (x, y, z), (x, Y, z), (X, Y, z)), 'e': ((X, y, Z), (X, y, z), (X, Y, z), (X, Y, Z)),
			'w': ((x, y, z), (x, y, Z), (x, Y, Z), (x, Y, z)), 'u': ((x, Y, Z), (X, Y, Z), (X, Y, z), (x, Y, z)), 'd': ((x, y, z), (X, y, z), (X, y, Z), (x, y, Z))}
		for k, q in F6.items():
			if k not in skip: s.quad(*q, mat, tint, gloss)

def tex_mat(n, tint_attr=True):
	m = bpy.data.materials.new(n); m.use_nodes = True
	t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .75
	at = t.nodes.new('ShaderNodeVertexColor'); at.layer_name = 'Col'
	if n in TEX or n == 'esya':
		i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(GAME + (ESYA if n == 'esya' else f'/models/garaj/kap_{n}.jpg'), check_existing=True)
		u = t.nodes.new('ShaderNodeUVMap'); u.uv_map = 'UV'; t.links.new(u.outputs[0], i.inputs[0])
		if n == 'esya':
			t.links.new(i.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .5
		else:
			x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1
			t.links.new(i.outputs[0], x.inputs[6]); t.links.new(at.outputs[0], x.inputs[7]); t.links.new(x.outputs[2], b.inputs['Base Color'])
			if n.startswith('zemin'):
				g = t.nodes.new('ShaderNodeMath'); g.operation = 'MULTIPLY_ADD'; g.inputs[1].default_value = -.65; g.inputs[2].default_value = .75
				t.links.new(at.outputs[1], g.inputs[0]); t.links.new(g.outputs[0], b.inputs['Roughness'])
	else:
		t.links.new(at.outputs[0], b.inputs['Base Color'])
	return m

def glow_mat(name, c, k):
	m = bpy.data.materials.new(name); m.use_nodes = True
	b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (0, 0, 0, 1)
	b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = k
	return m

class Salon:
	def __init__(s, p):
		s.p = p; s.ad = f'salon_{p}'; s.kir = [1, .8, .5, .3, .12, .1][p]; s.a = Mesh(); s.g = Mesh(); s.items = []; s.solid = []; s.lamps = []
		s.R = W[p]; s.B = -7.2 if p < 2 else -11.6; s.H = H[p]
		s.meta = json.load(open(OUT + f'/{ATLAS}.json'))
		s.bars = []
	# hazır eşya: x,y,z taban ortası
	def put(s, name, x, z, turn=0.0, y=0.0, k=1.0, solid=None, tilt=(0, 0)):
		me = bpy.data.meshes['P_' + name]
		M = Matrix.Translation(G(x, y, z)) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y') @ Matrix.Scale(k, 4)
		o = bpy.data.objects.new(name, me.copy()); o.data.transform(M); bpy.context.collection.objects.link(o); s.items.append(o)
		if solid is None: solid = y < .1 and s.meta[name][1] * k > .3
		if solid:
			v = np.array([w.co for w in o.data.vertices]); s.solid.append([round(float(q), 2) for q in (v[:, 0].min(), -v[:, 1].max(), v[:, 0].max(), -v[:, 1].min())])
		return o
	# düz renkli çubuk/kutu/silindir: köşeden ışık alır
	def _flat(s, bm, color):
		me = bpy.data.meshes.new('d'); bm.to_mesh(me); bm.free()
		uv = me.uv_layers[0] if me.uv_layers else me.uv_layers.new(name='UV'); uv.name = 'UV'
		i = list(FLAT).index(color); fx, fy = s.meta['flat']
		c = np.array([(fx * AW + i % 8 * 64 + 32) / AW, (fy * AH + i // 8 * 64 + 32) / AH])
		r = np.random.default_rng(len(s.items))
		for q in me.polygons:
			o = c + r.uniform(-20, 20, 2) / (AW, AH)
			for l in q.loop_indices: uv.data[l].uv = o + r.uniform(-8, 8, 2) / (AW, AH)
		o = bpy.data.objects.new('d', me); bpy.context.collection.objects.link(o); s.items.append(o); return o
	def bar(s, lo, hi, color, step=.9, bevel=0.0):
		lo, hi = np.minimum(lo, hi), np.maximum(lo, hi)
		bm = bmesh.new(); d = hi - lo
		bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(G(*((lo + hi) / 2))) @ Matrix.Diagonal((d[0], d[2], d[1], 1)))
		if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect='EDGES')
		for ax, l in ((0, d[0]), (1, d[2]), (2, d[1])):
			n = int(l / step)
			for i in range(1, n + 1):
				c = G(*lo); c[ax] = (c[ax] + l * i / (n + 1)) if ax != 1 else -lo[2] - l * i / (n + 1)
				no = Vector((0, 0, 0)); no[ax] = 1
				bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=c, plane_no=no)
		if getattr(s, 'ince', False): # ışık köşede pişer; komşuya değen köşe kararınca bütün yüz kararmasın diye içeri birer köşe daha
			fs = [f for f in bm.faces if len(f.verts) == 4 and min(e.calc_length() for e in f.edges) > .12]
			if fs: bmesh.ops.inset_individual(bm, faces=fs, thickness=.03, use_even_offset=True)
		return s._flat(bm, color)
	def pipe(s, pts, r, color, seg=8, step=1.2):
		pts = [np.array(q, float) for q in pts]
		for a, b in zip(pts, pts[1:]):
			n = max(1, int(np.linalg.norm(b - a) / step)); d = G(*b) - G(*a); q = d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
			bm = bmesh.new(); rings = []
			for i in range(n + 1):
				M = Matrix.Translation(G(*(a + (b - a) * i / n))) @ q
				rings.append([bm.verts.new(M @ Vector((math.cos(t * math.tau / seg) * r, math.sin(t * math.tau / seg) * r, 0))) for t in range(seg)])
			for u, w in zip(rings, rings[1:]):
				for t in range(seg): bm.faces.new((u[t], u[(t + 1) % seg], w[(t + 1) % seg], w[t])).smooth = True
			bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
			s._flat(bm, color)
	def lamp(s, pos, size, watt, color, spread=math.pi, sphere=0):
		l = bpy.data.lights.new('l', 'POINT' if sphere else 'AREA'); l.energy = watt; l.color = color
		if sphere: l.shadow_soft_size = sphere
		else: l.shape = 'RECTANGLE'; l.size, l.size_y = size; l.spread = spread
		o = bpy.data.objects.new('lamba', l); o.location = G(*pos); bpy.context.collection.objects.link(o); s.lamps.append(o)

	# --- kabuk ---
	def shell(s):
		p, a, R, B, Hh = s.p, s.a, s.R, s.B, s.H
		wall = ['siva_yikik', 'siva', 'siva', 'beyaztugla', 'beton', 'beton'][p]
		wt = [(1, .97, .9), (1.0, .97, .88), (1, .97, .9), (1, 1, 1), (.92, .94, .96), (.34, .36, .39)][p]
		side = ['siva_yikik', 'siva', 'tugla', 'tugla', 'beton', 'beton'][p]; st = [(1, .97, .9), (1.0, .97, .88), (1, 1, 1), (1, .97, .95), (.92, .94, .96), (.34, .36, .39)][p]
		# boya kuşakları: (alt, üst, renk, cila) — duvarın dokusu altından görünür
		dado = [[(0, 1.05, (.5, .5, .43))], [(0, 1.25, (.42, .5, .47)), (1.25, 1.3, (.2, .22, .2))], [(0, 1.25, (.17, .37, .4)), (1.25, 1.33, (.92, .88, .75))], [(0, 1.1, (.2, .25, .29)), (1.1, 1.28, (.72, .1, .06))],
			[(0, 1.4, (.14, .165, .19))], [(0, .22, (.05, .055, .06))]][p]
		floor = ['zemin_eski', 'zemin', 'zemin', 'zemin', 'zemin', 'zemin_koyu'][p]
		ft = [(.95, .92, .87), (.9, .88, .84), (.95, .95, .94), (.78, .83, .87), (1.02, 1.05, 1.08), (.62, .66, .72)][p]; fg = [.05, .12, .3, .55, .75, .95][p]
		roof = ['sac_pas', 'sac', 'sac', 'sac', 'sac', 'zemin_koyu'][p]; rt = [(.8, .75, .7), (.8, .8, .76), (1, 1, .97), (1, 1, 1), (.75, .78, .82), (.18, .19, .21)][p]
		a.quad((L, 0, F + .25), (R, 0, F + .25), (R, 0, B), (L, 0, B), floor, ft, fg)
		a.quad((L, Hh, B), (R, Hh, B), (R, Hh, F), (L, Hh, F), roof, rt, 0, None if p else [(q[2] / 2.2, q[0] / 2.2) for q in ((L, 0, B), (R, 0, B), (R, 0, F), (L, 0, F))])
		def strip(x0, z0, x1, z1, mat, tint, y0=0, y1=None):
			y1 = y1 or Hh; cuts = [y0] + [b for q in dado for b in q[:2] if y0 < b < y1] + [y1]; cuts = sorted(set(cuts))
			for u, w in zip(cuts, cuts[1:]):
				t = [q for q in dado if q[0] <= u < q[1]] if mat != 'tugla' else []
				a.quad((x0, u, z0), (x1, u, z1), (x1, w, z1), (x0, w, z0), mat, np.array(t[0][2]) * (1.35 if mat != 'beton' else 1.1) if t else tint, .3 if t and p > 1 else 0)
		strip(L, B, R, B, wall, wt); strip(R, B, R, F, side, st); strip(L, F, L, B, wall, wt)
		# ön duvar: iki kepenk ağzı ve kapı
		xs = [L] + [e for c, w in OPEN for e in (c - w, c + w)] + [DX - .6, DX + .6, R]
		for i in range(0, 6, 2): strip(xs[i + 1], F, xs[i], F, wall, wt)
		strip(R, F, xs[6 - 1 + 1], F, wall, wt) if False else None
		strip(R, F, DX + .6, F, wall, wt)
		for c, w in OPEN: strip(c + w, F, c - w, F, wall, wt, OH)
		strip(DX + .6, F, DX - .6, F, wall, wt, 2.3)
		iron = {0: (.17, .11, .08), 1: (.2, .2, .19), 2: (.1, .2, .22), 3: (.12, .14, .16), 4: (.09, .1, .11), 5: (.06, .065, .07)}[p]
		for c, w in OPEN:
			for e in (-1, 1): # ağzın yanakları ve kılavuz raylar
				x = c + e * w
				a.quad(*(((x, 0, F + .25), (x, 0, F), (x, OH, F), (x, OH, F + .25)) if e > 0 else ((x, 0, F), (x, 0, F + .25), (x, OH, F + .25), (x, OH, F))), 'duz', iron)
				a.box((x - .02 - .09 * (e < 0), 0, F - .06), (x + .02 + .09 * (e > 0), OH + .1, F), 'duz', iron, .2, 'sd')
			a.quad((c - w, OH, F + .25), (c - w, OH, F), (c + w, OH, F), (c + w, OH, F + .25), 'duz', iron)
			# kepenk kutusu
			a.box((c - w - .12, OH + .02, F - .4), (c + w + .12, OH + .5, F), 'duz', np.array(iron) * 1.6, .2, 's')
			s.bar((c + w + .02, OH + .12, F - .62), (c + w + .2, OH + .34, F - .38), 'koyu')
			s.pipe([(c + w + .11, OH + .1, F - .5), (c + w + .11, .9, F - .5)], .012, 'galvaniz', 6)
		# insan kapısı
		dc = [(.3, .2, .12), (.3, .32, .3), (.45, .09, .06), (.45, .09, .06), (.1, .11, .12), (.05, .05, .055)][p]
		a.box((DX - .6, 0, F - .04), (DX + .6, 2.3, F + .02), 'duz', np.array(dc) * .55, .2, 'sd'); a.box((DX - .5, .02, F - .07), (DX + .5, 2.2, F - .03), 'duz', dc, .3, 'sd')
		for y in (.25, 1.25): a.box((DX - .36, y, F - .085), (DX + .36, y + .75, F - .06), 'duz', np.array(dc) * .8, .3, 'sd')
		s.bar((DX - .44, 1.0, F - .15), (DX - .3, 1.03, F - .12), 'galvaniz'); s.bar((DX - .43, .98, F - .12), (DX - .39, 1.06, F - .06), 'galvaniz')
		# sütunlar
		col = 'ahsap' if p == 0 else wall
		for x in np.arange(L + 4.65, R - 1, 4.65):
			a.box((x - .17, 0, B), (x + .17, Hh, B + .14), col, wt if p else (.9, .85, .8), 0, 'nud')
		for z in np.arange(B + 3.6, F - 1, 3.6):
			for e, X in ((1, L), (-1, R)):
				if (.8 < z < 4.4 if e < 0 else -.4 < z < 2.8): continue
				a.box((X if e > 0 else X - .14, 0, z - .17), (X + .14 if e > 0 else X, Hh, z + .17), col, st if p and e < 0 else (wt if p else (.9, .85, .8)), 0, ('w' if e > 0 else 'e') + 'ud')
		# süpürgelik ve zemin çizgileri
		paint = [None, (.55, .5, .38), (.85, .8, .68), (.85, .55, .05), (.9, .9, .87), (.85, .5, .05)][p]
		if paint:
			for i in range(p + 2):
				x = (i - 3) * 3.15
				for e in (-1, 1): a.quad(*[(x + e * 1.52 + u, .006, z) for u, z in ((-.045, -1.1), (.045, -1.1), (.045, -6.7), (-.045, -6.7))], floor, np.array(paint) * 1.7, fg)
				a.quad(*[(x + u, .006, z) for u, z in ((-1.52, -6.62), (1.52, -6.62), (1.52, -6.7), (-1.52, -6.7))], floor, np.array(paint) * 1.7, fg)
		# ızgaralı su gideri, kapı ağzında eşik sacı
		if p: a.quad(*[(x, .004, z) for x, z in ((L + .6, 6.55), (R - .4 if p > 1 else DX - .8, 6.55), (R - .4 if p > 1 else DX - .8, 6.35), (L + .6, 6.35))], 'duz', (.07, .07, .075), .3)
		for c, w in OPEN: a.quad((c - w, .012, F + .25), (c + w, .012, F + .25), (c + w, .012, F - .05), (c - w, .012, F - .05), 'duz', (.25, .25, .26), .4)
		# tavan taşıyıcıları
		Z = np.arange(B + 1.8, F, 3.6 if p else 1.8)
		if p == 0:
			for z in Z: a.box((L, Hh - .26, z - .09), (R, Hh - .02, z + .09), 'ahsap', (1, .95, .9), 0, 'uew')
			for x in np.arange(L + 1.5, R, 3.0): a.box((x - .05, Hh - .1, B), (x + .05, Hh, F), 'ahsap', (.85, .8, .75), 0, 'uns')
			for x in (L + 4.65, L + 9.3): a.box((x - .11, 0, B + .02), (x + .11, Hh - .2, B + .24), 'ahsap', (.9, .85, .8), 0, 'nud')
		elif p == 5:
			for z in Z: a.box((L, Hh - .3, z - .1), (R, Hh, z + .1), 'duz', (.045, .048, .052), .2, 'uew')
		else:
			c = {1: (.3, .28, .25), 2: (.36, .1, .06), 3: (.1, .25, .31), 4: (.07, .08, .09)}[p]; t = .32 if p == 1 else .55
			for z in Z:
				# I profil: iki başlık, bir gövde; büyüklerde kafes kiriş
				for y in (Hh - .04, Hh - t): a.box((L, y - .025, z - .08), (R, y + .025, z + .08), 'duz', c, .15, 'ew')
				if p == 1: a.box((L, Hh - t, z - .012), (R, Hh - .04, z + .012), 'duz', c, .15, 'udew')
				else:
					n = int((R - L) / .75); w = (R - L) / n
					for i in range(n):
						A, C = (L + i * w, Hh - .05), (L + (i + .5) * w, Hh - t)
						for u, v in ((A, C), (C, (A[0] + w, A[1]))):
							d = np.array(v) - u; l = np.hypot(*d); q = np.array((-d[1], d[0])) / l * .022
							P = [(*(np.array(u) - q), 0), (*(np.array(v) - q), 0), (*(np.array(v) + q), 0), (*(np.array(u) + q), 0)]
							a.quad(*[(x, y, z + .02) for x, y, _ in P], 'duz', c); a.quad(*[(x, y, z - .02) for x, y, _ in P[::-1]], 'duz', c)
			for x in np.arange(L + 1.5, R, 1.9): a.box((x - .04, Hh - .1, B), (x + .04, Hh, F), 'duz', np.array(c) * 1.2, .1, 'uns')
		# duvar yazı tahtası çerçevesi (yazı oyunda basılır)
		a.box((L, 1.35, -.1), (L + .04, 2.85, 2.5), 'duz', lin('21362d'), .1, 'w')
		for z in (-.16, 2.5): s.bar((L, 1.29, z), (L + .06, 2.91, z + .06), 'ahsap2')
		for y in (1.29, 2.85): s.bar((L, y, -.1), (L + .06, y + .06, 2.5), 'ahsap2')

	def tubes(s, spots, watt, color, size=(1.5, .16), y=None, body='beyaz'):
		y = y or s.H - (.42 if s.p in (1,) else .72)
		for x, z in spots:
			s.bar((x - size[0] / 2 - .06, y, z - size[1] / 2 - .03), (x + size[0] / 2 + .06, y + .07, z + size[1] / 2 + .03), body)
			for e in (-1, 1): s.pipe([(x + e * size[0] * .4, y + .07, z), (x + e * size[0] * .4, s.H - .02, z)], .008, 'galvaniz', 4)
			s.g.box((x - size[0] / 2, y - .035, z - size[1] / 2), (x + size[0] / 2, y, z + size[1] / 2), 'isik', color, 1, 'u')
			s.lamp((x, y - .045, z), size, watt, color)

	def lift(s, x, z, color):
		for e in (-1, 1):
			X = x + e * 1.55
			for q in (-.17, .13): s.bar((X - .16, 0, z + q), (X + .16, 3.0, z + q + .04), color)
			s.bar((X + e * .13 - .02, 0, z - .17), (X + e * .13 + .02, 3.0, z + .17), color)
			s.bar((X - .3, 0, z - .4), (X + .3, .03, z + .4), 'koyu'); s.bar((x + e * 1.36 - .09, .2, z - .13), (x + e * 1.36 + .09, 1.0, z + .13), 'koyu')
			for k in (-1, 1):
				s.pipe([(x + e * 1.33, .3, z + k * .08), (x + e * .62, .3, z + k * .75)], .055, color, 4); s.pipe([(x + e * .62, .28, z + k * .75), (x + e * .62, .4, z + k * .75)], .075, 'lastik', 10)
			s.solid.append([round(X - .3, 2), z - .4, round(X + .3, 2), z + .4])
		s.bar((x - 1.72, 3.0, z - .1), (x + 1.72, 3.12, z + .1), color); s.bar((x + 1.72, 1.2, z - .14), (x + 1.95, 1.75, z + .14), 'gri'); s.bar((x + 1.95, 1.3, z - .05), (x + 1.97, 1.42, z + .05), 'kirmizi')
		s.pipe([(x + 1.8, 1.75, z), (x + 1.8, 2.9, z)], .02, 'siyah', 6)

	def bench(s):
		"""Tezgâh ve alet panosu: her basamakta sağ duvarda, z 1.1..4.1"""
		R, p = s.R, s.p; c = ['pas', 'yesil', 'mavi', 'kirmizi', 'kirmizi', 'antrasit'][p]
		s.bar((R - .7, .86, 1.05), (R - .02, .93, 4.15), 'ahsap' if p < 3 else 'galvaniz', .5, .008)
		s.bar((R - .7, .8, 1.05), (R - .66, .86, 4.15), 'koyu')
		if p < 2:
			for z in (1.1, 2.55, 4.04):
				for x in (R - .66, R - .1): s.bar((x, 0, z), (x + .06, .86, z + .06), 'pas' if p == 0 else 'gri')
			s.bar((R - .66, .25, 1.1), (R - .06, .29, 4.1), 'ahsap2', .5)
			s.put('metal_toolbox', R - .35, 1.6, 1.5, .29, solid=False); s.put('metal_jerrycan_green', R - .35, 2.2, 1.3, .29, solid=False); s.put('oil_tin', R - .4, 3.0, .4, .29, solid=False); s.put('cardboard_box_01', R - .35, 3.6, .1, .29, k=.95, solid=False)
		else:
			for i in range(3):
				z = 1.1 + i; s.bar((R - .64, .06, z), (R - .04, .8, z + .98), c, .5)
				for k in range(4): s.bar((R - .665, .1 + k * .175, z + .04), (R - .64, .255 + k * .175, z + .94), c); s.bar((R - .69, .2 + k * .175, z + .2), (R - .665, .215 + k * .175, z + .78), 'galvaniz')
		s.solid.append([round(R - .75, 2), 1.0, R, 4.2])
		# delikli pano ve asılı aletler
		s.bar((R - .05, 1.15, 1.15), (R - .015, 2.35, 4.05), ['ahsap2', 'krem', 'gri', 'gri', 'antrasit', 'antrasit'][p], .5)
		for z in (1.13, 4.03): s.bar((R - .07, 1.13, z), (R - .01, 2.37, z + .04), 'koyu')
		q = [('pipe_wrench', 1.35, 1.5), ('adjustable_wrench', 1.62, 1.6), ('cross_pein_hammer', 1.95, 1.55), ('combination_wrench', 2.2, 1.6), ('combination_wrench', 2.34, 1.6), ('combination_wrench', 2.48, 1.6), ('pliers', 2.72, 1.62), ('screwdriver', 2.92, 1.6), ('screwdriver', 3.02, 1.6), ('screwdriver', 3.12, 1.6), ('handsaw_wood', 3.6, 1.5)]
		for i, (n, z, y) in enumerate(q):
			if p == 0 and i in (3, 5, 9): continue
			me = bpy.data.meshes['P_' + n]; v = np.array([w.co for w in me.vertices]); d = v.max(0) - v.min(0)
			# en uzun ekseni dik, en incesi duvara
			ax = np.argsort(d); M = Matrix.Identity(4); M.zero(); M[3][3] = 1
			k = {'combination_wrench': 1.3 - (i - 3) * .15}.get(n, 1.15)
			M[2][ax[2]] = k; M[0][ax[0]] = k; M[1][ax[1]] = k
			if np.linalg.det(np.array(M)[:3, :3]) < 0: M[1][ax[1]] = -k
			o = bpy.data.objects.new(n, me.copy()); c0 = (v.max(0) + v.min(0)) / 2
			o.data.transform(Matrix.Translation(G(R - .05 - d[ax[0]] * k / 2 - .01, y + .25, z)) @ M @ Matrix.Translation(-Vector(c0))); bpy.context.collection.objects.link(o); s.items.append(o)
		s.put('bench_vice_01', R - .55, 3.85, -1.57, .93, solid=False)
		s.put('lubricant_spray', R - .17, 1.2, .3, .93, solid=False); s.put('spray_paint_bottles', R - .17, 1.36, .9, .93, solid=False); s.put('oil_tin', R - .2, 3.35, 1.9, .93, solid=False)
		# pano üstünde lamba
		s.bar((R - .42, 2.52, 1.7), (R - .28, 2.57, 3.5), 'koyu'); s.g.box((R - .4, 2.5, 1.75), (R - .3, 2.52, 3.45), 'isik', (1, .86, .66), 1, 'u')
		for z in (1.8, 3.4): s.bar((R - .35, 2.55, z), (R, 2.57, z + .02), 'koyu')
		s.lamp((R - .35, 2.49, 2.6), (.1, 1.7), [7, 9, 14, 16, 16, 16][p], (1, .84, .62))

	def services(s):
		"""Elektrik, boru, kablo"""
		p, R, B, Hh = s.p, s.R, s.B, s.H; e = ['pas', 'gri', 'gri', 'galvaniz', 'galvaniz', 'koyu'][p]
		s.put('power_box_01', L + .06, 4.4, math.pi / 2, 1.35, solid=False); s.pipe([(L + .05, 1.85, 4.4), (L + .05, Hh - .35, 4.4), (L + .05, Hh - .35, B + .2)], .018, e, 6)
		s.pipe([(L + .05, 1.85, 4.5), (L + .05, Hh - .42, 4.5), (L + .05, Hh - .42, F - .1)], .014, e, 6)
		s.put('utility_box_01', L + .3, 6.3, math.pi / 2, 0, .9)
		if p: s.pipe([(L + .09, Hh - .62, F - .2), (L + .09, Hh - .62, B + .12), (R - .1, Hh - .62, B + .12)], .045, 'kirmizi' if p in (2, 3) else e, 10)
		s.put('korean_fire_extinguisher_01', -6.5, 6.95, math.pi, .0, solid=False)
		s.put('security_camera_01', R - .35, F - .3, .8, Hh - .75, solid=False) if p > 1 else None
		if p in (3, 4): # havalandırma kanalı
			z = 4.6; y = Hh - 1.02
			s.pipe([(L + .4, y, z), (R - .4, y, z)], .24, 'galvaniz', 14, .8)
			for x in np.arange(L + 1.4, R - .5, 1.6): s.pipe([(x, y, z), (x + .05, y, z)], .255, 'celik', 14)
			for x in np.arange(L + 2.2, R - .5, 3.2): s.bar((x - .22, y - .27, z - .1), (x + .22, y - .22, z + .1), 'koyu')

	def bed(s):
		R = s.R; z = 6.02
		s.put('vintage_day_bed', R - .95 if s.p > 1 else R - .72, z, 0 if s.p > 1 else math.pi / 2, k=1.0)

	def tyres(s, x, z, n, seed=0):
		r = np.random.default_rng(seed)
		for i in range(n):
			o = s.put('old_tyre', x + r.uniform(-.03, .03), z + r.uniform(-.03, .03), r.uniform(0, 6), solid=False)
			v = np.array([w.co for w in o.data.vertices]); d = v.max(0) - v.min(0)
			if d[2] > .4: o.data.transform(Matrix.Translation(G(x, .1 + i * .185, z)) @ Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Translation(-Vector((v.max(0) + v.min(0)) / 2)))
			else: o.data.transform(Matrix.Translation((0, 0, i * .185)))
		s.solid.append([round(q, 2) for q in (x - .33, z - .33, x + .33, z + .33)])

	def furnish(s):
		p, R, B, Hh = s.p, s.R, s.B, s.H; P = math.pi; put = s.put
		warm, neu, cool = (1, .72, .42), (1, .88, .7), (1, .95, .88)
		s.bench(); s.services(); s.bed()
		if p == 0:
			for x, z in ((-8.2, .6), (-3.6, .9), (-.4, -4.6)):
				put('hanging_industrial_lamp', x, z, .3, Hh - 1.52, 1.0, False); s.lamp((x, Hh - 1.56, z), 0, 210, warm, sphere=.07)
				s.g.box((x - .06, Hh - 1.535, z - .06), (x + .06, Hh - 1.5, z + .06), 'isik', (1, .8, .5), 1)
			# arka duvarda kirli, yarısı tahtalı pencere: içeri soluk gün sızar
			x = -9.4
			s.g.quad((x - .8, 1.9, B + .03), (x + .8, 1.9, B + .03), (x + .8, 2.9, B + .03), (x - .8, 2.9, B + .03), 'isik', (.62, .72, .8), .5)
			for q in (x - .84, x - .02, x + .8): s.bar((q, 1.86, B), (q + .05, 2.95, B + .07), 'ahsap2')
			for y in (1.84, 2.4, 2.92): s.bar((x - .86, y, B), (x + .86, y + .05, B + .07), 'ahsap2')
			for i, (y, t) in enumerate(((1.98, .06), (2.62, -.08))):
				o = s.bar((x - 1.0, y, B + .07), (x + 1.0, y + .2, B + .1), 'ahsap'); o.data.transform(Matrix.Translation(G(x, y, B)) @ Matrix.Rotation(t, 4, 'Y') @ Matrix.Translation(-G(x, y, B)))
			s.lamp((x, 2.4, B + .12), (1.5, .9), 26, (.72, .85, 1)); s.lamps[-1].rotation_euler = (P / 2 - .5, 0, P)
			put('worn_metal_rack', -11.45, -6.75, 0); put('cardboard_box_01', -11.5, -6.75, .2, 1.27, solid=False); put('oil_tin', -11.2, -6.7, .7, .73, solid=False); put('metal_toolbox', -11.5, -6.7, .1, .73, solid=False)
			s.tyres(-7.9, -6.8, 5, 1); s.tyres(-7.2, -6.75, 3, 2); put('rusted_wheel_rim_01', -7.2, -6.75, .3, .58, solid=False)
			put('Barrel_01', -4.7, -6.8, .4); put('barrel_03', -4.05, -6.75, 1.4); put('metal_jerrycan_green', -5.35, -6.8, .4); put('wooden_ladder', -6.2, -6.9, 0, 0, 1.45)
			# boşaltılmamış yan bölme: hurda yığını
			put('steel_frame_shelves_03', R - .52, -5.7, -P / 2); put('cardboard_box_01', R - .5, -5.2, .2, 1.27, solid=False); put('cardboard_box_01', R - .5, -6.1, 1.6, 1.27, solid=False); put('metal_toolbox', R - .5, -5.6, 1.2, .68, solid=False); put('cement_bag', R - .5, -6.2, 1.5, .68, solid=False)
			put('old_military_compressor', R - .55, -3.3, .1); put('trashbag', R - .5, -1.9, .4); put('trashbag', R - .4, -1.35, 2.0, k=.85); put('cardboard_box_01', -.1, -6.8, .3, k=1.25); put('cardboard_box_01', .5, -6.75, -.2, k=1.2); put('cardboard_box_01', .15, -6.75, .5, .42, 1.1, False)
			put('wooden_crate_01', -.6, -5.9, .5, k=1.1); put('hand_truck', -1.5, -6.7, 3.0); s.tyres(-.15, -5.2, 2, 5); put('cement_bag', .35, -4.1, .3); put('cement_bag', .4, -4.05, .9, .17, solid=False)
			put('metal_trash_can', -2.35, -6.75, 0); put('plastic_broom', -2.8, -7.0, .2, tilt=(-.12, 0)); put('metal_jerrycan_green', R - .3, .3, 1.7); put('wooden_stool_01', R - 1.0, 2.0, .3, solid=False)
			put('boombox', R - .3, 1.75, -P / 2 - .3, .93, .62, False)
		if p == 1:
			s.tubes([(-9, -4.2), (-9, 2.2), (-4, -4.2), (-4, 2.2), (.4, -3.4)], 44, neu, y=Hh - .5)
			put('worn_metal_rack', -11.45, -6.75, 0); put('cardboard_box_01', -11.5, -6.75, .2, 1.27, solid=False); put('metal_toolbox', -11.4, -6.7, .1, .73, solid=False)
			s.tyres(-7.9, -6.8, 4, 1); put('Barrel_01', -4.75, -6.8, .4); put('metal_jerrycan_green', -5.35, -6.85, .1); put('metal_trash_can', -1.4, -6.75, 0)
			put('old_military_compressor', R - .55, -5.9, 0); put('steel_frame_shelves_03', R - .52, -3.5, -P / 2); put('cardboard_box_01', R - .5, -3.0, .2, .68, solid=False); put('cardboard_box_01', R - .5, -3.9, 1.6, 1.27, solid=False); put('plastic_crate_01', R - .5, -3.4, 1.5, 1.27, solid=False); put('plastic_crate_01', R - .5, -4.3, 1.5, .68, solid=False); put('metal_toolbox', R - .5, -2.7, 1.2, 1.27, solid=False)
			put('hand_truck', -.5, -6.8, 3.0); put('tool_cart', R - .62, -1.0, P / 2); put('plastic_broom', -2.2, -7.0, .2, tilt=(-.12, 0)); put('metal_stool_01', R - 1.05, 2.0, .3, solid=False); put('wall_clock', -6.9, B + .04, 0, 2.6, 1.3, False)
			put('boombox', R - .3, 1.75, -P / 2 - .3, .93, .62, False)
		if p >= 2:
			lc = {2: 'sari', 3: 'kirmizi', 4: 'kirmizi', 5: 'sari'}[p]
			s.lift(-4.6, -9.6, lc)
			if p >= 4: s.lift(5.6, -9.6, lc)
			# usta köşesi: masa, matkap, mengene, dolap (sol arka)
			put('metal_office_desk', -10.8, -11.05, 0); put('drill_press_01', -9.35, -11.15, 0, 0, 1.25); put('metal_toolbox', -11.3, -11.1, .3, .79, solid=False); put('bench_vice_01', -10.3, -10.85, 0, .79, solid=False)
			put('worn_metal_rack', -11.6, -9.4, P / 2); put('cardboard_box_01', -11.6, -9.3, 1.6, 1.27, solid=False); put('spray_paint_bottles', -11.5, -9.7, .4, .73, solid=False); put('oil_tin', -11.6, -9.2, .4, .73, solid=False); put('lubricant_spray', -11.45, -9.5, .4, .73, solid=False)
			put('korean_fire_extinguisher_01', -7.6, -11.4, 0); put('wall_clock', -8.35, B + .04, 0, 2.7, 1.5, False)
			put('portable_welding_cart', -11.4, -7.6, P / 2 + .2)
			put('tool_cart', -1.8, -10.9, 0)
			if p == 2:
				put('steel_frame_shelves_03', 1.0, -11.05, 0); put('steel_frame_shelves_03', 3.5, -11.05, 0)
				for i, x in enumerate((.3, 1.0, 1.6, 2.9, 3.6, 4.2)): put(('cardboard_box_01', 'plastic_crate_01', 'metal_toolbox')[i % 3], x, -11.05, i, .68 if i % 2 else 1.27, solid=False); put('cardboard_box_01', x + .1, -11.05, i * 1.3, 1.27 if i % 2 else .68, solid=False)
				put('old_military_compressor', R - .5, -9.3, 0); put('Barrel_01', R - .4, -7.7, 1); put('barrel_03', R - .4, -7.0, 2); put('metal_trash_can', R - .4, .3, 0)
			if p >= 3:
				# lastik rafı
				x0 = .2; s.solid.append([x0 - .1, -11.6, x0 + 3.5, -10.85])
				for x in (x0, x0 + 3.35):
					for z in (-11.5, -10.95): s.bar((x, 0, z), (x + .05, 2.5, z + .05), 'koyu')
				for y in (.35, 1.1, 1.85):
					for z in (-11.4, -11.05): s.bar((x0, y, z), (x0 + 3.4, y + .05, z + .05), 'koyu')
					for i in range(14 if y > .4 or p > 3 else 9):
						o = put('old_tyre', 0, 0, 0, solid=False); v = np.array([w.co for w in o.data.vertices]); d = v.max(0) - v.min(0); o.data.transform(Matrix.Translation(-Vector((v.max(0) + v.min(0)) / 2)))
						if d[2] < .4: o.data.transform(Matrix.Rotation(P / 2, 4, 'Y'))
						else: o.data.transform(Matrix.Rotation(P / 2, 4, 'Z')) if d[0] > .4 else None
						o.data.transform(Matrix.Translation(G(x0 + .22 + i * .225, y + .33, -11.2)))
				put('old_military_compressor', R - .5, -8.4, 0); put('metal_tool_chest', R - .45, -10.2, -P / 2, 0, 1.55); put('metal_trash_can', R - .4, .3, 0); put('hand_truck', R - 1.3, -11.3, 0)
			put('metal_stool_01', R - 1.05, 2.0, .3, solid=False)
			put('plastic_broom', 2.9 if p == 2 else 4.2, B + .2, .2, tilt=(-.12, 0), solid=False)
		if p in (2, 3):
			n = {2: 3, 3: 4}[p]; X = [L + (i + .5) * (R - L) / n for i in range(n)]
			s.tubes([(x, z) for x in X for z in (-9.2, -4.0, .2, 4.0 if p == 2 else 2.4)], {2: 46, 3: 48}[p], {2: neu, 3: cool}[p], y=Hh - .75)
			put('plastic_monobloc_chair_01', 1.5, 6.6, P); put('plastic_monobloc_chair_01', 2.25, 6.6, P)
		if p == 4:
			for z in (-10, -6.6, -2.2, 1.2, 5.9):
				s.bar((L + .8, Hh - .78, z - .07), (R - .8, Hh - .7, z + .07), 'siyah', .9); s.g.box((L + .85, Hh - .8, z - .045), (R - .85, Hh - .78, z + .045), 'isik', (1, .96, .9), 1, 'u')
				for x in np.arange(L + 2.9, R, 4.2): s.lamp((x, Hh - .81, z), (4.0, .09), 62, cool)
			put('sofa_03', 3.4, 6.5, P); put('plastic_monobloc_chair_01', 5.6, 6.5, P - .3)
		if p == 5:
			for r in range(5):
				for c in range(9):
					o = np.array((L + 1.4 + c * 2.75 + (r % 2) * 1.37, -9.4 + r * 3.3))
					if o[0] > R - 1: continue
					for k in range(6):
						t = [o + np.array((math.cos((k + j - .5) * P / 3), math.sin((k + j - .5) * P / 3))) * 1.02 for j in (0, 1)]; d = (t[1] - t[0]); d /= np.linalg.norm(d); q = np.array((-d[1], d[0])) * .035; y = Hh - .45
						s.g.quad(*[(x, y, z) for x, z in (t[0] - q, t[1] - q, t[1] + q, t[0] + q)], 'isik', (1, 1, 1), 1)
						s.g.quad(*[(x, y, z) for x, z in (t[0] + q, t[1] + q, t[1] - q, t[0] - q)], 'isik', (1, 1, 1), 1)
					s.lamp((o[0], Hh - .46, o[1]), (1.6, 1.6), 46, (.95, .97, 1))
			for x0, x1, z0, z1 in ((L + .02, L + .04, B, F), (R - .04, R - .02, B, F)):
				s.g.box((x0, .24, z0), (x1, .27, z1), 'isik', (.12, .6, 1), 1); 
				for z in np.arange(z0 + 1.5, z1, 3): s.lamp(((x0 + x1) / 2 + (.05 if x0 < 0 else -.05), .26, z), (3, .03), 7, (.15, .6, 1)); s.lamps[-1].rotation_euler = (0, -P / 2 if x0 < 0 else P / 2, 0); s.lamps[-1].rotation_euler = (P / 2, 0, P / 2 if x0 < 0 else -P / 2)
			put('sofa_03', 3.4, 6.5, P); put('sofa_03', 6.6, 6.5, P)

	def build(s):
		clean()
		with bpy.data.libraries.load(OUT + f'/{ATLAS}.blend') as (a, b): b.meshes = [m for m in a.meshes if m.startswith('P_')]
		s.shell(); s.furnish()
		def make(name, M, mats):
			me = bpy.data.meshes.new(name); me.from_pydata([G(*v) for v in M.v], [], M.f)
			for n in mats: me.materials.append(tex_mat(n) if n != 'isik' else glow_mat('isik', (1, 1, 1), 0))
			u = me.uv_layers.new(name='UV'); c = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
			for q, m, uv, col in zip(me.polygons, M.m, M.uv, M.c):
				q.material_index = mats.index(m)
				for l, w in zip(q.loop_indices, uv): u.data[l].uv = w; c.data[l].color = col
			o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
		s.yapi = make('yapi', s.a, sorted(set(s.a.m))); s.isik = make('isik', s.g, ['isik'])
		mt = tex_mat('esya'); bpy.ops.object.select_all(action='DESELECT')
		for o in s.items:
			o.data.materials.clear(); o.data.materials.append(mt); o.select_set(True)
		bpy.context.view_layer.objects.active = s.items[0]; bpy.ops.object.join(); s.esya = bpy.context.view_layer.objects.active; s.esya.name = s.esya.data.name = 'esya'
		# ışık haritası açılımı
		bpy.ops.object.select_all(action='DESELECT'); s.yapi.select_set(True); bpy.context.view_layer.objects.active = s.yapi
		u = s.yapi.data.uv_layers.new(name='ISIK'); s.yapi.data.uv_layers.active = u
		bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
		bpy.ops.uv.smart_project(angle_limit=.8, island_margin=.0025, area_weight=0, correct_aspect=False, scale_to_bounds=False)
		bpy.ops.object.mode_set(mode='OBJECT')
		print('üçgen: yapı', sum(len(q.vertices) - 2 for q in s.yapi.data.polygons), 'eşya', sum(len(q.vertices) - 2 for q in s.esya.data.polygons), 'yüzey', len(s.yapi.data.materials), flush=True)
		sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = SPP; sc.cycles.max_bounces = 6; sc.cycles.sample_clamp_indirect = 6; sc.cycles.caustics_reflective = False
		w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = 0
		sc.view_settings.view_transform = 'Standard'
		# kapı kapalıyken ağızları kapatan düz levha (lamba pişerken ışık kaçmasın)
		s.gate = [];
		for c, wd in OPEN:
			M = Mesh(); M.quad((c + wd, 0, F + .12), (c - wd, 0, F + .12), (c - wd, OH, F + .12), (c + wd, OH, F + .12), 'duz', (.35, .35, .34)); o = make('kepenk', M, ['duz']); s.gate.append(o)
		s.day = []
		for c, wd in OPEN:
			l = bpy.data.lights.new('gun', 'AREA'); l.shape = 'RECTANGLE'; l.size = wd * 2; l.size_y = OH; l.energy = 330; l.color = (1, 1, 1)
			o = bpy.data.objects.new('gun', l); o.location = G(c, OH / 2, F + .24); o.rotation_euler = (math.pi / 2, 0, 0); bpy.context.collection.objects.link(o); s.day.append(o)

	def mode(s, day):
		for o in s.lamps: o.hide_render = day
		for o in s.day: o.hide_render = not day
		for o in s.gate: o.hide_render = day
		s.isik.hide_render = day

	def bake(s, size=1024):
		p = s.p
		if 'yaz' in sys.argv: # ışık zaten pişmiş, yalnız yazılır
			q = np.load(f'{OUT}/{s.ad}.npz'); s.write(q['pos'], q['nor'], dict(q)); return
		sc = bpy.context.scene; res = {}
		me = s.yapi.data
		imgs = {}
		def tex_bake(kind, spp, **k):
			im = bpy.data.images.new(kind, size, size, float_buffer=True, alpha=False)
			for m in me.materials:
				n = m.node_tree.nodes.new('ShaderNodeTexImage'); n.image = im; m.node_tree.nodes.active = n; n.select = True
				u = m.node_tree.nodes.new('ShaderNodeUVMap'); u.uv_map = 'ISIK'; m.node_tree.links.new(u.outputs[0], n.inputs[0])
			bpy.ops.object.select_all(action='DESELECT'); s.yapi.select_set(True); bpy.context.view_layer.objects.active = s.yapi
			sc.cycles.samples = spp; bpy.ops.object.bake(margin=6, margin_type='EXTEND', **k); return arr(im)[..., :3].copy()
		pos = tex_bake('POSITION', 1, type='POSITION')
		nor = tex_bake('NORMAL', 1, type='NORMAL', normal_space='OBJECT') * 2 - 1
		out = []
		for day in (False, True):
			s.mode(day)
			a = tex_bake('gun' if day else 'lamba', SPP, type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'})
			# karıncayı al: konumu ve yönü aynı olan komşularla ortalama
			acc = a.copy(); wt = np.ones(a.shape[:2] + (1,), 'f4'); R = 2
			for dy in range(-R, R + 1):
				for dx in range(-R, R + 1):
					if not (dx or dy): continue
					q = lambda t: np.roll(t, (dy, dx), (0, 1))
					w = np.exp(-(dx * dx + dy * dy) / 4) * np.exp(-((q(pos) - pos) ** 2).sum(2) / .02) * ((q(nor) * nor).sum(2) > .9)
					d = np.abs(q(a) - a).mean(2) / (a.mean(2) + .03); w = (w * np.exp(-(d / .35) ** 2))[..., None].astype('f4')
					acc += q(a) * w; wt += w
			res['l%d' % day] = acc / wt
			# eşya: köşeden
			e = s.esya.data; at = e.color_attributes.new('K%d' % day, 'FLOAT_COLOR', 'POINT'); e.color_attributes.active_color = at
			bpy.ops.object.select_all(action='DESELECT'); s.esya.select_set(True); bpy.context.view_layer.objects.active = s.esya
			sc.cycles.samples = SPP; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, target='VERTEX_COLORS')
			v = np.empty(len(e.vertices) * 4, 'f4'); e.color_attributes['K%d' % day].data.foreach_get('color', v); res['v%d' % day] = v.reshape(-1, 4)[:, :3]
			print('pişti', p, day, flush=True)
		np.savez(f'{OUT}/{s.ad}.npz', pos=pos, nor=nor, **res)
		s.write(pos, nor, res)

	def write(s, pos, nor, res):
		p = s.p; size = pos.shape[0]
		X, Y, Z = pos[..., 0], pos[..., 2], -pos[..., 1]
		dirt = np.ones(X.shape, 'f4'); fl = (nor[..., 2] > .9) & (Y < .05); r = np.random.default_rng(p + 4)
		# zemindeki yağ lekeleri, lastik izleri; duvar dibinde kir
		k = s.kir
		def noise(a, b, f, sd):
			g = np.random.default_rng(sd).random((64, 64)); u, v = (a * f) % 64, (b * f) % 64; i, j = u.astype(int) % 64, v.astype(int) % 64; fu, fv = u % 1, v % 1; fu = fu * fu * (3 - 2 * fu); fv = fv * fv * (3 - 2 * fv); I, J = (i + 1) % 64, (j + 1) % 64
			return (g[i, j] * (1 - fu) + g[I, j] * fu) * (1 - fv) + (g[i, J] * (1 - fu) + g[I, J] * fu) * fv
		n = .5 * noise(X, Z, 1.7, 1) + .3 * noise(X, Z, 4.1, 2) + .2 * noise(X, Z, 9, 3)
		for i in range((26 if p < 3 else 12) if OPEN else 0):
			cx, cz, q = r.uniform(L + 1, s.R - 1), r.uniform(s.B + 1, 6), r.uniform(.12, .55) * (1 if p < 3 else .6)
			if i < p + 2: cx, cz, q = (i - 3) * 3.15 + r.uniform(-.2, .2), r.uniform(-2.6, -1.9), r.uniform(.3, .5)
			d = np.hypot(X - cx, Z - cz) / q + (n - .5) * 1.5; dirt[fl] *= (1 - .62 * k * np.clip(1.15 - d, 0, 1) ** .6)[fl]
		for c, _ in OPEN:
			for e in (-.72, .72):
				w = c + e + .12 * np.sin(Z * .5 + e); m = np.exp(-((X - w) / .1) ** 2) * np.clip((Z + 1.5) / 3, 0, 1); dirt[fl] *= (1 - .3 * k * m * (n * 1.4))[fl]
		dirt[fl] *= (1 - .35 * k * np.clip(n * 1.6 - .55, 0, 1))[fl]
		for cx, cz, q, a in (s.lekeler()[0] if hasattr(s, 'lekeler') else []): # eskimiş yağ: ortası koyu, kenarı dağınık, çevresinde damlalar
			d = np.hypot(X - cx, Z - cz) / q + (n - .5) * 1.7; dm = np.clip((noise(X, Z, 13, 8) - .74) * 9, 0, 1) * np.clip(2.1 - np.hypot(X - cx, Z - cz) / q, 0, 1)
			dirt[fl] *= (1 - np.clip(a * .8 * np.clip((1.15 - d) * 1.1, 0, 1) ** 1.3 + .4 * a * dm, 0, .72))[fl]
		for cx, z0, z1, a in (s.lekeler()[1] if hasattr(s, 'lekeler') else []):
			w = cx + .05 * np.sin(Z * 1.3 + cx); m = np.exp(-((X - w) / .095) ** 4) * np.clip((Z - z0) / 1.2, 0, 1); dirt[fl] *= (1 - a * m * np.clip(n * 1.9 - .2, 0, 1))[fl]
		wl = np.abs(nor[..., 2]) < .3; dirt[wl] *= (1 - .5 * min(1, k + .15) * np.exp(-Y / .22) * (.5 + n))[wl]
		h = noise((X + Z), Y * .12, 5, 7); dirt[wl] *= (1 - .3 * k * np.clip(h * 2 - 1.1, 0, 1) * np.clip(Y / s.H, 0, 1))[wl]
		lum = lambda a: a.mean(-1, keepdims=True)
		ref = np.median(lum(res['l0'])[fl]); gain = .95 / max(ref, 1e-4); dref = np.median(lum(res['l1'])[fl & (Z > (3 if OPEN else 0))]); dg = 1.1 / max(dref, 1e-4)
		print('ışık', ref, 'gün', dref, flush=True)
		# Göz karanlığa ve sarı ışığa alışır: gölgeler açılır, sarının yarısı alınır.
		def soft(a):
			y = np.maximum(lum(a), 1e-5); return (a / y * (1 - .45) + .45) * y ** .72
		enc = lambda a: np.sqrt(np.clip((soft(a) if a.shape[-1] == 3 else a) / 4, 0, 1))
		im = np.concatenate([enc(res['l0'] * gain) * np.sqrt(dirt[..., None]), enc(lum(res['l1']) * dg * dirt[..., None])], 2)
		save(im.astype('f4'), GAME + YER + s.ad + '.png', True)
		e = s.esya.data
		if not OPEN: # kıvrımın dibinde kalan köşe zifiri çıkar: yakındaki aydınlık köşelerden gölge rengi alır
			from scipy.spatial import cKDTree
			co = np.empty(len(e.vertices) * 3, 'f4'); e.vertices.foreach_get('co', co); co = co.reshape(-1, 3); no = np.empty(len(e.vertices) * 3, 'f4'); e.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
			for kk in ('v0', 'v1'):
				v = res[kk] = res[kk].copy(); y = v.mean(1); med = np.median(y[y > y.max() * 1e-3]); ok = np.where(y > med * .45)[0]; bad = np.where(y <= med * .45)[0]
				d, j = cKDTree(co[ok]).query(co[bad], k=14, distance_upper_bound=.55); j = np.minimum(j, len(ok) - 1); w = np.where(np.isfinite(d), np.exp(-(d / .2) ** 2) * (.06 + np.clip((no[ok][j] * no[bad][:, None]).sum(2), 0, 1)), 0); near = (v[ok][j] * w[..., None]).sum(1) / np.maximum(w.sum(1), 1e-6)[:, None]
				v[bad] = np.maximum(v[bad], np.minimum(near, med * 1.3) * .55)
		for q in list(e.color_attributes): e.color_attributes.remove(q)
		c = e.color_attributes.new('Col', 'BYTE_COLOR', 'POINT'); v = np.concatenate([enc(res['v0'] * gain), enc(lum(res['v1']) * dg)], 1).astype('f4')
		c.data.foreach_set('color', v.ravel()); e.color_attributes.active_color = c; e.color_attributes.active_color_index = 0; e.color_attributes.render_color_index = 0; e.update()
		s.yapi.data.color_attributes.active_color = s.yapi.data.color_attributes['Col']
		s.gain = gain
		for o in s.gate + s.day + s.lamps: o.hide_render = False
		bpy.ops.object.select_all(action='DESELECT')
		for o in (s.yapi, s.esya, s.isik): o.select_set(True)
		for m in list(s.yapi.data.materials) + list(s.esya.data.materials):
			t = m.node_tree
			for q in list(t.nodes):
				if q.type not in ('BSDF_PRINCIPLED', 'OUTPUT_MATERIAL'): t.nodes.remove(q)
		bpy.ops.export_scene.gltf(filepath=GAME + YER + s.ad + '.glb', use_selection=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_yup=True, export_materials='EXPORT', export_lights=False, export_normals=True, export_tangents=False)
		json.dump([s.solid, float(gain)], open(f'{OUT}/solid_{s.ad[6:] if OPEN else s.ad}.json', 'w'))
		print('yazıldı', p, os.path.getsize(GAME + YER + s.ad + '.glb') // 1024, 'KB', flush=True)

	def shot(s, path, eye, to, w=960, h=540, fov=70, pano=False, spp=48):
		sc = bpy.context.scene; s.mode(False)
		m = s.isik.data.materials[0].node_tree; b = m.nodes['Principled BSDF']; b.inputs['Emission Strength'].default_value = 6
		at = m.nodes.new('ShaderNodeVertexColor'); at.layer_name = 'Col'; m.links.new(at.outputs[0], b.inputs['Emission Color'])
		c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o); sc.camera = o; o.location = G(*eye)
		c.clip_start = .02
		if pano: c.type = 'PANO'; c.panorama_type = 'EQUIRECTANGULAR'; o.rotation_euler = (math.pi / 2, 0, 0)
		else: o.rotation_euler = (G(*to) - G(*eye)).to_track_quat('-Z', 'Y').to_euler(); c.angle = math.radians(fov)
		sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.resolution_percentage = 100; sc.cycles.samples = spp; sc.cycles.use_denoising = True
		f = sc.render.image_settings; f.file_format = 'HDR' if path.endswith('hdr') else ('JPEG' if path.endswith('jpg') else 'PNG'); f.quality = 88
		sc.view_settings.exposure = 0; sc.render.filepath = path; bpy.ops.render.render(write_still=True)

if __name__ == '__main__':
	if WHAT == 'atlas': textures(); atlas()
	elif WHAT == 'kap': textures()
	elif WHAT == 'parca': # depoda tek tek duran eşya; atlası kullanır
		clean(); names = ['cardboard_box_01', 'wooden_crate_01', 'old_tyre', 'metal_toolbox', 'cement_bag', 'metal_jerrycan_green', 'plastic_crate_01', 'wall_clock', 'boombox', 'wooden_stool_01']
		with bpy.data.libraries.load(OUT + '/atlas.blend') as (a, b): b.objects = [n for n in a.objects if n[2:] in names]
		for o in b.objects:
			o.name = o.name[2:]; o.matrix_world = Matrix(); bpy.context.collection.objects.link(o); o.data.materials.clear(); o.data.materials.append(bpy.data.materials.get('esya') or bpy.data.materials.new('esya'))
		bpy.ops.export_scene.gltf(filepath=f'{GAME}/models/garaj/parca.glb', export_yup=True, export_tangents=False)
	elif WHAT == 'son': # yansıma resimleri ve engel listesi
		clean(); solid = []
		for p in range(6):
			if not os.path.exists(f'{OUT}/solid_{p}.json'): solid.append([]); continue
			q, gain = json.load(open(f'{OUT}/solid_{p}.json')); solid.append(q)
			a = arr(bpy.data.images.load(f'{OUT}/pano_{p}.hdr'))[..., :3] * gain; y = np.maximum(a.mean(2, keepdims=True), 1e-5); a = (a / y * .6 + .4) * y ** .85
			save((np.clip(a / 4, 0, 1) ** (1 / 2.2)).astype('f4'), f'{GAME}/env/yansima_salon_{p}.jpg', q=88)
			h, w = a.shape[:2]; b = np.minimum(a, 12).reshape(h // 4, 4, w // 4, 4, 3).mean((1, 3)).astype('f4')
			im = bpy.data.images.new('h', w // 4, h // 4, float_buffer=True); im.pixels.foreach_set(np.concatenate([b, np.ones(b.shape[:2] + (1,), 'f4')], 2).ravel()); im.file_format = 'HDR'; im.filepath_raw = f'{GAME}/env/salon_{p}.hdr'; im.save()
		open(GAME + '/scripts/salon_data.gd', 'w').write('class_name SalonData\n## tools/make_garaj.py üretir: her basamakta yer kaplayan eşya [x0, z0, x1, z1].\nconst SOLID := [\n' + ''.join('\t%s,\n' % json.dumps(q) for q in solid) + ']\n')
	else:
		for p in map(int, WHAT.split(',')):
			s = Salon(p); s.build()
			if SPP <= 24: s.shot(f'{OUT}/k_{p}.png', (-9.5, 1.7, 6.6), (-3.5, 1.3, -3), spp=SPP); s.shot(f'{OUT}/k_{p}b.png', (-10.5, 1.9, -5.5), (-1, 1.2, 4), spp=SPP); continue
			if 'yaz' not in sys.argv: s.shot(f'{OUT}/pano_{p}.hdr', (-5, 1.5, .8), 0, 1024, 512, pano=True, spp=64)
			s.bake()
