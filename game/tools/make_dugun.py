"""Gelin, damat ve çocuk. İnsanlar Rocketbox'tandır (MIT); bütün büyüklerin iskeleti aynıdır, o yüzden damatlığa oyuncunun başı takılır.
Gelinliğin eteği, duvağı ve dantelleri burada çizilir. Blender'ın bpy paketi ister.
python -I tools/make_dugun.py <Rocketbox/Assets> <game/models/insan> <çalışma klasörü> ad ..."""
import bpy, bmesh, sys, os, glob, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as N
A, OUT, W, *ONLY = sys.argv[1:]
# ad: (baş, beden, tür)
WHO = dict(damat=("Male_Adult_20", "Business_Male_02", "damat"), damat_emre=("Male_Adult_06", "Business_Male_03", "damat"),
	gelin_elif=("Female_Adult_05", "Female_Adult_17", "gelin"), gelin_kadin=("Female_Adult_07", "Female_Adult_17", "gelin"), gelin_ortulu=("Female_Adult_06", "Female_Adult_06", "ortulu"),
	kiz=("Female_Child_01", "Female_Child_01", "cocuk"), oglan=("Male_Child_01", "Male_Child_01", "cocuk"))

def tex(folder, kind, what):
	f = [p for p in glob.glob(f"{A}/Avatars/*/{folder}/Textures/*") if kind in os.path.basename(p).lower() and what in os.path.basename(p).lower()]
	return Image.open(sorted(f)[0]) if f else None

def load(folder):
	old = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=glob.glob(f"{A}/Avatars/*/{folder}/Export/{folder}.fbx")[0]); new = [o for o in bpy.data.objects if o not in old]
	a = next(o for o in new if o.type == "ARMATURE"); ms = [o for o in new if o.type == "MESH"]; h = next((o for o in ms if "hipoly" in o.name), ms[0])
	for o in new:
		if o not in (a, h): bpy.data.objects.remove(o)
	bpy.ops.object.select_all(action="DESELECT"); a.animation_data_clear()
	for o in (a, h): o.select_set(True)
	bpy.context.view_layer.objects.active = a; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	for m in h.data.materials: k = m.name.lower(); m.name = "bas" if "head" in k else "sac" if "opac" in k else "govde"
	return a, h

def keep(h, kinds):
	bm = bmesh.new(); bm.from_mesh(h.data); bad = [f for f in bm.faces if h.data.materials[f.material_index].name.split(".")[0] not in kinds]
	bmesh.ops.delete(bm, geom=bad, context="FACES"); bm.to_mesh(h.data); bm.free()

def rim(h, zmin):
	"""Boyun deliğinin kenarı."""
	bm = bmesh.new(); bm.from_mesh(h.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); r = [v.co.copy() for v in bm.verts if v.is_boundary and v.co.z > zmin and abs(v.co.x) < .15]; bm.free(); return r

# --- Kumaş ---
def flower(d, x, y, r, a, petals=6, fill=255):
	for i in range(petals):
		t = a + i * 2 * math.pi / petals; cx, cy = x + math.cos(t) * r * .55, y + math.sin(t) * r * .55; q = r * .36
		d.ellipse((cx - q, cy - q, cx + q, cy + q), fill=int(fill * .8), outline=fill, width=max(1, int(r * .08)))
	d.ellipse((x - r * .2, y - r * .2, x + r * .2, y + r * .2), fill=fill)

def lace(w, h, dens, seed, rmin=14, rmax=34, net=0):
	"""Dantel: 0 boş, 255 dolu. dens(u, v) çiçeğin sıklığı."""
	g = np.random.default_rng(seed); im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im)
	if net:
		for i in range(-h, w, net): d.line((i, 0, i + h, h), fill=70); d.line((i + h, 0, i, h), fill=70)
	got = []
	for _ in range(16000):
		x, y = g.uniform(0, w), g.uniform(0, h); r = g.uniform(rmin, rmax)
		if g.random() > dens(x / w, y / h) or any((x - a) ** 2 + (y - b) ** 2 < (r + c) ** 2 * .8 for a, b, c in got): continue
		got.append((x, y, r))
		for dx in (-w, 0, w):
			flower(d, x + dx, y, r, g.uniform(0, 6))
			for s in (-1, 1): # kıvrık dal ve yaprak
				t = g.uniform(0, 6.28); p = [(x + dx + math.cos(t + s * k * .22) * r * (1 + k * .22), y + math.sin(t + s * k * .22) * r * (1 + k * .22)) for k in range(6)]
				d.line(p, fill=190, width=3); q = r * .2; d.ellipse((p[-1][0] - q, p[-1][1] - q * .7, p[-1][0] + q, p[-1][1] + q * .7), fill=220)
	return np.asarray(im.filter(ImageFilter.GaussianBlur(.8)), "f4") / 255

