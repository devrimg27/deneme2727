"""Kilisenin içi: mermer sütunlar, yıldızlı tonoz, ikonostasis, apsis, sıralar, mumluk, avize. Işığı gündüz ve gece için pişirir.
node tools/make_kilise_art.js <süsleme>, sonra python -I tools/make_kilise.py <süsleme> <Poly Haven doku klasörü> <hedef> [örnek] [ışık boyu] ["gunduz gece"]
Çizim ve pişirme işlevleri tools/make_mosque.py ile ortaktır."""
import os
SRC = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "make_mosque.py"), encoding="utf8").read()
exec(SRC[:SRC.index("# --- Zemin ---")]); exec(SRC[SRC.index("def rod("):SRC.index("def cell(")])
W, ZA, ZK, CW, HA, HN = 7.4, -7.6, 8.2, 3.5, 4.7, 7.4   # yarı en, sunak duvarı, kapı duvarı, sütun sırası, yan nef tavanı, tonoz başlangıcı
CZ = [-4.6, -1.4, 1.8, 5.0]; X_, Z_ = V(1, 0, 0), V(0, 0, 1)
def both(m, p, uv=None, s=1.0): q4(m, *p, uv, s); q4(m, *p[::-1], uv[::-1] if uv else None, s)
def hole_wall(m, o, u, L, y0, y1, hs, s=2.6):
    """hs: (orta, alt, en, boy, cam)"""
    xs = sorted({0, L, *[h[0] - h[2] / 2 for h in hs], *[h[0] + h[2] / 2 for h in hs]})
    for a, b in zip(xs[:-1], xs[1:]):
        y = y0
        for h in sorted([h for h in hs if h[0] - h[2] / 2 <= a + 1e-6 and h[0] + h[2] / 2 >= b - 1e-6], key=lambda h: h[1]): rect(m, o + u * a, u, b - a, y, h[1], s=s, off=a); y = h[1] + h[3]
        rect(m, o + u * a, u, b - a, y, y1, s=s, off=a)
    n = np.cross(u, UP); hz = abs(u[0]) > .5
    for c, y, w, h, *g in hs:
        if not g: continue
        p = o + u * (c - w / 2); b = p - n * .4; q4(g[0], b + UP * y, b + u * w + UP * y, b + u * w + UP * (y + h), b + UP * (y + h), FULL); Y0, Y1 = UP * y, UP * (y + h)
        q4("siva", p + Y0, b + Y0, b + Y1, p + Y1); q4("siva", b + u * w + Y0, p + u * w + Y0, p + u * w + Y1, b + u * w + Y1); q4("siva", b + Y1, b + u * w + Y1, p + u * w + Y1, p + Y1); q4("mermer", p + Y0, p + u * w + Y0, b + u * w + Y0, b + Y0)
        box("mermer", o + u * c + UP * (y - .05) + n * .05, (w + .3, .1, .16) if hz else (.16, .1, w + .3))
# Zemin: damalı mermer, ortada kırmızı yol
q4("zemin", (-W, 0, ZK), (W, 0, ZK), (W, 0, ZA - 3.2), (-W, 0, ZA - 3.2), [(0, (ZK - ZA + 3.2) / 4.8), (2 * W / 4.8, (ZK - ZA + 3.2) / 4.8), (2 * W / 4.8, 0), (0, 0)])
box("hali2", (0, .012, 1.4), (1.5, .024, 13.0)); [box("altin", (s * .70, .0135, 1.4), (.05, .024, 13.0)) for s in (-1, 1)]
# Yan duvarlar, altta mermer kuşak
L = ZK - ZA; win = [L * (i + .5) / 4 for i in range(4)]
for o, u in ((V(W, 0, ZA), Z_), (V(-W, 0, ZK), -Z_)):
    rect("mermer", o, u, L, 0, 1.15, s=1.6); hole_wall("siva", o, u, L, 1.15, HA, [(c, 1.55, 1.15, 2.6, "vitray" if i % 2 else "vitray2") for i, c in enumerate(win)]); n = np.cross(u, UP); box("ahsap2", o + u * L / 2 + n * .03 + UP * 1.18, (.06, .08, L)); rect("serit", o + n * .012, u, L, HA - .5, HA - .06, [(0, 1), (L / 3.4, 1), (L / 3.4, 0), (0, 0)])
