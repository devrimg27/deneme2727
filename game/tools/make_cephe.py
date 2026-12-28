"""Garajın önü: beton saha, duvar dibi sıvası, eski tahta tabela, oluk, lambalar, kablolar. Işığı Cycles ile pişirilir.
Kullanım: python -I tools/make_cephe.py <poly haven klasörü> <çalışma klasörü> <0 eski | 1 orta | 2 yeni | parca> [örnek]
Çıkan: models/garaj/cephe_N.glb + .png (R gök, G güneş, B kir). Orta nokta: garajın ön duvarının dibi, +z sokağa bakar."""
import sys, os, math
ARGS = sys.argv[1:]
sys.argv = [sys.argv[0], ARGS[0], ARGS[1], 'yok'] + ARGS[3:4]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_garaj as mg
from make_garaj import bpy, np, Mesh, Matrix, Vector, G, tex_mat, arr, save, GAME, OUT
import mathutils
SPP = int(ARGS[-1]) if len(ARGS) > 3 else 96
Y0 = .024   # sahanın yeri: yolun iki santim üstü
D = 5.55    # sahanın derinliği (m)
SUN = Vector((-.52, -.46, .72)).normalized()  # güneşe doğru: World.daylight ile aynı (Blender: x, -z, y)

class Cephe(mg.Salon):
	def __init__(s, v):
		s.v = v; s.p = v; s.a = Mesh(); s.t = Mesh(); s.items = []; s.solid = []; s.lamps = []
		import json; s.meta = json.load(open(OUT + '/atlas.json'))
	def build(s):
		mg.clean(); v = s.v; a = s.a
		with bpy.data.libraries.load(OUT + '/atlas.blend') as (q, b): b.meshes = [m for m in q.meshes if m.startswith('P_')]
		if v >= 3: s.doldur()
		else: s.garaj(v, a)
		s.birles()
	def garaj(s, v, a):
		r = np.random.default_rng(11 + v)
		# --- saha: dökülmüş beton anolar, araları derzli ---
		tex = ['zemin_eski', 'zemin_eski', 'zemin'][v]; base = [np.array((.5, .485, .46)), np.array((.56, .55, .53)), np.array((.52, .52, .515))][v]
		X = np.linspace(-7, 7, 6); Z = np.linspace(.06, D, 3); g = .012
		for i in range(5):
			for j in range(2):
				t = base * r.uniform(.9, 1.08); dx, dz = r.uniform(0, 3, 2); x0, x1, z0, z1 = X[i] + g, X[i + 1] - g, Z[j] + g, Z[j + 1] - g
				P = [(x0, Y0, z1), (x1, Y0, z1), (x1, Y0, z0), (x0, Y0, z0)]
				a.quad(*P, tex, t, .0, [((q[0] + dx) / 3.4, (q[2] + dz) / 3.4) for q in P])
		a.quad((-7, Y0 - .006, D), (7, Y0 - .006, D), (7, Y0 - .006, 0), (-7, Y0 - .006, 0), 'duz', (.09, .085, .075))
		# kepenk ağızlarında beton rampa: saha ile garajın zemini arası
		for c in (-4, 1):
			x0, x1 = c - 2.0, c + 2.0
			a.quad((x0, Y0, .62), (x1, Y0, .62), (x1, .15, .0), (x0, .15, .0), tex, base * .92); a.quad((x0, .15, 0), (x1, .15, 0), (x1, .15, -.3), (x0, .15, -.3), tex, base * .85)
			for x, k in ((x0, 1), (x1, -1)):
				q = [(x, Y0, .62), (x, .15, 0), (x, Y0, 0)]; a.quad(*(q + [q[2]] if k > 0 else [q[0], q[2], q[2], q[1]]), 'duz', (.2, .19, .17))
		piers = [(-7.0, -6.05), (-1.95, -1.05), (3.05, 4.15), (5.45, 7.0)]
		if v < 2:
			# duvar dibinde kabarmış sıva, üstünde sac damlalık
			col = [(.86, .82, .74), (.52, .6, .6)][v]; w = ['siva_yikik', 'siva'][v]; top = [.95, 1.1][v]
			for x0, x1 in piers:
				z = .245 if v == 0 else .25
				a.box((x0, Y0, .0), (x1, top, z), w, col, 0, 'dn')
				a.box((x0 - .01, top, .0), (x1 + .01, top + .035, z + .03), 'duz', [(.2, .17, .14), (.12, .14, .15)][v], 0, 'n')
			# saçak oluğu ve iniş borusu
			c = ['pas', 'galvaniz'][v]
			s.pipe([(-7.0, 4.98, .3), (7.0, 4.93, .3)], .075, c, 8, .9)
			for x in (-6.88, 6.86):
				s.pipe([(x, 4.95, .3), (x, 4.7, .33), (x, .35, .33), (x, .2, .45)], .048, c, 9, .7)
				for y in (1.3, 2.6, 3.9): s.bar((x - .07, y, .2), (x + .07, y + .035, .385), 'koyu')
			# kepenk kasalarının önünde boyalı köşebent
			for c0 in (-4, 1):
				for e in (-1, 1): s.bar((c0 + e * 2.03 - .05, Y0, .2), (c0 + e * 2.03 + .05, 3.42, .31), ['yesil', 'camgobegi'][v], .5, .006)
				s.bar((c0 - 2.08, 3.36, .2), (c0 + 2.08, 3.47, .32), ['yesil', 'camgobegi'][v], .5, .006)
		if v == 0:
			# elle çakılmış tahta tabela: her tahta ayrı renk, ayrı boy, hafif eğri
			y = 3.76
			for i in range(5):
				h = r.uniform(.185, .215); x0, x1 = -4.6 + r.uniform(-.14, .1), 4.45 + r.uniform(-.1, .16); t = np.array((.62, .52, .41)) * r.uniform(.72, 1.12); q = r.uniform(-.012, .012); u = r.uniform(0, 1); zz = .30 + r.uniform(0, .012)
				P = [(x0, y - q, zz), (x1, y + q, zz), (x1, y + q + h, zz), (x0, y - q + h, zz)]
				k = 1.6; s.t.quad(*P, 'ahsap', t, 0, [((p[1] - y) / .55 + u, p[0] / k + u) for p in P])
				s.t.quad(P[3], P[2], (x1, y + q + h, zz - .035), (x0, y - q + h, zz - .035), 'ahsap', t * .9); s.t.quad((x0, y - q, zz - .035), (x1, y + q, zz - .035), P[1], P[0], 'ahsap', t * .5)
				s.t.quad((x0, y - q, zz - .035), P[0], P[3], (x0, y - q + h, zz - .035), 'ahsap', t * .7); s.t.quad(P[1], (x1, y + q, zz - .035), (x1, y + q + h, zz - .035), P[2], 'ahsap', t * .7)
				y += h + .012
			for x in (-3.9, 0, 3.8): s.t.box((x - .06, 3.7, .2), (x + .06, 4.84, .262), 'ahsap', (.35, .28, .2), 0, 'n')
		if v < 2:
			# tabela lambaları: kaz boynu boru ve emaye abajur
			for x in ((-2.6, 2.4) if v == 0 else (-3.4, 0, 3.4)):
				s.pipe([(x, 5.02, .2), (x, 5.28, .42), (x, 5.34, .72), (x, 5.2, .92)], .017, 'siyah', 6, 2); bm = mg.bmesh.new()
				mg.bmesh.ops.create_cone(bm, cap_ends=False, segments=20, radius1=.17, radius2=.045, depth=.16, matrix=Matrix.Translation(G(x, 5.12, .95)) @ Matrix.Rotation(-.35, 4, 'X'))
				mg.bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.006); s._flat(bm, 'yesil' if v == 0 else 'siyah')
			# elektrik: duvar boyunca giden borular, sigorta kutusu, sarkan kablo
			s.put('power_box_01', 3.45, .27, 0, 1.45, solid=False); s.pipe([(3.36, 1.95, .28), (3.36, 3.62, .28), (6.7, 3.62, .28), (6.7, 4.85, .28)], .014, 'gri', 6); s.pipe([(3.5, 1.95, .28), (3.5, 3.56, .28), (5.9, 3.56, .28)], .011, 'siyah', 6)
			c = [(5.9 + t * 1.0, 3.56 - .16 * math.sin(math.pi * t), .29) for t in np.linspace(0, 1, 7)]; s.pipe(c, .008, 'siyah', 5)
			s.put('exterior_aircon_unit', 6.25, .56, 0, 2.3, .78, False)
			for e in (-.24, .24): s.bar((6.25 + e - .02, 2.5, .22), (6.25 + e + .02, 2.55, .82), 'koyu'); s.pipe([(6.25 + e, 2.2, .26), (6.25 + e, 2.52, .74)], .012, 'koyu', 5)
			s.pipe([(5.86, 2.7, .5), (5.72, 2.66, .3), (5.72, 1.3, .29), (5.72, .3, .29)], .016, 'beyaz', 6)
			s.put('garden_hose_wall_mounted_01', 6.55, .3, 0, 1.2, .8, False)
		s.put('security_camera_01', -6.6, .5, -.5, 3.6, 1.0, False); s.put('security_camera_01', 6.7, .5, .5, 3.9, 1.0, False)
	def birles(s):
		def make(name, M, mats):
			me = bpy.data.meshes.new(name); me.from_pydata([G(*q) for q in M.v], [], M.f)
			for n in mats: me.materials.append(tex_mat(n))
			u = me.uv_layers.new(name='UV'); c = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
			for q, m, uv, col in zip(me.polygons, M.m, M.uv, M.c):
				q.material_index = mats.index(m)
				for l, w in zip(q.loop_indices, uv): u.data[l].uv = w; c.data[l].color = col
			o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
		s.parts = [make('saha', s.a, sorted(set(s.a.m)))]
		if s.t.f: s.parts.append(make('tahta', s.t, sorted(set(s.t.m))))
		mt = tex_mat('esya'); bpy.ops.object.select_all(action='DESELECT')
		for o in s.items:
			o.data.materials.clear(); o.data.materials.append(mt); o.select_set(True)
		bpy.context.view_layer.objects.active = s.items[0]; bpy.ops.object.join(); s.esya = bpy.context.view_layer.objects.active; s.esya.name = s.esya.data.name = 'esya'
		# açılım: saha ile tahtalar aynı haritayı paylaşır
		bpy.ops.object.select_all(action='DESELECT')
		for o in s.parts: o.data.uv_layers.active = o.data.uv_layers.new(name='ISIK'); o.select_set(True)
		bpy.context.view_layer.objects.active = s.parts[0]
		bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
		bpy.ops.uv.smart_project(angle_limit=.8, island_margin=.003, area_weight=0, correct_aspect=False, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
		# çevre: garajın kendisi, iki yandaki dükkânlar, yer (yalnız gölge ve seken ışık için)
		def block(lo, hi, c):
			M = Mesh(); M.box(lo, hi, 'duz', c); return make('cevre', M, ['duz'])
		if s.v >= 3: s.cevre(block)
		else: s.binalar(block)
		s.isikla()
	def binalar(s, block):
		piers = [(-7.0, -6.05), (-1.95, -1.05), (3.05, 4.15), (5.45, 7.0)]; br = (.36, .25, .2)
		for x0, x1 in piers: block((x0, 0, -.6), (x1, 5, .2), br)
		block((-7, 3.42, -.6), (7, 5.0, .2), br); block((-7, 5.0, -.7), (7, 5.15, .26), (.1, .1, .1)); block((4.15, 2.3, -.6), (5.45, 3.5, .2), br); block((4.15, 0, -.6), (5.45, 2.3, -.12), (.15, .16, .17))
		for c in (-4, 1): block((c - 2, 0, -.6), (c + 2, 3.42, -.02), (.25, .2, .17))
		block((-21, 0, -8), (-7.4, 5.4, .3), br); block((7.4, 0, -8), (21, 6.0, .4), (.5, .47, .4)); block((-40, -.3, -1), (40, 0, 40), (.2, .2, .2))
	def isikla(s):
		sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = SPP; sc.cycles.max_bounces = 4
		w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1); s.w = w
		l = bpy.data.lights.new('g', 'SUN'); l.energy = math.pi; l.angle = .012; s.sun = bpy.data.objects.new('g', l); bpy.context.collection.objects.link(s.sun); s.sun.rotation_euler = SUN.to_track_quat('Z', 'Y').to_euler()
		print('üçgen', [sum(len(q.vertices) - 2 for q in o.data.polygons) for o in s.parts + [s.esya]], flush=True)
	def bake(s, size=1024):
		sc = bpy.context.scene; imgs = {}
		def go(kind, spp, **k):
			im = bpy.data.images.new(kind, size, size, float_buffer=True, alpha=False)
			for o in s.parts:
				for m in o.data.materials:
					t = m.node_tree; n = t.nodes.new('ShaderNodeTexImage'); n.image = im; t.nodes.active = n; u = t.nodes.new('ShaderNodeUVMap'); u.uv_map = 'ISIK'; t.links.new(u.outputs[0], n.inputs[0])
			bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in s.parts]; bpy.context.view_layer.objects.active = s.parts[0]
			sc.cycles.samples = spp; bpy.ops.object.bake(margin=6, margin_type='EXTEND', **k); return arr(im)[..., :3].copy()
		pos = go('P', 1, type='POSITION'); nor = go('N', 1, type='NORMAL', normal_space='OBJECT') * 2 - 1
		e = s.esya.data; res = {}
		for sun in (0, 1):
			s.w.node_tree.nodes['Background'].inputs[1].default_value = 0 if sun else 1; s.sun.hide_render = not sun; pf = {'DIRECT'} if sun else {'DIRECT', 'INDIRECT'}
			res[sun] = go('i%d' % sun, 24 if sun else SPP, type='DIFFUSE', pass_filter=pf).mean(2)
			at = e.color_attributes.new('K%d' % sun, 'FLOAT_COLOR', 'POINT'); e.color_attributes.active_color = at
			bpy.ops.object.select_all(action='DESELECT'); s.esya.select_set(True); bpy.context.view_layer.objects.active = s.esya; sc.cycles.samples = SPP
			bpy.ops.object.bake(type='DIFFUSE', pass_filter=pf, target='VERTEX_COLORS'); q = np.empty(len(e.vertices) * 4, 'f4'); at.data.foreach_get('color', q); res[2 + sun] = q.reshape(-1, 4)[:, :3].mean(1)
		# güneş: yalnız gölge kalsın, eğim oyunda hesaplanır
		vis = lambda a, n: np.clip(a / np.maximum(n @ np.array(SUN), .08), 0, 1)
		vn = np.array([q.normal for q in e.vertices]); sun = vis(res[1], nor); vs = vis(res[3], vn)
		gx, gy, gz = pos[..., 0], pos[..., 2], -pos[..., 1]; fl = (nor[..., 2] > .9) & (gy < .2)
		def noise(a, b, f, sd):
			g = np.random.default_rng(sd).random((64, 64)); u, v = (a * f) % 64, (b * f) % 64; i, j = u.astype(int) % 64, v.astype(int) % 64; fu, fv = u % 1, v % 1; fu = fu * fu * (3 - 2 * fu); fv = fv * fv * (3 - 2 * fv); I, J = (i + 1) % 64, (j + 1) % 64
			return (g[i, j] * (1 - fu) + g[I, j] * fu) * (1 - fv) + (g[i, J] * (1 - fu) + g[I, J] * fu) * fv
		k = [.72, .6, .35, .5, .7][s.v]; n = .5 * noise(gx, gz, 1.7, 1) + .3 * noise(gx, gz, 4.1, 2) + .2 * noise(gx, gz, 9.3, 3); kir = np.ones(gx.shape, 'f4'); r = np.random.default_rng(5 + s.v)
		for i in range(11):
			cx, cz, q = r.uniform(-6.6, 6.6), r.uniform(.6, 5.3), r.uniform(.08, .4)
			if i < 5: cx, cz, q = (-4, 1)[i % 2] + r.uniform(-.4, .4), r.uniform(1.6, 3.8), r.uniform(.3, .6)
			d = np.hypot(gx - cx, gz - cz) / q + (n - .5) * 1.7; kir *= 1 - .6 * k * np.clip(1.15 - d, 0, 1) ** .6
		for c in (-4, 1):
			for e_ in (-.74, .74): # girip çıkan lastiklerin izi
				kir *= 1 - .34 * k * np.exp(-((gx - c - e_ - .1 * np.sin(gz * .8 + e_)) / .11) ** 2) * np.clip(1.3 * n + .2, 0, 1)
		kir *= 1 - .42 * k * np.clip(n * 1.7 - .6, 0, 1); kir *= 1 - .45 * k * np.exp(-np.abs(gz) / .3) * (.4 + n) * (s.v < 3)
		# çatlaklar: rastgele yürüyen ince çizgiler
		for i in range([6, 3, 1, 2, 5][s.v]):
			x, z, a_ = r.uniform(-6.5, 6.5), r.uniform(.3, 5.2), r.uniform(0, 6.28)
			for q in range(26):
				x2, z2 = x + math.cos(a_) * .09, z + math.sin(a_) * .09; L2 = .0081; t = np.clip(((gx - x) * (x2 - x) + (gz - z) * (z2 - z)) / L2, 0, 1); d = np.hypot(gx - x - t * (x2 - x), gz - z - t * (z2 - z))
				kir *= 1 - .75 * np.exp(-(d / .0065) ** 2); x, z = x2, z2; a_ += r.normal(0, .2)
		h = noise(gx, gy * .13, 6, 7); wall = np.exp(-(gy - .02) / .25) * .5 * (.5 + n) + .4 * np.clip(h * 2 - 1, 0, 1)
		kir = np.where(fl, kir, 1 - k * np.clip(wall, 0, .8))
		enc = lambda q: np.sqrt(np.clip(q, 0, 1)); save(np.stack([enc(res[0]), sun, kir], 2).astype('f4'), f'{GAME}/models/garaj/cephe_{s.v}.png')
		for q in list(e.color_attributes): e.color_attributes.remove(q)
		c = e.color_attributes.new('Col', 'BYTE_COLOR', 'POINT'); V = np.ones((len(vs), 4), 'f4'); V[:, 0] = enc(res[2]); V[:, 1] = vs; c.data.foreach_set('color', V.ravel()); e.color_attributes.active_color = c; e.color_attributes.render_color_index = 0
		bpy.ops.object.select_all(action='DESELECT')
		for o in s.parts + [s.esya]:
			o.select_set(True)
			if o != s.esya: o.data.color_attributes.active_color = o.data.color_attributes['Col']
			for m in o.data.materials:
				t = m.node_tree
				for q in list(t.nodes):
					if q.type not in ('BSDF_PRINCIPLED', 'OUTPUT_MATERIAL'): t.nodes.remove(q)
		f = f'{GAME}/models/garaj/cephe_{s.v}.glb'
		bpy.ops.export_scene.gltf(filepath=f, use_selection=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_yup=True, export_lights=False, export_tangents=False)
		print('yazıldı', s.v, os.path.getsize(f) // 1024, 'KB', flush=True)

if ARGS[2] == 'yok': pass
elif ARGS[2] == 'parca': # tek tek duran, itilip devrilen eşya
	mg.clean(); N = ['cardboard_box_01', 'wooden_crate_01', 'old_tyre', 'metal_toolbox', 'cement_bag', 'metal_jerrycan_green', 'plastic_crate_01', 'wall_clock', 'boombox', 'wooden_stool_01', 'Barrel_01', 'barrel_03', 'plastic_monobloc_chair_01', 'metal_trash_can', 'rusted_wheel_rim_01']
	with bpy.data.libraries.load(OUT + '/atlas.blend') as (a, b): b.objects = [n for n in a.objects if n[2:] in N]
	for o in b.objects:
		o.name = o.name[2:]; o.matrix_world = Matrix(); bpy.context.collection.objects.link(o); o.data.materials.clear(); o.data.materials.append(bpy.data.materials.get('esya') or bpy.data.materials.new('esya'))
	bpy.ops.export_scene.gltf(filepath=f'{GAME}/models/garaj/parca.glb', export_yup=True, export_tangents=False)
else:
	c = Cephe(int(ARGS[2])); c.build(); c.bake()
