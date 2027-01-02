"""Açık sahalar. 3: benzinlik (beton anolar, pompa adaları, pompalar), 4: hurdalık avlusu (sac çit, balyalar, baraka). Işığı make_cephe.py ile aynı yoldan pişirilir.
Kullanım: python -I tools/make_istasyon.py <poly haven klasörü> <çalışma klasörü> <3|4> [örnek]
Çıkan: models/garaj/cephe_<no>.glb + .png. Orta nokta: 3 saçağın altı (dünyada -28, 0, 26.2), 4 avlunun ortası (28, 0, 42)."""
import sys, os
NO = int(sys.argv[3])
SPP = sys.argv[4] if len(sys.argv) > 4 else '96'
sys.argv = [sys.argv[0], sys.argv[1], sys.argv[2], 'yok', SPP]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_cephe as mc
from make_cephe import mg, bpy, np, math, Mesh, G, tex_mat, Matrix, Vector

class Istasyon(mc.Cephe):
	def doldur(s):
		a = s.a; r = np.random.default_rng(4); Y = .045; base = np.array((.6, .6, .59))
		X = np.linspace(-6.9, 6.9, 6); Z = np.linspace(-5.1, 5.0, 5)
		for i in range(5):
			for j in range(4):
				t = base * r.uniform(.92, 1.06); dx, dz = r.uniform(0, 3, 2); g = .01; P = [(X[i] + g, Y, Z[j + 1] - g), (X[i + 1] - g, Y, Z[j + 1] - g), (X[i + 1] - g, Y, Z[j] + g), (X[i] + g, Y, Z[j] + g)]
				a.quad(*P, 'zemin', t, 0, [((q[0] + dx) / 3.4, (q[2] + dz) / 3.4) for q in P])
		a.quad((-6.9, Y - .008, 5), (6.9, Y - .008, 5), (6.9, Y - .008, -5.1), (-6.9, Y - .008, -5.1), 'duz', (.08, .08, .075))
		for e in (-1, 1):
			x = e * 3.2
			# ada: beton kaldırım, sarı siyah kenar taşı
			a.box((x - .66, 0, -2.62), (x + .66, .2, 2.62), 'zemin', (.72, .71, .68), 0, 'd')
			for k in range(12):
				z = -2.62 + k * .4367; c = (.75, .5, .03) if k % 2 else (.03, .03, .032)
				for q in (-1, 1): a.quad(*[(x + q * .665, y, w) for y, w in (((.03, z + .4367), (.03, z), (.2, z), (.2, z + .4367)) if q > 0 else ((.03, z), (.03, z + .4367), (.2, z + .4367), (.2, z)))], 'duz', c)
			for q in (-1, 1): a.quad(*[(x + w, y, q * 2.625) for w, y in (((-.66, .03), (.66, .03), (.66, .2), (-.66, .2)) if q > 0 else ((.66, .03), (-.66, .03), (-.66, .2), (.66, .2)))], 'duz', (.75, .5, .03))
			for z in (-2.42, 2.42): # koruma direkleri
				for w in (-.42, .42): s.pipe([(x + w, .2, z), (x + w, .95, z)], .055, 'sari', 12); s.pipe([(x + w, .5, z), (x + w, .62, z)], .057, 'siyah', 12); s.pipe([(x + w, .95, z), (x + w, .97, z)], .045, 'sari', 12)
			for z in (-.75, .75): s.pompa(x, z)
			s.put('metal_trash_can', x, 1.55, .3, .2, .8, False); s.put('korean_fire_extinguisher_01', x + .1, -1.5, 0, .2, 1, False); s.put('oil_tin', x - .25, -1.52, .4, .2, 1.3, False)
			for q in range(3): s.bar((x - .3 + q * .2 - .08, .2, -1.72), (x - .3 + q * .2 + .06, .2 + .18, -1.62), ('mavi', 'kirmizi', 'sari')[q], .9, .01)
	def pompa(s, x, z):
		y = .2; b = lambda x0, y0, z0, x1, y1, z1, c, k=1.0, e=.0: s.bar((x + x0, y + y0, z + z0), (x + x1, y + y1, z + z1), c, k, e)
		b(-.29, 0, -.43, .29, .09, .43, 'siyah'); b(-.27, .09, -.42, .27, 1.02, .42, 'beyaz', .95, .02); b(-.25, 1.02, -.42, .25, 1.72, .42, 'antrasit', .8, .03); b(-.29, 1.72, -.45, .29, 1.95, .45, 'kirmizi', 1, .03)
		for q in (-1, 1):
			u = lambda a, c: (min(q * a, q * c), max(q * a, q * c)); w = lambda a, y0, z0, c, y1, z1, col, k=1.0, e=0.0: b(u(a, c)[0], y0, z0, u(a, c)[1], y1, z1, col, k, e)
			w(.25, 1.3, -.36, .262, 1.66, .12, 'siyah', .7); w(.262, 1.52, -.32, .266, 1.61, .08, 'galvaniz', .75); w(.262, 1.38, -.32, .266, 1.47, .08, 'galvaniz', .75) # göstergeler
			for i in range(5): w(.266, 1.535, -.28 + i * .07, .268, 1.595, -.25 + i * .07, 'siyah'); w(.266, 1.395, -.28 + i * .07, .268, 1.455, -.25 + i * .07, 'siyah')
			w(.25, 1.36, .17, .275, 1.62, .37, 'gri', .7, .006)
			for i in range(12): w(.275, 1.39 + (i // 3) * .055, .195 + (i % 3) * .055, .283, 1.425 + (i // 3) * .055, .235 + (i % 3) * .055, 'beyaz' if i != 11 else 'yesil')
			w(.27, .55, -.4, .278, .98, .4, 'kirmizi', 1); w(.278, .7, -.4, .281, .76, .4, 'beyaz'); w(.27, .14, -.36, .276, .48, .36, 'galvaniz', .8)
			for i, c in enumerate(('yesil', 'siyah', 'sari')): # tabancalar ve hortumlar
				Z = z - .27 + i * .27; X = lambda t: x + q * t
				w(.25, 1.04, Z - z - .075, .272, 1.26, Z - z + .075, 'siyah', .6)
				s.pipe([(X(.29), y + 1.24, Z), (X(.33), y + 1.12, Z)], .032, c, 8); s.pipe([(X(.33), y + 1.12, Z), (X(.3), y + 1.0, Z)], .02, 'celik', 7); s.pipe([(X(.29), y + 1.23, Z + .0), (X(.38), y + 1.2, Z), (X(.36), y + 1.08, Z)], .01, c, 6)
				p = [(X(.27), y + 1.72, Z + .04), (X(.42), y + 1.6, Z + .05), (X(.46), y + 1.1, Z + .06), (X(.43), y + .55, Z + .05), (X(.4), y + .38, Z + .02), (X(.38), y + .55, Z - .02), (X(.36), y + 1.0, Z), (X(.34), y + 1.22, Z)]
				s.pipe(p, .016, 'siyah', 7)
	def cevre(s, block):
		block((-6.3, 4.62, -4.2), (6.3, 5.38, 4.2), (.75, .75, .75)); block((-6.4, 0, 6.9), (6.4, 3.5, 8.7), (.7, .7, .7)); block((-40, -.3, -40), (40, 0, 40), (.22, .22, .22))
		for e in (-3.2, 3.2):
			for z in (-1.9, 1.9): block((e - .17, .1, z - .17), (e + .17, 4.62, z + .17), (.7, .7, .7))

class Avlu(mc.Cephe):
	def yatik(s, ad, x, z, y, turn):
		"""Dik modellenmiş lastiği, jantı yere yatırır."""
		o = s.put(ad, 0, 0, 0, solid=False); v = np.array([w.co for w in o.data.vertices]); d = v.max(0) - v.min(0); M = Matrix.Translation(-Vector((v.max(0) + v.min(0)) / 2)); k = int(np.argmin(d))
		if k != 2: M = Matrix.Rotation(math.pi / 2, 4, 'X' if k == 1 else 'Y') @ M
		o.data.transform(Matrix.Translation(G(x, y + d[k] / 2, z)) @ Matrix.Rotation(turn, 4, 'Z') @ M); return d[k]
	def yigin(s, x, z, n, seed):
		r = np.random.default_rng(seed); y = .05
		for i in range(n): y += s.yatik('old_tyre', x + r.uniform(-.04, .04), z + r.uniform(-.04, .04), y, r.uniform(0, 6)) * .97
	def doldur(s):
		a = s.a; r = np.random.default_rng(9); W = 6.76; Y = .045
		N = 5; E = np.linspace(-6.7, 6.7, N + 1)
		for i in range(N):
			for j in range(N): P = [(E[i], Y, E[j + 1]), (E[i + 1], Y, E[j + 1]), (E[i + 1], Y, E[j]), (E[i], Y, E[j])]; a.quad(*P, 'zemin_eski', (.62, .54, .45), .06, [(q[0] / 3.4, q[2] / 3.4) for q in P])
		# yamalı sac çit: iki yüzü de görünür, arkada direk ve kuşak
		def cit(x0, z0, x1, z1):
			L = math.hypot(x1 - x0, z1 - z0); n = max(1, round(L / 1.15)); ux, uz = (x1 - x0) / L, (z1 - z0) / L; nx, nz = -uz, ux
			for i in range(n):
				p, q = i * L / n - .03, (i + 1) * L / n + .03; h = 2.5 + r.uniform(-.18, .2); t = r.uniform(-.015, .015); m = ('sac_pas', 'sac', 'sac_pas', 'kepenk_pas', 'sac')[int(r.integers(5))]
				c = np.array([(1.2, 1.2, 1.2), (.6, .72, .76), (.85, .85, .8), (.45, .56, .5), (1.05, .9, .78), (.85, .4, .32)][int(r.integers(6))]) * r.uniform(.8, 1.1); c = c * .6 + c.mean() * .36; o = .022 * (i % 2) + .01
				f = lambda w, y, e: (x0 + ux * w + nx * e, y, z0 + uz * w + nz * e); y1, y2 = h + t, h - t
				a.quad(f(p, .02, o), f(q, .02, o), f(q, y2, o), f(p, y1, o), m, c); a.quad(f(q, .02, o - .012), f(p, .02, o - .012), f(p, y1, o - .012), f(q, y2, o - .012), m, c * .9)
			for i in range(0, n + 1, 2): x, z = x0 + ux * i * L / n - nx * .04, z0 + uz * i * L / n - nz * .04; s.bar((x - .035, 0, z - .035), (x + .035, 2.72, z + .035), 'pas')
			for y in (.7, 1.9): x, z = -nx * .035, -nz * .035; s.bar((min(x0, x1) + x - .02, y, min(z0, z1) + z - .02), (max(x0, x1) + x + .02, y + .05, max(z0, z1) + z + .02), 'pas')
		cit(-W, -W, W, -W); cit(W, -W, W, 6.6); cit(-W, 6.6, -W, -W); cit(-3.95, 6.6, -W, 6.6); cit(W, 6.6, 3.95, 6.6)
		# preslenmiş araba balyaları
		def balya(x, y, z, w, h, d, c, tr):
			n = 5; j = lambda: r.uniform(-.075, .075); P0 = {}; C, S = math.cos(tr), math.sin(tr)
			def v(i, k, l):
				if (i, k, l) not in P0: X, Z = (i / n - .5) * w + j(), (l / n - .5) * d + j(); P0[(i, k, l)] = (x + X * C + Z * S, y + k / n * h + (j() if 0 < k else 0) * .6, z - X * S + Z * C)
				return P0[(i, k, l)]
			for i in range(n):
				for k in range(n):
					q = np.array(c) * r.uniform(.5, 1.25); m = 'sac_pas' if r.random() < .55 else 'kepenk_pas'; f = lambda *p: a.quad(*p, m, q if r.random() < .75 else np.array((.5, .47, .44)) * r.uniform(.6, 1.2), .15)
					f(v(i, k, n), v(i + 1, k, n), v(i + 1, k + 1, n), v(i, k + 1, n)); f(v(i + 1, k, 0), v(i, k, 0), v(i, k + 1, 0), v(i + 1, k + 1, 0)); f(v(n, k, i + 1), v(n, k, i), v(n, k + 1, i), v(n, k + 1, i + 1)); f(v(0, k, i), v(0, k, i + 1), v(0, k + 1, i + 1), v(0, k + 1, i)); f(v(i, n, k + 1), v(i + 1, n, k + 1), v(i + 1, n, k), v(i, n, k))
		K = [(.6, .3, .26), (.33, .4, .52), (.8, .78, .73), (.6, .52, .32), (.34, .43, .37), (.5, .5, .52)]
		for i in range(4):
			for k in range((3, 4, 3, 2)[i]): balya(-.9 + i * 2.0 + r.uniform(-.08, .08), .04 + k * .8, -5.65 + r.uniform(-.08, .08), 1.86, .78, 1.35, K[(i * 2 + k * 3) % 6], r.uniform(-.06, .06))
		# baraka: sac kaplı, camlı, saçaklı
		x0, x1, z0, z1, h = -6.4, -2.8, -6.5, -3.9, 2.5; R_ = [(0, h, 'sac', (.5, .62, .64), 0)]
		for lo, hi, mt, c, gl in R_: a.box((x0, lo, z0), (x1, hi, z1), mt, c, gl, 'nud')
		a.box((x0 - .2, h, z0 - .15), (x1 + .2, h + .07, z1 + .45), 'sac_pas', (1.1, 1.05, 1), 0, 'nud'); s.bar((x0 - .03, 0, z1 - .02), (x0 + .05, h, z1 + .05), 'pas'); s.bar((x1 - .05, 0, z1 - .02), (x1 + .03, h, z1 + .05), 'pas')
		s.bar((-6.0, .04, z1), (-5.1, 2.08, z1 + .05), 'kahve' if 'kahve' in mg.FLAT else 'pas'); s.bar((-5.95, 1.15, z1 + .04), (-5.15, 1.95, z1 + .06), 'antrasit'); s.bar((-5.25, 1.0, z1 + .05), (-5.18, 1.06, z1 + .1), 'galvaniz')
		s.bar((-4.6, .95, z1), (-3.2, 1.95, z1 + .05), 'beyaz'); a.quad((-4.53, 1.02, z1 + .055), (-3.27, 1.02, z1 + .055), (-3.27, 1.88, z1 + .055), (-4.53, 1.88, z1 + .055), 'duz', (.05, .07, .08), .9); s.bar((-3.93, 1.0, z1 + .04), (-3.87, 1.9, z1 + .07), 'beyaz')
		s.pipe([(-3.4, 2.5, -5.4), (-3.4, 3.4, -5.4)], .06, 'pas', 10); s.pipe([(-3.4, 3.4, -5.4), (-3.4, 3.5, -5.4)], .1, 'pas', 10)
		s.put('plastic_monobloc_chair_01', -4.9, -3.3, .5, .045, 1, False); s.put('Barrel_01', -3.2, -3.45, 0, .045, 1, False); s.put('trashbag', -6.3, -3.3, 1, .045, 1, False)
		# lastikler, jantlar, variller, dolap kasa
		for i in range(6): s.yigin(-6.05 + (i % 3) * .78, -1.6 - (i // 3) * .82, (6, 4, 3, 7, 5, 2)[i], i)
		for i in range(16): t = r.uniform(0, 6.28); q = r.uniform(0, .75) * (1 - i / 24); s.yatik('rusted_wheel_rim_01', -5.7 + math.cos(t) * q, .3 + math.sin(t) * q, .05 + (i // 6) * .16, t)
		for i in range(4): s.put(('Barrel_01', 'barrel_03')[i % 2], 6.25, -1.9 + i * .72, i, .045, 1, False)
		s.put('wooden_crate_01', 6.1, 1.6, .2, .045, 1.1, False); s.put('metal_jerrycan_green', 6.1, 1.6, .5, .66, 1, False); s.put('small_lpg_tank', 6.35, 2.5, 0, .045, 1, False); s.put('trashbag', -6.2, 5.9, 2, .045, 1, False); s.put('cement_bag', 6.2, 5.8, .4, .045, 1, False)
		# vinç: kafes kule yerine kalın boru, kol, halat, kıskaç
		s.pipe([(5.9, 0, -3.4), (5.9, 5.6, -3.4)], .15, 'sari', 14); s.pipe([(5.9, 5.45, -3.4), (2.2, 4.95, -4.6)], .1, 'sari', 10); s.pipe([(5.9, 4.3, -3.4), (4.2, 5.2, -3.95)], .05, 'sari', 8); s.pipe([(5.9, .04, -3.4), (5.9, .1, -3.4)], .4, 'pas', 14); s.pipe([(2.2, 4.95, -4.6), (2.2, 3.75, -4.6)], .014, 'celik', 6); s.pipe([(2.2, 3.75, -4.6), (2.2, 3.55, -4.6)], .13, 'antrasit', 12)
		for i in range(5): t = i * 1.2566; s.pipe([(2.2 + math.cos(t) * .1, 3.6, -4.6 + math.sin(t) * .1), (2.2 + math.cos(t) * .42, 3.4, -4.6 + math.sin(t) * .42), (2.2 + math.cos(t) * .3, 3.08, -4.6 + math.sin(t) * .3), (2.2 + math.cos(t) * .06, 2.95, -4.6 + math.sin(t) * .06)], .035, 'pas', 7)
	def cevre(s, block):
		block((-21, 0, -7), (-7.3, 5.1, 6.8), (.5, .5, .47)); block((7.1, 0, -22), (22, 12, 6), (.55, .53, .48)); block((-8, 0, -24), (7.1, 12, -7.0), (.55, .53, .48)); block((-40, -.3, -40), (40, 0, 40), (.22, .2, .18))
		block((-4.0, 3.6, 6.53), (4.0, 4.6, 6.67), (.1, .1, .1))
		for e in (-3.9, 3.9): block((e - .11, 0, 6.49), (e + .11, 4.4, 6.71), (.2, .2, .2))

c = {3: Istasyon, 4: Avlu}[NO](NO); c.build(); c.bake()