# Arka duvar: kapı ve üstünde büyük cam
o = V(W, 0, ZK); rect("mermer", o, -X_, W - 1.0, 0, 1.15, s=1.6); rect("mermer", V(-1.0, 0, ZK), -X_, W - 1.0, 0, 1.15, s=1.6); hole_wall("siva", o, -X_, 2 * W, 1.15, HN, [(W, 1.15, 2.0, 1.75), (W, 4.6, 1.9, 2.7, "vitray")]); hole_wall("siva", V(CW, 0, ZK), -X_, 2 * CW, HN, HN + 3.6, [])
for s in (-1, 1): q4("kapi", *[V(s * .5 + d, y, ZK - .02) for d, y in ((.5, 0), (-.5, 0), (-.5, 2.9), (.5, 2.9))], FULL if s > 0 else [(1, 1), (0, 1), (0, 0), (1, 0)]); box("mermer", (s * 1.1, 1.5, ZK - .07), (.22, 3.0, .16))
box("mermer", (0, 3.04, ZK - .07), (2.5, .22, .18))
# Sunak duvarı: ortada apsis açık
RA = 2.7
for s in (-1, 1): o = V(-W, 0, ZA) if s < 0 else V(RA, 0, ZA); rect("mermer", o, X_, W - RA, 0, 1.15, s=1.6); rect("siva", o, X_, W - RA, 1.15, HN + .01, s=2.6)
N = 20
for i in range(N):   # apsis kemerinin üstü
    a, b = math.pi * i / N, math.pi * (i + 1) / N; P = lambda e: V(-math.cos(e) * RA, 4.5 + math.sin(e) * RA, ZA); A, B_ = P(a), P(b); q4("siva", A, B_, V(B_[0], HN + 3.6, ZA), V(A[0], HN + 3.6, ZA), s=2.6)
    Q_ = lambda e, r: V(-math.cos(e) * r, 4.5 + math.sin(e) * r, ZA + .02); q4("serit", Q_(a, RA), Q_(b, RA), Q_(b, RA + .5), Q_(a, RA + .5), [(i * .13, 1), ((i + 1) * .13, 1), ((i + 1) * .13, 0), (i * .13, 0)])
    c = lambda e, y: V(-math.cos(e) * RA, y, ZA - math.sin(e) * RA); q4("mermer", c(a, 0), c(b, 0), c(b, 1.3), c(a, 1.3), s=1.6); q4("siva", c(a, 1.3), c(b, 1.3), c(b, 4.5), c(a, 4.5), s=2.6)
    for j in range(8):   # yarım kubbe: altın mozaik
        f0, f1 = math.pi / 2 * j / 8, math.pi / 2 * (j + 1) / 8; D = lambda e, f: V(-math.cos(e) * RA * math.cos(f), 4.5 + RA * math.sin(f), ZA - math.sin(e) * RA * math.cos(f)); U = lambda e, f: (.5 - math.cos(e) * .5 * (1 - f * .5), 1.0 - f / (math.pi / 2) * .92)
        q4("mozaik", D(a, f0), D(b, f0), D(b, f1), D(a, f1), [U(a, f0), U(b, f0), U(b, f1), U(a, f1)])
