"""Dükkânların içi: yedek parçacı, banka, kafe, kuaför. Blender'da kurulur, ışığı Cycles ile pişirilir (tools/make_garaj.py'nin araçlarıyla).
Kullanım: python -I tools/make_mekan.py <poly haven klasörü> <çalışma klasörü> <atlas|kap|son|parca,banka,kafe,kuafor> [örnek]
Çıkan: models/ic/<ad>.glb + .png, models/ic/esya.jpg, env/mekan_<ad>.hdr, env/yansima_mekan_<ad>.jpg"""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy, bmesh
from mathutils import Matrix, Vector
import make_garaj as g
from make_garaj import SRC, OUT, WHAT, SPP, GAME, G, Mesh, arr, save, clean, lin
P = math.pi
g.OPEN = []; g.ESYA = '/models/ic/esya.jpg'; g.ATLAS = 'mekan'; g.YER = '/models/ic/'
os.makedirs(GAME + '/models/ic', exist_ok=True)
g.PROPS = {'ArmChair_01': (900, 256), 'BarberShopChair_01': (4200, 512), 'CashRegister_01': (3200, 512), 'CoffeeCart_01': (4200, 512), 'CoffeeTable_01': (700, 256), 'bar_chair_round_01': (3600, 256),
	'binder_notebook': (400, 256), 'book_encyclopedia_set_01': (2600, 256), 'brass_pot_01': (500, 256), 'brass_vase_01': (700, 256), 'carrot_cake': (900, 256), 'strawberry_chocolate_cake': (1200, 256), 'croissant': (420, 256),
	'ceramic_vase_01': (600, 256), 'ceramic_vase_02': (600, 256), 'ceramic_vase_03': (600, 256), 'classic_laptop': (1000, 256), 'clipboard': (300, 256), 'dining_chair_02': (3000, 512), 'fancy_picture_frame_01': (300, 256),
	'hanging_picture_frame_01': (300, 256), 'hanging_picture_frame_02': (300, 256), 'hanging_picture_frame_03': (400, 256), 'fire_alarm': (200, 256), 'food_lime_01': (160, 256), 'wooden_bowl_01': (500, 256), 'jug_01': (500, 256),
	'leather_cleaner_can': (240, 256), 'cleaner_tin_01': (240, 256), 'all_purpose_cleaner': (420, 256), 'multi_cleaner_5_litre': (420, 256), 'multi_cleaner_bottle': (360, 256), 'plastic_bottle_gallon': (420, 256), 'plastic_jerrycan': (600, 256), 'oil_tin': (300, 256), 'spray_paint_bottles_02': (300, 256), 'lubricant_spray': (240, 256), 'small_oil_can_01': (500, 256),
	'modern_arm_chair_01': (1500, 512), 'modern_ceiling_lamp_01': (600, 256), 'modern_coffee_table_01': (500, 256), 'potted_plant_04': (4200, 512), 'round_wooden_table_01': (2000, 512), 'security_camera_01': (400, 256),
	'side_table_01': (500, 256), 'sofa_02': (1400, 512), 'standing_chalkboard_01': (700, 256), 'stationery_supplies': (500, 256), 'tea_set_01': (2400, 256), 'throw_pillows_01': (1800, 256), 'tire_pump': (600, 256), 'WetFloorSign_01': (228, 256),
	'wicker_basket_01': (3000, 256), 'wall_clock': (1400, 256), 'wooden_display_shelves_01': (900, 256), 'wooden_bookshelf_worn': (1400, 512), 'old_tyre': (1500, 512), 'rusted_wheel_rim_01': (2600, 512), 'cardboard_box_01': (260, 512), 'metal_toolbox': (700, 256), 'metal_jerrycan_green': (600, 256),
	'metal_trash_can': (700, 256), 'korean_fire_extinguisher_01': (700, 256), 'metal_stool_01': (700, 256), 'vintage_microwave': (700, 256), 'hand_truck': (900, 256), 'office_notepads': (100, 256), 'desk_lamp_arm_01': (900, 256), 'mid_century_lounge_chair': (1500, 512), 'planter_box_01': (700, 256), 'ornate_mirror_01': (500, 256)}
g.TEX.update({'parke': ('herringbone_parquet', (1.05, .98, .9), .85, 2.0), 'mermer': ('', 0, 0, 1.6), 'mermer_yer': ('', 0, 0, 2.4), 'karo': ('', 0, 0, 2.4),
	'ceviz': ('walnut_veneer', (1.12, 1.06, 1.0), .75, 1.7), 'mese': ('oak_veneer_01', (1.15, 1.08, 1.0), .85, 1.7), 'duz_siva': ('', 0, 0, 2.6), 'tugla2': ('brick_wall_006', (1.35, 1.2, 1.1), .8, 2.0)})
YENI = ('parke', 'ceviz', 'mese', 'tugla2')
g.FLAT.update({'altin': 'c9a04e', 'pembe': 'e6aeb6', 'gulkurusu': 'b9707c', 'lacivert': '14305a', 'fildisi': 'efe7d6', 'zeytin': '3d4a34', 'mor': '6f4a78', 'turkuaz': '3f8f96', 'kahve': '3a261a', 'cam': 'a9c4c4', 'porselen': 'f1eee6', 'hardal': 'c08a2a', 'gokmavi': '5f8fb4'})

# --- Baskı: ürün kutuları ve afişler; atlasın son iki satırına (4096x1024) konur ---
def baski():
	from PIL import Image, ImageDraw, ImageFont
	im = Image.new('RGB', (4096, 1024), '#888'); d = ImageDraw.Draw(im); r = np.random.default_rng(11)
	def font(s, w=700):
		f = ImageFont.truetype(GAME + '/fonts/Baloo2.ttf', s); f.set_variation_by_axes([w]); return f
	def fit(t, w, s, x=700):
		while font(s, x).getlength(t) > w: s -= 2
		return font(s, x)
	# 64 kutu: 8 sütun x 8 sıra, 256x128
	names = ['YAĞ FİLTRESİ', 'HAVA FİLTRESİ', 'POLEN FİLTRESİ', 'YAKIT FİLTRESİ', 'FREN BALATASI', 'FREN DİSKİ', 'BUJİ TAKIMI', 'TRİGER SETİ', 'V KAYIŞI', 'SU POMPASI', 'TERMOSTAT', 'AMORTİSÖR', 'ROTBAŞI', 'ROTİL', 'SALINCAK', 'BİLYA', 'DEBRİYAJ SETİ', 'ATEŞLEME BOBİNİ', 'ŞARJ DİNAMOSU', 'MARŞ MOTORU', 'FAR AMPULÜ', 'SİLECEK', 'SİGORTA', 'KRİKO', 'CONTA TAKIMI', 'RADYATÖR HORTUMU', 'AKÜ KUTUP BAŞI', 'KLİMA GAZI', 'ANTİFRİZ', 'MOTOR YAĞI', 'EL FRENİ TELİ', 'ENJEKTÖR']
	brands = ['PARSAN', 'TORKA', 'ANADOL PARÇA', 'YILDIZ OTO', 'KUZEY', 'DEMİRCAN', 'MOTORAL', 'ERSAN']
	pal = [('#d9291c', '#fff'), ('#0f3f8c', '#fff'), ('#f3c316', '#1a1a1a'), ('#1d1f22', '#f3c316'), ('#ffffff', '#b81d18'), ('#0b7a53', '#fff'), ('#f07a13', '#fff'), ('#e9ecef', '#0f3f8c'), ('#7a1420', '#f6e7c8'), ('#2a6fb8', '#fff'), ('#c8b38c', '#33261a'), ('#b9a27a', '#7a1420')]
	for i in range(64):
		x, y = i % 8 * 256, i // 8 * 128; a, b = pal[(i * 5 + i // 8) % len(pal)]; n = names[(i * 7) % 32]; k = brands[(i * 3 + i // 8) % 8]
		d.rectangle((x, y, x + 255, y + 127), fill=a); s = i % 4
		if s == 0: d.polygon([(x + 150, y), (x + 256, y), (x + 256, y + 128), (x + 200, y + 128)], fill=b); t = x + 14
		elif s == 1: d.rectangle((x, y + 88, x + 256, y + 128), fill=b); t = x + 14
		elif s == 2: d.rectangle((x, y, x + 256, y + 14), fill=b); d.rectangle((x, y + 114, x + 256, y + 128), fill=b); t = x + 14
		else: d.ellipse((x + 160, y + 24, x + 240, y + 104), outline=b, width=9); d.ellipse((x + 186, y + 50, x + 214, y + 78), fill=b); t = x + 14
		w = 150 if s in (0, 3) else 226
		d.text((t, y + (14 if s != 2 else 20)), k, font=fit(k, w, 40, 800), fill=b); d.text((t, y + (58 if s == 1 else 62)), n, font=fit(n, w, 25, 600), fill=b)
		if s != 1: d.text((t, y + 88), 'No %d' % r.integers(1000, 99999), font=font(17, 500), fill=b)
	# afişler: 1024 genişlikte iki kare (512), 4 tane x 2 sıra -> x 2048..4096
	def afis(c, bg): x, y = 2048 + c % 4 * 512, c // 4 * 512; d.rectangle((x, y, x + 511, y + 511), fill=bg); return x, y
	def orta(x, y, t, s, c, w=460, h=800): d.text((x + 256, y), t, font=fit(t, w, s, h), fill=c, anchor='mm')
	x, y = afis(0, '#0f2f5e'); d.pieslice((x + 190, y + 250, x + 690, y + 750), 180, 270, fill='#f3c316'); orta(x, y + 80, 'KREDİ', 120, '#ffd45a'); orta(x, y + 165, 'Hemen onay', 58, '#fff', h=600); d.text((x + 30, y + 440), 'Mahalle Bankası', font=font(38, 700), fill='#fff')
	x, y = afis(1, '#f4f6f8'); d.rectangle((x, y, x + 511, y + 110), fill='#0f2f5e'); orta(x, y + 56, 'Günlük faiz', 62, '#fff')
	for i, (a, b) in enumerate((('7 gün', '%8'), ('14 gün', '%13'), ('30 gün', '%21'))): d.text((x + 50, y + 160 + i * 100), a, font=font(58, 600), fill='#17324f'); d.text((x + 460, y + 160 + i * 100), b, font=font(58, 800), fill='#0b7a53', anchor='ra')
	x, y = afis(2, '#1f2a26')
	for i, (a, b) in enumerate((('Çay', '40'), ('Türk kahvesi', '110'), ('Latte', '150'), ('Limonata', '120'), ('Pasta', '190'), ('Tost', '170'))): d.text((x + 36, y + 110 + i * 62), a, font=font(44, 500), fill='#efe9da'); d.text((x + 476, y + 110 + i * 62), b, font=font(44, 600), fill='#e8b85a', anchor='ra')
	orta(x, y + 58, 'MENÜ', 70, '#f6f0e0')
	x, y = afis(3, '#fbf1ef')
	for i, (a, b) in enumerate((('Kesim', '450'), ('Fön', '300'), ('Boya', '1.400'), ('Bakım', '700'), ('Gelin başı', '4.500'))): d.text((x + 40, y + 140 + i * 70), a, font=font(46, 500), fill='#5c3440'); d.text((x + 472, y + 140 + i * 70), b, font=font(46, 700), fill='#a8804a', anchor='ra')
	orta(x, y + 66, 'Fiyat listesi', 70, '#b03558', h=700); d.rectangle((x + 40, y + 112, x + 472, y + 116), fill='#c9a04e')
	x, y = afis(4, '#c8201a'); d.polygon([(x, y + 330), (x + 512, y + 220), (x + 512, y + 512), (x, y + 512)], fill='#17191c'); orta(x, y + 100, 'FREN', 130, '#fff'); orta(x, y + 200, 'hayat kurtarır', 58, '#ffd9a0', h=600); d.ellipse((x + 270, y + 280, x + 480, y + 490), fill='#9aa0a4'); d.ellipse((x + 335, y + 345, x + 415, y + 425), fill='#2a2e31')
	for a in range(24): d.ellipse([x + 375 + 82 * math.cos(a * P / 12) - 5, y + 385 + 82 * math.sin(a * P / 12) - 5, x + 375 + 82 * math.cos(a * P / 12) + 5, y + 385 + 82 * math.sin(a * P / 12) + 5], fill='#2a2e31')
	d.text((x + 24, y + 440), 'TORKA', font=font(54, 800), fill='#fff')
	x, y = afis(5, '#12151a'); d.polygon([(x + 60, y + 512), (x + 256, y + 150), (x + 452, y + 512)], fill='#d99f16'); d.polygon([(x + 120, y + 512), (x + 256, y + 262), (x + 392, y + 512)], fill='#12151a'); orta(x, y + 80, 'MOTOR YAĞI', 90, '#fff'); orta(x, y + 450, '5W-30', 96, '#f3c316')
	x, y = afis(6, '#dfe6e0')
	for i in range(420):
		a, l = r.uniform(-2.7, -.4), r.uniform(40, 190); bx, by = x + 256 + r.normal(0, 26), y + 440; c = [('#466b4a', '#5f8a5c', '#2f4d38')[r.integers(3)], ('#d98a94', '#f0c3c6', '#c65f74')[r.integers(3)]][int(i > 230)]
		ex, ey = bx + math.cos(a) * l * 1.2, by + math.sin(a) * l * 1.9
		if i <= 230: d.line((bx, by, ex, ey), fill=c, width=4)
		else: q = r.uniform(8, 22); d.ellipse((ex - q, ey - q, ex + q, ey + q), fill=c)
	x, y = afis(7, '#e7d9c2')
	for i in range(7): # tepeler
		yy = y + 200 + i * 45; c = ['#c98f62', '#b9794f', '#a56844', '#8a563c', '#6f4637', '#553832', '#3c2a2a'][i]; pts = [(x + u, yy + 34 * math.sin(u / (60 + i * 13) + i * 2) + 14 * math.sin(u / 23 + i)) for u in range(0, 513, 8)]; d.polygon(pts + [(x + 512, y + 512), (x, y + 512)], fill=c)
	d.ellipse((x + 330, y + 70, x + 430, y + 170), fill='#d9694a')
	for a in (0,): d.rectangle((2048, 0, 2048, 1024), fill='#000')
	im.save(OUT + '/baski.png')

