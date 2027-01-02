"""Kadın oyuncunun gardırobu: bedenler (Rocketbox, MIT) ve başörtüsü bağlama şekilleri. Her biri yalnız giysidir, oyunda oyuncunun iskeletine takılır.
python -I tools/make_kiyafet.py <Rocketbox/Assets> <game/models/insan> <çalışma klasörü> ad ...   (game/ içinden)
Maskeler: r üst, g alt, b ayakkabı. Kumaşın kendi açıklığı <çalışma klasörü>/giysi.json içine yazılır (Dress.TONS'a elle konur)."""
import sys, json
exec(open("tools/make_dugun.py").read().split("\nfor n in ONLY or WHO")[0])
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
H07 = "Female_Adult_07"
# Üstler ve altlar ayrı ayrıdır, oyuncu istediğini eşler. ad: (beden, üst mü alt mı, özellik)
WEAR = dict(ceket=("Female_Adult_07", "ust", ""), tisort=("Female_Adult_17", "ust", ""), askili=("Female_Adult_03", "ust", ""), vyaka=("Female_Party_01", "ust", ""), kazak=("Female_Adult_02", "ust", ""), kapson=("Female_Adult_12", "ust", ""),
	hirka=("Female_Adult_09", "ust", ""), gomlek=("Female_Adult_15", "ust", ""),
	cizme=("Female_Adult_07", "alt", ""), kot=("Female_Adult_17", "alt", ""), kumas=("Female_Adult_03", "alt", ""), bermuda=("Female_Adult_12", "alt", ""), sort=("Female_Party_02", "alt", ""), etek=("Female_Adult_02", "alt", ""),
	mini=("Female_Party_02", "alt", "mini"), uzun=("Female_Adult_02", "alt", "uzun"),
	salvar=("Female_Adult_03", "alt", "salvar"), elbise=("Female_Party_02", "alt", "elbise"), pardosu=("Female_Adult_15", "alt", "pardosu"), ferace=("Female_Adult_02", "alt", "ferace"))
# etek: (bittiği yükseklik, açılması, üstünü örttüğü beden ya da yok, kemer var mı)
SKIRT = dict(mini=(.70, .022, None, 0), uzun=(.10, .16, None, 0), elbise=(.50, .085, "Female_Party_01", 1), pardosu=(.36, .05, "Female_Adult_15", 1), ferace=(.07, .13, "Female_Adult_15", 0))
# Kumaş adasının doku üstündeki yeri: bacakların iç kenarı ve orta alttaki alta ait parça
EDGE = {"Female_Adult_09": .325, "Female_Adult_15": .325, "Female_Party_01": .33, "Female_Party_02": .312}
MID = {"Female_Adult_02": .865, "Female_Adult_12": .83, "Female_Party_02": .80}
def low(f, u, v):
	e = np.minimum(u, 1 - u); return ((v > .5) & (e < EDGE.get(f, .335))) | ((v < .31) & (e < .335) & (e > .185 - .03 * (v < .2))) | (v > MID.get(f, 2))