for e in (.7, 1.5708, 2.44): d = V(-math.cos(e), 0, -math.sin(e)); u = np.cross(UP, -d); p = V(0, 0, ZA) + d * (RA - .05) - u * .4; q4("vitray2", p + UP * 1.9, p + u * .8 + UP * 1.9, p + u * .8 + UP * 3.9, p + UP * 3.9, FULL)
# Sütunlar ve kemerler
for x in (-CW, CW):
    for z in CZ:
        box("mermer", (x, .12, z), (.74, .24, .74)); ring("mermer", (x, 0, z), [(.34, .24), (.35, .3), (.27, .4), (.25, .5), (.225, 3.0)], 20, 1.4); ring("altin", (x, 0, z), [(.235, 2.96), (.25, 3.0), (.235, 3.04)], 20)
        for k in range(2): ring("mermer", (x, 0, z), [(.24 + k * .06, 3.04 + k * .17), (.33 + k * .06, 3.19 + k * .17), (.30 + k * .06, 3.22 + k * .17)], 16)
        for i in range(8): e = i * T / 8; rod("altin", (x + math.cos(e) * .26, 3.08, z + math.sin(e) * .26), (x + math.cos(e) * .37, 3.36, z + math.sin(e) * .37), .022, 5)
        box("mermer", (x, 3.47, z), (.84, .14, .84))
    ends = [ZA, *CZ, ZK]; M = 14
    for a, b in zip(ends[:-1], ends[1:]):
        w = b - a; f = lambda k: 3.54 + (1 - (2 * k - 1) ** 2) ** .5 * min(w / 2, 1.55) * .92
        for i in range(M):
            k0, k1 = i / M, (i + 1) / M; za, zb = a + w * k0, a + w * k1; ya, yb = f(k0), f(k1)
            for d in (-1, 1):
                xx = x + d * .2; p = [V(xx, ya, za), V(xx, yb, zb), V(xx, HN, zb), V(xx, HN, za)]; uv = [(v[2] / 2.6, -v[1] / 2.6) for v in p]; q4("siva", *(p[::-1] if d > 0 else p), uv[::-1] if d > 0 else uv)
                xo = x + d * .212; p = [V(xo, ya, za), V(xo, yb, zb), V(xo, yb + .3, zb), V(xo, ya + .3, za)]; uv = [(za / 3, 1), (zb / 3, 1), (zb / 3, 0), (za / 3, 0)]; q4("serit", *(p[::-1] if d > 0 else p), uv[::-1] if d > 0 else uv)
            p = [V(x - .2, ya, za), V(x + .2, ya, za), V(x + .2, yb, zb), V(x - .2, yb, zb)]; q4("mermer", *p, s=1.4)
    s = 1 if x > 0 else -1   # yan nef tavanı ahşap, kirişli
    p = [V(min(x, s * W), HA, ZA), V(max(x, s * W), HA, ZA), V(max(x, s * W), HA, ZK), V(min(x, s * W), HA, ZK)]; q4("tahta", *p, [(0, 0), (4, 0), (4, 16), (0, 16)])
    for i in range(8): box("ahsap2", (s * (CW + W) / 2, HA - .09, ZA + 1 + i * 1.98), (W - CW, .18, .16))
    for c in win: q4("vitray", *[V(x - s * .21, y, ZA + c + d * s) for d, y in ((-.42, 5.75), (.42, 5.75), (.42, 7.1), (-.42, 7.1))], FULL)
    box("altin", (x - s * .22, HN, (ZA + ZK) / 2), (.07, .07, L))
# Tonoz: gece mavisi üstünde yıldızlar, kaburgalar
M = 18
for i in range(M):
    a, b = math.pi * i / M, math.pi * (i + 1) / M; P = lambda e, z, r=CW - .2: V(-math.cos(e) * r, HN + math.sin(e) * r, z); ua, ub = a * CW / 2.4, b * CW / 2.4
    q4("gok", P(b, ZK), P(b, ZA), P(a, ZA), P(a, ZK), [(ub, L / 2.4), (ub, 0), (ua, 0), (ua, L / 2.4)])
    for z in [ZA + .2, *[(p + q) / 2 for p, q in zip(CZ[:-1], CZ[1:])], ZK - .2]:
        r = CW - .32; q4("altin", P(b, z + .1, r), P(b, z - .1, r), P(a, z - .1, r), P(a, z + .1, r)); q4("altin", P(a, z + .1, r), P(a, z + .1), P(b, z + .1), P(b, z + .1, r)); q4("altin", P(b, z - .1, r), P(b, z - .1), P(a, z - .1), P(a, z - .1, r))