def doku():
	"""Mermer, porselen karo ve boyalı sıva: çizilir."""
	n = 1024; r = np.random.default_rng(5); Y, X = np.mgrid[0:n, 0:n] / n
	def gur(f, sd, okt=5): # döşenebilir bulut
		q = np.random.default_rng(sd); t = np.zeros((n, n)); a = 1
		for o in range(okt):
			k = f * 2 ** o; z = q.random((k, k)); u, v = X * k, Y * k; i, j = u.astype(int), v.astype(int); fu, fv = u % 1, v % 1; fu = fu * fu * (3 - 2 * fu); fv = fv * fv * (3 - 2 * fv)
			t += a * ((z[j % k, i % k] * (1 - fu) + z[j % k, (i + 1) % k] * fu) * (1 - fv) + (z[(j + 1) % k, i % k] * (1 - fu) + z[(j + 1) % k, (i + 1) % k] * fu) * fv); a *= .5
		return t / (2 - .5 ** (okt - 1))
	def damar(sd):
		a = gur(2, sd, 6); b = gur(3, sd + 1, 6); v = np.exp(-np.abs(a - .5) / .012) * np.clip(b * 2.4 - .8, 0, 1); w = np.exp(-np.abs(b - .47) / .006) * np.clip(a * 2.6 - .95, 0, 1) * .6; c = gur(3, sd + 2, 5)
		q = .93 - .13 * np.clip(c * 2.2 - .9, 0, 1) - .3 * v - .24 * w; return np.stack([q, q * .995, q * .985], 2)
	yaz = lambda a, ad: save(np.clip(a, 0, 1).astype('f4'), f'{GAME}/models/garaj/kap_{ad}.jpg', q=86)
	m = damar(3); yaz(m, 'mermer')
	def karolu(kare, derz, dr): # 4x4 karo
		k = n // 4; o = np.zeros((n, n, 3))
		for i in range(4):
			for j in range(4):
				t = kare(i * 4 + j); o[i * k:i * k + k, j * k:j * k + k] = t[:k, :k] * r.uniform(.965, 1.03)
		u, v = np.minimum(X * 4 % 1, 1 - X * 4 % 1) * k, np.minimum(Y * 4 % 1, 1 - Y * 4 % 1) * k; d = np.minimum(u, v)[..., None]; o = np.where(d < dr, derz, o * (1 - .12 * np.exp(-(d - dr) / 2.5))); return o
	big = [m, damar(40), damar(80)]; yaz(karolu(lambda i: np.roll(np.rot90(big[i % 3], i // 3), (i * 211, i * 97), (0, 1)), np.array((.62, .61, .59)), 1.6), 'mermer_yer')
	kir = gur(4, 9)[..., None]; ince = r.normal(0, .018, (n, n, 1)); b = np.array((.66, .645, .615)) * (1 + .16 * (gur(6, 21)[..., None] - .5) + ince); yaz(karolu(lambda i: np.roll(b, (i * 131, i * 57), (0, 1)), np.array((.36, .345, .32)), 2.6) * (1 - .22 * np.clip(kir * 2 - .95, 0, 1)), 'karo')
	a = arr(bpy.data.images.load(f'{SRC}/t/painted_plaster_wall_d.jpg'))[..., :3]; q = a.mean(2, keepdims=True); yaz(.9 + (q - q.mean()) * .75 + np.zeros(3), 'duz_siva')

def atlas():
	baski(); g.atlas()
	a = arr(bpy.data.images.load(GAME + g.ESYA))[..., :3].copy(); assert a.shape[0] == g.AH
	b = arr(bpy.data.images.load(OUT + '/baski.png'))[..., :3]; full = np.concatenate([a, b]) ; save(full.astype('f4'), GAME + g.ESYA, q=88)
	for me in bpy.data.meshes: # baskı bölümü eklenince atlas uzadı
		if me.name.startswith('P_'):
			for l in me.uv_layers[0].data: l.uv[1] *= g.AH / (g.AH + BH)
	bpy.ops.wm.save_as_mainfile(filepath=OUT + '/mekan.blend')

# Atlas basıldıktan sonra yükseklik AH + 1024: eşyanın v'si küçülür.
BH = 1024
KUMAS = ()
def UVC(s, c): i = list(g.FLAT).index(c); fx, fy = s.meta['flat']; return ((fx * g.AW + i % 8 * 64 + 32) / g.AW, (fy * g.AH + i // 8 * 64 + 32) / g.AH)
class Mekan(g.Salon):
	def __init__(s, ad, R, H, D):
		g.L, g.F = -R, D
		s.p = 3; s.ad = ad; s.kir = .16; s.a = Mesh(); s.g = Mesh(); s.items = []; s.solid = []; s.lamps = []; s.gun = []
		s.R = R; s.B = -D; s.D = D; s.H = H; s.usta = ad in USTA + AILE; g.ATLAS = 'aile' if ad in AILE else 'atlas' if s.usta else 'mekan'; g.ESYA = '/models/ic/esya_aile.jpg' if ad in AILE else '/models/garaj/esya.jpg' if s.usta else '/models/ic/esya.jpg'; s.meta = json.load(open(OUT + f'/{g.ATLAS}.json')); s.r = np.random.default_rng(sum(map(ord, ad)))
	def _flat(s, bm, color):
		o = g.Salon._flat(s, bm, color)
		if color in KUMAS: # kumaş ve çiçek: köşe köşe oynayan renk mermere benziyor
			for l in o.data.uv_layers[0].data: l.uv = UVC(s, color)
		if s.usta: return o
		for l in o.data.uv_layers[0].data: l.uv[1] *= g.AH / (g.AH + BH)
		return o
	def panel(s, x0, x1, z0, z1, watt, c=(1, .95, .88), y=None):
		"""tavana gömülü ışık"""
		y = y or s.H - .012; s.bar((x0 - .04, y - .02, z0 - .04), (x1 + .04, y + .01, z1 + .04), 'beyaz'); s.g.box((x0, y - .028, z0), (x1, y - .02, z1), 'isik', c, 1, 'u'); s.lamp(((x0 + x1) / 2, y - .035, (z0 + z1) / 2), (x1 - x0, z1 - z0), watt, c)
	def spot(s, x, z, watt, c=(1, .82, .6)):
		y = s.H; s.pipe([(x, y, z), (x, y - .05, z)], .055, 'koyu', 10); s.g.box((x - .035, y - .056, z - .035), (x + .035, y - .05, z + .035), 'isik', c, 1, 'u'); s.lamp((x, y - .07, z), (.08, .08), watt, c, spread=1.9)
	def window(s, x, z, w, h, y, yon, watt=160):
		"""gündüz ışığı: yon 'w','s'"""
		s.gun.append((x, z, w, h, y, yon, watt))
	def disc(s, x, y, z, r, mat, tint, gloss, n=32):
		for i in range(0, n, 2):
			q = [(x + math.cos(-(i + k) * math.tau / n) * r, y + math.sin(-(i + k) * math.tau / n) * r, z) for k in (2, 1, 0)]
			s.a.quad((x, y, z), *q, mat, tint, gloss)
	def ring(s, x, y, z, r, t, c, k=32):
		for i in range(k):
			q = lambda a, e: (x + math.cos(-a * math.tau / k) * e, y + math.sin(-a * math.tau / k) * e, z); s.g.quad(q(i + 1, r), q(i, r), q(i, r + t), q(i + 1, r + t), 'isik', c, 1)
	def quads(s, faces):
		"""[(4 köşe, 4 uv)]: atlasın baskı bölümünden"""
		bm = bmesh.new(); u = bm.loops.layers.uv.new('UV')
		for p, q in faces:
			f = bm.faces.new([bm.verts.new(G(*v)) for v in p])
			for l, w in zip(f.loops, q): l[u].uv = w
		me = bpy.data.meshes.new('d'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('baski', me); o['baski'] = 1; bpy.context.collection.objects.link(o); s.items.append(o); return o
	def kutu(s, x, y, z, w, h, d, i, turn=0.0, yon='s'):
		"""Baskılı karton kutu; yüzü +z."""
		cx, cy = i % 8 * 256, i // 8 * 128
		uv = lambda a, b: ((cx + a) / 4096, (g.AH + BH - cy - b) / (g.AH + BH))
		tall = h > w * 1.15; f = [uv(3, 125), uv(253, 125), uv(253, 3), uv(3, 3)]
		if tall: f = [f[3], f[0], f[1], f[2]]
		e = [uv(4, 20), uv(9, 20), uv(9, 10), uv(4, 10)]
		c, q = math.cos(turn), math.sin(turn); rot = lambda a, b: (x + a * c + b * q, z - a * q + b * c)
		v = lambda a, b, yy: (rot(a, b)[0], yy, rot(a, b)[1]); W, D = w / 2, d / 2
		s.quads([((v(-W, D, y), v(W, D, y), v(W, D, y + h), v(-W, D, y + h)), f), ((v(W, D, y), v(W, -D, y), v(W, -D, y + h), v(W, D, y + h)), e), ((v(-W, -D, y), v(-W, D, y), v(-W, D, y + h), v(-W, -D, y + h)), e), ((v(-W, D, y + h), v(W, D, y + h), v(W, -D, y + h), v(-W, -D, y + h)), e)])
	def afis(s, i, x, y, z, w, h, yon='s', cerceve='koyu'):
		cx, cy = 2048 + i % 4 * 512, i // 4 * 512; k = w / h; a = 256 * min(1, k); b = 256 * min(1, 1 / k)
		uv = lambda p, q: ((cx + 256 + p * (a - 2)) / 4096, (g.AH + BH - cy - 256 + q * (b - 2)) / (g.AH + BH)); f = [uv(-1, -1), uv(1, -1), uv(1, 1), uv(-1, 1)]
		D = {'s': (1, 0, 0, 1), 'e': (0, -1, 1, 0), 'w': (0, 1, -1, 0)}[yon] # sağ yönü, dışa yön
		pt = lambda p, q, o: (x + D[0] * p + D[2] * o, y + q, z + D[1] * p + D[3] * o)
		s.quads([((pt(-w / 2, -h / 2, .022), pt(w / 2, -h / 2, .022), pt(w / 2, h / 2, .022), pt(-w / 2, h / 2, .022)), f)])
		for p0, q0, p1, q1 in ((-w / 2 - .03, -h / 2 - .03, w / 2 + .03, -h / 2), (-w / 2 - .03, h / 2, w / 2 + .03, h / 2 + .03), (-w / 2 - .03, -h / 2, -w / 2, h / 2), (w / 2, -h / 2, w / 2 + .03, h / 2)): s.bar(pt(p0, q0, 0), pt(p1, q1, .035), cerceve)
	def lathe(s, x, y, z, pts, color, seg=12):
		"""torna: [(yarıçap, yükseklik)]"""
		bm = bmesh.new(); R = [[bm.verts.new(G(x + math.cos(t * math.tau / seg) * r, y + h, z - math.sin(t * math.tau / seg) * r)) for t in range(seg)] for r, h in pts]
		for u, w in zip(R, R[1:]):
			for t in range(seg): bm.faces.new((u[t], u[(t + 1) % seg], w[(t + 1) % seg], w[t])).smooth = True
		bm.faces.new(R[-1]); return s._flat(bm, color)
	def sise(s, x, y, z, c, k=1.0, t=0):
		q = [[(.03, 0), (.033, .02), (.033, .13), (.014, .16), (.014, .2)], [(.028, 0), (.028, .15), (.02, .16), (.02, .19), (.012, .195)], [(.042, 0), (.045, .01), (.045, .05), (.046, .051), (.046, .068)], [(.024, 0), (.024, .11), (.01, .125), (.01, .15), (.02, .152), (.02, .162)]][t]
		s.lathe(x, y, z, [(a * k, b * k) for a, b in q], c, 10)
	def raf(s, x0, x1, z, d, ys, dolu=.96, renk='koyu', yon='s', tam=False, son=2.6):
		"""Çelik raf ve üstündeki mallar. yon 's': yüzü +z; 'e': sol duvarda, x0..x1 z ekseni, z duvarın x'i."""
		n0 = len(s.items); m = max(1, round((x1 - x0) / 1.25))
		for i in range(m + 1):
			x = x0 + (x1 - x0) * i / m
			for q in (z, z + d - .035): s.bar((x - .02, 0, q), (x + .02, son, q + .035), renk)
		for j, y in enumerate(ys):
			s.bar((x0, y - .035, z), (x1, y, z + d), renk, .6); s.g if False else None
			top = (ys[j + 1] if j + 1 < len(ys) else son + .25) - y - .07; x = x0 + .05
			while x < x1 - .1:
				i = int(s.r.integers(64)); w = s.r.uniform(.12, .3); w = min(w, x1 - .03 - x)
				if w < .08: break
				if s.r.random() > dolu: x += w; continue
				t = s.r.random()
				if t < .8: # aynı kutudan bir küme: yan yana, üst üste
					h = s.r.uniform(.07, .2); yy = y; k = int(min(s.r.integers(1, 5), max(1, top // h)))
					for a in range(k): s.kutu(x + w / 2, yy, z + d - .02 - .19 + s.r.uniform(-.015, .015), w - .012, h - .004, .36 if d > .4 else d - .05, i, s.r.uniform(-.03, .03)); yy += h
				else:
					nm = ['plastic_bottle_gallon', 'multi_cleaner_5_litre', 'oil_tin', 'plastic_jerrycan', 'leather_cleaner_can', 'spray_paint_bottles_02', 'cleaner_tin_01', 'all_purpose_cleaner'][int(s.r.integers(8))]; mw = s.meta[nm][0] + .02
					if s.meta[nm][1] < top:
						w = 0
						while w < .34 and x + w + mw < x1: s.put(nm, x + w + mw / 2, z + d - .14, s.r.uniform(-.1, .1), y, 1.0, False); w += mw
				x += w + s.r.uniform(.004, .03)
		if yon != 's': # sol/sağ duvara döndür
			M = Matrix.Rotation(P / 2 if yon == 'e' else -P / 2, 4, 'Z')
			for o in s.items[n0:]: o.data.transform(M)
	def yatik(s, ad, x, z, y, turn):
		"""Dik modellenmiş lastiği, jantı yere yatırır."""
		o = s.put(ad, 0, 0, 0, solid=False); v = np.array([w.co for w in o.data.vertices]); d = v.max(0) - v.min(0); M = Matrix.Translation(-Vector((v.max(0) + v.min(0)) / 2)); k = int(np.argmin(d))
		if k != 2: M = Matrix.Rotation(P / 2, 4, 'X' if k == 1 else 'Y') @ M
		o.data.transform(Matrix.Translation(G(x, y + d[k] / 2, z)) @ Matrix.Rotation(turn, 4, 'Z') @ M); return d[k]
	def tyres(s, x, z, n, seed=0):
		r = np.random.default_rng(seed); y = 0
		for i in range(n): y += s.yatik('old_tyre', x + r.uniform(-.03, .03), z + r.uniform(-.03, .03), y, r.uniform(0, 6)) * .97
		s.solid.append([round(q, 2) for q in (x - .33, z - .33, x + .33, z + .33)])
	def saksi(s, x, z, tall=1.1): s.put('potted_plant_04', x, z, x * 3, 0, tall / .27, True)
	# --- kabuk: duvar kuşakları [(alt, üst, malzeme, renk, cila)] ---
	def oda(s, yer, yer_c, yer_g, tavan_c, duvar, arka=None, tavan='duz_siva'):
		a, R, B, F, H = s.a, s.R, s.B, s.D, s.H
		a.quad((-R, 0, F), (R, 0, F), (R, 0, B), (-R, 0, B), yer, yer_c, yer_g); a.quad((-R, H, B), (R, H, B), (R, H, F), (-R, H, F), tavan, tavan_c)
		for x0, z0, x1, z1, k in ((-R, B, R, B, arka or duvar), (R, B, R, F, duvar), (-R, F, -R, B, duvar), (R, F, -R, F, duvar)):
			for lo, hi, m, c, gl in k: a.quad((x0, lo, z0), (x1, lo, z1), (x1, hi, z1), (x0, hi, z0), m, c, gl)
	def silme(s, y, h, t, c, arka=True):
		R, B, F = s.R, s.B, s.D
		for e in (-1, 1): s.bar((e * R, y, B), (e * (R - t), y + h, F), c)
		if arka: s.bar((-R, y, B), (R, y + h, B + t), c)
		s.bar((-R, y, F - t), (R, y + h, F), c)

	def furnish(s): getattr(s, s.ad)()
	def shell(s): pass

	# --- Oto yedek parça ---
	def parca(s):
		R, B, H, D = s.R, s.B, s.H, s.D
		s.oda('karo', (.95, .93, .88), .35, (1, 1, .98), [(0, 1.1, 'duz_siva', (.24, .33, .4), .2), (1.1, H, 'duz_siva', (.95, .92, .84), 0)])
		s.silme(1.08, .05, .02, 'koyu'); s.silme(0, .1, .02, 'koyu')
		for x in np.arange(-R + .6, R, 1.2): s.bar((x - .012, H - .015, B), (x + .012, H, D), 'beyaz')
		for z in np.arange(B + .6, D, 1.2): s.bar((-R, H - .015, z - .012), (R, H, z + .012), 'beyaz')
		for x in (-3.0, -.6, 1.8, 4.2):
			for z in (-2.4, 0.0, 2.4): s.panel(x - .56, x + .56, z - .14, z + .14, 34, (1, .95, .87), H - .02)
		# arka duvar: baştan başa raf; ortada aletlerin sergilendiği dolap (oyun koyar)
		ys = [.12, .55, .98, 1.41, 1.84, 2.27]
		s.raf(-5.1, -1.85, B + .02, .5, ys); s.raf(.85, 5.1, B + .02, .5, ys)
		s.a.box((-1.76, 0, -3.72), (.76, 2.95, -3.68), 'duz', (.16, .18, .2), .2, 'nd')
		for k in range(3): s.a.box((-1.72, .75 + k * .78, -3.68), (.72, .81 + k * .78, -3.02), 'mese', (.9, .85, .8), .3); s.g.box((-1.66, 1.475 + k * .78, -3.1), (.66, 1.485 + k * .78, -3.07), 'isik', (1, .9, .74), 1); s.lamp((-.5, 1.46 + k * .78, -3.1), (2.2, .04), 7, (1, .88, .7))
		for x in (-1.78, .72): s.a.box((x, 0, -3.72), (x + .06, 2.95, -3.0), 'mese', (.85, .8, .74), .3)
		s.a.box((-1.78, 2.95, -3.72), (.78, 3.2, -2.96), 'duz', lin('b81d18'), .3); s.a.box((-1.72, 0, -3.68), (.72, .74, -3.05), 'mese', (.8, .74, .68), .3, 'nd')
		for x in (-1.1, -.5, .1): s.bar((x - .004, .06, -3.055), (x + .004, .7, -3.045), 'koyu'); s.bar((x - .1, .5, -3.045), (x - .06, .62, -3.02), 'galvaniz')
		# sol duvar: raf, önünde lastik ve jantlar
		s.raf(-1.9, 4.2, -R + .02, .45, ys, yon='e', son=2.6) if False else None
		n = len(s.items); s.raf(-2.4, 3.6, -R + .02, .45, ys, .97); M = Matrix.Rotation(P / 2, 4, 'Z')
		for o in s.items[n:]: o.data.transform(M)
		s.solid += [[-R, -4, -R + .5, 2.4]]
		for i, (x, z, k) in enumerate(((-4.15, -3.2, 5), (-3.4, -3.35, 4))): s.tyres(x, z, k, i)
		y = 0
		for i in range(4): y += s.yatik('rusted_wheel_rim_01', -2.55, -3.3, y, i * 1.3)
		# sağ: tezgâh, kasa
		s.a.box((2.0, 0, -2.75), (4.5, .98, -2.15), 'mese', (.75, .68, .6), .3, 'd'); s.a.box((1.92, .98, -2.85), (4.58, 1.03, -2.05), 'duz', (.12, .13, .14), .7)
		s.solid.append([1.9, -2.9, 4.6, -2.0]); s.put('CashRegister_01', 4.0, -2.5, 0, 1.03, .85, False); s.put('clipboard', 2.4, -2.35, .4, 1.03, 1, False); s.put('binder_notebook', 3.05, -2.4, -.2, 1.03, 1, False); s.put('stationery_supplies', 3.4, -2.6, .3, 1.03, 1, False)
		for i in range(4): s.kutu(2.25 + i * .33, .55 if i % 2 else .3, -2.12, .28, .16, .02, 9 + i * 5)
		s.g.box((2.0, .06, -2.145), (4.5, .075, -2.14), 'isik', (1, .75, .4), 1)
		# sağ duvar: kancada kayışlar, silecekler, direksiyon kılıfları
		s.bar((R - .04, .9, -2.0), (R - .015, 2.5, 3.0), 'gri', .6)
		for j in range(3):
			for i in range(9):
				z = -1.75 + i * .54; y = 2.3 - j * .48; c = ['siyah', 'lastik', 'koyu'][(i + j) % 3]; s.pipe([(R - .03, y, z), (R - .16, y, z)], .006, 'celik', 5)
				w = .07 + .03 * ((i * 7 + j) % 3); q = [(R - .1, y - .15 + math.cos(t * P / 6) * .16, z + math.sin(t * P / 6) * w) for t in range(13)]
				if j < 2: s.pipe(q, .011, c, 5); s.pipe([(p[0] + .04, p[1], p[2]) for p in q], .011, c, 5)
				else: s.kutu(z, y - .34, 0, .2, .3, .03, (i * 5 + 3) % 64); o = s.items[-1]; o.data.transform(Matrix.Translation(G(R - .1, 0, 0)) @ Matrix.Rotation(-P / 2, 4, 'Z'))
		# ortada alçak tezgâh: yağ bidonları
		s.a.box((2.9, 0, .4), (4.3, .5, 1.6), 'duz', lin('17324f'), .3, 'd')
		for i in range(5):
			for k in range(3): s.put(('plastic_jerrycan', 'plastic_bottle_gallon', 'multi_cleaner_5_litre')[k], 3.06 + i * .27, .68 + k * .34, 0, .5, 1, False)
		s.solid.append([2.9, .4, 4.3, 1.6]); s.put('korean_fire_extinguisher_01', 4.9, -3.6, 0, 0, 1, False); s.put('cardboard_box_01', 4.7, 2.6, .3, k=1.3); s.put('cardboard_box_01', 4.6, 3.2, -.4, k=1.2); s.put('cardboard_box_01', 4.7, 2.9, .9, .45, 1.1, False); s.put('hand_truck', 4.6, 3.95, P)
		s.put('security_camera_01', 4.8, B + .6, -.7, H - .45, 1, False); s.put('wall_clock', 1.8, B + .55, 0, 2.72, 1.3, False)
		s.afis(4, -R + .0, 2.0, 3.6, .9, .9, 'e'); s.afis(5, R - .0, 1.9, 3.75, .9, .9, 'w'); s.window(0, D, 6, 2.4, 1.5, 's', 260)
	# --- Banka ---
	def banka(s):
		R, B, H, D = s.R, s.B, s.H, s.D
		s.oda('mermer_yer', (.96, .95, .93), .85, (1, 1, 1), [(0, H, 'duz_siva', (.9, .92, .93), 0)], [(0, H, 'duz_siva', (.84, .87, .9), 0)])
		s.silme(0, .12, .025, 'ceviz' if 'ceviz' in g.FLAT else 'kahve')
		# arka duvar: ceviz kaplama, dikey çıtalar, ışıklı şerit
		s.a.box((-4.4, 0, B), (4.4, 3.2, B + .06), 'ceviz', (.8, .72, .66), .25, 'nd')
		for x in list(np.arange(-4.35, -2.2, .075)) + list(np.arange(2.25, 4.4, .075)): s.bar((x, .1, B + .06), (x + .035, 3.15, B + .1), 'ahsap2', 1.2)
		s.a.box((-2.15, 2.1, B + .06), (2.15, 3.05, B + .13), 'duz', lin('12305c'), .5, 'n'); s.g.box((-2.15, 2.07, B + .08), (2.15, 2.09, B + .12), 'isik', (.75, .88, 1), 1); s.lamp((0, 2.05, B + .16), (4.2, .05), 16, (.8, .9, 1))
		s.g.box((-4.4, 3.21, B + .02), (4.4, 3.23, B + .08), 'isik', (1, .86, .66), 1); s.lamp((0, 3.24, B + .16), (8.6, .06), 40, (1, .85, .64)); s.lamps[-1].rotation_euler = (P, 0, 0)
		# asma tavan
		s.a.box((-3.6, H - .16, -1.6), (3.6, H - .1, 2.6), 'duz_siva', (1, 1, 1), 0, 'u'); s.lamp((0, H - .08, .5), (7.4, 4.4), 90, (1, .88, .7)); s.lamps[-1].rotation_euler = (P, 0, 0)
		for x in (-2.4, 0, 2.4):
			for z in (-.6, 1.6): s.panel(x - .55, x + .55, z - .28, z + .28, 42, (1, .97, .93), H - .162)
		for x in (-3.0, -1.0, 1.0, 3.0): s.spot(x, -2.7, 26)
		# banko: üç vezne
		s.a.box((-3.3, 0, -1.85), (3.3, 1.02, -1.2), 'ceviz', (.72, .64, .58), .35, 'd'); s.a.box((-3.45, 1.02, -1.92), (3.45, 1.08, -1.05), 'mermer', (1, 1, 1), .8)
		s.a.box((-3.3, 0, -1.2), (3.3, .1, -1.16), 'duz', (.05, .05, .055), .3, 'nd'); s.g.box((-3.3, .985, -1.19), (3.3, 1.0, -1.17), 'isik', (1, .82, .55), 1); s.lamp((0, .97, -1.13), (6.4, .04), 18, (1, .8, .52))
		for x in np.arange(-3.0, 3.1, .5): s.bar((x - .004, .12, -1.2), (x + .004, .98, -1.194), 'kahve')
		s.solid.append([-3.5, -2.0, 3.5, -1.0])
		for x in (-2.2, 0.0, 2.2):
			mx = x + .55 # ekran veznedara bakar
			s.bar((mx - .27, 1.2, -1.66), (mx + .27, 1.52, -1.635), 'siyah', .5, .006); s.bar((mx - .02, 1.08, -1.68), (mx + .02, 1.25, -1.66), 'koyu'); s.bar((mx - .12, 1.08, -1.75), (mx + .12, 1.09, -1.58), 'koyu')
			s.bar((mx - .2, 1.08, -1.9), (mx + .2, 1.1, -1.8), 'siyah'); s.put('stationery_supplies', x - .62, -1.6, .3, 1.08, 1, False); s.put('office_notepads', x - .3, -1.3, .1, 1.08, .8, False)
			s.bar((x - .13, 1.08, -1.3), (x + .13, 1.2, -1.285), 'galvaniz')
		s.put('desk_lamp_arm_01', -3.1, -1.55, .5, 1.08, .55, False); s.put('ceramic_vase_01', 3.1, -1.5, 0, 1.08, .8, False)
		for i, x in enumerate((-2.2, 2.2)): s.put('mid_century_lounge_chair', x, -2.9, P, 0, .85)
		# kasa kapısı, sıra direkleri, bekleme koltukları
		for x in (-1.8, -.6, .6, 1.8):
			s.lathe(x, 0, .3, [(.16, 0), (.16, .02), (.03, .04), (.022, .06), (.022, .9), (.04, .92), (.04, .97), (.01, 1.0)], 'altin', 14); s.solid.append([x - .15, .15, x + .15, .45])
		for a, b in ((-1.8, -.6), (.6, 1.8)): s.pipe([(a + (b - a) * t / 8, .9 - .16 * math.sin(t * P / 8), .3) for t in range(9)], .02, 'lacivert', 8)
		for z in (-2.6, -1.2, .2): s.put('modern_arm_chair_01', -R + .6, z, P / 2, 0, .95); s.put('modern_arm_chair_01', R - .6, z + .6, -P / 2, 0, .95)
		s.put('side_table_01', -R + .5, 1.25, 0); s.put('ceramic_vase_02', -R + .5, 1.25, 0, .55, .9, False)
		s.saksi(-R + .5, B + .55, 1.35); s.saksi(R - .5, B + .55, 1.35); s.saksi(R - .55, 2.3, 1.2)
		s.afis(0, -R, 1.95, -1.9, 1.15, 1.15, 'e', 'galvaniz'); s.afis(1, -R, 1.95, .1, 1.15, 1.15, 'e', 'galvaniz'); s.afis(7, R, 1.95, -.9, 1.5, 1.0, 'w', 'altin')
		# para makinesi
		s.bar((R - .75, 0, 3.1), (R, 1.75, 3.95), 'lacivert', .5, .03); s.g.quad((R - .76, 1.1, 3.3), (R - .76, 1.1, 3.75), (R - .76, 1.45, 3.75), (R - .76, 1.45, 3.3), 'isik', (.35, .7, 1), 1); s.bar((R - .8, .92, 3.3), (R - .74, 1.0, 3.75), 'gri')
		s.put('security_camera_01', -R + .3, B + .3, .7, H - .45, 1, False); s.put('wall_clock', 3.3, B + .11, 0, 2.45, 1.5, False); s.window(0, D, 8, 2.8, 1.5, 's', 420)
	# --- Züleyha Sare Kafe ---
	def kafe(s):
		R, B, H, D = s.R, s.B, s.H, s.D
		yesil = (.09, .16, .125)
		s.oda('parke', (1, .92, .82), .4, (.95, .92, .86), [(0, 1.1, 'mese', (.16, .27, .21), .2), (1.1, H, 'duz_siva', (.86, .78, .64), 0)], [(0, H, 'tugla2', (1, .92, .85), 0)])
		for e in (-1, 1):
			s.bar((e * R, 1.1, B), (e * (R - .05), 1.16, D), 'ahsap'); s.bar((e * R, 0, B), (e * (R - .025), .14, D), 'zeytin')
			for z in np.arange(B + .5, D, .62): s.bar((e * R, .22, z), (e * (R - .012), 1.0, z + .03), 'zeytin')
		for x in (-3.6, -1.2, 1.2, 3.6): s.a.box((x - .08, H - .2, B), (x + .08, H, D), 'mese', (.6, .48, .36), 0, 'uns')
		# tezgâh: lambri yüz, mermer üst
		s.a.box((-1.5, 0, -1.95), (3.7, 1.02, -1.28), 'mese', (.17, .28, .22), .3, 'd')
		for x in np.arange(-1.4, 3.7, .2): s.bar((x, .1, -1.28), (x + .15, .98, -1.262), 'yesil', .5)
		s.a.box((-1.6, 1.02, -2.02), (3.8, 1.07, -1.17), 'mermer', (1, .98, .95), .75); s.g.box((-1.5, .985, -1.262), (3.7, 1.0, -1.25), 'isik', (1, .76, .45), 1); s.lamp((1.1, .97, -1.2), (5.0, .04), 9, (1, .74, .42)); s.pipe([(-1.4, .2, -1.12), (3.6, .2, -1.12)], .022, 'altin', 8)
		s.solid.append([-1.7, -2.1, 3.9, -1.1])
		# pasta dolabı: camı oyun koyar
		s.bar((-1.42, 1.07, -1.92), (.18, 1.1, -1.3), 'koyu'); s.bar((-1.42, 1.5, -1.92), (.18, 1.53, -1.3), 'ahsap2')
		for x in (-1.42, .16):
			for q in (-1.92, -1.32): s.bar((x, 1.1, q), (x + .02, 1.5, q + .02), 'altin')
		s.g.box((-1.38, 1.488, -1.36), (.14, 1.498, -1.34), 'isik', (1, .86, .62), 1); s.lamp((-.6, 1.48, -1.4), (1.4, .04), 5, (1, .85, .6))
		s.put('strawberry_chocolate_cake', -1.15, -1.6, .4, 1.1, 1.25, False); s.put('carrot_cake', -.75, -1.6, 1, 1.1, 1.25, False)
		for i in range(7): s.put('croissant', -.42 + (i % 4) * .15, -1.68 + (i // 4) * .17, i * .9, 1.1, .85, False)
		s.put('tea_set_01', 2.75, -1.62, .2, 1.07, 1, False); s.put('ceramic_vase_03', 3.5, -1.5, 0, 1.07, .75, False); s.put('wooden_bowl_01', .5, -1.45, 0, 1.07, .8, False)
		for i in range(6): s.put('food_lime_01', .5 + .07 * math.cos(i), -1.45 + .07 * math.sin(i), i, 1.1 + .02 * (i % 2), 1, False)
		# espresso makinesi (arka tezgâhta)
		s.a.box((-1.2, 0, B), (3.9, .9, B + .58), 'mese', (.2, .31, .25), .2, 'nd'); s.a.box((-1.25, .9, B), (3.95, .95, B + .62), 'mese', (.8, .64, .48), .4, 'n')
		x, z = 3.0, B + .1; s.bar((x - .42, .99, z), (x + .42, 1.12, z + .46), 'galvaniz', .3, .015); s.bar((x - .42, 1.12, z), (x + .42, 1.42, z + .2), 'galvaniz', .3, .01); s.bar((x - .42, 1.36, z), (x + .42, 1.5, z + .46), 'kirmizi', .3, .02)
		for q in (-.2, .2): s.pipe([(x + q, 1.36, z + .33), (x + q, 1.29, z + .33)], .035, 'celik', 10); s.pipe([(x + q, 1.29, z + .33), (x + q, 1.28, z + .52)], .014, 'siyah', 6); s.lathe(x + q, 1.12, z + .33, [(.02, 0), (.035, .055), (.035, .06)], 'porselen')
		for i in range(8): s.lathe(x - .35 + i * .1, 1.5, z + .12 + .14 * (i % 2), [(.022, 0), (.038, .05), (.038, .062)], 'porselen')
		s.put('vintage_microwave', 1.9, B + .3, 0, .95, .5, False); s.put('jug_01', 1.45, B + .3, .5, .95, 1, False); s.put('brass_pot_01', -.95, B + .3, 0, .95, .85, False)
		# asılı raflar
		for j, y in enumerate((1.75, 2.28)):
			s.a.box((-.95, y - .045, B), (3.65, y, B + .3), 'mese', (.75, .58, .42), .2, 'n')
			for x in np.arange(-.7, 3.6, 1.05): s.bar((x, y - .2, B), (x + .02, y - .04, B + .02), 'siyah'); s.bar((x, y - .065, B), (x + .02, y - .045, B + .28), 'siyah')
			x = -.85
			while x < 3.5:
				t = int(s.r.integers(6)); c = ['porselen', 'yesil', 'pas', 'krem', 'turkuaz', 'hardal'][int(s.r.integers(6))]
				if t < 3:
					for i in range(4): s.lathe(x + i * .1, y, B + .13, [(.025, 0), (.04, .06), (.041, .085), (.036, .085)], c)
					x += .45
				elif t == 3: s.lathe(x + .08, y, B + .14, [(.07, 0), (.07, .15), (.075, .152), (.075, .18), (.02, .2)], 'ahsap2'); s.lathe(x + .26, y, B + .14, [(.07, 0), (.07, .19), (.075, .192), (.075, .22), (.02, .24)], 'kahve'); x += .42
				elif t == 4: s.put(('ceramic_vase_02', 'brass_vase_01', 'ceramic_vase_01')[int(s.r.integers(3))], x + .12, B + .15, 0, y, .7, False); x += .3
				else: s.put('book_encyclopedia_set_01', x + .1, B + .15, P / 2, y, 1.0, False); x += .28
		s.afis(2, -1.8, 2.1, B, .95, .95, 's', 'ahsap2'); s.put('CoffeeCart_01', -3.55, -3.0, 0); s.put('standing_chalkboard_01', 4.45, .1, -P / 2 - .4)
		# oturma: iki masa (yerleri scripts/venue.gd ile aynı)
		for x, z in ((-2.5, .7), (3.3, 1.0)):
			s.put('round_wooden_table_01', x, z, 0, 0, .76, True)
			for e in (-1, 1): s.put('dining_chair_02', x + e * .78, z, -e * P / 2, 0, 1, True)
		s.put('tea_set_01', -2.5, .72, .6, .765, .8, False); s.put('strawberry_chocolate_cake', 3.3, 1.0, 0, .765, .9, False); s.put('ceramic_vase_03', -2.42, .45, 0, .765, .45, False)
		s.put('sofa_02', 1.0, 3.15, P); s.put('throw_pillows_01', .5, 3.2, P, .42, .8, False); s.put('CoffeeTable_01', 1.0, 2.15, 0, 0, .75); s.put('wooden_bookshelf_worn', 4.65, 2.6, -P / 2); s.put('bar_chair_round_01', .9, -.75, .3, 0, 1, True); s.put('bar_chair_round_01', 2.2, -.7, 1.3, 0, 1, True)
		s.saksi(-4.5, -1.65, 1.2); s.saksi(4.5, -1.2, 1.1); s.saksi(-4.4, 3.1, 1.3)
		s.afis(7, 4.35, 2.05, B, .8, 1.0, 's', 'ahsap2'); s.afis(6, R, 2.0, -.8, .8, 1.05, 'w', 'ahsap2'); s.put('fancy_picture_frame_01', 4.95, .4, -P / 2, 1.8, 1, False)
		s.put('wicker_basket_01', 2.05, -1.5, .3, 1.07, .8, False)
		for x, z, w in ((-.9, -1.5, 30), (1.1, -1.5, 30), (3.1, -1.5, 30), (-2.5, .7, 38), (3.3, 1.0, 34)):
			s.pipe([(x, H, z), (x, 2.4, z)], .006, 'siyah', 4); s.lathe(x, 2.12, z, [(.15, 0), (.145, .02), (.07, .2), (.03, .26), (.02, .3)], 'zeytin', 18); s.g.box((x - .045, 2.13, z - .045), (x + .045, 2.2, z + .045), 'isik', (1, .72, .4), 1); s.lamp((x, 2.08, z), 0, w * 1.5, (1, .72, .42), sphere=.06)
		for x, z in ((-3.8, -2.4), (0, 2.4), (-4.2, 2.6)): s.spot(x, z, 24, (1, .76, .5))
		s.window(-R, .8, 3.4, 1.7, 1.8, 'w', 170); s.window(1.8, D, 5, 2.0, 1.6, 's', 150)
	# --- Nazar Bayan Kuaförü ---
	def kuafor(s):
		R, B, H, D = s.R, s.B, s.H, s.D
		s.oda('mermer_yer', (1, .97, .94), .8, (1, .99, .97), [(0, .95, 'duz_siva', (.97, .95, .92), .25), (.95, H, 'duz_siva', (.9, .66, .66), 0)])
		s.silme(.95, .035, .03, 'altin'); s.silme(0, .12, .03, 'beyaz'); s.silme(H - .1, .1, .07, 'beyaz')
		for e in (-1, 1): # boiserie: çerçeveli paneller
			for z in np.arange(B + .3, D - .6, 1.05):
				for a, b, c, d in ((z, .2, z + .85, .22), (z, .82, z + .85, .84), (z, .2, z + .02, .84), (z + .83, .2, z + .85, .84)): s.bar((e * R, b, a), (e * (R - .018), d, c), 'beyaz')
		xs = [-3.4 + i * 2.3 for i in range(3)]
		for i, x in enumerate(xs):
			s.ring(x, 1.72, B + .05, .5, .035, (1, .93, .82)); s.disc(x, 1.72, B + .045, .5, 'duz', (.03, .03, .032), 1.0); s.lathe(0, 0, 0, [(.55, 0), (.55, .035)], 'altin', 36); s.items[-1].data.transform(Matrix.Translation(G(x, 1.72, B)) @ Matrix.Rotation(P / 2, 4, 'X'))
			s.lamp((x, 1.72, B + .14), (1.0, 1.0), 20, (1, .9, .78)); s.lamps[-1].rotation_euler = (P / 2, 0, 0)
			s.a.box((x - .8, .92, B), (x + .8, .97, B + .42), 'mermer', (1, 1, 1), .8, 'n'); s.a.box((x - .76, .55, B), (x + .76, .92, B + .38), 'duz_siva', (.98, .95, .92), .3, 'n')
			for q in (-.38, .38): s.bar((x + q - .36, .58, B + .38), (x + q + .36, .89, B + .39), 'beyaz'); s.bar((x + q - .1, .74, B + .39), (x + q + .1, .755, B + .41), 'altin')
			for k in range(9): s.sise(x - .7 + k * .075 + (.75 if k > 5 else 0), .97, B + .1 + .09 * (k % 2), ['pembe', 'porselen', 'turkuaz', 'altin', 'mor', 'gulkurusu', 'gokmavi'][(k + i * 2) % 7], .95, (k + i) % 4)
			# fön makinesi ve fırçalar
			q = x + .32; s.pipe([(q, 1.0, B + .3), (q + .16, 1.0, B + .26)], .032, 'gulkurusu', 10); s.pipe([(q + .12, 1.0, B + .27), (q + .16, .985, B + .38)], .014, 'siyah', 8); s.lathe(x + .02, .97, B + .2, [(.035, 0), (.035, .1)], 'altin')
			for k in range(4): s.pipe([(x + .02 + .015 * math.cos(k * 2), 1.0, B + .2 + .015 * math.sin(k * 2)), (x + .02 + .035 * math.cos(k * 2), 1.2, B + .2 + .03 * math.sin(k * 2))], .008, ['ahsap2', 'siyah', 'pembe', 'gulkurusu'][k], 6)
			s.put('BarberShopChair_01', x if i != 1 else -1.1, -1.55, P if i != 1 else .45, 0, 1, True)
		# yıkama köşesi değil bekleme köşesi
		s.put('sofa_02', R - .55, 1.0, -P / 2); s.put('throw_pillows_01', R - .55, .5, -P / 2, .42, .7, False); s.put('modern_coffee_table_01', R - 1.6, 1.0, 0, 0, .9); s.put('ceramic_vase_02', R - 1.6, 1.2, 0, .35, .8, False); s.put('book_encyclopedia_set_01', R - 1.6, .7, .3, .35, 1, False)
		# ışıklı ürün dolabı, sağ duvar
		x0, z0 = R, -2.2
		s.a.box((R - .3, 0, z0 - .65), (R, 2.35, z0 + .75), 'mese', (.95, .85, .76), .2, 'ed'); 
		for j in range(4):
			y = .75 + j * .4; s.bar((R - .315, y, z0 - .6), (R - .3, y + .34, z0 + .7), 'krem'); s.bar((R - .42, y - .025, z0 - .62), (R - .3, y, z0 + .72), 'altin'); s.g.box((R - .33, y + .33, z0 - .58), (R - .315, y + .34, z0 + .68), 'isik', (1, .86, .68), 1); s.lamp((R - .37, y + .325, z0 + .05), (.03, 1.2), 2.5, (1, .86, .68))
			for k in range(12): s.sise(R - .365, y, z0 - .54 + k * .105, ['pembe', 'porselen', 'gulkurusu', 'altin', 'mor', 'turkuaz'][(k // 3 + j * 2) % 6], 1.0, (k // 3 + j) % 4)
		s.solid.append([R - .45, z0 - .7, R, z0 + .8])
		s.afis(3, 2.75, 1.8, B, .75, .75, 's', 'altin'); s.afis(6, -R, 1.85, -1.2, .8, 1.0, 'e', 'altin'); s.afis(6, R, 1.95, 1.05, 1.1, .75, 'w', 'altin'); s.put('ornate_mirror_01', -R + .03, .6, P / 2, 1.4, 1.2, False)
		s.saksi(-4.0, -2.6, 1.15); s.saksi(4.0, 2.6, 1.1); s.saksi(-4.0, 2.6, 1.3); s.put('ArmChair_01', -R + .6, 1.3, P / 2, 0, .95)
		for x in xs: s.spot(x, -1.1, 30, (1, .9, .76))
		for x, z in ((-2.2, .8), (.4, .8), (3.0, .8), (-2.2, 2.4), (.4, 2.4), (3, 2.4)): s.spot(x, z, 34, (1, .9, .78))
		s.window(0, D, 6, 2.2, 1.55, 's', 260)

	# --- Usta Galeri: sokaktaki cam salonun içine oturur; sırtı güneyde (oyun 180 derece çevirir) ---
	def galeri(s):
		R, B, H, D = s.R, s.B, s.H, s.D; a = s.a
		a.quad((-R, 0, D), (R, 0, D), (R, 0, B), (-R, 0, B), 'karo', (1.06, 1.06, 1.06), .92); a.quad((-R, H, B), (R, H, B), (R, H, D), (-R, H, D), 'duz_siva', (.96, .97, .98))
		a.quad((-R, 0, B), (R, 0, B), (R, H, B), (-R, H, B), 'duz_siva', (.8, .81, .83), 0)
		# arka duvar: ortada koyu logo panosu, iki yanında ceviz kaplama ve çıtalar
		a.box((-6.2, .0, B), (6.2, 4.3, B + .1), 'duz', (.028, .032, .038), .55, 'nd'); s.g.box((-6.25, 4.3, B + .02), (6.25, 4.34, B + .09), 'isik', (1, .87, .66), 1); s.lamp((0, 4.36, B + .2), (12, .08), 60, (1, .85, .62)); s.lamps[-1].rotation_euler = (P, 0, 0)
		for e in (-1, 1):
			a.box((min(e * 6.35, e * 12.1), 0, B), (max(e * 6.35, e * 12.1), 4.3, B + .06), 'ceviz', (.86, .78, .7), .3, 'nd')
			for x in np.arange(6.4, 12.05, .11): s.bar((e * x, .08, B + .06), (e * (x + .05), 4.26, B + .11), 'ahsap2', 1.25)
			s.g.box((min(e * 6.26, e * 6.31), .1, B + .02), (max(e * 6.26, e * 6.31), 4.3, B + .06), 'isik', (1, .87, .66), 1)
		s.silme(0, .12, .03, 'koyu') if False else s.bar((-R, 0, B), (R, .1, B + .02), 'koyu')
		# tavan: siyah kanallarda çizgi ışıklar
		for z in (-6.2, -3.5, -.6, 1.8, 4.1, 6.9):
			s.bar((-R + .6, H - .06, z - .1), (R - .6, H, z + .1), 'siyah'); s.g.box((-R + .7, H - .068, z - .055), (R - .7, H - .058, z + .055), 'isik', (1, .97, .92), 1, 'u')
			for x in np.arange(-R + 2.6, R - 1, 4.35): s.lamp((x, H - .08, z), (4.2, .11), 78, (1, .96, .9))
		for x in (-13.5, -4.5, 4.5, 13.5):
			for z in (4.1, -3.5): # her sergi yerinin çevresinde yerde ışık halkası
				n = 56; q = lambda i, r: (x + math.cos(i * math.tau / n) * r, .012, z - math.sin(i * math.tau / n) * r)
				for i in range(n): s.g.quad(q(i, 2.95), q(i, 3.02), q(i + 1, 3.02), q(i + 1, 2.95), 'isik', (1, .93, .8), 1)
		# karşılama bankosu
		a.box((-16.8, 0, -7.8), (-12.2, 1.06, -7.05), 'ceviz', (.8, .72, .64), .35, 'd'); a.box((-16.9, 1.06, -7.9), (-12.1, 1.12, -6.95), 'mermer', (1, 1, 1), .85); s.g.box((-16.7, .06, -7.05), (-12.3, .075, -7.03), 'isik', (1, .82, .55), 1); s.lamp((-14.5, .1, -6.98), (4.4, .04), 12, (1, .8, .52))
		for x in (-15.6, -13.4): s.bar((x - .27, 1.24, -7.7), (x + .27, 1.56, -7.67), 'siyah', .5, .006); s.bar((x - .02, 1.12, -7.72), (x + .02, 1.3, -7.7), 'koyu'); s.bar((x - .12, 1.12, -7.8), (x + .12, 1.13, -7.6), 'koyu')
		s.put('ceramic_vase_01', -14.5, -7.4, 0, 1.12, .9, False); s.put('clipboard', -13.0, -7.2, .3, 1.12, 1, False); s.put('stationery_supplies', -16.2, -7.3, .3, 1.12, 1, False); s.put('mid_century_lounge_chair', -14.5, -8.35, 0, 0, .8, True)
		# bekleme köşesi
		s.put('sofa_02', 9.2, B + .75, 0); s.put('modern_arm_chair_01', 11.6, -7.0, -P / 2 - .3, 0, .95); s.put('modern_arm_chair_01', 6.9, -7.0, P / 2 + .3, 0, .95); s.put('modern_coffee_table_01', 9.2, -7.0, 0); s.put('ceramic_vase_02', 9.35, -7.0, 0, .38, .8, False); s.put('throw_pillows_01', 9.7, B + .7, 0, .42, .8, False)
		s.put('book_encyclopedia_set_01', 8.9, -7.05, .4, .38, .8, False)
		for x, k in ((-17.6, 1.7), (17.6, 1.7), (12.9, 1.4), (-11.3, 1.4), (5.7, 1.35), (-5.7, 1.35)): s.saksi(x, B + .7, k)
		# lastik ve aksesuar duvarı
		for j in range(3):
			s.bar((13.6, .5 + j * .85, B), (16.9, .54 + j * .85, B + .42), 'koyu', .5)
			for i in range(4 if j else 5):
				if j < 2: s.kutu(13.9 + i * .72, .54 + j * .85, B + .2, .42, .3, .3, i * 7 + j * 3); s.kutu(14.2 + i * .72, .54 + j * .85, B + .2, .2, .36, .2, i * 5 + 11 + j)
				else: s.put(('leather_cleaner_can', 'multi_cleaner_bottle', 'all_purpose_cleaner', 'cleaner_tin_01')[i], 14.0 + i * .75, B + .2, i, .54 + j * .85, 1.2, False)
		s.afis(0, -16.6, 2.6, B, 1.5, 1.5, 's', 'galvaniz'); s.afis(7, -13.6, 2.6, B, 2.2, 1.5, 's', 'galvaniz'); s.afis(1, 15.2, 3.6, B, 1.2, 1.2, 's', 'galvaniz')
		s.put('security_camera_01', -17.8, B + .4, .5, H - .5, 1.2, False)
		s.window(0, D, 2 * R, H, H / 2, 's', 2600); s.window(-R, 0, 2 * D, H, H / 2, 'w', 1100); s.window(R, 0, 2 * D, H, H / 2, 'e', 1100)

	def dukkan(s, yer, yc, yg, duvar, tavan, tc):
		"""Önü sokağa açık dükkân kabuğu"""
		R, B, H, D = s.R, s.B, s.H, s.D; a = s.a
		a.quad((-R, 0, D), (R, 0, D), (R, 0, B), (-R, 0, B), yer, yc, yg); a.quad((-R, H, B), (R, H, B), (R, H, D), (-R, H, D), tavan, tc)
		for x0, z0, x1, z1 in ((-R, B, R, B), (R, B, R, D), (-R, D, -R, B)):
			for lo, hi, m, c, gl in duvar: a.quad((x0, lo, z0), (x1, lo, z1), (x1, hi, z1), (x0, hi, z0), m, c, gl)
	def pano(s, x0, x1, y0, y1, z, renk='gri'):
		"""Arka duvarda delikli alet panosu"""
		s.bar((x0, y0, z), (x1, y1, z + .03), renk, .5)
		for y in (y0 - .02, y1): s.bar((x0 - .02, y, z), (x1 + .02, y + .03, z + .05), 'koyu')
		n = ['pipe_wrench', 'adjustable_wrench', 'cross_pein_hammer', 'combination_wrench', 'combination_wrench', 'combination_wrench', 'pliers', 'screwdriver', 'screwdriver', 'screwdriver', 'adjustable_wrench', 'pliers', 'combination_wrench', 'combination_wrench', 'cross_pein_hammer', 'pipe_wrench']
		x = x0 + .18; i = 0
		while x < x1 - .1:
			q = n[i % len(n)]; me = bpy.data.meshes['P_' + q]; v = np.array([w.co for w in me.vertices]); d = v.max(0) - v.min(0); ax = np.argsort(d); M = Matrix.Identity(4); M.zero(); M[3][3] = 1; k = 1.3 - .12 * (i % 4)
			M[2][ax[2]] = k; M[1][ax[0]] = k; M[0][ax[1]] = k
			if np.linalg.det(np.array(M)[:3, :3]) < 0: M[0][ax[1]] = -k
			o = bpy.data.objects.new(q, me.copy()); c0 = (v.max(0) + v.min(0)) / 2; h = d[ax[2]] * k
			o.data.transform(Matrix.Translation(G(x, y1 - .1 - h / 2, z + .04 + d[ax[0]] * k / 2)) @ M @ Matrix.Translation(-Vector(c0))); bpy.context.collection.objects.link(o); s.items.append(o); x += max(.13, d[ax[1]] * k + .06); i += 1
	def direk(s, x, z, renk, h=2.85):
		"""İki kollu lift"""
		for e in (-1, 1):
			X = x + e * 1.45
			for q in (-.19, .15): s.bar((X - .15, 0, z + q), (X + .15, h, z + q + .04), renk)
			s.bar((X + e * .12 - .02, 0, z - .19), (X + e * .12 + .02, h, z + .19), renk); s.bar((X - .3, 0, z - .42), (X + .3, .03, z + .42), 'koyu'); s.bar((X - e * .06 - .1, .2, z - .14), (X - e * .06 + .1, 1.0, z + .14), 'koyu')
			for k in (-1, 1): s.pipe([(x + e * 1.28, .28, z + k * .1), (x + e * .6, .26, z + k * .85)], .05, renk, 5); s.pipe([(x + e * .6, .24, z + k * .85), (x + e * .6, .36, z + k * .85)], .075, 'lastik', 12)
		s.bar((x - 1.62, h, z - .1), (x + 1.62, h + .11, z + .1), renk); s.bar((x + 1.6, 1.2, z - .14), (x + 1.8, 1.72, z + .14), 'gri'); s.pipe([(x + 1.7, 1.7, z), (x + 1.7, h, z)], .02, 'siyah', 6)
	def lekeler(s):
		"""Yağın yere damladığı yerler: (x, z, yarıçap, koyuluk); lastik izleri: (x, z0, z1, koyuluk). tools/make_garaj.py write() boyar."""
		if s.ad == 'tamir': return [(3.3, .1, .75, .75), (3.0, .9, .3, .6), (3.9, -.7, .35, .55), (-3.3, .2, .7, .65), (-2.9, 1.3, .3, .5), (-3.9, -.6, .4, .5), (-5.9, .8, .45, .6), (1.7, -1.9, .4, .65), (-4.9, -1.6, .45, .6), (-.1, 1.6, .25, .4), (.6, -1.1, .3, .45), (5.6, -1.6, .35, .5), (-1.4, .4, .2, .5), (1.0, 2.2, .22, .45)], [(c + e, -1.2, 3, .42) for c in (-3.3, 3.3) for e in (-.72, .72)]
		if s.ad == 'eksper': return [(-2.8, .2, .55, .35), (-3.4, 1.2, .25, .3)], [(-2.8 + e, -1.4, 3, .3) for e in (-.72, .72)]
		if s.ad == 'hurda': return [(-2.0, 1.0, .8, .6), (2.6, -1.5, .7, .6), (.4, 3.6, .5, .5), (-4.6, -2.6, .6, .5)], []
		return [], []
	def sanayi(s):
		"""Çalışan dükkânın kalabalığı: yağ varili, damlama kabı, duvarda lastik, kayış, hortum, sökülmüş parçalar"""
		R, B, H, D = s.R, s.B, s.H, s.D
		# yanık yağ varili: huni, pompa; altında tava
		s.lathe(1.75, 0, -1.75, [(.42, 0), (.44, .015), (.44, .05), (.42, .05)], 'siyah', 18); s.put('barrel_03', 1.75, -1.75, .7, .03)
		s.lathe(1.75, .96, -1.75, [(.05, 0), (.05, .05), (.24, .2), (.25, .2)], 'kirmizi', 16)
		# liftin altında damlama kabı, yanında sehpa kriko ve yatak tahtası
		s.lathe(3.2, 0, .35, [(.2, 0), (.27, .11), (.285, .11), (.27, .1), (.2, .012)], 'siyah', 18)
		s.bar((-4.9, .07, .9), (-4.42, .1, 2.0), 'kirmizi', .5, .012); s.bar((-4.86, .1, .94), (-4.46, .15, 1.2), 'siyah', .5, .02)
		for x in (-4.85, -4.47):
			for z in (.98, 1.92): s.lathe(x, 0, z, [(.035, 0), (.035, .07)], 'lastik', 8)
		for x, z in ((-1.9, 1.9), (-1.55, 1.75)): # sehpa kriko
			for a, b in ((-1, -1), (-1, 1), (1, -1), (1, 1)): s.pipe([(x + a * .11, 0, z + b * .11), (x + a * .03, .28, z + b * .03)], .012, 'kirmizi', 5)
			s.pipe([(x, .22, z), (x, .42, z)], .02, 'galvaniz', 8); s.bar((x - .05, .42, z - .025), (x + .05, .44, z + .025), 'galvaniz')
		# arka duvarda yukarıda lastik rafı
		for y in (2.75,):
			for z in (B + .08, B + .5): s.pipe([(1.5, y, z), (6.4, y, z)], .02, 'koyu', 6, .8)
			for x in (1.6, 3.2, 4.8, 6.3): s.bar((x - .015, y - .25, B), (x + .015, y + .02, B + .54), 'koyu')
			x = 1.75
			while x < 6.2:
				o = s.put('old_tyre', 0, 0, 0, solid=False); v = np.array([w.co for w in o.data.vertices]); d = v.max(0) - v.min(0); M = Matrix.Translation(-Vector((v.max(0) + v.min(0)) / 2)); k = int(np.argmin(d))
				if k: M = Matrix.Rotation(P / 2, 4, 'Z' if k == 1 else 'Y') @ M
				o.data.transform(Matrix.Translation(G(x, y + .26, B + .29)) @ Matrix.Rotation(s.r.uniform(0, 6), 4, 'X') @ M); x += .2 + (.18 if s.r.random() < .25 else 0)
		# sol duvarda çiviye asılı kayış ve hortumlar
		for i, z in enumerate(np.arange(-.35, .75, .16)):
			r = .1 + .03 * (i % 3); y = 2.35; s.bar((-R, y + r - .01, z - .008), (-R + .06, y + r + .004, z + .008), 'galvaniz')
			c = [(-R + .035 + .004 * (i % 2), y + math.cos(t * math.tau / 12) * r * 1.5, z + math.sin(t * math.tau / 12) * r * .55) for t in range(13)]; s.pipe(c, .009, ['siyah', 'lastik', 'antrasit'][i % 3], 5)
		# tavandan inen lamba ve hava hortumu
		for x, z, c in ((-3.3, .9, 'sari'), (3.3, 1.5, 'kirmizi')):
			s.lathe(x, H - .5, z, [(.13, 0), (.13, .14)], c, 14); s.pipe([(x, H - .36, z), (x, H, z)], .02, 'koyu', 6)
			q = [(x + .07 * math.sin(t * .42), H - .5 - t * .065, z + .05 * math.cos(t * .5)) for t in range(20)]; s.pipe(q, .011, c, 5)
		# tezgâhta sökülmüş işler: tabla, bağlantı kolu, disk, bez, vida kutuları
		y = .925
		for x, z, r, c in ((-5.05, .62, .14, 'celik'), (-5.0, .6, .13, 'pas'), (-.55, .5, .15, 'celik')):
			s.lathe(x, y, B + z, [(r, 0), (r, .022), (r * .55, .022), (r * .55, .05), (r * .28, .05)], c, 20); y += .024 if c == 'celik' and x < -5.02 else 0
			if x < -5.02: continue
			y = .925
		for x in (-2.35, -2.13, -1.9): s.lathe(x, .925, B + .56, [(.045, 0), (.045, .085), (.04, .095)], 'celik', 12)
		s.bar((-1.95, .925, B + .25), (-1.62, .935, B + .6), 'kirmizi', .5); s.bar((.62, .925, B + .3), (1.0, .938, B + .62), 'krem', .5)
		for i in range(9): x = 2.05 + i % 3 * .12; s.bar((x, .92 + i // 3 * .075, B + .1), (x + .11, .99 + i // 3 * .075, B + .3), ['kirmizi', 'mavi', 'sari'][i % 3], .5, .006)
		# yerde: sökülmüş jantlar, koli, kablo, takoz
		s.yatik('rusted_wheel_rim_01', 1.15, -.55, 0, .4); s.yatik('rusted_wheel_rim_01', 1.2, -.5, .15, 1.9); s.put('cardboard_box_01', -.95, -1.95, .3, 0, 1.1, False); s.put('plastic_crate_01', .75, -1.95, .1, 0, 1.05, False); s.put('oil_tin', 1.3, -1.45, .6, 0, 1.2, False); s.put('oil_tin', 1.42, -1.3, 1.9, 0, 1.2, False)
		s.pipe([(-5.9, .012, 1.3), (-5.2, .012, 1.55), (-4.3, .012, 1.35), (-3.6, .012, .9), (-3.1, .012, 1.0), (-2.7, .012, .6)], .011, 'sari', 5)
		for x in (-2.2, 2.1): s.bar((x, 0, 2.2), (x + .28, .11, 2.38), 'sari', .5, .02)
		for x, y, nm, t in ((3.55, .1, 'metal_jerrycan_green', .1), (4.0, .1, 'small_lpg_tank', 0), (4.5, .1, 'cardboard_box_01', .1), (5.0, .1, 'cardboard_box_01', -.15), (3.5, .68, 'oil_tin', .1), (3.66, .68, 'oil_tin', .3), (5.2, .68, 'cardboard_box_01', .1), (3.5, 1.27, 'plastic_crate_01', .05), (4.75, 1.27, 'cardboard_box_01', -.1), (5.25, 1.27, 'metal_jerrycan_green', .3), (3.6, 1.86, 'cardboard_box_01', .1), (4.05, 1.86, 'cardboard_box_01', -.1), (4.9, 1.86, 'plastic_crate_01', 0)): s.put(nm, x, B + .4, t, y, .92, False)
		s.put('plastic_monobloc_chair_01', 5.2, -1.35, -.5, 0, 1, False)
	# --- Necati Usta Tamirhane (sokaktan görünen içi) ---
	def tamir(s):
		s.ince = True; R, B, H, D = s.R, s.B, s.H, s.D
		s.dukkan('zemin', (.8, .8, .78), .35, [(0, 1.3, 'siva', (.2, .33, .3), .15), (1.3, 1.36, 'siva', (.75, .7, .55), .1), (1.36, H, 'siva', (.98, .95, .86), 0)], 'sac', (.95, .95, .92))
		for x in (-4.5, -2.2, 0, 2.2, 4.5): s.a.box((x - .05, H - .16, B), (x + .05, H, D), 'duz', (.3, .1, .06), .1, 'uns')
		s.tubes([(-3.3, -.8), (-3.3, 1.4), (3.3, -.8), (3.3, 1.4), (0, -1.9)], 40, (1, .94, .85), y=H - .34)
		# arka tezgâh boydan boya
		for x0, x1 in ((-6.3, -3.4), (-3.3, .2), (.3, 3.4)): s.bar((x0, .06, B + .06), (x1, .84, B + .72), 'mavi', .6, .01)
		for x in np.arange(-6.25, 3.3, .62):
			for k in range(3): s.bar((x + .03, .1 + k * .25, B + .72), (x + .57, .32 + k * .25, B + .745), 'mavi', .75); s.bar((x + .15, .25 + k * .25, B + .745), (x + .45, .265 + k * .25, B + .77), 'galvaniz')
		s.bar((-6.4, .84, B + .02), (3.5, .92, B + .82), 'ahsap', .6, .01); s.pano(-6.1, -2.7, 1.2, 2.3, B + .01); s.pano(-2.3, 1.1, 1.2, 2.3, B + .01, 'ahsap2')
		s.bar((-6.0, 2.5, B + .3), (1.0, 2.55, B + .42), 'koyu'); s.g.box((-5.9, 2.485, B + .33), (.9, 2.5, B + .39), 'isik', (1, .9, .72), 1, 'u'); s.lamp((-2.5, 2.47, B + .36), (6.6, .06), 34, (1, .88, .68))
		s.put('bench_vice_01', -5.7, B + .55, 0, .92, 1.1, False); s.put('metal_toolbox', -4.4, B + .4, .2, .92, 1, False); s.put('oil_tin', -3.6, B + .3, .4, .92, 1, False); s.put('lubricant_spray', -3.4, B + .35, 1, .92, 1, False); s.put('spray_paint_bottles', -3.0, B + .35, .4, .92, 1, False)
		s.put('boombox', -1.2, B + .3, .1, .92, .7, False); s.put('metal_jerrycan_green', .1, B + .4, .3, .92, .8, False); s.put('cardboard_box_01', 2.6, B + .4, .2, .92, .9, False); s.put('metal_toolbox', 1.6, B + .4, -.3, .92, 1, False)
		s.put('steel_frame_shelves_03', 4.4, B + .4, 0); s.put('cardboard_box_01', 4.1, B + .38, .2, 1.27, 1, False); s.put('metal_toolbox', 4.8, B + .38, .2, .68, 1, False); s.put('plastic_crate_01', 4.1, B + .38, 0, .68, 1, False); s.put('drill_press_01', 5.9, B + .5, 0, 0, 1.2)
		s.direk(3.3, .3, 'mavi')
		for e in (-1, 1): # kolonun sarı siyah uyarı şeridi
			for k in range(6): s.bar((3.3 + e * 1.45 - .155, .35 + k * .12, .485), (3.3 + e * 1.45 + .155, .41 + k * .12, .495), 'sari' if k % 2 else 'siyah')
		s.sanayi()
		s.put('metal_tool_chest', -6.2, -1.2, P / 2, 0, 1.5); s.put('old_military_compressor', -6.15, .7, 0); s.put('portable_welding_cart', 6.1, -.9, -P / 2); s.tyres(6.25, .8, 6, 1); s.tyres(6.2, 1.7, 4, 2); s.tyres(-6.2, 2.1, 5, 3)
		s.put('tool_cart', -.1, .6, .2); s.put('Barrel_01', -4.9, -1.75, .3); s.put('korean_fire_extinguisher_01', .1, B + 1.0, 0); s.put('plastic_broom', 5.2, B + .15, .2, tilt=(-.12, 0), solid=False); s.put('wall_clock', 2.6, B + .03, 0, 2.55, 1.6, False); s.put('metal_trash_can', -1.6, -1.8, 0); s.put('metal_stool_01', -2.4, -1.5, 0); s.put('power_box_01', -R + .06, 1.2, P / 2, 1.5, 1, False)
		s.pipe([(-R + .06, 3.0, D), (-R + .06, 3.0, B + .06), (R - .06, 3.0, B + .06), (R - .06, 3.0, D)], .035, 'kirmizi', 8)
		s.window(-3.3, D, 5.8, 3.4, 1.8, 's', 300); s.window(3.3, D, 5.8, 3.4, 1.8, 's', 300)
	# --- Oto Ekspertiz ---
	def eksper(s):
		R, B, H, D = s.R, s.B, s.H, s.D; a = s.a; t = lin('d8601a')
		s.dukkan('zemin', (1.05, 1.08, 1.1), .7, [(0, 1.05, 'duz_siva', (.13, .19, .26), .35), (1.05, 1.15, 'duz_siva', t, .3), (1.15, H, 'duz_siva', (.95, .96, .97), 0)], 'duz_siva', (.9, .92, .94))
		a.box((1.1, 0, B), (1.28, H, D), 'duz_siva', (.86, .88, .9), 0, 'nud') # ofis bölmesi
		for z in (-1.7, .2, 1.9): s.bar((-6.2, H - .1, z - .08), (.7, H - .02, z + .08), 'siyah'); s.g.box((-6.1, H - .112, z - .045), (.6, H - .1, z + .045), 'isik', (1, .98, .95), 1, 'u'); s.lamp((-2.8, H - .13, z), (6.6, .09), 90, (1, .97, .93))
		# fren test hattı: yere gömülü iki silindir takımı, sarı çerçeve
		x, z0 = -2.8, .1
		a.quad(*[(x + u, .004, z0 + w) for u, w in ((-1.75, .75), (1.75, .75), (1.75, -.75), (-1.75, -.75))], 'duz', (.03, .032, .036), .5)
		for e in (-1, 1):
			for w in (-.24, .24): s.pipe([(x + e * .5, .05, z0 + w), (x + e * 1.35, .05, z0 + w)], .1, 'celik', 16, .8)
			s.bar((x + e * .92 - .55, .0, z0 + .5), (x + e * .92 + .55, .03, z0 + .56), 'sari'); s.bar((x + e * .92 - .55, .0, z0 - .56), (x + e * .92 + .55, .03, z0 - .5), 'sari')
		for e in (-1, 1): a.quad(*[(x + e * 1.95 + u, .005, w) for u, w in ((-.05, D), (.05, D), (.05, B + .9), (-.05, B + .9))], 'zemin', np.array(t) * 1.5, .5)
		# ölçüm kulesi: büyük ekran
		s.bar((-1.95, 0, B + .05), (.55, 2.6, B + .3), 'antrasit', .5, .02); s.g.quad((-1.85, 1.35, B + .305), (.45, 1.35, B + .305), (.45, 2.5, B + .305), (-1.85, 2.5, B + .305), 'isik', (.05, .11, .19), 1)
		for i, (h, c) in enumerate(((.7, (.2, .85, .5)), (.55, (.2, .85, .5)), (.82, (.95, .7, .15)), (.4, (.9, .25, .15)), (.75, (.2, .85, .5)), (.62, (.2, .85, .5)))): X = -1.65 + i * .2; s.g.quad((X, 1.45, B + .31), (X + .13, 1.45, B + .31), (X + .13, 1.45 + h, B + .31), (X, 1.45 + h, B + .31), 'isik', c, 1)
		for i in range(5): s.g.quad((-.3, 1.5 + i * .19, B + .31), (-.3 + .25 + .4 * ((i * 7 % 5) / 5), 1.5 + i * .19, B + .31), (-.3 + .25 + .4 * ((i * 7 % 5) / 5), 1.57 + i * .19, B + .31), (-.3, 1.57 + i * .19, B + .31), 'isik', (.6, .8, 1), 1)
		s.bar((-1.6, .85, B + .3), (.2, .89, B + .7), 'galvaniz', .5); s.lamp((-.7, 1.9, B + .4), (2.2, 1.0), 8, (.5, .7, 1)); s.lamps[-1].rotation_euler = (P / 2, 0, 0)
		s.put('metal_tool_chest', -5.7, B + .45, 0, 0, 1.5); s.put('tool_cart', -4.6, B + .5, .1); s.pano(-6.3, -3.9, 1.35, 2.35, B + .01, 'antrasit'); s.put('metal_office_desk', -6.2, -.3, P / 2); s.put('oil_tin', -6.2, -.3, 0, .79, 1, False); s.put('korean_fire_extinguisher_01', -3.4, B + .15, 0); s.put('old_military_compressor', -6.15, 1.5, 0); s.put('wall_clock', -2.9, B + .02, 0, 2.5, 1.6, False); s.put('security_camera_01', -6.3, B + .3, .6, 2.9, 1, False)
		# ofis: camın arkasında karşılama
		s.bar((2.6, 0, -1.2), (5.6, 1.05, -.6), 'beyaz', .8, .01); s.bar((2.5, 1.05, -1.3), (5.7, 1.1, -.5), 'ahsap', 1.1, .01); s.g.box((2.6, .08, -.6), (5.6, .095, -.585), 'isik', (1, .6, .25), 1)
		for x in (3.4, 4.8): s.bar((x - .27, 1.22, -1.1), (x + .27, 1.54, -1.08), 'siyah', .5, .006); s.bar((x - .02, 1.1, -1.13), (x + .02, 1.3, -1.1), 'koyu'); s.bar((x - .12, 1.1, -1.2), (x + .12, 1.11, -1.0), 'koyu')
		s.bar((1.9, 2.2, B), (6.1, 3.0, B + .05), 'antrasit', .8); s.put('sofa_03', R - .5, 1.0, -P / 2, 0, .9); s.put('plastic_monobloc_chair_01', 2.0, 1.2, P / 2); s.put('steel_frame_shelves_03', 2.4, B + .35, 0); s.put('cardboard_box_01', 2.2, B + .35, .1, .68, 1, False); s.put('cardboard_box_01', 2.7, B + .35, -.1, 1.27, 1, False)
		for x in (2.8, 4.9): s.panel(x - .5, x + .5, -.4, .3, 44, (1, .96, .9))
		s.window(-2.8, D, 7.0, 3.4, 1.7, 's', 360); s.window(4.0, D, 4.6, 2.8, 1.5, 's', 170)
	# --- Hurdacı Şeref: üstü yarı kapalı hurdalık ---
	def hurda(s):
		R, B, H, D = s.R, s.B, s.H, s.D; a = s.a; r = s.r
		s.dukkan('zemin_eski', (.66, .59, .5), .06, [], 'sac_pas', (.9, .9, .9))
		for x0, z0, x1, z1 in ((-R, B, R, B), (R, B, R, D), (-R, D, -R, B), (R, D, -R, D)): # yamalı sac duvar
			for i in range(8):
				p, q = i / 8, (i + 1) / 8; X = lambda t: (x0 + (x1 - x0) * t, z0 + (z1 - z0) * t); (ax, az), (bx, bz) = X(p), X(q); m = ('sac_pas', 'sac', 'sac_pas', 'kepenk_pas', 'sac')[int(r.integers(5))]
				c = np.array([(1.25, 1.25, 1.25), (.62, .72, .74), (.8, .8, .76), (.45, .55, .5), (1.0, .9, .8)][int(r.integers(5))]) * r.uniform(.85, 1.1); y = 2.6 + r.uniform(-.2, .3)
				a.quad((ax, 0, az), (bx, 0, bz), (bx, y, bz), (ax, y, az), m, c); a.quad((ax, y, az), (bx, y, bz), (bx, H, bz), (ax, H, az), 'sac' if i % 3 else 'sac_pas', c * r.uniform(.8, 1.15))
		for x in np.arange(-R + 1.9, R, 3.8):
			for z in (B + .12, D - .12): s.bar((x - .07, 0, z - .07), (x + .07, H, z + .07), 'pas')
			s.bar((x - .06, H - .3, B), (x + .06, H - .06, D), 'pas')
		for z in np.arange(B + 1.5, D, 2.4): s.bar((-R, H - .1, z - .04), (R, H - .02, z + .04), 'pas')
		# preslenmiş araba balyaları
		def balya(x, y, z, w, h, d, c):
			n = 5; j = lambda: r.uniform(-.07, .07)
			P0 = {}
			def v(i, k, l): # kutu yüzeyinde ezik ızgara
				if (i, k, l) not in P0: P0[(i, k, l)] = (x + (i / n - .5) * w + j(), y + k / n * h + (j() if 0 < k else 0) * .6, z + (l / n - .5) * d + j())
				return P0[(i, k, l)]
			for i in range(n):
				for k in range(n):
					q = np.array(c) * r.uniform(.55, 1.25); m = 'sac_pas' if r.random() < .55 else 'kepenk_pas'; f = lambda *p: a.quad(*p, m, q if r.random() < .8 else (.5, .48, .46), .15)
					f(v(i, k, n), v(i + 1, k, n), v(i + 1, k + 1, n), v(i, k + 1, n)); f(v(i + 1, k, 0), v(i, k, 0), v(i, k + 1, 0), v(i + 1, k + 1, 0)); f(v(n, k, i + 1), v(n, k, i), v(n, k + 1, i), v(n, k + 1, i + 1)); f(v(0, k, i), v(0, k, i + 1), v(0, k + 1, i + 1), v(0, k + 1, i)); f(v(i, n, k + 1), v(i + 1, n, k + 1), v(i + 1, n, k), v(i, n, k))
			for q in (-.3, .3): s.bar((x + q * w - .02, y, z + d / 2 + .05), (x + q * w + .02, y + h, z + d / 2 + .075), 'koyu')
		C = [(.75, .2, .15), (.2, .35, .6), (.85, .82, .75), (.7, .55, .15), (.2, .42, .3), (.5, .5, .52)]
		for i in range(4):
			for k in range(4 if i in (0, 1) else 3): balya(-R + 1.15 + i * 2.15 + r.uniform(-.08, .08), .02 + k * .84, B + 1.0 + r.uniform(-.08, .08), 2.0, .82, 1.4, C[(i * 2 + k * 3) % 6])
		s.solid.append([-R, B, -R + 8.6, B + 1.8])
		for k in range(3): balya(R - .95, .02 + k * .84, -1.4, 1.4, .82, 2.0, C[(k * 2 + 1) % 6])
		# lastik yığınları, jantlar, variller, raf
		for i, (x, z, k) in enumerate(((-R + .6, 0, 7), (-R + .65, .85, 8), (-R + .6, 1.7, 6), (-R + 1.4, .4, 5), (-R + 1.4, 1.25, 4), (R - 3.7, B + .6, 8), (R - 4.4, B + .65, 6))): s.tyres(x, z, k, i)
		y = 0
		for i in range(26): # jant yığını
			t = r.uniform(0, 6.28); q = r.uniform(0, 1) ** .6 * (1.0 - i / 34); s.yatik('rusted_wheel_rim_01', R - 1.3 + math.cos(t) * q, 3.4 + math.sin(t) * q * .9, .02 + (i // 7) * .16, t)
		for i, x in enumerate((-R + .5, -R + 1.15, -R + .55, -R + 1.2)): s.put(('Barrel_01', 'barrel_03')[i % 2], x, 3.6 + (i // 2) * .7, i)
		s.put('worn_metal_rack', R - 2.4, B + .4, 0); s.put('metal_toolbox', R - 2.6, B + .4, .1, .73, 1, False); s.put('oil_tin', R - 2.2, B + .4, .1, .73, 1, False); s.put('cardboard_box_01', R - 2.5, B + .4, .1, 1.27, 1, False); s.put('steel_frame_shelves_03', R - 1.0, B + .45, 0); s.put('plastic_crate_01', R - 1.3, B + .45, 0, .68, 1, False); s.put('metal_jerrycan_green', R - .7, B + .45, .4, .68, 1, False); s.put('cardboard_box_01', R - .9, B + .45, .3, 1.27, 1, False)
		s.put('old_military_compressor', R - .8, .9, .2); s.put('small_lpg_tank', R - .5, 1.8, 0); s.put('small_lpg_tank', R - .95, 1.95, 1); s.put('hand_truck', -R + .5, -2.4, P / 2); s.put('wooden_crate_01', -R + .7, -1.4, .3, 0, 1.1); s.put('cement_bag', -R + .7, -1.4, .4, .62, 1, False); s.put('trashbag', -R + 1.8, 2.3, .4); s.put('trashbag', -R + 2.3, 2.7, 1.9, 0, .85); s.put('portable_welding_cart', R - .7, .0, -P / 2)
		s.put('wooden_ladder', -R + .3, 5.6, P / 2, 0, 1.5); s.put('plastic_monobloc_chair_01', -2.6, B + 2.3, .4)
		for x, z in ((-3.2, -2.5), (2.6, -2.5), (-3.2, 2.6), (2.6, 2.6)):
			s.put('hanging_industrial_lamp', x, z, .3, H - 1.52, 1.0, False); s.g.box((x - .06, H - 1.535, z - .06), (x + .06, H - 1.5, z + .06), 'isik', (1, .8, .5), 1); s.lamp((x, H - 1.56, z), 0, 190, (1, .78, .5), sphere=.07)
		s.gun.append((0, .8, 7.5, 5.0, H - .35, 'u', 900)); s.window(0, D, 8, 3.6, 2.2, 's', 500)

	# --- Oto Yıkama: kuzeye açık üç kabin ---
	def yikama(s):
		R, B, H, D = s.R, s.B, s.H, s.D; a = s.a; m = lin('1560b0'); sr = lin('f0b41a')
		K = [(0, .28, 'fayans', (.16, .2, .25), .6), (.28, 1.2, 'fayans', (1.1, 1.12, 1.14), .75), (1.2, 1.34, 'duz', sr, .7), (1.34, 1.9, 'duz', m, .7), (1.9, H, 'fayans', (1.1, 1.12, 1.14), .75)]
		s.dukkan('zemin_koyu', (.62, .66, .7), .9, K, 'duz_siva', (.8, .84, .88))
		for x in (-2.25, 2.25):
			for lo, hi, mt, c, gl in K: a.box((x - .11, lo, B), (x + .11, hi, D), mt, c, gl, 'nud')
			s.bar((x - .13, 0, D - .02), (x + .13, H, D + .03), 'galvaniz', .8, .01)
		for i in range(3):
			c = -4.5 + 4.5 * i
			# ortada ızgaralı oluk
			a.quad(*[(c + u, .003, w) for u, w in ((-.2, D - .5), (.2, D - .5), (.2, B + .6), (-.2, B + .6))], 'duz', (.012, .013, .015), .4)
			for z in np.arange(B + .62, D - .5, .11): s.bar((c - .2, .0, z), (c + .2, .012, z + .05), 'koyu', 1.1)
			for e in (-1, 1): s.bar((c + e * .2 - .02, 0, B + .6), (c + e * .2 + .02, .014, D - .5), 'galvaniz', .7)
			for e in (-1, 1):
				s.bar((c + e * 1.2 - .07, H - .07, B + .6), (c + e * 1.2 + .07, H - .01, D - .5), 'beyaz'); s.g.box((c + e * 1.2 - .045, H - .08, B + .65), (c + e * 1.2 + .045, H - .07, D - .55), 'isik', (.93, .98, 1), 1, 'u'); s.lamp((c + e * 1.2, H - .09, 0), (.09, 6.4), 60, (.92, .97, 1))
			# basınçlı su makinesi, makara hortum, tabanca
			X = c + 2.1; s.bar((X - .3, .7, .9), (X, 1.7, 1.45), 'kirmizi', .8, .02); s.bar((X - .31, 1.32, .95), (X - .29, 1.62, 1.4), 'siyah'); s.g.quad((X - .315, 1.38, 1.0), (X - .315, 1.38, 1.2), (X - .315, 1.56, 1.2), (X - .315, 1.56, 1.0), 'isik', (.2, .9, .5), 1)
			for k in range(3): s.lathe(0, 0, 0, [(.035, 0), (.035, .02), (.03, .025)], ('yesil', 'sari', 'mavi')[k], 14); s.items[-1].data.transform(Matrix.Translation(G(X - .31, 1.47, 1.24 + (k % 3) * .065)) @ Matrix.Rotation(-P / 2, 4, 'Y'))
			for k in range(5): s.pipe([(X - .1 - .02 * k, 1.75 + .23 * math.cos(t * P / 9), -.3 + .23 * math.sin(t * P / 9)) for t in range(19)], .015, 'siyah', 6)
			s.pipe([(X - .05, 1.75, -.3), (X, 1.75, -.3)], .09, 'galvaniz', 14); s.pipe([(X - .15, 1.52, -.3), (X - .2, .9, -.2), (X - .22, .35, .1), (X - .2, .5, .5), (X - .12, 1.1, .62)], .014, 'siyah', 7); s.pipe([(X - .1, 1.05, .62), (X - .06, 1.95, .6)], .012, 'celik', 7); s.pipe([(X - .1, 1.05, .62), (X - .16, .98, .7)], .02, 'siyah', 7)
			# köpük fırçası, kova, şampuan rafı
			s.pipe([(c - 2.05, .25, -1.2), (c - 2.1, 1.65, -1.25)], .014, 'mavi', 7); s.bar((c - 2.12, .06, -1.4), (c - 1.9, .16, -1.0), 'sari', 1, .01); s.bar((c - 2.12, .0, -1.38), (c - 1.92, .07, -1.02), 'gokmavi')
			s.lathe(c - 1.8, 0, -2.0, [(.13, 0), (.165, .3), (.17, .31)], ('kirmizi', 'mavi', 'sari')[i], 18); s.bar((c - 1.3, 1.95 - .5, B), (c + 1.3, 1.98 - .5, B + .3), 'galvaniz', .8)
			for k in range(8): s.put(('multi_cleaner_5_litre', 'multi_cleaner_bottle', 'all_purpose_cleaner', 'plastic_bottle_gallon')[(k + i) % 4], c - 1.1 + k * .3, B + .16, 0, 1.48, 1, False)
			s.pipe([(c - 2.13, H - .25, B), (c - 2.13, H - .25, D - .2)], .025, 'galvaniz', 8)
		s.put('WetFloorSign_01', -2.7, 2.9, .5, 0, 1, False); s.put('metal_trash_can', 6.25, -3.2, 0, 0, 1, False); s.put('tire_pump', -6.3, 2.6, 1.2, 0, 1.2, False); s.put('plastic_jerrycan', 1.7, B + .4, .4, 0, 1.2, False); s.put('plastic_jerrycan', 1.35, B + .35, 1.4, 0, 1.2, False)
		s.window(0, D, 2 * R, H, H / 2, 's', 620)
	# --- Benzinliğin marketi ---
	def market(s):
		R, B, H, D = s.R, s.B, s.H, s.D; a = s.a
		s.dukkan('karo', (1.08, 1.08, 1.06), .8, [(0, H, 'duz_siva', (.93, .94, .95), 0)], 'duz_siva', (1, 1, 1))
		a.box((-R, 2.55, B), (R, 2.95, B + .1), 'duz', lin('b81d18'), .4, 'n'); s.g.box((-R, 2.51, B + .02), (R, 2.54, B + .1), 'isik', (1, .97, .92), 1)
		for x in (-3.4, 0, 3.4): s.panel(x - 1.2, x + 1.2, -.2, .15, 90, (1, .98, .95))
		ys = [.12, .5, .88, 1.26, 1.64, 2.02]; s.raf(-1.4, 5.0, B + .02, .42, ys, .97, 'beyaz', son=2.4)
		# dolap: ışıklı içecek buzdolapları
		for i in range(3):
			x = -4.6 + i * 1.02; s.bar((x - .5, 0, B), (x + .5, 2.3, B + .12), 'beyaz'); s.bar((x - .5, 0, B), (x - .46, 2.3, B + .62), 'antrasit'); s.bar((x + .46, 0, B), (x + .5, 2.3, B + .62), 'antrasit'); s.bar((x - .5, 2.1, B), (x + .5, 2.3, B + .64), 'kirmizi' if i % 2 else 'mavi'); s.bar((x - .5, 0, B), (x + .5, .2, B + .62), 'antrasit')
			s.g.box((x - .45, 2.08, B + .4), (x + .45, 2.095, B + .5), 'isik', (.95, .98, 1), 1); s.lamp((x, 2.07, B + .5), (.85, .06), 12, (.95, .98, 1)); s.bar((x + .4, .7, B + .63), (x + .42, 1.5, B + .66), 'galvaniz')
			for j in range(5):
				y = .24 + j * .37; s.bar((x - .46, y - .02, B + .1), (x + .46, y, B + .55), 'galvaniz')
				for k in range(9):
					c = ['kirmizi', 'yesil', 'turuncu', 'gokmavi', 'sari', 'siyah', 'porselen'][(k // 3 + j * 2 + i) % 7]; s.lathe(x - .39 + k * .097, y, B + .48, [(.033, 0), (.034, .15), (.014, .2), (.014, .235)] if (j + i) % 2 else [(.033, 0), (.033, .12), (.028, .125)], c, 9)
		# kasa bankosu, sakız rafı
		a.box((2.2, 0, .1), (4.9, 1.0, .75), 'duz', lin('b81d18'), .5, 'd'); a.box((2.1, 1.0, .02), (5.0, 1.05, .84), 'duz', (.08, .085, .09), .8); s.put('CashRegister_01', 4.3, .4, 0, 1.05, .8, False)
		for j in range(3):
			for i in range(6): s.kutu(2.4 + i * .22, .25 + j * .24, .86, .19, .13, .1, (i * 5 + j * 11) % 64)
			s.bar((2.25, .23 + j * .24, .75), (3.75, .25 + j * .24, .95), 'galvaniz')
		# orta gondol
		for j in range(3):
			s.bar((-3.0, .08 + j * .36, -.25), (.6, .11 + j * .36, .45), 'beyaz')
			for i in range(13): s.kutu(-2.85 + i * .27, .11 + j * .36, .28, .24, .26 - .05 * (i % 3), .2, (i * 7 + j * 13 + 3) % 64)
		s.bar((-3.0, .0, .05), (.6, 1.2, .12), 'beyaz'); s.put('oil_tin', 3.3, .4, .3, 1.05, 1, False); s.afis(5, R, 1.9, -.3, .9, .9, 'w', 'galvaniz'); s.afis(4, -R, 1.9, .5, .9, .9, 'e', 'galvaniz')
		s.window(0, D, 2 * R, H, H / 2, 's', 420)

	# --- Ev ve düğün salonu ---
	def perde(s, x0, x1, y0, y1, z, color, dalga=.05, sik=9.0, yon='s', topla=0.0):
		"""Kıvrımlı kumaş; topla: ortadan bağlanma payı."""
		n = max(6, int((x1 - x0) * sik * 2.4)); m = 7 if topla else max(2, int((y1 - y0) / .6) + 1); bm = bmesh.new(); V = []
		for j in range(m + 1):
			v = j / m; k = 1 - topla * math.exp(-((v - .36) / .2) ** 2); row = []
			for i in range(n + 1):
				u = i / n; x = x0 + (x1 - x0) * u * k; d = dalga * math.sin(u * (x1 - x0) * sik * P) * (.75 + .25 * math.sin(i * 1.7)) * k
				q = (x, y0 + (y1 - y0) * v, z + d); q = q if yon == 's' else (z + d * (1 if yon == 'e' else -1), q[1], x); row.append(bm.verts.new(G(*q)))
			V.append(row)
		for a, b in zip(V, V[1:]):
			for i in range(n):
				f = bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])); f.smooth = True
				if yon == 'w' or yon == 'e': f.normal_flip()
		if yon == 'w': bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
		return s._flat(bm, color)
	def cicek(s, x, y, z, r, n, renk, seed=0):
		"""Gül kümesi: her çiçek iki kat kıvrık taç; arasında yaprak."""
		q = np.random.default_rng(seed + int(abs(x) * 100 + abs(z) * 10)); by = {}
		for i in range(n):
			d = Vector(q.normal(size=3)).normalized(); d.z = abs(d.z) * .9 + .1 if y > -1 else d.z; c = G(x, y, z) + d * r * q.uniform(.72, 1.05); k = q.uniform(.032, .05) * (1 + r * .7); col = renk[int(q.integers(len(renk)))]
			by.setdefault(col, []).append((c, d, k))
		for i in range(n // 2): d = Vector(q.normal(size=3)).normalized(); by.setdefault('yesil', []).append((G(x, y, z) + d * r * q.uniform(.7, 1.1), d, -q.uniform(.04, .07)))
		for col, L in by.items():
			bm = bmesh.new()
			for c, d, k in L:
				M = Matrix.Translation(c) @ d.normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4() @ Matrix.Rotation(q.uniform(0, 6), 4, 'Z')
				if k < 0:
					k = -k; f = bm.faces.new([bm.verts.new(M @ Vector(p)) for p in ((-k * .45, 0, 0), (0, -k, .01), (k * .45, 0, 0), (0, k, .02))]); continue
				for rr, h0, h1, e in ((k, -.3, .35, .55), (k * .62, .1, .6, .3)):
					A = [bm.verts.new(M @ Vector((math.cos(t * math.tau / 6) * rr * e, math.sin(t * math.tau / 6) * rr * e, h0 * k))) for t in range(6)]; B = [bm.verts.new(M @ Vector((math.cos((t + .3) * math.tau / 6) * rr, math.sin((t + .3) * math.tau / 6) * rr, h1 * k))) for t in range(6)]
					for t in range(6): bm.faces.new((A[t], A[(t + 1) % 6], B[(t + 1) % 6], B[t])).smooth = True
					C = bm.verts.new(M @ Vector((0, 0, (h1 + .12) * k)))
					for t in range(6): bm.faces.new((B[t], B[(t + 1) % 6], C)).smooth = True
			s._flat(bm, col)
	def sandalye(s, x, z, turn, ortu='fildisi'):
		"""Altın yaldızlı düğün sandalyesi, minderli."""
		n0 = len(s.items); w, d = .2, .19
		for a in (-w, w):
			s.pipe([(a, 0, d), (a * .95, .45, d * .95)], .013, 'altin', 5); s.pipe([(a * 1.02, 0, -d * 1.15), (a * .97, .45, -d), (a * .9, .92, -d * 1.25)], .013, 'altin', 5)
		for h in (.2, .3): s.pipe([(-w, h, d), (w, h, d)], .008, 'altin', 4)
		for h in (.62, .9): s.pipe([(-w * .93, h, -d * 1.1), (w * .93, h, -d * 1.1)], .011, 'altin', 4)
		for a in (-.1, -.033, .033, .1): s.pipe([(a, .62, -d * 1.1), (a, .9, -d * 1.2)], .007, 'altin', 4)
		s.bar((-w * 1.02, .44, -d), (w * 1.02, .49, d * 1.04), ortu, 2, .018)
		M = Matrix.Translation(G(x, 0, z)) @ Matrix.Rotation(turn, 4, 'Z')
		for o in s.items[n0:]: o.data.transform(M)
	def masa(s, x, z, r=.8, sand=6, acik=None, seed=0):
		"""Örtülü yuvarlak davet masası: etekli örtü, şamdanlı çiçek, tabak ve bardak."""
		n = 40; bm = bmesh.new(); R = []
		for h, k, dal in ((.02, 1.1, .05), (.3, 1.06, .04), (.68, 1.01, .012), (.745, 1.0, 0), (.755, .985, 0)): R.append([bm.verts.new(G(x + math.cos(-t * math.tau / n) * r * (k + dal * math.sin(t * math.tau / n * 10)), h, z + math.sin(-t * math.tau / n) * r * (k + dal * math.sin(t * math.tau / n * 10)))) for t in range(n)])
		c = bm.verts.new(G(x, .756, z)); R2 = [bm.verts.new(G(x + math.cos(-t * math.tau / n) * r * .5, .7555, z + math.sin(-t * math.tau / n) * r * .5)) for t in range(n)]; R.append(R2)
		for a, b in zip(R, R[1:]):
			for t in range(n): bm.faces.new((a[t], a[(t + 1) % n], b[(t + 1) % n], b[t])).smooth = True
		for t in range(n): bm.faces.new((R2[t], R2[(t + 1) % n], c))
		s._flat(bm, 'porselen'); s.lathe(x, .756, z, [(.3, 0), (.3, .002)], 'pudra', 24)
		s.lathe(x, .758, z, [(.09, 0), (.03, .02), (.018, .1), (.018, .34), (.06, .38), (.075, .42)], 'altin', 14); s.cicek(x, 1.24, z, .15, 26, ['porselen', 'pudra', 'pembe', 'gulkurusu'], seed)
		for i in range(sand):
			a = i * math.tau / sand + seed * .7; u = (math.cos(a), math.sin(a)); s.lathe(x + u[0] * r * .72, .757, z + u[1] * r * .72, [(.085, 0), (.13, .012), (.125, .014), (.07, .006)], 'porselen', 18); s.lathe(x + u[0] * r * .72, .764, z + u[1] * r * .72, [(.05, 0), (.03, .03), (.004, .07)], 'pudra', 8)
			b = a + .24; s.lathe(x + math.cos(b) * r * .55, .757, z + math.sin(b) * r * .55, [(.03, 0), (.005, .008), (.005, .08), (.03, .11), (.032, .17)], 'cam', 9)
			if not acik or i not in acik: s.sandalye(x + u[0] * (r + .22), z + u[1] * (r + .22), -math.atan2(u[1], u[0]) - P / 2)
		for i in range(3): a = i * 2.1 + .5; s.lathe(x + math.cos(a) * .22, .757, z + math.sin(a) * .22, [(.028, 0), (.03, .05), (.024, .052), (.024, .03)], 'cam', 10); s.g.box((x + math.cos(a) * .22 - .006, .795, z + math.sin(a) * .22 - .006), (x + math.cos(a) * .22 + .006, .82, z + math.sin(a) * .22 + .006), 'isik', (1, .72, .35), 1)
		s.solid.append([round(q, 2) for q in (x - r, z - r, x + r, z + r)])
	def cerceve(s, x0, x1, y0, y1, z, yon, c='altin', t=.035):
		"""duvarda çıta çerçeve"""
		for a0, b0, a1, b1 in ((x0, y0, x1, y0 + t), (x0, y1 - t, x1, y1), (x0, y0, x0 + t, y1), (x1 - t, y0, x1, y1)):
			if yon == 's': s.bar((a0, b0, z), (a1, b1, z + .02), c, 1.4)
			else: s.bar((z, b0, a0), (z + (.02 if yon == 'e' else -.02), b1, a1), c, 1.4)
	def dugun(s):
		global KUMAS; KUMAS = ('porselen', 'pudra', 'pembe', 'gulkurusu', 'fildisi', 'altin'); R, B, H, D = s.R, s.B, s.H, s.D; a = s.a
		for e in (-1, 1):
			for x0, x1 in ((4.35, 5.75), (5.95, 7.0), (7.2, 8.6)): p = sorted((e * x0, e * x1)); s.cerceve(*p, 1.15, H - .6, B, 's'); s.cerceve(p[0] + .13, p[1] - .13, 1.3, H - .75, B, 's', 'fildisi', .025)
		k = [(0, .9, 'duz', (.80, .74, .66), .15), (.9, H, 'duz_siva', (.93, .87, .79), 0)]
		s.oda('mermer_yer', (1, .96, .9), .8, (.97, .93, .88), k)
		s.silme(0, .16, .03, 'fildisi'); s.silme(.9, .05, .03, 'altin'); s.silme(H - .22, .22, .12, 'fildisi'); s.silme(H - .26, .035, .14, 'altin')
		# yan duvar: çıtalı panolar, gömme sütun, aplik
		for e, yon in ((-1, 'e'), (1, 'w')):
			X = e * R
			for z in np.arange(B + 1.7, D, 3.2):
				s.bar((X, 0, z - .17), (X - e * .14, H - .25, z + .17), 'fildisi', 1.2); s.bar((X, 0, z - .22), (X - e * .19, .3, z + .22), 'fildisi'); s.bar((X, H - .5, z - .22), (X - e * .19, H - .25, z + .22), 'altin')
				y = 2.15; q = X - e * .16; s.lathe(q - e * .05, y - .12, z, [(.01, 0), (.05, .06), (.05, .08)], 'altin', 10)
				for w in (-.1, .1): s.pipe([(q, y, z), (q - e * .1, y - .03, z + w * .7), (q - e * .12, y + .05, z + w)], .009, 'altin', 5); s.g.box((q - e * .12 - .018, y + .06, z + w - .018), (q - e * .12 + .018, y + .15, z + w + .018), 'isik', (1, .78, .48), 1)
				s.lamp((q - e * .2, y + .15, z), 0, 22, (1, .76, .48), sphere=.06)
				if z + 2.9 < D: s.cerceve(z + .45, z + 2.75, 1.15, H - .6, X, yon); s.cerceve(z + .6, z + 2.6, 1.3, H - .75, X, yon, 'fildisi', .025)
		# tavan: kademeli havuz, gizli ışık, avizeler
		s.bar((-R + 1.2, H - .2, B + 2.6), (-R + 1.45, H, D - 1.0), 'fildisi', 1.2); s.bar((R - 1.45, H - .2, B + 2.6), (R - 1.2, H, D - 1.0), 'fildisi', 1.2); s.bar((-R + 1.2, H - .2, B + 2.6), (R - 1.2, H, B + 2.85), 'fildisi', 1.2); s.bar((-R + 1.2, H - .2, D - 1.25), (R - 1.2, H, D - 1.0), 'fildisi', 1.2)
		for e in (-1, 1): s.g.box((e * (R - 1.5) - .02, H - .05, B + 2.9), (e * (R - 1.5) + .02, H - .03, D - 1.3), 'isik', (1, .8, .55), 1); s.lamp((e * (R - 1.75), H - .12, .6), (.2, 2 * D - 4.4), 70, (1, .78, .52))
		for x, z in ((-3.6, -1.2), (3.6, -1.2), (-3.6, 3.4), (3.6, 3.4), (0, 1.1)):
			k2 = 1.55 if x == 0 else 1.15; s.put('Chandelier_03', x, z, .3, H - 1.04 * k2 - .01, k2, False); y = H - .6 * k2 - .16
			for i in range(8): t = i * math.tau / 8 + .3; s.g.box((x + math.cos(t) * .34 * k2 - .012, y, z + math.sin(t) * .34 * k2 - .012), (x + math.cos(t) * .34 * k2 + .012, y + .05 * k2, z + math.sin(t) * .34 * k2 + .012), 'isik', (1, .84, .56), 1)
			s.lamp((x, y - .35, z), 0, 260 if x == 0 else 150, (1, .83, .6), sphere=.16)
		# sahne: basamak, tül perde, çiçekli kemer, nikâh masası
		sx, sz = 3.7, B + 2.5; s.a.box((-sx, 0, B), (sx, .2, sz), 'duz', (.93, .9, .85), .5, 'nd'); s.a.box((-sx - .35, 0, B), (sx + .35, .1, sz + .35), 'duz', (.93, .9, .85), .5, 'nd'); s.g.box((-sx, .17, sz + .001), (sx, .19, sz + .008), 'isik', (1, .72, .6), 1); s.lamp((0, .14, sz + .12), (7.2, .04), 12, (1, .7, .58))
		s.perde(-sx - .2, sx + .2, .2, H - .3, B + .22, 'porselen', .06, 5.5); s.bar((-sx - .4, H - .42, B), (sx + .4, H - .2, B + .4), 'fildisi')
		for e in (-1, 1):
			x0 = e * (sx + .15); s.perde(min(x0, x0 - e * 1.1), max(x0, x0 - e * 1.1), .2, H - .35, B + .5, 'pudra', .07, 6, 's', .0)
			for i in range(3): s.lamp((e * (1.2 + i * 1.1), .28, B + .55), (.5, .05), 26, (1, .68, .62), spread=2.6) if False else None
		for i in range(6): s.g.box((-3.1 + i * 1.24 - .05, .2, B + .46), (-3.1 + i * 1.24 + .05, .215, B + .54), 'isik', (1, .66, .6), 1); s.lamp((-3.1 + i * 1.24, .3, B + .5), 0, 16, (1, .64, .56), sphere=.05)
		pts = [(math.cos(t) * 1.45, .2 + 1.35 + math.sin(t) * 1.15 if t > 0 and t < P else 0, B + .85) for t in np.linspace(0, P, 15)]; pts[0] = (1.45, 1.55, B + .85); pts[-1] = (-1.45, 1.55, B + .85); s.pipe([(1.45, .2, B + .85)] + pts + [(-1.45, .2, B + .85)], .03, 'altin', 6)
		q = [(1.45, .2 + i * .27, B + .87) for i in range(5)] + pts[1:-1] + [(-1.45, 1.28 - i * .27, B + .87) for i in range(5)]
		for i, (x, y, z) in enumerate(q): s.cicek(x, y, z, .17 + .05 * math.sin(i * 2.3), 20 if y > 1.4 or i in (0, len(q) - 1) else 13, ['porselen', 'pudra', 'pembe', 'gulkurusu', 'porselen'], i)
		for e in (-1, 1): s.lathe(e * 2.7, .2, B + 1.3, [(.16, 0), (.16, .03), (.05, .06), (.035, .6), (.1, .72), (.13, .8)], 'altin', 16); s.cicek(e * 2.7, 1.2, B + 1.3, .26, 46, ['porselen', 'pudra', 'pembe', 'gulkurusu'], 40 + e)
		# nikâh masası sahnenin önünde, sağda; önü örtülü
		x0, x1, z0, z1 = -1.1, 1.1, B + 1.55, B + 2.15; s.a.box((x0, .93, z0), (x1, .955, z1), 'duz', lin('f1eee6'), .2); s.perde(x0, x1, .21, .945, z1 + .01, 'porselen', .025, 9); s.perde(z0, z1, .21, .945, x1, 'porselen', .02, 9, 'e'); s.perde(z0, z1, .21, .945, x0, 'porselen', .02, 9, 'w')
		for i in range(7): t = (i + .5) / 7; s.cicek(x0 + (x1 - x0) * t, .86 - .1 * math.sin(t * P), z1 + .05, .07, 8, ['porselen', 'pudra', 'gulkurusu'], 60 + i)
		s.bar((-.16, .956, z0 + .2), (.16, .985, z0 + .42), 'kirmizi', 1, .005); s.pipe([(.25, .965, z0 + .25), (.37, .965, z0 + .38)], .006, 'altin', 6)
		s.solid.append([-sx - .35, B, sx + .35, sz + .35])
		# kırmızı halı yerine fildişi yolluk ve pist
		a.quad(*[(x, .004, z) for x, z in ((-.75, D - .2), (.75, D - .2), (.75, sz + .36), (-.75, sz + .36))], 'duz', lin('efe3d2'), .05)
		for e in (-1, 1): s.bar((e * .75 - .025, 0, sz + .36), (e * .75 + .025, .008, D - .2), 'altin', 1.2)
		# masalar: sahneye bakan iki sıra
		for i, (x, z) in enumerate(((-3.3, -1.5), (3.3, -1.5), (-6.3, .2), (6.3, .2), (-3.5, 2.3), (3.5, 2.3), (-6.4, 4.0), (6.4, 4.0), (-3.3, 5.3), (3.3, 5.3))): s.masa(x, z, .8, 6, None, i)
		# düğün pastası
		x, z = 5.6, B + 1.2; s.lathe(x, 0, z, [(.5, 0), (.47, .3), (.46, .74), (.46, .76)], 'porselen', 26); y = .76
		for r, h in ((.3, .2), (.235, .19), (.17, .18), (.11, .16)): s.lathe(x, y, z, [(r, 0), (r, h - .015), (r - .015, h)], 'fildisi', 26); s.lathe(x, y, z, [(r + .008, 0), (r + .008, .022)], 'altin', 26); s.cicek(x + r * .75, y + .03, z + r * .6, .05, 7, ['pembe', 'pudra', 'gulkurusu'], int(r * 100)); y += h
		s.cicek(x, y + .02, z, .06, 9, ['porselen', 'pembe'], 5)
		# çalgı köşesi: hoparlör, mikrofon, org
		x = -5.7
		for e in (-1, 1): s.bar((x + e * 1.15 - .22, .9, B + .7), (x + e * 1.15 + .22, 1.6, B + 1.1), 'siyah', .6, .02); s.pipe([(x + e * 1.15, 0, B + .9), (x + e * 1.15, .9, B + .9)], .02, 'koyu', 8)
		for e in (-1, 1):
			for y, r in ((1.1, .15), (1.42, .07)): s.disc(x + e * 1.15, y, B + 1.103, r, 'duz', (.03, .032, .036), .3, 20)
		s.bar((x - .55, .9, B + .95), (x + .55, 1.0, B + 1.3), 'siyah', .8, .01); s.bar((x - .5, 1.0, B + 1.13), (x + .5, 1.012, B + 1.28), 'porselen')
		for i in range(20): s.bar((x - .48 + i * .05, 1.012, B + 1.13), (x - .46 + i * .05, 1.02, B + 1.22), 'siyah')
		for e in (-1, 1): s.pipe([(x - .4 * e, 0, B + 1.0), (x + .4 * e, .9, B + 1.15)], .014, 'koyu', 6)
		s.pipe([(x + .1, 0, B + 1.75), (x + .1, 1.45, B + 1.75)], .01, 'koyu', 6); s.lathe(x + .1, 1.45, B + 1.75, [(.018, 0), (.022, .1), (.034, .12), (.03, .17)], 'celik', 12); s.lathe(x + .1, 0, B + 1.75, [(.14, 0), (.13, .015)], 'koyu', 16)
		for x, z in ((-R + .6, D - .7), (R - .6, D - .7), (-R + .6, B + .6), (R - .6, B + .6)): s.put('potted_plant_01', x, z, x, 0, 1.25)
		s.window(-R, 2, 9, 2.6, 2.6, 'w', 260); s.window(R, 2, 9, 2.6, 2.6, 'e', 260)

	def ev(s):
		global KUMAS; KUMAS = ('zeytin', 'porselen', 'pembe', 'hardal', 'fildisi'); R, B, H, D = s.R, s.B, s.H, s.D; a = s.a
		k = [(0, H, 'duz_siva', (.90, .86, .78), 0)]; s.oda('parke', (1.06, .98, .88), .35, (.97, .96, .93), k, [(0, H, 'duz_siva', (.72, .76, .70), 0)])
		s.silme(0, .09, .018, 'porselen'); s.silme(H - .1, .1, .07, 'porselen')
		# --- mutfak: arka duvarın sağı
		x0, x1 = .9, R; t = (.90, .87, .80); s.a.box((x0, .1, B), (x1, .88, B + .6), 'duz', t, .35, 'n'); s.bar((x0 + .02, 0, B), (x1, .1, B + .55), 'koyu'); s.a.box((x0 - .02, .88, B), (x1, .92, B + .63), 'mermer', (1, .98, .95), .75, 'n')
		a.quad((x0, .92, B + .006), (x1, .92, B + .006), (x1, 1.5, B + .006), (x0, 1.5, B + .006), 'fayans', (1.05, 1.06, 1.02), .7)
		for i in range(7):
			x = x0 + .02 + i * (x1 - x0) / 7; w = (x1 - x0) / 7 - .03
			if i == 3: continue
			s.cerceve(x, x + w, .14, .85, B + .6, 's', 'krem', .05); s.pipe([(x + w * .35, .8, B + .64), (x + w * .65, .8, B + .64)], .007, 'altin', 6)
			if i in (2, 3, 4): continue
			s.a.box((x - .015, 1.5, B), (x + w + .015, 2.35, B + .34), 'duz', (.42, .50, .44), .35, 'n'); s.cerceve(x, x + w, 1.53, 2.32, B + .34, 's', 'zeytin', .05); s.pipe([(x + w * .5, 1.58, B + .38), (x + w * .5, 1.72, B + .38)], .007, 'altin', 6)
		x = x0 + 3.5 * (x1 - x0) / 7; s.put('electric_stove', x, B + .33, 0, .0, 1.05, False)
		s.bar((x - .3, 1.55, B), (x + .3, 1.68, B + .45), 'celik', .5, .01); s.bar((x - .16, 1.68, B), (x + .16, H - .1, B + .28), 'celik', .6, .01); s.g.box((x - .2, 1.545, B + .2), (x + .2, 1.55, B + .24), 'isik', (1, .9, .72), 1); s.lamp((x, 1.53, B + .25), (.4, .05), 9, (1, .88, .7))
		for e in (-1, 1): # açık raf
			q = x + e * (x1 - x0) / 7; s.bar((q - .28, 1.75, B), (q + .28, 1.785, B + .24), 'ahsap'); s.bar((q - .28, 2.1, B), (q + .28, 2.135, B + .24), 'ahsap')
			for i in range(4): s.lathe(q - .2 + i * .13, 1.785, B + .12, [(.03, 0), (.045, .06), (.046, .09), (.04, .09)], ('porselen', 'gokmavi', 'hardal', 'porselen')[i], 12)
			for i in range(3): s.lathe(q - .17 + i * .17, 2.135, B + .12, [(.05, 0), (.05, .13), (.054, .132), (.054, .155), (.015, .17)], ('fildisi', 'pas', 'zeytin')[(i + e) % 3], 12)
		s.put('brass_pot_01', x + .13, B + .42, .5, .915, .72, False); s.lathe(x - .13, .915, B + .25, [(.085, 0), (.095, .1), (.06, .13), (.06, .14)], 'galvaniz', 16); s.lathe(x - .13, 1.055, B + .25, [(.055, 0), (.06, .07), (.045, .085), (.012, .09), (.014, .11)], 'galvaniz', 16); s.pipe([(x - .05, .96, B + .25), (x + .0, 1.03, B + .27)], .01, 'galvaniz', 6)
		q = x0 + 5.5 * (x1 - x0) / 7; s.a.box((q - .3, .921, B + .12), (q + .3, .924, B + .5), 'duz', (.5, .52, .54), .8); s.a.box((q - .26, .9245, B + .16), (q + .26, .925, B + .46), 'duz', (.16, .17, .18), .8); s.pipe([(q, .92, B + .1), (q, 1.16, B + .1), (q, 1.2, B + .15), (q, 1.2, B + .24), (q, 1.15, B + .27)], .012, 'celik', 8)
		s.put('vintage_microwave', x0 + .45, B + .3, 0, .92, .5, False); s.put('jug_01', x0 + 1.15, B + .3, .5, .92, .9, False)
		# buzdolabı sağ duvarda
		s.bar((R - .68, 0, B + .66), (R, 1.86, B + 1.3), 'porselen', .6, .02); s.bar((R - .7, .72, B + .67), (R - .67, .735, B + 1.29), 'gri'); s.pipe([(R - .715, .85, B + .74), (R - .715, 1.3, B + .74)], .01, 'celik', 6); s.pipe([(R - .715, .35, B + .74), (R - .715, .65, B + .74)], .01, 'celik', 6)
		for i, c in enumerate(('kirmizi', 'sari', 'gokmavi')): s.bar((R - .705, 1.45 + .1 * (i % 2), B + .85 + i * .12), (R - .695, 1.5 + .1 * (i % 2), B + .9 + i * .12), c)
		# --- yemek masası: mutfağın önünde
		mx, mz = 2.5, -1.35; s.a.box((mx - .8, .72, mz - .42), (mx + .8, .755, mz + .42), 'mese', (.85, .68, .5), .4)
		for e in (-1, 1):
			for f in (-1, 1): s.pipe([(mx + e * .72, 0, mz + f * .36), (mx + e * .66, .72, mz + f * .32)], .026, 'ahsap', 8)
		for e in (-1, 1): s.put('dining_chair_02', mx + e * .45, mz + .62, P, 0, 1, False); s.put('dining_chair_02', mx + e * .45, mz - .62, 0, 0, 1, False)
		s.solid.append([mx - .85, mz - .9, mx + .85, mz + .9]); s.put('wooden_bowl_01', mx, mz, 0, .755, .85, False)
		for i in range(5): s.put('food_apple_01' if i % 2 else 'food_pomegranate_01', mx + .075 * math.cos(i * 1.256), mz + .075 * math.sin(i * 1.256), i, .785, .9, False)
		s.put('modern_ceiling_lamp_01', mx, mz, 0, H - .95, 1, False); s.g.box((mx - .05, H - .93, mz - .05), (mx + .05, H - .9, mz + .05), 'isik', (1, .84, .6), 1); s.lamp((mx, H - .97, mz), 0, 85, (1, .8, .56), sphere=.08)
		# --- oturma: sol taraf
		cx, cz = -2.35, .75; W_, D_ = 1.55, 1.1; a.quad((cx - W_, .012, cz + D_), (cx + W_, .012, cz + D_), (cx + W_, .012, cz - D_), (cx - W_, .012, cz - D_), 'hali', (1, 1, 1), 0, [(0, 0), (1, 0), (1, 1), (0, 1)])
		for e in (-1, 1): # saçak
			for i in range(44): s.bar((cx + e * W_, .0, cz - D_ + .03 + i * .0485), (cx + e * (W_ + .07), .008, cz - D_ + .045 + i * .0485), 'fildisi', 2)
		s.put('sofa_02', -4.55, .75, P / 2, 0, 1.12); s.put('throw_pillows_01', -4.62, 1.15, P / 2, .47, .7, False); s.put('modern_coffee_table_01', cx, cz, 0, 0, 1, True); s.put('modern_arm_chair_01', -2.2, 2.6, P - .2)
		s.put('tea_set_01', cx, cz, P / 2, .39, .62, False)
		# televizyon ünitesi: arka duvarın solu
		s.put('modern_wooden_cabinet', -2.55, B + .28, 0); s.bar((-3.25, 1.0, B + .02), (-1.85, 1.8, B + .07), 'siyah', .7, .008); a.quad((-3.22, 1.03, B + .072), (-1.88, 1.03, B + .072), (-1.88, 1.77, B + .072), (-3.22, 1.77, B + .072), 'duz', (.018, .02, .026), .95)
		s.put('mantel_clock_01', -3.45, B + .27, 0, .68, 1, False); s.put('ceramic_vase_01', -1.55, B + .27, 0, .68, .8, False); s.cicek(-1.55, 1.06, B + .27, .12, 18, ['pembe', 'porselen', 'hardal'], 3); s.put('book_encyclopedia_set_01', -2.55, B + .26, 0, .68, .8, False)
		s.put('wooden_bookshelf_worn', -4.5, B + .3, 0, 0, .92)
		for j, y in enumerate((.24, .55, .84, 1.13, 1.42)): # raflar: sıra sıra kitap, arada süs
			x = -5.0
			while x < -4.0:
				if s.r.random() < .16: s.put(('ceramic_vase_01', 'hanging_picture_frame_03', 'brass_pot_01')[int(s.r.integers(3))], x + .1, B + .24, 0, y, .42, False); x += .24; continue
				w, h = s.r.uniform(.022, .045), s.r.uniform(.17, .235); s.bar((x, y, B + .16), (x + w, y + h, B + .33), ('pas', 'lacivert', 'krem', 'zeytin', 'bakir', 'koyu', 'hardal', 'gulkurusu', 'turkuaz')[int(s.r.integers(9))]); x += w + .002
		s.put('hanging_picture_frame_03', -1.2, B + .01, 0, 1.45, .9, False)
		# pencere, tül ve perde: sol duvar (camı oyun koyar)
		s.bar((-R, 2.42, -1.15), (-R + .12, 2.5, 2.65), 'ahsap', .8); s.perde(-1.1, -.35, .03, 2.45, -R + .1, 'zeytin', .045, 8, 'e'); s.perde(1.85, 2.6, .03, 2.45, -R + .1, 'zeytin', .045, 8, 'e'); s.window(-R, .75, 2.1, 1.45, 1.6, 'w', 230)
		# beşik köşesi boş durur: sağ ön; koridor kapısı sağ duvarda
		zc = .9; s.bar((R - .05, 0, zc - .5), (R, 2.12, zc + .5), 'porselen', .8); s.bar((R - .065, .02, zc - .42), (R - .045, 2.05, zc + .42), 'fildisi', .7)
		for y0, y1 in ((.2, .95), (1.1, 1.9)): s.cerceve(zc - .3, zc + .3, y0, y1, R - .065, 'w', 'porselen', .03)
		s.pipe([(R - .1, 1.02, zc - .34), (R - .1, 1.02, zc - .22)], .01, 'altin', 6); s.put('ornate_mirror_01', R - .02, 2.1, -P / 2, 1.3, 1.0, False); s.put('drawer_cabinet', R - .25, 2.2, -P / 2, 0, .9) if False else None
		s.put('potted_plant_02', -4.7, 2.75, .6, 0, 1.0); s.put('potted_plant_01', .35, B + .4, 2, 0, .95); s.put('wall_clock', .45, B + .03, 0, 1.95, .9, False)
		for z, q, k in ((-2.6, 'hanging_picture_frame_01', .95), (-1.75, 'hanging_picture_frame_03', 1.0)): s.put(q, -R + .02, z, P / 2, 1.35, k, False)
		s.put('Chandelier_01', cx, cz, .2, H - .82, 1, False); s.g.box((cx - .05, H - .5, cz - .05), (cx + .05, H - .47, cz + .05), 'isik', (1, .84, .6), 1); s.lamp((cx, H - .9, cz), 0, 165, (1, .81, .58), sphere=.2)
		for i in range(6): u = i * P / 3 + .2; s.lamp((cx + math.cos(u) * .28, H - .33, cz + math.sin(u) * .28), 0, 5, (1, .8, .55), sphere=.03)
		s.lamp((3.0, H - .06, 1.6), (.5, .5), 42, (1, .84, .64)); s.g.box((2.85, H - .03, 1.45), (3.15, H - .01, 1.75), 'isik', (1, .9, .75), 1, 'u')

	def build(s):
		g.Salon.build(s)
		for x, z, w, h, y, yon, watt in s.gun:
			l = bpy.data.lights.new('gun', 'AREA'); l.shape = 'RECTANGLE'; l.size = w; l.size_y = h; l.energy = watt
			o = bpy.data.objects.new('gun', l); o.location = G(x + {'w': .03, 'e': -.03}.get(yon, 0), y, z - (.03 if yon == 's' else 0)); o.rotation_euler = {'w': (P / 2, 0, -P / 2), 'e': (P / 2, 0, P / 2), 's': (P / 2, 0, 0), 'u': (0, 0, 0)}[yon]; bpy.context.collection.objects.link(o); s.day.append(o)
	def eye(s): return {'parca': ((0, 1.65, 2.9), (0, 1.25, -3)), 'banka': ((0, 1.75, 2.6), (0, 1.45, -2.5)), 'kafe': ((1.75, 1.62, 1.5), (1.1, 1.36, -2.3)), 'kuafor': ((.2, 1.6, 2.4), (-1.0, 1.25, -1.55)), 'galeri': ((9, 1.9, 7.5), (-3, 1.4, -8)), 'eksper': ((-1.5, 1.7, 5.4), (-1.0, 1.4, -2)), 'tamir': ((0, 1.8, 6.5), (0, 1.5, -2)), 'yikama': ((1.6, 1.7, 5.5), (-.6, 1.2, -2)), 'market': ((0, 1.6, 4.2), (0, 1.3, -1)), 'hurda': ((3.5, 1.7, 5.5), (-1.5, 1.3, -3)), 'dugun': ((1.2, 1.9, 7.4), (-.2, 1.5, -6)), 'ev': ((4.3, 1.75, 3.7), (-1.1, .85, -1.3))}[s.ad]

ODA = {'parca': (5.2, 3.4, 4.5), 'banka': (5.6, 3.5, 4.6), 'kafe': (5.0, 3.3, 3.7), 'kuafor': (4.5, 3.1, 3.2),
	'galeri': (18.4, 5.1, 8.95), 'eksper': (6.7, 3.6, 2.88), 'tamir': (6.7, 3.8, 3.0), 'hurda': (7.5, 5.0, 7.5), 'yikama': (6.64, 2.98, 3.8), 'market': (5.1, 3.08, 1.65), 'dugun': (9.0, 4.8, 8.0), 'ev': (5.3, 2.75, 4.0)}
USTA = ('eksper', 'tamir', 'hurda') # garajın eşya atlasını kullanır
AILE = ('dugun', 'ev') # kendi eşya atlası
AILE_PROPS = {'Chandelier_01': (3000, 512), 'Chandelier_03': (3600, 512), 'modern_wooden_cabinet': (900, 512), 'electric_stove': (1500, 512), 'potted_plant_01': (4200, 512), 'potted_plant_02': (3600, 512), 'sofa_02': (2600, 512), 'modern_arm_chair_01': (1800, 512),
	'dining_chair_02': (2400, 512), 'wooden_bookshelf_worn': (1400, 512), 'modern_coffee_table_01': (500, 512), 'throw_pillows_01': (1800, 512), 'tea_set_01': (3000, 512), 'mantel_clock_01': (900, 256), 'food_apple_01': (200, 256), 'food_pomegranate_01': (300, 256), 'wooden_bowl_01': (500, 256),
	'ceramic_vase_01': (600, 256), 'book_encyclopedia_set_01': (2000, 256), 'brass_pot_01': (700, 256), 'jug_01': (600, 256), 'vintage_microwave': (800, 256), 'hanging_picture_frame_03': (400, 256), 'hanging_picture_frame_01': (300, 256), 'ornate_mirror_01': (700, 256), 'wall_clock': (900, 256), 'modern_ceiling_lamp_01': (900, 256)}
g.FLAT['pudra'] = 'f0d9d2'
g.TEX['hali'] = ('', 0, 0, 1.0)
def hali():
	"""Kilim halı: ortada madalyon, kenarda bordürler; çizilir, üstüne iplik dokusu."""
	from PIL import Image, ImageDraw
	w, h = 1024, 724; im = Image.new('RGB', (w * 2, h * 2), '#7c1f22'); d = ImageDraw.Draw(im); C = lambda *q: [v * 2 for v in q]
	for i, c in enumerate(('#e7d8b8', '#1f2f45', '#e7d8b8', '#8f2a26')): e = (10, 18, 92, 100)[i]; d.rectangle(C(e, e, w - e, h - e), fill=c)
	def yildiz(x, y, r, c, n=8, k=.55): d.polygon([v * 2 for i in range(n * 2) for v in (x + math.cos(i * P / n) * r * (1 if i % 2 == 0 else k), y + math.sin(i * P / n) * r * (1 if i % 2 == 0 else k))], fill=c)
	for i in range(13):
		for y in (55, h - 55): x = 55 + i * (w - 110) / 12; yildiz(x, y, 30, '#c9973f', 4, .5); yildiz(x, y, 17, '#a8332c', 4, .6); yildiz(x, y, 7, '#e7d8b8', 4, .6)
	for i in range(1, 8):
		for x in (55, w - 55): y = 55 + i * (h - 110) / 8; yildiz(x, y, 30, '#c9973f', 4, .5); yildiz(x, y, 17, '#a8332c', 4, .6); yildiz(x, y, 7, '#e7d8b8', 4, .6)
	for x in range(130, w - 110, 52):
		for y in range(138, h - 110, 52): yildiz(x + 26 * (y // 52 % 2), y, 12, '#5f1719', 4, .4); yildiz(x + 26 * (y // 52 % 2), y, 5, '#c9973f', 4, .5)
	for k, c in ((1, '#e7d8b8'), (.94, '#1f2f45'), (.78, '#c9973f'), (.74, '#8f2a26'), (.52, '#e7d8b8'), (.47, '#2c4a4f'), (.28, '#c9973f'), (.22, '#8f2a26')):
		n = 24; d.polygon([v * 2 for i in range(n * 2) for v in (w / 2 + math.cos(i * P / n) * 300 * k * (1 if i % 2 else .93), h / 2 + math.sin(i * P / n) * 205 * k * (1 if i % 2 else .93))], fill=c)
	for i in range(12): t = i * P / 6; yildiz(w / 2 + math.cos(t) * 190, h / 2 + math.sin(t) * 130, 24, '#e7d8b8', 6, .5); yildiz(w / 2 + math.cos(t) * 190, h / 2 + math.sin(t) * 130, 12, '#a8332c', 6, .5)
	for sx in (-1, 1):
		for sy in (-1, 1):
			for r, c in ((150, '#1f2f45'), (120, '#c9973f'), (108, '#2c4a4f'), (60, '#e7d8b8'), (46, '#8f2a26')): x, y = w / 2 + sx * (w / 2 - 100), h / 2 + sy * (h / 2 - 108); d.polygon(C(x, y, x - sx * r, y, x - sx * r * .7, y - sy * r * .7, x, y - sy * r), fill=c)
	a = np.asarray(im.resize((1024, 1024), Image.LANCZOS)).astype('f4') / 255; r = np.random.default_rng(1); Y, X = np.mgrid[0:1024, 0:1024]; a = a * (1 + .05 * np.sin(Y * 2.1)[..., None] + r.normal(0, .05, (1024, 1024, 1)) + .05 * np.sin(Y / 1024 * 60 + np.sin(X / 90))[..., None]); save(np.clip(a[::-1], 0, 1) * .92, f'{GAME}/models/garaj/kap_hali.jpg', q=88)
if WHAT == 'aile':
	g.PROPS = AILE_PROPS; g.AH = 2560; g.ESYA = '/models/ic/esya_aile.jpg'; g.ATLAS = 'aile'; clean(); hali(); g.atlas(); sys.exit()
if WHAT == 'atlas': atlas()
elif WHAT == 'kap':
	g.TEX = {k: v for k, v in g.TEX.items() if k in YENI}; g.textures(); doku()
elif WHAT == 'son':
	clean()
	for ad in ODA:
		if not os.path.exists(f'{OUT}/solid_{ad}.json'): continue
		_, gain = json.load(open(f'{OUT}/solid_{ad}.json')); a = arr(bpy.data.images.load(f'{OUT}/pano_{ad}.hdr'))[..., :3] * gain; y = np.maximum(a.mean(2, keepdims=True), 1e-5); a = (a / y * .6 + .4) * y ** .85
		save((np.clip(a / 4, 0, 1) ** (1 / 2.2)).astype('f4'), f'{GAME}/env/yansima_mekan_{ad}.jpg', q=88)
		h, w = a.shape[:2]; b = np.minimum(a, 12).reshape(h // 4, 4, w // 4, 4, 3).mean((1, 3)).astype('f4')
		im = bpy.data.images.new('h', w // 4, h // 4, float_buffer=True); im.pixels.foreach_set(np.concatenate([b, np.ones(b.shape[:2] + (1,), 'f4')], 2).ravel()); im.file_format = 'HDR'; im.filepath_raw = f'{GAME}/env/mekan_{ad}.hdr'; im.save()
else:
	for ad in WHAT.split(','):
		s = Mekan(ad, *ODA[ad]); s.build(); e, t = s.eye()
		if SPP <= 24: s.shot(f'{OUT}/m_{ad}.png', e, t, spp=SPP); continue
		if 'yaz' not in sys.argv: s.shot(f'{OUT}/pano_{ad}.hdr', (0, 1.5, .4), 0, 1024, 512, pano=True, spp=64)
		s.bake()