S_ = 1024; Y, X = np.mgrid[0:S_, 0:S_] / S_; E_ = np.minimum(X, 1 - X)
LIN = lambda a: (a / 255.) ** 2.2
def paint(f, feat):
	b = np.asarray(tex(f, "body", "color").convert("RGB").resize((S_, S_), Image.LANCZOS), "f4"); n = np.asarray(tex(f, "body", "normal").convert("RGB").resize((S_, S_), Image.LANCZOS), "f4")
	g = N.gaussian_filter(b, (2, 2, 0)); skin = (g[..., 0] > 92) & (g[..., 0] - g[..., 2] > 34) & (g[..., 0] - g[..., 1] > 16) & (g[..., 1] - g[..., 2] > 4)
	if f[-8:] == "Adult_06": skin &= ~((g[..., 0] - g[..., 1] < 32) & (g[..., 0] - g[..., 2] > 30))
	if f[-8:] == "Adult_09": skin &= (Y < .30) | (Y > .4)
	hand = (Y < .27) & (E_ < .17); skin |= hand & (b.sum(-1) > 60)
	skin = N.binary_opening(skin, iterations=2); skin = N.binary_dilation(skin, iterations=3)
	foot = (Y < .31) & (E_ < .335) & (E_ > .15) & ~hand; pants = low(f, X, Y) & (Y > .5) & ~skin
	# Ten başın tenine uyar
	h = np.asarray(tex(H07, "head", "color").convert("RGB").resize((S_, S_), Image.LANCZOS), "f4"); want = ten(h, .50, .56, .45, .55); q = skin & (Y > .28) & (Y < .5); q = q if q.sum() > 8000 else hand & skin
	for m, t in ((skin & ((Y < .5) | (E_ > .34)) & ~foot, q), (skin & ~((Y < .5) | (E_ > .34)) | skin & foot, skin & (Y > .6) & (E_ < .33))):
		if t.sum() > 3000: k = np.clip(want / np.median(b[t], 0), .7, 1.35) ** .85; w = N.gaussian_filter(m.astype("f4"), 1.5)[..., None]; b = b * (1 - w) + b * k * w
	if f[-8:] == "Adult_03": # dövme ve bileklik silinir
		for y0, y1, x0, x1 in ((.35, .46, .25, .335), (.28, .5, .045, .08)):
			m = np.zeros((S_, S_), "f4"); m[int(y0 * S_):int(y1 * S_), int(x0 * S_):int(x1 * S_)] = 1; m = N.gaussian_filter(m, 5)[..., None]; mir = b[:, ::-1]; b = b * (1 - m) + mir * m; skin |= m[..., 0] > .4
	shoe = (foot | ((Y > .84) & (E_ < .33)) & (f[-8:] == "Adult_15")) & ~skin; pants &= ~shoe; top = ~skin & ~shoe & ~pants
	return b, n, skin, top, pants, shoe

def masks(top, pants, shoe, b, out):
	a = np.stack([N.gaussian_filter(k.astype("f4"), 1.2) for k in (top, pants, shoe)], -1); Image.fromarray((a * 255).clip(0, 255).astype("u1")).resize((512, 512), Image.LANCZOS).save(out)
	l = LIN(b).mean(-1); lit = b.sum(-1) > 24; return [round(float(np.median(l[m & lit & w_])), 4) if (m & lit & w_).sum() > 500 else .02 for m, w_ in ((top, (Y > .53) & (Y < .74) & (np.abs(X - .5) < .12)), (pants, True), (shoe, True))]

def short_skirt(h, z1, flare, name="etek", over=False, belt=0):
	"""Belden z1 yüksekliğine inen etek."""
	v = surface(h); cy = .01; Z0 = 1.06 if over else 1.02; C = 65; R = 14 if z1 > .5 else 24; AA = np.linspace(-math.pi, math.pi, C)
	def ring(z):
		q = v[np.abs(v[:, 2] - z) < .03]; q = q[np.abs(q[:, 0]) < .24]; t = np.arctan2(q[:, 0], -(q[:, 1] - cy)); d = np.hypot(q[:, 0], q[:, 1] - cy); r = np.array([d[np.abs((t - a + math.pi) % (2 * math.pi) - math.pi) < .28].max() if (np.abs((t - a + math.pi) % (2 * math.pi) - math.pi) < .28).any() else .1 for a in AA]); r[0] = r[-1] = max(r[0], r[-1]); r = N.gaussian_filter1d(r[:-1], 1.5, mode="wrap"); return np.append(r, r[0])
	P, UV = [], []; acc = None
	for i in range(R):
		t = i / (R - 1); z = Z0 + (z1 - Z0) * t; r = ring(max(z, .84)) ; acc = r if acc is None else np.maximum(acc * (1 + .004 * (z > .84)), r); row, uv = [], []
		for j, a in enumerate(AA):
			f = (math.sin(a * 9 + 1.2 * math.sin(a * 2)) * .6 + math.sin(a * 14 + 2) * .4) * (.006 if z1 > .5 else .016) * t; q = acc[j] * (1 if over else .90 + .10 * min(1, t * (3 if z1 > .5 else 9))) + (.009 if over else .005) + (.006 if belt and i in (1, 2) else 0) + flare * t ** 1.2 + f; row.append((math.sin(a) * q, -math.cos(a) * q + cy, z)); uv.append((j / (C - 1) * (2 if z1 > .5 else 3), 1 - t * (.5 if z1 > .5 else 1.5)))
		P.append(row); UV.append(uv)
	if over: P.insert(0, [(x * .90, cy + (y - cy) * .90, z - .004) for x, y, z in P[0]]); UV.insert(0, UV[0])
	P.append([(x * .97, cy + (y - cy) * .97, z + .012) for x, y, z in P[-1]]); UV.append([(u, w + .01) for u, w in UV[-1]]) # kıvrılan kenar
	def w(p, t):
		k = min(.62, max(0, (.94 - p[2]) * (2.2 if z1 > .5 else 1.1))); s = .5 + .5 * max(-1, min(1, p[0] / .12)); return {"Bip01 Pelvis": 1 - k, "Bip01 L Thigh": k * s, "Bip01 R Thigh": k * (1 - s)}
	m = bpy.data.materials.new(name); g = np.random.default_rng(5); base = np.full((512, 512), 1.0); y, x = np.mgrid[0:512, 0:512]
	tw = .5 + .5 * np.sin((x + y) * math.pi / 2.0); base = .86 + .08 * tw + .03 * N.gaussian_filter(g.normal(size=(512, 512)), .8) / .3 + .04 * N.gaussian_filter(g.normal(size=(512, 512)), 24) / .012 * .3
	col = np.array((58, 72, 104.) if z1 > .5 else (74, 66, 92.)) * base[..., None]; Image.fromarray(col.clip(0, 255).astype("u1")).save(f"{W}/{name}.jpg", quality=90); Image.fromarray(bump(tw, .5)).save(f"{W}/{name}_n.jpg", quality=88); mat(m, f"{W}/{name}.jpg", f"{W}/{name}_n.jpg", .85); m.use_backface_culling = False
	return grid("Etek", P, UV, m, w, True), float(np.median(LIN(col).mean(-1)))