# İkonostasis: oyma ahşap perde, altı ikona, ortada kemerli kapı
zi = ZA + 1.5; ih = 3.1
for s in (-1, 1):
    for i in range(3):
        x = s * (1.05 + .48 + i * .96); k = (i if s > 0 else i + 3); box("oyma", (x, .5, zi), (.92, 1.0, .1), k=1.0); q4("ikona", *[V(x + dx, y, zi + .06) for dx, y in ((-.4, 1.12), (.4, 1.12), (.4, 2.32), (-.4, 2.32))], [((k % 4 + a) / 4, (k // 4 + b) / 2) for a, b in ((0, 1), (1, 1), (1, 0), (0, 0))]); box("ahsap2", (x, 1.72, zi), (.92, 1.44, .08))
        for d in (-.46, .46): ring("altin", (x + d, 0, zi + .07), [(.05, 1.0), (.035, 1.06), (.03, 2.4), (.055, 2.5)], 10)
        box("oyma", (x, 2.78, zi), (.92, .52, .1))
    box("ahsap2", (s * .98, ih / 2, zi), (.16, ih, .16))
    for q in (0, 1): q4("oyma", *[V(s * (.46 + d), y, zi - .02) for d, y in ((-.43, 0), (.43, 0), (.43, 1.5), (-.43, 1.5))][::1 if s > 0 else -1], [(0, 1.5), (.85, 1.5), (.85, 0), (0, 0)][::1 if s > 0 else -1]) if q else None
for y, h, d in ((1.04, .07, .16), (2.5, .07, .16), (ih, .14, .24)): [box("altin", (s * (1.0 + 1.44), y, zi), (2.9, h, d)) for s in (-1, 1)]
box("altin", (0, ih, zi), (2.0, .14, .24)); 
for i in range(12):
    a, b = math.pi * i / 12, math.pi * (i + 1) / 12; P = lambda e, r: V(-math.cos(e) * r, 2.1 + math.sin(e) * r, zi + .05); q4("altin", P(a, .9), P(b, .9), P(b, 1.0), P(a, 1.0))
box("altin", (0, ih + .75, zi), (.1, 1.4, .08)); box("altin", (0, ih + 1.0, zi), (.8, .1, .08)); box("altin", (0, ih + 1.28, zi), (.36, .08, .07))
for i in range(5):   # ikonostasisin önündeki kandiller
    x = (i - 2) * 1.35; rod("altin", (x, HN + .6, zi + .55), (x, 2.95, zi + .55), .008, 4); ring("altin", (x, 2.7, zi + .55), [(.02, -.06), (.08, .0), (.1, .1), (.085, .2)], 12); ring("isik", (x, 2.78, zi + .55), [(.02, 0), (.05, .03), (.03, .14)], 8)
# Sunak: örtülü taş masa, kitap, haç, iki şamdan
za_ = ZA - .9; box("mermer", (0, .1, ZA - .2), (4.6, .2, 2.9)); box("ortu", (0, .72, za_), (1.9, 1.04, .9)); box("altin", (0, .34, za_), (1.93, .06, .93)); box("kitap", (-.35, 1.3, za_ + .1), (.34, .08, .44)); box("altin", (0, 1.62, za_ - .2), (.05, .72, .05)); box("altin", (0, 1.72, za_ - .2), (.36, .05, .05))
for s in (-1, 1): ring("altin", (s * .7, 1.24, za_), [(.1, 0), (.09, .03), (.025, .08), (.025, .4), (.06, .44)], 12); ring("mum", (s * .7, 1.68, za_), [(.025, 0), (.025, .26), (0, .26)], 8); ring("isik", (s * .7, 1.95, za_), [(.008, 0), (.018, .03), (.002, .08)], 6)
# Sıralar: dörder kişilik, oyma yanlı
for s in (-1, 1):
    for i in range(5):
        z = -1.7 + i * 1.55; x = s * 2.02
        box("ahsap2", (x, .45, z), (2.1, .06, .44)); q = [V(x - 1.05, .48, z + .2), V(x + 1.05, .48, z + .2), V(x + 1.05, 1.02, z + .3), V(x - 1.05, 1.02, z + .3)]; both("tahta", q, [(0, .5), (2, .5), (2, 0), (0, 0)]); box("ahsap2", (x, 1.04, z + .3), (2.16, .06, .09)); box("ahsap2", (x, .8, z + .46), (2.0, .04, .2))
        for d in (-1.05, 1.05): box("oyma", (x + d, .5, z + .08), (.06, 1.0, .58), k=1.0); box("ahsap2", (x + d, 1.02, z + .08), (.09, .06, .62))
# Mumluk: kumlu pirinç tepsi
mx, mz = -5.5, -4.7; ring("altin", (mx, 0, mz), [(.34, 0), (.3, .05), (.07, .12), (.06, .78), (.3, .86), (.5, .9), (.5, 1.02), (.47, 1.02), (.47, .95)], 24); ring("kum", (mx, .94, mz), [(.47, 0), (0, .005)], 24); rs = np.random.RandomState(8)
for i in range(16):
    e, r = rs.uniform(0, T), rs.uniform(.12, .42); x, z, h = mx + math.cos(e) * r, mz + math.sin(e) * r, rs.uniform(.08, .24)
    if z > mz + .22 and abs(x - mx) < .2: continue   # oyuncunun mumu buraya dikilir
    ring("mum", (x, .94, z), [(.011, 0), (.011, h), (0, h)], 6); ring("isik", (x, .945 + h, z), [(.004, 0), (.011, .016), (.001, .05)], 6)
q4("ikona", *[V(mx + dx, y, ZA + .03) for dx, y in ((-.55, 1.5), (.55, 1.5), (.55, 3.15), (-.55, 3.15))], [((3 + a) / 4, b / 2) for a, b in ((0, 1), (1, 1), (1, 0), (0, 0))]); [box("altin", c, d) for c, d in (((mx, 1.46, ZA + .04), (1.24, .08, .08)), ((mx, 3.19, ZA + .04), (1.24, .08, .08)), ((mx - .59, 2.32, ZA + .04), (.08, 1.8, .08)), ((mx + .59, 2.32, ZA + .04), (.08, 1.8, .08)))]
# Girişte ikona kürsüsü, sağda kitaplık ve vaaz kürsüsü
kx, kz = 2.6, 6.6; box("ahsap2", (kx, .5, kz), (.5, 1.0, .4)); box("oyma", (kx, .55, kz + .21), (.46, .8, .02)); p = [V(kx - .32, 1.02, kz + .26), V(kx + .32, 1.02, kz + .26), V(kx + .32, 1.34, kz - .2), V(kx - .32, 1.34, kz - .2)]; both("ahsap2", p); q4("ikona", *[v + V(0, .012, .008) for v in p], [((1 + a) / 4, (0 + b) / 2) for a, b in ((0, 1), (1, 1), (1, 0), (0, 0))])
px, pz = 5.4, -3.9; ring("ahsap2", (px, 0, pz), [(.45, 0), (.45, .1), (.22, .2), (.2, .9), (.6, 1.1), (.6, 1.15), (0, 1.15)], 8); ring("oyma", (px, 0, pz), [(.6, 1.15), (.6, 2.0)], 8, .5); ring("ahsap2", (px, 0, pz), [(.64, 2.0), (.64, 2.08), (.52, 2.08)], 8)
for i, x in enumerate((4.6, 5.5, 6.4)): q4("ikona", *[V(x + dx, y, ZA + .03) for dx, y in ((-.34, 1.6), (.34, 1.6), (.34, 2.62), (-.34, 2.62))], [(((i + 4) % 4 + a) / 4, (1 + b) / 2) for a, b in ((0, 1), (1, 1), (1, 0), (0, 0))]); box("altin", (x, 2.66, ZA + .03), (.76, .07, .06)); box("altin", (x, 1.56, ZA + .03), (.76, .07, .06))
# Avize: pirinç, iki kat mum
AY = 5.2; torus("altin", (0, AY, 1.2), 1.3, .035, 40); torus("altin", (0, AY + .6, 1.2), .7, .03, 28); ring("altin", (0, AY - .5, 1.2), [(0, -.2), (.16, -.05), (.2, .12), (.06, .3), (.05, 1.2), (.14, 1.3), (.04, 1.45)], 16); rod("altin", (0, AY + .8, 1.2), (0, HN + CW - .3, 1.2), .018, 6)
for r, y, n in ((1.3, AY, 14), (.7, AY + .6, 8)):
    for i in range(n):
        e = T * i / n; p = V(math.cos(e) * r, y, 1.2 + math.sin(e) * r); ring("altin", p, [(.02, .02), (.06, .06), (.05, .08)], 8); ring("mum", p + UP * .08, [(.016, 0), (.016, .2)], 6); ring("isik", p + UP * .28, [(.008, 0), (.026, .03), (.002, .11)], 6)
        if i % 2 == 0: rod("altin", p, V(0, y - .25, 1.2), .014, 5); rod("altin", p + UP * .02, V(0, AY + 1.3, 1.2), .008, 4)
i = SRC.index("sc = bpy.context.scene; sc.render.engine")
exec(SRC[SRC.index("# === Örgü ==="):i])
COL.update({"ortu": (.62, .52, .36), "kum": (.55, .45, .3)}); TEX = {m: ART + "/" + m + ".png" for m in ("serit", "vitray", "vitray2", "zemin", "gok", "ikona", "oyma", "tahta", "mozaik")}; TEX["kapi"] = ART + "/kapi.png"; TEX["mermer"] = PH + "/marble_01_Diffuse.jpg"
tail = SRC[i:].replace('m in ("isik", "vitray")', 'm in ("isik", "vitray", "vitray2")').replace('if m == "vitray":', 'if m.startswith("vitray"):').replace('emis["vitray"].inputs[1].default_value = winE;', 'emis["vitray"].inputs[1].default_value = emis["vitray2"].inputs[1].default_value = winE;')
# Mum alevleri çok küçüktür; avizelerin dolgun ışığını görünmez birkaç lamba verir.
tail = tail.replace("def bake(name,", """FILL = []
for x, y, z, k in ((0, 4.5, 1.2, 1.5), (-5.4, 3.4, -4.4, .8), (5.4, 3.4, -4.4, .8), (-5.4, 3.4, 3.2, .8), (5.4, 3.4, 3.2, .8), (0, 3.6, -5.3, 1.0), (0, 2.9, -8.6, .6), (0, 8.2, -2.0, .8)):
    l = bpy.data.objects.new("f", bpy.data.lights.new("f", "POINT")); bpy.context.collection.objects.link(l); l.location = (x, -z, y); l.data.color = (1, .76, .48); l.data.shadow_soft_size = .35; FILL.append((l, k))
def bake(name,""").replace("    sun.data.energy = sunE;", "    for l, k in FILL: l.data.energy = bulbE * k * (11 if winE > 1 else 4.2)\n    winE *= 2.0; bulbE *= .35; sun.data.energy = sunE;")
exec(tail)