def bump(h, k):
	gy, gx = np.gradient(N.gaussian_filter(h, .8) * k); n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return (n * 127.5 + 127.5).clip(0, 255).astype("u1")

def white(rgb, mask, tint=(246, 241, 232)):
	"""Kumaşın kırışıkları kalır, rengi gelinlik beyazı olur."""
	l = rgb.mean(-1); big = N.gaussian_filter(l * mask, 40) / np.maximum(N.gaussian_filter(mask.astype("f4"), 40), .02); s = np.clip(.97 + .42 * (l / np.maximum(big, 1) - 1), .72, 1.06)
	return np.asarray(tint, "f4") * s[..., None]

def ten(im, y0, y1, x0, x1):
	a = im[int(y0 * 1024):int(y1 * 1024), int(x0 * 1024):int(x1 * 1024)].reshape(-1, 3); return np.median(a, 0)

def gown_body(kind, head):
	s = 1024
	if kind == "ortulu":
		b = np.asarray(tex("Female_Adult_06", "body", "color").convert("RGB").resize((s, s), Image.LANCZOS), "f4"); y, x = np.mgrid[0:s, 0:s] / s; e = np.minimum(x, 1 - x)
		foot = (y < .30) & (e < .335); skin = foot & (b[..., 0] > 105) & ~((b[..., 0] - b[..., 2] > 30) & (b[..., 0] - b[..., 1] < 32)); cloth = ~foot
		w = white(b, cloth); L = lace(s, s, lambda u, v: .9 if (.36 < v < .64 and (u < .2 or u > .8)) or (.3 < u < .7 and v > .55) else .05, 3, 12, 24); w = w * (.9 + .1 * L[..., None]) + 9 * L[..., None]
		r = np.where(cloth[..., None], w, b); shoe = foot & ~N.binary_dilation(skin, iterations=2) & (e > .11); r = np.where(shoe[..., None], white(b + 20, shoe), r)
		return r, L * cloth, np.asarray(tex("Female_Adult_06", "body", "normal").convert("RGB").resize((s, s), Image.LANCZOS), "f4")
	b = np.asarray(tex("Female_Adult_17", "body", "color").convert("RGB").resize((s, s), Image.LANCZOS), "f4"); y, x = np.mgrid[0:s, 0:s] / s; e = np.minimum(x, 1 - x)
	green = N.binary_closing((b[..., 1] > b[..., 0] * .98) | ((e > .33) & (np.abs(b[..., 0] - b[..., 2]) < 26)), iterations=2) & (e > .26)
	hole = (np.hypot((x - .5) / .12, (y - .455) / .14) < 1) & (b[..., 0] - b[..., 2] > 34) # yaka içindeki ten
	top = (e > .285) & (y < .86) & ~hole; arm = (y > .27) & (y < .53) & (e <= .285)
	# Ten rengi başınkine uyar
	h = np.asarray(tex(head, "head", "color").convert("RGB").resize((s, s), Image.LANCZOS), "f4"); k = np.array({"Female_Adult_05": ten(h, .50, .56, .45, .55), "Female_Adult_07": ten(h, .50, .56, .45, .55)}[head]) / ten(b, .33, .46, .08, .2); print("ten", head, k.round(2))
	skin = b * np.clip(k, .75, 1.3) ** .45
	w = white(b, top); L = lace(s, s, lambda u, v: 1.0 if (.27 < v < .53 and (u < .3 or u > .7)) else .75 if .5 < v < .68 or .2 < v < .42 else .12, 5, 5, 12, 6)
	c = np.clip(L * 1.25 + .26, 0, .96)[..., None]; sleeve = skin * (1 - c) + np.array((248, 244, 236.)) * c
	r = np.where(top[..., None], w * (.9 + .12 * L[..., None]), np.where(arm[..., None], sleeve, skin))
	shoe = (y < .285) & (e < .345) & (e > .165) & ~((b[..., 0] > 120) & (b[..., 0] - b[..., 2] > 30)); r = np.where(shoe[..., None], white(b + 30, shoe), r)
	return r, L * (top | arm), np.asarray(tex("Female_Adult_17", "body", "normal").convert("RGB").resize((s, s), Image.LANCZOS), "f4")