def write(name, parts, a):
	for o in parts:
		u = o.data.uv_layers
		while len(u) > 1: u.remove(u[-1])
		u[0].name = "UVMap"; o.parent = a
		for m in [m for m in o.modifiers]: o.modifiers.remove(m)
		o.modifiers.new("a", "ARMATURE").object = a
	for o in parts: # ağırlıksız nokta kalmasın
		free = [v.index for v in o.data.vertices if sum(g.weight for g in v.groups) < .01]; used = {i for q in o.data.polygons for i in q.vertices}
		if free: k = o.vertex_groups.get("Bip01 Pelvis") or o.vertex_groups.get("Bip02 Pelvis") or o.vertex_groups.new(name="Bip01 Pelvis"); k.add(free, 1, "REPLACE"); print("  ağırlıksız", o.name, len(free), len(used), flush=True)
	bpy.ops.object.select_all(action="DESELECT")
	for o in parts: o.select_set(True)
	h = parts[0]; bpy.context.view_layer.objects.active = h; bpy.ops.object.join(); me = h.data; first = {}; remap = {}; live = {p.material_index for p in me.polygons}
	for i, m in sorted(enumerate(me.materials), key=lambda q: q[0] not in live): remap[i] = first.setdefault(m.name.split(".")[0], i)
	for p in me.polygons: p.material_index = remap[p.material_index]
	bpy.ops.object.material_slot_remove_unused()
	for m in list(bpy.data.materials):
		if m.name not in [x.name for x in me.materials]: bpy.data.materials.remove(m)
	for m in me.materials: m.name = m.name.split(".")[0]
	for b_ in a.data.bones: b_.name = b_.name.replace("Bip02", "Bip01")
	for g in h.vertex_groups: g.name = g.name.replace("Bip02", "Bip01")
	for o in list(bpy.data.objects):
		if o not in (a, h): bpy.data.objects.remove(o)
	a.name = "Kemik"; h.name = "Giysi"
	bpy.ops.export_scene.gltf(filepath=f"{OUT}/giysi_{name}.glb", export_animations=False, export_yup=True, export_tangents=False, export_skins=True, export_all_influences=False, export_image_format="AUTO")
	print("TAMAM", name, len(me.polygons), [m.name for m in me.materials], os.path.getsize(f"{OUT}/giysi_{name}.glb") // 1024, "KB", flush=True)

def neck(h, b):
	"""Bedenin boyun deliğini başın göğüs parçasına diker: delik boyun çevresini tam dolanan kenardır, askı kenarları değil."""
	bm = bmesh.new(); bm.from_mesh(h.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); ring = [v.co.copy() for v in bm.verts if v.is_boundary and v.co.z < 1.52 and abs(v.co.x) < .2]; bm.free()
	bm = bmesh.new(); bm.from_mesh(b.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); E = [e for e in bm.edges if e.is_boundary and e.verts[0].co.z > 1.25]; link = {}
	for e in E:
		for v in e.verts: link.setdefault(v, []).append(e.other_vert(v))
	seen, best = set(), None
	for v in link:
		if v in seen: continue
		st, comp = [v], []; seen.add(v)
		while st:
			q = st.pop(); comp.append(q)
			for w in link[q]:
				if w not in seen: seen.add(w); st.append(w)
		ang = {int((math.atan2(q.co.x, q.co.y - .05) + math.pi) / (math.pi / 6)) for q in comp}; r = np.mean([math.hypot(q.co.x, q.co.y - .05) for q in comp]); z = np.mean([q.co.z for q in comp]); print("  delik", len(comp), len(ang), round(r, 3), round(z, 3), flush=True)
		if len(ang) >= 9 and z > 1.36 and (best is None or r < best[0]): best = (r, [q.co.copy() for q in comp])
	bm.free()
	if not best: return
	for v in b.data.vertices:
		if any((v.co - e).length < .001 for e in best[1]): q = min(ring, key=lambda r: (r - v.co).length); v.co = q + (v.co - q) * .06 + V((0, .002 if v.co.y > .03 else -.002, 0))

def wear(name):
	f, half, feat = WEAR[name]; bpy.ops.wm.read_factory_settings(use_empty=True); a, h = load(H07); keep(h, ("bas", "sac")); a2, b = load(f); keep(b, ("govde",))
	if half == "ust" and name not in ("hirka", "gomlek", "kazak", "ceket"): neck(h, b)
	pix = np.asarray(tex(f, "body", "color").convert("RGB").resize((S_, S_)), "f4"); bm = bmesh.new(); bm.from_mesh(b.data); lu = bm.loops.layers.uv[0]; bad = []
	for q in bm.faces:
		u = np.mean([l[lu].uv.x % 1 for l in q.loops]); v = 1 - np.mean([l[lu].uv.y % 1 for l in q.loops]); z = q.calc_center_median()
		dn = z.z < 1.06 and abs(z.x) < .27 and bool(low(f, np.float64(u), np.float64(v))) or z.z < .72
		if half == "alt" and f[-8:] == "Adult_03":
			t = pix[int(v * (S_ - 1)), int(u * (S_ - 1))]; dn &= not (t[0] - t[1] > 18 and t[2] - t[1] > 18) # kuşağın ucu üstte kalır
		if dn != (half == "alt") or (feat in SKIRT and (.45 if feat == "pardosu" else .3) < z.z): bad.append(q)
	if feat in ("mini", "elbise"): bad = [q for q in bad if not (q.calc_center_median().z < (.86 if feat == "mini" else .72) and low(f, np.float64(np.mean([l[lu].uv.x for l in q.loops])), np.float64(1 - np.mean([l[lu].uv.y for l in q.loops]))) and abs(q.calc_center_median().x) < .27)]
	if half == "alt": src = b.copy(); src.data = b.data.copy(); bpy.context.collection.objects.link(src)
	bmesh.ops.delete(bm, geom=bad, context="FACES"); bm.to_mesh(b.data); bm.free()
	if half == "alt" and feat not in SKIRT: # belin üstü uzatılır: kısa üstle arası açık kalmasın
		bm = bmesh.new(); bm.from_mesh(b.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004); E = [e for e in bm.edges if e.is_boundary and min(v.co.z for v in e.verts) > .80 and abs(e.verts[0].co.x) < .22]; Z = .95 if name == "sort" else 1.02; link = {}; good = set()
		for e in E:
			for v in e.verts: link.setdefault(v, []).append(e.other_vert(v))
		for v in link: # yalnız beli dolanan kenar, kumaştaki küçük delik değil
			if v in good: continue
			st, comp = [v], {v}
			while st:
				for w in link[st.pop()]:
					if w not in comp: comp.add(w); st.append(w)
			if max(q.co.x for q in comp) - min(q.co.x for q in comp) > .12: good |= comp
		E = [e for e in E if e.verts[0] in good and e.verts[1] in good]; r = bmesh.ops.extrude_edge_only(bm, edges=E)["geom"]
		for v in [q for q in r if isinstance(q, bmesh.types.BMVert)]: k = max(0, Z - v.co.z); v.co.z = max(v.co.z, Z); v.co.x *= 1 - k * 1.3; v.co.y = .01 + (v.co.y - .01) * (1 - k * 1.5)
		for q in bm.faces: q.smooth = True
		bm.normal_update(); bm.to_mesh(b.data); bm.free()
	if half == "alt": # bel üstün altında kalsın
		for v in b.data.vertices:
			k = min(1, max(0, (v.co.z - (.79 if name == "sort" else .86)) / .07)) * .10; v.co.x *= 1 - k; v.co.y = .01 + (v.co.y - .01) * (1 - k)
	zs = np.array([v.co.z for v in b.data.vertices]); print(name, "z", zs.min().round(3), zs.max().round(3), flush=True)
	c, n, skin, top, pants, shoe = paint(f, feat); out = f"{OUT}/giysi_{name}_maske.png"; info = {"govde": masks(top, pants, shoe, c, out)}
	Image.fromarray(c.clip(0, 255).astype("u1")).save(f"{W}/g_{name}.jpg", quality=89); Image.fromarray(n.clip(0, 255).astype("u1")).save(f"{W}/g_{name}_n.jpg", quality=88)
	for m in b.data.materials:
		if m.name.startswith("govde"): mat(m, f"{W}/g_{name}.jpg", f"{W}/g_{name}_n.jpg", .82); m.name = "govde"
	if feat == "salvar": # bol, bileği toplu yazlık pantolon
		for v in b.data.vertices:
			z = v.co.z; k = math.sin(min(1, max(0, (z - .13) / .75)) * math.pi) ** .45 * .034 if .13 < z < .88 else 0; d = V((v.normal.x, v.normal.y, 0)); v.co += d * (k * (1 + .22 * math.sin(math.atan2(v.co.y, abs(v.co.x) - .1) * 7)))
	parts = [b]
	if feat in SKIRT:
		z1, fl, over, belt = SKIRT[feat]; a4 = None
		if over: a4, o4 = load(over); keep(o4, ("govde",))
		s, l = short_skirt(o4 if over else src, z1, fl, over=bool(over), belt=belt); parts.append(s); info["etek"] = [.02, l, .02]
		if over: bpy.data.objects.remove(o4); bpy.data.objects.remove(a4)
	if half == "alt": bpy.data.objects.remove(src)
	bpy.data.objects.remove(a2); bpy.data.objects.remove(h); write(name, parts, a); return info

# --- Başörtüsü ---
def hood(name):
	bpy.ops.wm.read_factory_settings(use_empty=True); a, h = load(H07); keep(h, ("bas",)); a2, b = load("Female_Adult_09"); keep(b, ("govde",)); a3, b3 = load("Female_Adult_02"); keep(b3, ("govde",)); a5, b5 = load("Female_Adult_15"); keep(b5, ("govde",))
	bm = bmesh.new(); bm.from_mesh(h.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y > .122 and f.calc_center_median().z > 1.40], context="FACES"); bm.to_mesh(h.data); bm.free() # at kuyruğu örtüye sığmaz
	v = np.array([w.co for w in h.data.vertices]); v = v[(v[:, 2] > 1.47)]; c = np.array([0, .032, 1.605]); d = v - c; L = np.linalg.norm(d, axis=1); dn = d / L[:, None]
	def sup(u): # o yönde başın en uzak yeri
		k = np.exp(((dn @ u) - 1) / .012); i = k > .15; return float(np.average(L[i], weights=k[i] * L[i] ** 6)) if i.any() else .1
	TH, R = 72, 30; P, UV = [], []; chin = -.118; face = []
	for j in range(TH + 1): # yüzün açıklığı: alından çeneye oval
		t = j / TH * 2 * math.pi; x = math.sin(t) * .064; z = 1.606 + (math.cos(t) * .062 if math.cos(t) > 0 else math.cos(t) * .106); f = V((x, 0, z)); face.append((x, z))
	bv = BVHTree.FromObject(h, bpy.context.evaluated_depsgraph_get())
	rows = []
	for i in range(R + 1):
		s = i / R; row, uv = [], []
		for j in reversed(range(TH + 1)):
			x, z = face[j]; hit = bv.ray_cast(V((x, -.3, z)), V((0, 1, 0))); y = (hit[0].y if hit[0] else .0); y = min(y, .03) ; e = np.array([x, y, z]) - c; e /= np.linalg.norm(e); ph0 = math.acos(np.clip(-e[1], -1, 1)); t = math.atan2(e[0], e[2]); ph = ph0 + (math.pi - ph0) * s
			u = np.array([math.sin(t) * math.sin(ph), -math.cos(ph), math.cos(t) * math.sin(ph)]); r = sup(u); low = max(0, -u[2] - .35) # çene altı ve ense boyna iner
			r = r * (1 - .25 * low * (i / R)) + .007 + .0025 * math.sin(t * 7 + s * 9) * math.sin(s * math.pi) * (1 if name == "klasik" else .7) + .004 * max(0, math.sin(s * 26 + math.cos(t) * 2)) ** 4 * (s < .35) - (.005 if i == 0 else 0)
			p = c + u * r; row.append(p); uv.append((t / math.pi * 1.5, s * 1.6))
		rows.append(row); UV.append(uv)
	G = np.array(rows); G[1:-1] = N.gaussian_filter(G, (1.1, 1.1, 0), mode=("nearest", "wrap", "nearest"))[1:-1]; G[:, -1] = G[:, 0]; P = [[tuple(q) for q in r] for r in G]
	col, nor = f"{W}/esarp.jpg", f"{W}/esarp_n.jpg"; g = np.random.default_rng(8); y, x = np.mgrid[0:512, 0:512]; wv = (np.sin(x * math.pi / 2) * np.sin(y * math.pi / 2)); Image.fromarray(np.dstack([(238 + 6 * wv + g.normal(0, 2, (512, 512))).clip(0, 255)] * 3).astype("u1")).save(col, quality=88)
	f = np.zeros((512, 512))
	for k in range(7): f += np.sin(2 * math.pi * ((k % 3 + 1) * x / 512 + (k * 2 + 3) * y / 512) + k * 1.7 + 1.1 * np.sin(2 * math.pi * x / 512 * (k % 2 + 1))) / (k + 2)
	Image.fromarray(bump(N.gaussian_filter(f, 2) * 6, 1.0)).save(nor, quality=88); m = bpy.data.materials.new("esarp"); mat(m, col, nor, .8); m.use_backface_culling = False
	def hw(p, t):
		k = min(1, max(0, (1.50 - p[2]) / .06)); return {"Bip01 Head": 1 - k, "Bip01 Neck": k}
	parts = [grid("Ust", P, UV, m, hw, True)]
	# boyun ve omuz: örtü yukarıdan aşağı asılır, altındaki en geniş yeri izler
	deps = bpy.context.evaluated_depsgraph_get(); bodies = [BVHTree.FromObject(q, deps) for q in (b, b3, b5)]; body = bodies[0]; C = 73; AA = np.linspace(-math.pi, math.pi, C); cape = name == "klasik"; RR = 20; rows, UV = [], []; acc = np.full(C, .0)
	for i in range(RR + 1):
		s = i / RR; row, uv, rad, zz = [], [], [], []
		for j, q in enumerate(AA): # q = 0 ön
			front, back, side = max(0, math.cos(q)), max(0, -math.cos(q)), abs(math.sin(q)); end = (1.385 - .05 * front ** 4 if not cape else 1.40 - .125 * front ** 3 - .20 * back ** 2.2); z0 = 1.548 - .030 * front ** 2; z = z0 + .006 * back + (end - z0) * s; cy = .045 + .0 * s; dr = V((math.sin(q), -math.cos(q), 0)); o = V((0, cy, z)); best = 0.0
			for dz in (0, .012):
				for bb in bodies:
					hit = bb.ray_cast(o + dr * .32 + V((0, 0, dz)), -dr, .32)
					if hit[0]: best = max(best, .32 - hit[3])
			if best > (.205 if not cape else .2): best = .205
			base = .054 + .020 * front + .008 * back + .012 * min(1, s * 3); best = max(best, base); rad.append(best); zz.append((z, cy))
		raw = np.array(rad)[:-1]; rad = np.maximum(N.gaussian_filter1d(N.maximum_filter1d(raw, 3, mode="wrap"), 2.2, mode="wrap"), raw); rad = np.append(rad, rad[0]); acc = np.maximum(acc, rad) if i else rad
		for j, q in enumerate(AA):
			fold = (.007 * math.sin(s * 15 - abs(q) * 1.6 + .6 * math.sin(q * 3)) * math.sin(min(1, s * 1.3) * math.pi) + .004 * math.sin(q * 11 + s * 4) * s) * (1.0 if cape else .55); r = acc[j] + (.016 + .012 * max(0, math.cos(q)) * s if cape else .010 + .008 * max(0, math.cos(q)) - .02 * max(0, s - .85)) + fold; z, cy = zz[j]; row.append((math.sin(q) * r, -math.cos(q) * r + cy, z)); uv.append((q / math.pi * 1.5, .2 - s * 1.0))
		rows.append(row); UV.append(uv)
	if cape: rows.append([(x * .96, .045 + (y - .045) * .96, z + .008) for x, y, z in rows[-1]]); UV.append([(u_, v_ - .01) for u_, v_ in UV[-1]])
	def cw(p, t):
		k = min(1, max(0, (1.53 - p[2]) / .09)); g_ = min(1, max(0, (1.45 - p[2]) / .05)); s = max(0, min(.5, (abs(p[0]) - .09) * 4)) * g_; side = "L" if p[0] > 0 else "R"; return {"Bip01 Head": (1 - k) * .6, "Bip01 Neck": (1 - k) * .4 + k * (1 - g_), "Bip01 Spine2": k * g_ * (1 - s), f"Bip01 {side} Clavicle": k * g_ * s}
	parts.append(grid("Boyun", rows, UV, m, cw, True))
	if cape: # çene altında düğüm ve iki ucu
		bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=18, v_segments=12, radius=1)
		for q in bm.verts: x_, y_, z_ = q.co; q.co = V((x_ * .024 * (1 + .12 * math.sin(z_ * 7 + x_ * 3)), -.084 + y_ * .017, 1.452 + z_ * .018 * (1 + .1 * math.sin(x_ * 8))))
		me = bpy.data.meshes.new("dugum"); bm.to_mesh(me); bm.free(); u = me.uv_layers.new(name="UVMap")
		for l in me.loops: co = me.vertices[l.vertex_index].co; u.data[l.index].uv = (co.x * 6, co.z * 6)
		me.materials.append(m); o = bpy.data.objects.new("dugum", me); bpy.context.collection.objects.link(o)
		for p in me.polygons: p.use_smooth = True
		o.vertex_groups.new(name="Bip01 Spine2").add(list(range(len(me.vertices))), 1, "REPLACE"); parts.append(o)
		fr = BVHTree.FromObject(parts[1], bpy.context.evaluated_depsgraph_get())
		for e in (-1, 1):
			rows, UV = [], []
			for i in range(11):
				s = i / 10; w_ = .011 + .034 * s ** .8; cx = e * (.008 + .050 * s); z = 1.447 - .125 * s; row, uv = [], []
				for j in range(9):
					k = j / 8 * 2 - 1; x_ = cx + k * w_; zz_ = z - .030 * s * (e * k) ; hit = fr.ray_cast(V((x_, -.5, zz_)), V((0, 1, 0))); hb = body.ray_cast(V((x_, -.5, zz_)), V((0, 1, 0))); y_ = min([q[0].y for q in (hit, hb) if q[0]] or [-.1]); row.append((x_, y_ - .009 - .007 * math.sin(k * 5 + e + s * 2) * (.4 + s) - .008 * (1 - s), zz_)); uv.append((x_ * 6, zz_ * 6))
				rows.append(row); UV.append(uv)
			parts.append(grid("uc", rows, UV, m, lambda p, t: {"Bip01 Spine2": 1.0}, False))
	for x_ in h.data.materials:
		if x_.name.startswith("bas"): Image.new("RGB", (8, 8), (200, 160, 140)).save(f"{W}/bos.jpg"); mat(x_, f"{W}/bos.jpg", None, .6)
	bpy.data.objects.remove(b); bpy.data.objects.remove(a2); bpy.data.objects.remove(b3); bpy.data.objects.remove(a3); bpy.data.objects.remove(b5); bpy.data.objects.remove(a5); write(name, [h] + parts, a)

p = f"{W}/../giysi.json"
for n in ONLY or list(WEAR) + ["turban", "klasik"]:
	if n in WEAR:
		q = wear(n); import fcntl; f = open(p, "a+"); fcntl.flock(f, fcntl.LOCK_EX); f.seek(0); t = f.read(); d = json.loads(t) if t else {}; d[n] = q; f.seek(0); f.truncate(); f.write(json.dumps(d)); f.close()
	else: hood(n)