def mat(m, col, nor=None, rough=.8, alpha=False):
	m.use_nodes = True; t = m.node_tree; t.nodes.clear(); o = t.nodes.new("ShaderNodeOutputMaterial"); b = t.nodes.new("ShaderNodeBsdfPrincipled"); t.links.new(b.outputs[0], o.inputs[0]); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = 0
	i = t.nodes.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(col); t.links.new(i.outputs[0], b.inputs["Base Color"])
	if alpha: t.links.new(i.outputs[1], b.inputs["Alpha"]); m.blend_method = "BLEND"; m.use_backface_culling = False
	if nor: n = t.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(nor); n.image.colorspace_settings.name = "Non-Color"; k = t.nodes.new("ShaderNodeNormalMap"); t.links.new(n.outputs[0], k.inputs[1]); t.links.new(k.outputs[0], b.inputs["Normal"])

def grid(name, P, UV, material, weights, close):
	"""P[satır][sütun] noktalardan ağ; weights(p, satır 0..1) -> {kemik: ağırlık}"""
	R, C = len(P), len(P[0]); me = bpy.data.meshes.new(name); vs = [tuple(p) for r in P for p in r]; fs = []
	for i in range(R - 1):
		for j in range(C - 1): a = i * C + j; fs.append((a, a + C, a + C + 1, a + 1))
	me.from_pydata(vs, [], fs); u = me.uv_layers.new(name="UVMap")
	for l in me.loops: u.data[l.index].uv = UV[l.vertex_index // C][l.vertex_index % C]
	me.materials.append(material); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
	for f in me.polygons: f.use_smooth = True
	if close: # dikiş yerinde yön aynı olsun
		n = np.array([v.normal for v in me.vertices]).reshape(R, C, 3); m = n[:, 0] + n[:, -1]; m /= np.linalg.norm(m, axis=-1, keepdims=True); n[:, 0] = n[:, -1] = m; me.normals_split_custom_set_from_vertices(n.reshape(-1, 3).tolist())
	for i, p in enumerate(vs):
		for b, k in weights(p, (i // C) / (R - 1)).items():
			if k > .001: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i], k, "REPLACE")
	return o

def surface(h, n=60000):
	"""Bedenin yüzeyinden eşit dağılmış noktalar (köşeler seyrektir)."""
	h.data.calc_loop_triangles(); v = np.array([w.co for w in h.data.vertices]); t = np.array([q.vertices for q in h.data.loop_triangles]); A_, B, C = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
	s = np.linalg.norm(np.cross(B - A_, C - A_), axis=1); g = np.random.default_rng(1); i = g.choice(len(t), n, p=s / s.sum()); a, b = g.random((2, n)); f = a + b > 1; a[f], b[f] = 1 - a[f], 1 - b[f]
	return A_[i] + (B[i] - A_[i]) * a[:, None] + (C[i] - A_[i]) * b[:, None]

def skirt(h):
	v = surface(h); cy = .01; Z0 = 1.035; C = 97; R = 22
	def ring(z): # bedenin o yükseklikteki çevresi
		q = v[np.abs(v[:, 2] - z) < .035]; q = q[np.abs(q[:, 0]) < .24]; t = np.arctan2(q[:, 0], -(q[:, 1] - cy)); d = np.hypot(q[:, 0], q[:, 1] - cy); r = []
		for a in np.linspace(-math.pi, math.pi, C): w = np.abs((t - a + math.pi) % (2 * math.pi) - math.pi) < .3; r.append(d[w].max() if w.any() else .12)
		r = np.array(r); r[0] = r[-1] = max(r[0], r[-1]); return N.gaussian_filter1d(r[:-1], 2, mode="wrap")
	waist, hip = ring(1.03), np.maximum(ring(.93), ring(.86)); P, UV = [], []; A_ = np.linspace(-math.pi, math.pi, C)
	for i in range(R):
		t = i / (R - 1); z = Z0 + (.014 - Z0) * t; row, uv = [], []
		for j, a in enumerate(A_):
			k = j % (C - 1); s = min(1, t / .16); s = s * s * (3 - 2 * s); base = waist[k] * (1 - s) + max(hip[k], waist[k]) * s + .008
			r = base + .30 * max(0, t - .10) ** 1.15; fold = (math.sin(a * 11 + 1.3 * math.sin(a * 3)) * .6 + math.sin(a * 17 + 2) * .4) * .030 * min(1, max(0, t - .06) * 1.6); r += fold
			x, y = math.sin(a) * r, -math.cos(a) * r + cy; back = max(0, -math.cos(a)) ** 1.5; y += back * .24 * max(0, t - .45) ** 1.3 / .4 # kısa kuyruk
			row.append((x, y, z)); uv.append((j / (C - 1) * 3, 1 - t))
		P.append(row); UV.append(uv)
	def w(p, t):
		k = .5 * min(1, max(0, t - .12) * 1.5); s = .5 + .5 * max(-1, min(1, p[0] / .16)); return {"Bip01 Spine": max(0, .5 - t * 5), "Bip01 Pelvis": 1 - k - max(0, .5 - t * 5), "Bip01 L Thigh": k * s, "Bip01 R Thigh": k * (1 - s)}
	m = bpy.data.materials.new("etek"); L = lace(1024, 1024, lambda u, q: max(0, (q - .45) / .5) ** 1.3, 9, 14, 40); y = np.mgrid[0:1024, 0:1024][0] / 1024.; u = np.mgrid[0:1024, 0:1024][1] / 1024.
	edge = ((y > .972) & (np.abs(np.sin(u * math.pi * 24)) > (y - .972) / .03)).astype("f4"); L = np.maximum(L, edge * .9)
	col = np.array((240, 234, 224.)) * (.93 + .07 * np.clip(1 - np.abs(y - .1) * .4, 0, 1))[..., None]; col = col * (1 - .8 * L[..., None]) + np.array((254, 251, 246.)) * .8 * L[..., None]
	Image.fromarray(col.clip(0, 255).astype("u1")).save(f"{W}/etek.jpg", quality=88); Image.fromarray(bump(L, 3)).save(f"{W}/etek_n.jpg", quality=86); mat(m, f"{W}/etek.jpg", f"{W}/etek_n.jpg", .62)
	return grid("Etek", P, UV, m, w, True)

def belt(h, C=65):
	v = surface(h); P, UV = [], []
	for i, z in enumerate((1.022, 1.03, 1.062, 1.07)):
		q = v[(np.abs(v[:, 2] - z) < .03) & (np.abs(v[:, 0]) < .22)]; t = np.arctan2(q[:, 0], -(q[:, 1] - .01)); d = np.hypot(q[:, 0], q[:, 1] - .01); A_ = np.linspace(-math.pi, math.pi, C); r = np.array([d[np.abs((t - a + math.pi) % (2 * math.pi) - math.pi) < .3].max() for a in A_]); r[-1] = r[0]
		r = N.gaussian_filter1d(r[:-1], 2, mode="wrap"); r = np.append(r, r[0]) + (.014 if i in (1, 2) else .004); P.append([(math.sin(a) * k, -math.cos(a) * k + .01, z) for a, k in zip(A_, r)]); UV.append([(j / 8, .30 + i * .004) for j in range(C)])
	return grid("Kemer", P[::-1], UV[::-1], bpy.data.materials["etek"], lambda p, t: {"Bip01 Spine": .6, "Bip01 Pelvis": .4}, True)

def veil(h, far):
	"""Duvak: tepeden omuzların arkasına, bele kadar iner."""
	v = np.array([w.co for w in h.data.vertices if w.co.z > 1.5]); top = v[:, 2].max(); cy = v[:, 1].mean(); C, R = 41, 24; P, UV = [], []
	for i in range(R):
		t = i / (R - 1); row, uv = [], []
		for j in range(C):
			u = j / (C - 1) * 2 - 1; a = u * (1.35 + .15 * t) # arkaya doğru yay
			if t < .22: # başın üstü
				k = t / .22; q = k * 1.45; rx, ry = .094 + far, .118 + far; x = math.sin(a) * rx * math.sin(q + .12); y = cy + .012 + math.cos(a) * ry * math.sin(q + .12); z = top - .105 + math.cos(q) * (.108 + far)
			else:
				k = (t - .22) / .78; z0 = top - .105 + math.cos(1.45) * .12; z = z0 - k * (z0 - .72); r = .094 + far + (.155 * min(1, k * 2.6) ** 1.4) + .05 * k; f = math.sin(u * 15 + 1) * .016 * min(1, k * 2); x = math.sin(a) * (r + f); y = cy + .012 + math.cos(a) * (.118 + far + .055 * min(1, k * 2.2) + .06 * k + f) - .03 * math.sin(min(1, k * 1.4) * math.pi) * .4
			row.append((x, y, z)); uv.append((j / (C - 1), 1 - t))
		P.append(row); UV.append(uv)
	s = 1024; y, x = np.mgrid[0:s, 0:s] / s; d = np.minimum(np.minimum(x, 1 - x) * 1.1, 1 - y); L = lace(s, s, lambda u, q: 1.0 if min(u * 1.1, (1 - u) * 1.1, 1 - q) < .075 else .012, 21, 9, 22)
	a = np.clip(.27 + .6 * L + .5 * (d < .012), 0, .95); a[y < .03] = .75; im = np.dstack([np.full((s, s), 250.), np.full((s, s), 247.), np.full((s, s), 241.), a * 255]); Image.fromarray(im.astype("u1")).resize((512, 512), Image.LANCZOS).save(f"{W}/duvak.png")
	m = bpy.data.materials.new("duvak"); mat(m, f"{W}/duvak.png", None, .9, True)
	def w(p, t):
		k = min(1, max(0, (1.50 - p[2]) / .22)); g = min(1, max(0, (1.25 - p[2]) / .3)); return {"Bip01 Head": 1 - k, "Bip01 Spine2": k * (1 - g), "Bip01 Spine": k * g}
	return grid("Duvak", P, UV, m, w, False)

def make(name):
	head, body, kind = WHO[name]; bpy.ops.wm.read_factory_settings(use_empty=True); a, h = load(head); parts = [h]
	if body != head:
		ring = rim(h, 1.3) if kind == "gelin" else None; keep(h, ("bas", "sac")); a2, b = load(body); keep(b, ("govde",))
		if kind == "gelin":
			bm = bmesh.new(); bm.from_mesh(h.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); ring = [v.co.copy() for v in bm.verts if v.is_boundary and v.co.z < 1.52 and abs(v.co.x) < .2]; bm.free()
			edge = rim(b, 1.3)
			for v in b.data.vertices: # boyun kenarı yeni başın boynuna yapışır
				if any((v.co - e).length < .001 for e in edge): q = min(ring, key=lambda r: (r - v.co).length); v.co = q + (q - v.co) * .12
		for m in b.modifiers:
			if m.type == "ARMATURE": m.object = a
		b.parent = a; bpy.data.objects.remove(a2); parts.append(b)
	b = parts[-1]
	if kind in ("gelin", "ortulu"):
		if kind == "gelin": # pantolon gider, ayakkabı kalır
			bm = bmesh.new(); bm.from_mesh(b.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if .16 < f.calc_center_median().z < .84 and abs(f.calc_center_median().x) < .27], context="FACES"); bm.to_mesh(b.data); bm.free()
		new = [skirt(b), belt(b), veil(h, .022 if kind == "gelin" else .018)]
		for o in new: o.parent = a; o.modifiers.new("a", "ARMATURE").object = a
		parts += new
	# dokular
	hi, lo = (2048, 1024) if kind != "cocuk" else (1024, 1024)
	def put(im, f, s, q=88): im.convert("RGBA" if f.endswith("png") else "RGB").resize((s, s), Image.LANCZOS).save(f"{W}/{f}", quality=q); return f"{W}/{f}"
	mats = {}
	for o in parts:
		used = {p.material_index for p in o.data.polygons}
		for m in [m for i, m in enumerate(o.data.materials) if i in used]: mats.setdefault(m.name.split(".")[0], []).append(m)
	hc = tex(head, "head", "color")
	if name == "gelin_ortulu" and os.path.exists(f"{W}/f202_head_color.tga"):
		hc = Image.open(f"{W}/f202_head_color.tga"); e = np.asarray(hc.convert("RGB"), "f4"); k = np.asarray(Image.open(f"{OUT}/ortulu_esarp.png").convert("L").resize(hc.size), "f4")[..., None] / 255; l = e.mean(-1, keepdims=True); hc = Image.fromarray((e * (1 - k) + np.array((250, 246, 238.)) * np.clip(l / 205, .45, 1.02) * k).clip(0, 255).astype("u1"))
	for m in mats["bas"]: mat(m, put(hc, f"{name}_head.jpg", hi), put(tex(head, "head", "normal"), f"{name}_head_n.jpg", 1024), .6)
	if kind in ("gelin", "ortulu"):
		r, L, n = gown_body(kind, head); q = bump(L, 2.2).astype("f4"); n[..., :2] = (n[..., :2] + (q[..., :2] - 127.5)).clip(0, 255); c, n = Image.fromarray(r.clip(0, 255).astype("u1")), Image.fromarray(n.astype("u1"))
	else:
		c, n = tex(body, "body", "color").convert("RGB"), tex(body, "body", "normal")
		if kind == "damat": # el rengi başa uyar, kumaş bir ton açılır ki kıvrımları görünsün
			e = np.asarray(c.resize((1024, 1024), Image.LANCZOS), "f4"); y = np.mgrid[0:1024, 0:1024][0] / 1024.; x = np.mgrid[0:1024, 0:1024][1] / 1024.; hand = (y > .82) & (np.minimum(x, 1 - x) < .25) & (e[..., 0] > 95); ref = np.asarray(tex(head, "body", "color").convert("RGB").resize((1024, 1024)), "f4"); g = ten(ref, .87, .97, .05, .18) / ten(e, .87, .97, .05, .18); print("el", g.round(2))
			e = np.where(hand[..., None], e * np.clip(g, .7, 1.3), np.where((e.max(-1) < 90)[..., None], e * 1.18 + 3, e)); c = Image.fromarray(e.clip(0, 255).astype("u1"))
	for m in mats["govde"]: mat(m, put(c, f"{name}_body.jpg", lo), put(n, f"{name}_body_n.jpg", lo), .82)
	for m in mats.get("sac", []):
		im = tex(head, "opacity", "color").convert("RGBA")
		if name == "gelin_ortulu": e = np.asarray(im, "f4").copy(); l = e[..., :3].mean(-1, keepdims=True); e[..., :3] = np.array((250, 246, 238.)) * np.clip(l / 190, .55, 1.0); im = Image.fromarray(e.clip(0, 255).astype("u1"))
		mat(m, put(im, f"{name}_opacity.png", 512), None, .6, True)
	for o in parts: # birleşince doku yeri kaymasın: hepsinde tek ve aynı adlı katman
		u = o.data.uv_layers
		while len(u) > 1: u.remove(u[-1])
		u[0].name = "UVMap"
	bpy.ops.object.select_all(action="DESELECT")
	for o in parts: o.select_set(True)
	bpy.context.view_layer.objects.active = h; bpy.ops.object.join(); me = h.data
	# aynı adlı malzemeler birleşsin
	first = {}; remap = {}
	live = {p.material_index for p in me.polygons} # başın eski bedeni boş kalır, onu alma
	for i, m in sorted(enumerate(me.materials), key=lambda q: q[0] not in live): remap[i] = first.setdefault(m.name.split(".")[0], i)
	for p in me.polygons: p.material_index = remap[p.material_index]
	h.select_set(True); bpy.ops.object.material_slot_remove_unused()
	for m in list(bpy.data.materials):
		if m.name not in [x.name for x in me.materials]: bpy.data.materials.remove(m)
	for m in me.materials: m.name = m.name.split(".")[0]
	for b_ in a.data.bones: b_.name = b_.name.replace("Bip02", "Bip01")
	for g in h.vertex_groups: g.name = g.name.replace("Bip02", "Bip01")
	a.name = "Kemik"; h.name = "Govde"
	bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_animations=False, export_yup=True, export_tangents=False, export_skins=True, export_all_influences=False, export_image_format="AUTO")
	sp = tex(head, "head", "specular"); sp.convert("L").resize((512, 512), Image.LANCZOS).save(f"{OUT}/{name}_isil.jpg", quality=88)
	print("TAMAM", name, len(me.polygons), [m.name for m in me.materials], os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB", flush=True)

for n in ONLY or WHO: make(n)
