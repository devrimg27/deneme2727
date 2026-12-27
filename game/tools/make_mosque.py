"""Caminin içi: mermer, çini, kubbe, mihrap, minber, avize. Işığı gündüz ve gece için pişirir.
node tools/make_mosque_art.js ... (önce süslemeler), sonra python -I tools/make_mosque.py <süsleme klasörü> <Poly Haven doku klasörü> <hedef> [örnek] [ışık boyu]"""
import bpy, sys, math, os, time
import numpy as np
from PIL import Image, ImageFilter
ART, PH, OUT = sys.argv[1:4]; SPP = int(sys.argv[4]) if len(sys.argv) > 4 else 96; LM = int(sys.argv[5]) if len(sys.argv) > 5 else 2048; PARTS = sys.argv[6] if len(sys.argv) > 6 else "gunduz gece"
os.makedirs(OUT, exist_ok=True); t0 = time.time()
R = 9.2; YS = 4.6; K = .6; CR = YS + R * K; DR = CR + 1.8; DH = 6.6; Q = {}
V = lambda *a: np.array(a, float); UP = V(0, 1, 0); T = math.tau
def q4(m, a, b, c, d, uv=None, s=1.0):
    """Köşeler ön yüzden bakınca saat yönünün tersine."""
    a, b, c, d = [np.asarray(p, float) for p in (a, b, c, d)]
    if uv is None: w = np.linalg.norm(b - a) / s; h = np.linalg.norm(d - a) / s; uv = [(0, h), (w, h), (w, 0), (0, 0)]
    Q.setdefault(m, []).append(((a, b, c, d), uv))
def rect(m, o, u, w, y0, y1, uv=None, s=1.0, off=0):
    """Dik yüzey: o'dan u yönüne w kadar; ön yüz u × yukarı."""
    if w < 1e-4 or y1 - y0 < 1e-4: return
    if uv is None: uv = [(off / s, y1 / s - y0 / s), ((off + w) / s, y1 / s - y0 / s), ((off + w) / s, 0), (off / s, 0)]
    q4(m, o + UP * y0, o + u * w + UP * y0, o + u * w + UP * y1, o + UP * y1, uv)
def box(m, c, s, yaw=0.0, k=1.0, skip=""):
    cs, sn = math.cos(yaw), math.sin(yaw); X = V(cs, 0, -sn); Z = V(sn, 0, cs); c = V(*c); hx, hy, hz = [v / 2 for v in s]
    F = {"x": (X, -Z, UP, hx, hz, hy), "X": (-X, Z, UP, hx, hz, hy), "z": (Z, X, UP, hz, hx, hy), "Z": (-Z, -X, UP, hz, hx, hy), "y": (UP, X, -Z, hy, hx, hz), "Y": (-UP, X, Z, hy, hx, hz)}
    for n, (d, u, v, a, b, h) in F.items():
        if n in skip: continue
        o = c + d * a; q4(m, o - u * b - v * h, o + u * b - v * h, o + u * b + v * h, o - u * b + v * h, s=k)
def ring(m, c, prof, n=24, us=1.0, inside=False, a0=0.0, a1=T):
    """Dönel yüzey, prof aşağıdan yukarı (yarıçap, yükseklik)."""
    c = V(*c); L = 0
    for (r0, y0), (r1, y1) in zip(prof[:-1], prof[1:]):
        dl = math.hypot(r1 - r0, y1 - y0); rm = max(r0, r1)
        for i in range(n):
            a, b = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n; P = lambda e, r, y: c + V(math.cos(e) * r, y, math.sin(e) * r)
            uv = [(b * rm / us, -L / us), (a * rm / us, -L / us), (a * rm / us, -(L + dl) / us), (b * rm / us, -(L + dl) / us)]
            p = [P(b, r0, y0), P(a, r0, y0), P(a, r1, y1), P(b, r1, y1)]
            if inside: p = [p[1], p[0], p[3], p[2]]; uv = [uv[1], uv[0], uv[3], uv[2]]
            q4(m, *p, uv)
        L += dl
def torus(m, c, r, t, n=48, k=6): ring(m, c, [(r + t * math.cos(-j * T / k - math.pi), t * math.sin(-j * T / k - math.pi)) for j in range(k + 1)][::-1], n)
def rod(m, a, b, r, n=6):
    a, b = V(*a), V(*b); d = (b - a) / np.linalg.norm(b - a); s = np.cross(d, UP if abs(d[1]) < .9 else V(1, 0, 0)); s /= np.linalg.norm(s); q = np.cross(d, s)
    for i in range(n):
        e, f = [(s * math.cos(j * T / n) + q * math.sin(j * T / n)) * r for j in (i, i + 1)]; q4(m, a + e, a + f, b + f, b + e)
def cell(x, y, nx, ny): e = .002; return [(x / nx + e, (y + 1) / ny - e), ((x + 1) / nx - e, (y + 1) / ny - e), ((x + 1) / nx - e, y / ny + e), (x / nx + e, y / ny + e)]
FULL = [(0, 1), (1, 1), (1, 0), (0, 0)]
WIN = []   # yansıma için pencere yerleri
# --- Zemin ---
q4("hali", (-R, 0, R), (R, 0, R), (R, 0, -R), (-R, 0, -R), [(0, 12), (20, 12), (20, 0), (0, 0)])
# --- Duvarlar ---
def window(o, u, x, y, w, h):
    n = np.cross(u, UP); p = o + u * x; b = p - n * .34
    q4("vitray", b + UP * y, b + u * w + UP * y, b + u * w + UP * (y + h), b + UP * (y + h), FULL)
    y0, y1 = UP * y, UP * (y + h)
    q4("mermer", p + y0, b + y0, b + y1, p + y1); q4("mermer", b + u * w + y0, p + u * w + y0, p + u * w + y1, b + u * w + y1)
    q4("mermer", b + y1, b + u * w + y1, p + u * w + y1, p + y1); q4("mermer", p + y0, p + u * w + y0, b + u * w + y0, b + y0)
    # Mermer çerçeve
    t = .1; hz = abs(u[0]) > .5
    for c, s in ((p + u * (w / 2) + UP * (y - t / 2), (w + 2 * t, t)), (p + u * (w / 2) + UP * (y + h + t / 2), (w + 2 * t, t)), (p - u * t / 2 + UP * (y + h / 2), (t, h)), (p + u * (w + t / 2) + UP * (y + h / 2), (t, h))):
        box("mermer", c + n * .025, (s[0], s[1], .05) if hz else (.05, s[1], s[0]))
def wall(o, u, holes, kible=False):
    """holes: (x, y, genişlik, boy). Üst üste gelen delikler aynı x'te olmalı."""
    W = 2 * R
    lay = [("mermer", 0, .3, 1.4), ("cini", .3, 2.5, 1.1), ("bordur", 2.5, 2.9, 1.6), ("kusak", 2.9, 3.3, None), ("siva", 3.3, CR + .1, 3.0)]
    def strip(x0, x1, y0, y1):
        for m, a, b, s in lay:
            lo, hi = max(a, y0), min(b, y1)
            if hi - lo < 1e-4 or x1 - x0 < 1e-4: continue
            q = o + u * x0; hh = b - a; sc = {"cini": 1.1, "bordur": hh * 4, "kusak": hh * 32 / 3, "mermer": 1.4, "siva": 3.0}[m]; vs = hh if m in ("bordur", "kusak") else sc
            uv = [(x0 / sc, (b - lo) / vs), (x1 / sc, (b - lo) / vs), (x1 / sc, (b - hi) / vs), (x0 / sc, (b - hi) / vs)]
            q4(m, q + UP * lo, q + u * (x1 - x0) + UP * lo, q + u * (x1 - x0) + UP * hi, q + UP * hi, uv)
    xs = sorted({0, W, *[h[0] for h in holes], *[h[0] + h[2] for h in holes]})
    for a, b in zip(xs[:-1], xs[1:]):
        ys = sorted([(h[1], h[1] + h[3]) for h in holes if h[0] <= a + 1e-6 and h[0] + h[2] >= b - 1e-6]); y = 0
        for lo, hi in ys: strip(a, b, y, lo); y = hi
        strip(a, b, y, CR + .1)
    n = np.cross(u, UP)
    for y, h in ((2.5, .035), (2.9, .035), (3.3, .05)):
        if kible:
            for a, b in ((0, R - 1.75), (R + 1.75, W)): c = o + u * (a + b) / 2 + UP * y; box("altin", c + n * .02, (b - a, h, .04))
        else: c = o + u * R + UP * y; box("altin", c + n * .02, (W, h, .04) if abs(u[0]) > .5 else (.04, h, W))
    # Duvarın üstündeki kemerin kalem işi şeridi
    N = 40
    for i in range(N):
        a, b = math.pi * i / N, math.pi * (i + 1) / N; P = lambda e, r: o + u * (R - math.cos(e) * r) + UP * (YS + math.sin(e) * r * K) + n * .03
        q4("serit", P(b, R - .62), P(a, R - .62), P(a, R - .02), P(b, R - .02), [((i + 1) * .19, 0), (i * .19, 0), (i * .19, 1), ((i + 1) * .19, 1)]) if False else q4("serit", P(a, R - .62), P(b, R - .62), P(b, R - .02), P(a, R - .02), [(i * .19, 1), ((i + 1) * .19, 1), ((i + 1) * .19, 0), (i * .19, 0)])
SD = [(V(-R, 0, -R), V(1, 0, 0)), (V(R, 0, -R), V(0, 0, 1)), (V(R, 0, R), V(-1, 0, 0)), (V(-R, 0, R), V(0, 0, -1))]
for i, (o, u) in enumerate(SD):
    lows = [(-6.6, 3.75, 1.35, 2.7), (-3.55, 3.75, 1.35, 2.7), (3.55, 3.75, 1.35, 2.7), (6.6, 3.75, 1.35, 2.7)] if i % 2 else ([(-6.6, 3.75, 1.35, 2.7), (6.6, 3.75, 1.35, 2.7)] if i == 0 else [])
    if i % 2: lows += [(0, 3.75, 1.35, 2.7)]
    ups = [(0, 7.15, 1.05, 2.1), (-2.35, 7.05, .95, 1.9), (2.35, 7.05, .95, 1.9)] if i % 2 == 0 or True else []
    hs = [(R + c - w / 2, y, w, h) for c, y, w, h in lows + ups]
    for h in hs: window(o, u, *h)
    # Çakışan aralıklar için her delik kendi sütununda; mihrap nişi de delik.
    wall(o, u, hs + ([(R - .8, 0, 1.6, 3.5)] if i == 0 else []), i == 0)
# --- Pandantifler, kasnak, kubbe ---
def sph(x, z): return YS + K * math.sqrt(max(2 * R * R - x * x - z * z, 0))
N = 10
for sx in (1, -1):
    for sz in (1, -1):
        for i in range(N):
            a, b = math.pi / 2 * i / N, math.pi / 2 * (i + 1) / N
            def edge(e):   # daire ile duvar köşesi arasındaki çizgi
                c, s = math.cos(e), math.sin(e); return V(R * c, 0, R * s), V(R, 0, R * math.tan(e)) if e <= math.pi / 4 + 1e-6 else V(R / math.tan(e), 0, R)
            (c0, w0), (c1, w1) = edge(a), edge(b); M = 6
            for j in range(M):
                def P(c, w, k): p = c + (w - c) * k; return V(p[0] * sx, sph(p[0], p[2]), p[2] * sz)
                p = [P(c0, w0, (j + 1) / M), P(c1, w1, (j + 1) / M), P(c1, w1, j / M), P(c0, w0, j / M)]
                if sx * sz < 0: p = [p[1], p[0], p[3], p[2]]
                p = p[::-1]; q4("siva", p[1], p[0], p[3], p[2], [(v[0] / 3 + v[2] / 3, v[1] / 3) for v in (p[1], p[0], p[3], p[2])])
def seritring(r, y, h, rep, n=64):
    for i in range(n):
        a, b = T * i / n, T * (i + 1) / n; P = lambda e, yy: V(math.cos(e) * r, yy, math.sin(e) * r); uu = lambda i: i / n * rep
        q4("serit", P(a, y), P(b, y), P(b, y + h), P(a, y + h), [(uu(i), 1), (uu(i + 1), 1), (uu(i + 1), 0), (uu(i), 0)])
ring("altin", (0, 0, 0), [(R, CR - .03), (R - .16, CR), (R - .16, CR + .12), (R, CR + .16)], 64, inside=True)
seritring(R - .03, CR + .16, .42, 9)
ring("siva", (0, 0, 0), [(R, CR), (R, DR)], 64, 3.0, inside=True)
ring("altin", (0, 0, 0), [(R, DR - .06), (R - .12, DR - .03), (R - .12, DR + .05), (R - .02, DR + .08)], 64, inside=True)
for i in range(24):
    e = (i + .5) * T / 24; c = V(math.cos(e), 0, math.sin(e)); u = V(-math.sin(e), 0, math.cos(e)); r = R * math.cos(math.pi / 64) - .05; w, y, h = .72, CR + .66, 1.02; p = c * r - u * w / 2 
    q4("vitray", p + UP * y, p + u * w + UP * y, p + u * w + UP * (y + h), p + UP * (y + h), FULL)
nk, ns = 12, 64
for j in range(nk):
    f0, f1 = math.pi / 2 * j / nk, math.pi / 2 * (j + 1) / nk
    for i in range(ns):
        a, b = T * i / ns, T * (i + 1) / ns; P = lambda e, f: V(math.cos(e) * R * math.cos(f), DR + DH * math.sin(f), math.sin(e) * R * math.cos(f)); U = lambda e, f: (.5 + math.cos(e) * .497 * (1 - f / (math.pi / 2)), .5 + math.sin(e) * .497 * (1 - f / (math.pi / 2)))
        q4("kubbe", P(a, f0), P(b, f0), P(b, f1), P(a, f1), [U(a, f0), U(b, f0), U(b, f1), U(a, f1)])
# --- Hat levhaları: Allah sağda, Muhammed solda; dört halife pandantiflerde ---
def disc(c, n, r, i):
    n = V(*n); n /= np.linalg.norm(n); u = np.cross(UP, n); u /= np.linalg.norm(u); v = np.cross(n, u); c = V(*c); cx, cy = (i % 3 + .5) / 3, (i // 3 + .5) / 2; N = 16
    for k in range(0, N, 2):
        a, b, d = [T * (k + j) / N for j in range(3)]; P = lambda e: c + (u * math.cos(e) + v * math.sin(e)) * r; U = lambda e: (cx + math.cos(e) * .1615, cy - math.sin(e) * .2422)
        q4("hat", c, P(a), P(b), P(d), [(cx, cy), U(a), U(b), U(d)])
    for k in range(32):
        a, b = T * k / 32, T * (k + 1) / 32; P = lambda e, z: c + (u * math.cos(e) + v * math.sin(e)) * r * 1.01 - n * z; q4("altin", P(a, .1), P(b, .1), P(b, -.005), P(a, -.005))
disc((3.75, 5.2, -R + .1), (0, -.06, 1), .95, 0); disc((-3.75, 5.2, -R + .1), (0, -.06, 1), .95, 1)
for i, (sx, sz) in enumerate(((1, -1), (-1, -1), (1, 1), (-1, 1))): p = R * .83; disc((sx * p, sph(p, p) - .25, sz * p), (-sx, -.75, -sz), .9, i + 2)
# --- Mihrap ---
z0 = -R; zf = z0 + .34; mw, mh = 1.72, 5.5; nr, nh = .8, 2.35
def fr(m, x0, x1, y0, y1, uv=None, s=1.0, z=zf): q4(m, (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z), uv, s)
for s in (-1, 1):
    a, b = sorted((s * mw, s * (mw - .3))); fr("mermer", a, b, 0, mh, s=1.4)
    a, b = sorted((s * (mw - .3), s * (mw - .66))); fr("bordur", a, b, .3, mh - .3, [(0, 0), (0, 1), (3.6, 1), (3.6, 0)]); fr("mermer", a, b, 0, .3, s=1.4)
    a, b = sorted((s * (mw - .66), s * nr)); fr("mermer", a, b, 0, nh + 1.2, s=1.4)
    c = V(s * mw, 0, z0); p = [c + UP * 0, V(s * mw, 0, zf), V(s * mw, mh, zf), c + UP * mh]; q4("mermer", *(p if s < 0 else [p[1], p[0], p[3], p[2]]), s=1.4)
    q4("altin", *[V(s * (mw - .3) + d, y, zf + .012) for d, y in ((-.02, 0), (.02, 0), (.02, mh - .3), (-.02, mh - .3))]); q4("altin", *[V(s * (mw - .66) + d, y, zf + .012) for d, y in ((-.015, 0), (.015, 0), (.015, mh - .3), (-.015, mh - .3))])
fr("mermer", -mw + .3, mw - .3, mh - .3, mh, s=1.4); fr("cini", -mw + .66, mw - .66, nh + 1.2 + .42, mh - .3, s=1.1); fr("ayet", -mw + .66, mw - .66, nh + 1.2, nh + 1.62, FULL)
q4("mermer", (-mw, mh, zf), (mw, mh, zf), (mw, mh, z0), (-mw, mh, z0))
for y in (nh + 1.2, nh + 1.62, mh - .3): box("altin", (0, y, zf + .01), (2 * mw - 1.32, .03, .03))
ring("altin", (0, mh, zf - .02), [(0.0, .0)] + [(0.02, 0)], 8)
for i in range(9): x = -mw + (i + .5) * mw * 2 / 9; hh = .34 * (1.25 - abs(i - 4) * .12); q4("mermer", (x - .17, mh, zf - .02), (x + .17, mh, zf - .02), (x + .015, mh + hh, zf - .02), (x - .015, mh + hh, zf - .02), s=1.4)
# Niş: yarım silindir, üstü kademeli mukarnas
NS = 14
def np_(e, r, y): return V(-math.cos(e) * r, y, zf - math.sin(e) * r * 1.05)
for i in range(NS):
    a, b = math.pi * i / NS, math.pi * (i + 1) / NS
    for lo, hi, m, vs in ((0, .3, "mermer", 1.4), (.3, nh - .3, "cini", 1.1), (nh - .3, nh, "bordur", None)):
        ua, ub = a * nr, b * nr; uv = [(ua / 1.1, (hi - lo) / 1.1), (ub / 1.1, (hi - lo) / 1.1), (ub / 1.1, 0), (ua / 1.1, 0)] if vs else [(ua / 1.2, 1), (ub / 1.2, 1), (ub / 1.2, 0), (ua / 1.2, 0)]
        q4(m, np_(a, nr, lo), np_(b, nr, lo), np_(b, nr, hi), np_(a, nr, hi), uv)
TI = 5
for t in range(TI):   # mukarnas: her sırada içe doğru küçülen kovuklar
    r0, r1 = nr * (1 - t / TI), nr * (1 - (t + 1) / TI); y0 = nh + t * .21; y1 = y0 + .21; c = 7 - t
    for i in range(c):
        a, b = math.pi * i / c, math.pi * (i + 1) / c; m = (a + b) / 2; A, B_ = np_(a, r0, y0), np_(b, r0, y0); D, C = np_(a, r0 * .93, y1), np_(b, r0 * .93, y1); I = np_(m, r0 * 1.10, y0 + .05); J = np_(m, max(r1, .02), y1)
        q4("mermer", A, I, J, D, s=1.4); q4("mermer", I, B_, C, J, s=1.4)
        q4("altin", D, J, J - UP * .02, D - UP * .02); q4("altin", J, C, C - UP * .02, J - UP * .02)
    for i in range(NS): a, b = math.pi * i / NS, math.pi * (i + 1) / NS; q4("mermer", np_(a, r0 * 1.0, y1), np_(b, r0 * 1.0, y1), np_(b, r1 * .98, y1 + .001), np_(a, r1 * .98, y1 + .001), s=1.4)
# Nişin önünde kemer köşelikleri
for s in (-1, 1):
    pts = [(nr * (1 - t / TI), nh + t * .21) for t in range(TI + 1)]
    for (r0, y0), (r1, y1) in zip(pts[:-1], pts[1:]):
        a, b = (r1, nr), (r0, nr); x = [(s * r0, y0), (s * nr, y0), (s * nr, y1), (s * r1, y1)]; p = [V(px, py, zf) for px, py in x]; q4("mermer", *(p if s > 0 else [p[1], p[0], p[3], p[2]]), s=1.4)
for s in (-1, 1):
    x = s * (nr + .1); ring("mermer", (x, 0, zf + .1), [(.12, 0), (.12, .16), (.085, .22), (.085, 2.2), (.12, 2.3), (.14, 2.44), (.0, 2.44)], 14); ring("altin", (x, 0, zf + .1), [(.095, .22), (.095, .27)], 14); ring("altin", (x, 0, zf + .1), [(.095, 2.12), (.095, 2.18)], 14)
    # Şamdan
    x = s * 2.3; ring("altin", (x, 0, z0 + .8), [(.26, 0), (.25, .05), (.1, .12), (.05, .3), (.08, .42), (.045, .55), (.045, .95), (.09, 1.05), (.19, 1.12), (.19, 1.16), (0, 1.16)], 18); ring("mum", (x, 0, z0 + .8), [(.06, 1.16), (.06, 1.75), (0, 1.76)], 10); ring("isik", (x, 0, z0 + .8), [(.012, 1.76), (.028, 1.81), (.002, 1.9)], 6)
# --- Minber: yanı kündekâri, merdivenli, külahlı ---
mx, mz = 5.35, z0; ST = 9; rise = .27; run = .34; ln = ST * run; wd = 1.02; top = ST * rise
for i in range(ST):
    y = rise * (i + 1); z = mz + 1.0 + ln - (i + .5) * run
    q4("ahsap", (mx - wd / 2, y - rise, z + run / 2), (mx + wd / 2, y - rise, z + run / 2), (mx + wd / 2, y, z + run / 2), (mx - wd / 2, y, z + run / 2), [(0, .2), (.9, .2), (.9, 0), (0, 0)]); q4("hali2", (mx - wd / 2, y, z + run / 2), (mx + wd / 2, y, z + run / 2), (mx + wd / 2, y, z - run / 2), (mx - wd / 2, y, z - run / 2))
q4("hali2", (mx - wd / 2, top, mz + 1.0), (mx + wd / 2, top, mz + 1.0), (mx + wd / 2, top, mz), (mx - wd / 2, top, mz))
for s in (-1, 1):
    x = mx + s * wd / 2; e = mz + 1.0; NN = 9
    for i in range(NN):   # üçgen yan yüz, sütun sütun
        za, zb = e + ln * i / NN, e + ln * (i + 1) / NN; ha, hb = top * (1 - i / NN), top * (1 - (i + 1) / NN); p = [V(x, 0, zb), V(x, 0, za), V(x, ha, za), V(x, hb, zb)]; uv = [(-v[2] / 1.15, -v[1] / 1.15) for v in p]
        if s < 0: p, uv = [p[1], p[0], p[3], p[2]], [uv[1], uv[0], uv[3], uv[2]]
        q4("ahsap", *p, uv)
    p = [V(x, 0, e), V(x, 0, mz), V(x, top, mz), V(x, top, e)]; uv = [(-v[2] / 1.0, -v[1] / 1.0) for v in p]; 
    if s < 0: p, uv = [p[1], p[0], p[3], p[2]], [uv[1], uv[0], uv[3], uv[2]]
    q4("ahsap", *p, uv)
    # Korkuluk
    for k in (0, 1):
        o = .03 * (1 if k else -1); d = V(0, -top, ln); nn = V(0, ln, top) / math.hypot(ln, top)
        a = V(x + o, top + .0, e); b = V(x + o, 0, e + ln); p = [b, a, a + UP * .72, b + UP * .72] if k else [a, b, b + UP * .72, a + UP * .72]
        q4("ahsap", *p, [(0, .6), (3.2, .6), (3.2, 0), (0, 0)])
    rod("ahsap2", (x, top + .75, e), (x, .75, e + ln), .05, 8); box("ahsap2", (x, top + .36, mz + .5), (.06, .72, 1.0)); rod("ahsap2", (x, top + .75, e), (x, top + .75, mz), .05, 8)
    for zz in (mz + .07, e - .02): ring("ahsap2", (x - s * .04, 0, zz), [(.06, top), (.045, top + .3), (.045, top + 2.0), (.07, top + 2.15)], 10)
    ring("ahsap2", (x, 0, e + ln + .1), [(.09, 0), (.07, .2), (.07, 2.5), (.1, 2.6)], 10)
box("ahsap2", (mx, top + 2.25, mz + .5), (wd + .16, .22, 1.16)); box("altin", (mx, top + 2.37, mz + .5), (wd + .2, .03, 1.2))
ring("ahsap2", (mx, top + 2.38, mz + .5), [(.56, 0), (.52, .34), (.6, .4)], 8); ring("kulah", (mx, top + 2.78, mz + .5), [(.6, 0), (.4, .55), (.2, 1.2), (.03, 2.0)], 8); ring("altin", (mx, top + 4.76, mz + .5), [(.02, 0), (.07, .08), (.02, .16), (.05, .22), (.01, .3), (.01, .5)], 8)
box("ahsap", (mx, 2.85, mz + 1.1 + ln), (wd + .3, .5, .16)); box("altin", (mx, 3.12, mz + 1.1 + ln), (wd + .36, .04, .2))
# --- Vaaz kürsüsü ---
kx, kz = -6.6, z0 + 1.5; ring("ahsap2", (kx, 0, kz), [(.42, 0), (.42, .1), (.3, .2), (.3, .75), (.62, .95), (.62, 1.0)], 8); ring("ahsap", (kx, 0, kz), [(.62, 1.0), (.62, 1.62)], 8, .62); ring("ahsap2", (kx, 0, kz), [(.62, 1.62), (.66, 1.64), (.66, 1.7), (.56, 1.7), (.56, 1.1), (0, 1.1)], 8)
# --- Arkada mahfil: mermer sütun, kemer, ahşap korkuluk ---
gz = 6.0; gy = 3.35; xs = [-R + .1, -5.4, -1.9, 1.9, 5.4, R - .1]
for x in xs: ring("mermer", (x, 0, gz), [(.24, 0), (.24, .12), (.17, .22), (.155, 2.2), (.19, 2.28), (.27, 2.5), (.27, 2.56)], 18); ring("altin", (x, 0, gz), [(.175, 2.14), (.175, 2.2)], 18)
for a, b in zip(xs[:-1], xs[1:]):
    N = 14; w = b - a; f = lambda k: 2.56 + (gy - .22 - 2.56) * (1 - abs(2 * k - 1) ** 2.2) ** .8
    for i in range(N):
        k0, k1 = i / N, (i + 1) / N; xa, xb = a + w * k0, a + w * k1; ya, yb = f(k0), f(k1)
        for zz, d in ((gz - .14, -1), (gz + .14, 1)):
            p = [V(xb, yb, zz), V(xa, ya, zz), V(xa, gy, zz), V(xb, gy, zz)]; p = p if d < 0 else [p[1], p[0], p[3], p[2]]; q4("mermer" if i % 2 else "tas", *p, [(v[0] / 1.4, v[1] / 1.4) for v in p])
        q4("mermer", (xa, ya, gz + .14), (xa, ya, gz - .14), (xb, yb, gz - .14), (xb, yb, gz + .14)) if False else q4("mermer", (xa, ya, gz - .14), (xb, yb, gz - .14), (xb, yb, gz + .14), (xa, ya, gz + .14))
q4("siva", (-R, gy - .02, gz), (R, gy - .02, gz), (R, gy - .02, R), (-R, gy - .02, R), s=3.0); q4("hali2", (-R, gy + .2, R), (R, gy + .2, R), (R, gy + .2, gz), (-R, gy + .2, gz)); box("mermer", (0, gy + .09, gz - .08), (2 * R, .22, .2)); box("altin", (0, gy - .01, gz - .19), (2 * R, .03, .03))
q4("ahsap", (R, gy + .2, gz - .1), (-R, gy + .2, gz - .1), (-R, gy + 1.1, gz - .1), (R, gy + 1.1, gz - .1), [(0, 1), (20, 1), (20, 0), (0, 0)]); q4("ahsap", (-R, gy + .2, gz - .04), (R, gy + .2, gz - .04), (R, gy + 1.1, gz - .04), (-R, gy + 1.1, gz - .04), [(0, 1), (20, 1), (20, 0), (0, 0)]); box("ahsap2", (0, gy + 1.13, gz - .07), (2 * R, .08, .14))
# --- Kapı, kitaplık, rahleler ---
for s in (-1, 1): q4("ahsap", *[V(s * .52 + d, y, R - .05) for d, y in ((.5, 0), (-.5, 0), (-.5, 2.5), (.5, 2.5))], [(0, 2.5), (1, 2.5), (1, 0), (0, 0)])
for x in (-1.12, 1.12): box("mermer", (x, 1.35, R - .06), (.2, 2.7, .12))
box("mermer", (0, 2.62, R - .06), (2.04, .2, .12))
rs = np.random.RandomState(4)
for sx in (-1,):
    box("ahsap2", (sx * (R - .2), 1.0, 7.4), (.4, .04, 1.8))
    for y in (.06, .55, 1.05, 1.55): box("ahsap2", (sx * (R - .2), y, 7.4), (.38, .04, 1.8))
    for z in (6.5, 8.3): box("ahsap2", (sx * (R - .2), .8, z), (.4, 1.6, .05))
    for y in (.08, .57, 1.07):
        z = 6.56
        while z < 8.2: w = rs.uniform(.03, .06); h = rs.uniform(.26, .4); box(["kitap", "kitap2", "kulah"][rs.randint(3)], (sx * (R - .18), y + h / 2, z + w / 2), (.24, h, w * .94)); z += w
for x, z in ((-7.6, 3.2), (-7.6, 1.4), (7.6, 3.2)):
    s = 1 if x < 0 else -1
    for d in (-1, 1):
        a = V(x - d * .2, 0, z); b = V(x + d * .2, .42, z); w = V(0, 0, .24)
        for k in (0, 1): p = [a - w, a + w, b + w, b - w]; o = V(.012 * (1 if k else -1), 0, 0); p = [v + o for v in p]; q4("ahsap2", *(p if k == (d > 0) else p[::-1]))
    for d in (-1, 1): p = [V(x, .30, z + .2), V(x + d * .2, .45, z + .2), V(x + d * .2, .45, z - .2), V(x, .30, z - .2)]; q4("mum", *(p if d > 0 else [p[1], p[0], p[3], p[2]]))
# --- Avize: iki halka, cam kandiller, zincirler ---
AY = 4.15; bulbs = []
for r, y, n in ((2.7, AY, 24), (1.55, AY + .55, 14)):
    torus("altin", (0, y, 0), r, .045); torus("altin", (0, y + .16, 0), r, .02); 
    for i in range(n):
        e = T * i / n; p = V(math.cos(e) * r, y, math.sin(e) * r); rod("altin", p, p + UP * .16, .008, 4); bulbs.append(p)
        ring("isik", p - UP * .2, [(.02, 0), (.055, .03), (.06, .09), (.045, .13), (.06, .17)], 8); ring("altin", p - UP * .05, [(.062, 0), (.03, .05)], 8)
    for i in range(6):
        e = T * i / 6; p = V(math.cos(e) * r, y + .16, math.sin(e) * r); rod("altin", p, V(math.cos(e) * .12, AY + 3.6, math.sin(e) * .12), .011, 4); rod("altin", (0, y, 0), p - UP * .16, .02, 5) if r > 2 else None
ring("altin", (0, AY - .05, 0), [(0, -.12), (.1, -.05), (.14, .04), (.06, .14), (.03, .5), (.03, .6)], 12); rod("altin", (0, AY + 3.6, 0), (0, DR + DH - .05, 0), .02, 5); ring("altin", (0, AY + 3.45, 0), [(.14, 0), (.16, .08), (.03, .3)], 12)
for x, z in ((-6, -4.5), (6, -4.0), (-6, 2.5), (6, 2.5)):   # köşe kandilleri
    torus("altin", (x, 3.9, z), .5, .025, 24); rod("altin", (x, 4.7, z), (x, 10.6, z), .01, 4)
    for i in range(6): e = T * i / 6; p = V(x + math.cos(e) * .5, 3.9, z + math.sin(e) * .5); rod("altin", p, (x, 4.7, z), .008, 4); ring("isik", p - UP * .16, [(.02, 0), (.05, .03), (.055, .09), (.05, .15)], 8)
# === Örgü ===
names = sorted(Q); P = np.array([q[0] for m in names for q in Q[m]]); UV = np.array([q[1] for m in names for q in Q[m]]); mi = np.concatenate([[i] * len(Q[m]) for i, m in enumerate(names)])
nq = len(P); print("DÖRTGEN", nq, {m: len(Q[m]) for m in names}, flush=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new("cami"); co = np.stack([P[..., 0], -P[..., 2], P[..., 1]], -1).reshape(-1, 3)
me.from_pydata(co.tolist(), [], np.arange(nq * 4).reshape(-1, 4).tolist()); ob = bpy.data.objects.new("cami", me); bpy.context.collection.objects.link(ob)
l = me.uv_layers.new(name="u"); uv = UV.reshape(-1, 2).copy(); uv[:, 1] = 1 - uv[:, 1]; l.data.foreach_set("uv", uv.astype("f").ravel())
COL = {"altin": (.72, .52, .2), "ahsap2": (.26, .13, .06), "kulah": (.05, .2, .13), "hali2": (.32, .05, .07), "mum": (.9, .87, .78), "kitap": (.35, .06, .05), "kitap2": (.06, .12, .3), "tas": (.55, .2, .14), "siva": (.86, .81, .70)}
TEX = {"cini": ART + "/cini.png", "bordur": ART + "/bordur.png", "hali": ART + "/hali.png", "kubbe": ART + "/kubbe.png", "serit": ART + "/serit.png", "vitray": ART + "/vitray.png", "hat": ART + "/hat.png", "kusak": ART + "/kusak.png", "ayet": ART + "/ayet.png", "ahsap": ART + "/ahsap.png", "mermer": PH + "/marble_01_Diffuse.jpg"}
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = SPP; sc.cycles.max_bounces = 6; sc.cycles.diffuse_bounces = 6; sc.cycles.sample_clamp_indirect = 6; sc.cycles.transparent_max_bounces = 6
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0, 0, 0, 1)
emis = {}; bakeimg = []
for m in names:
    k = bpy.data.materials.new(m); k.use_nodes = True; t = k.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial"); d = t.nodes.new("ShaderNodeBsdfDiffuse"); u = t.nodes.new("ShaderNodeUVMap"); u.uv_map = "u"
    im = None
    if m in TEX: im = t.nodes.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(TEX[m]); t.links.new(u.outputs[0], im.inputs[0]); t.links.new(im.outputs[0], d.inputs[0])
    else: d.inputs[0].default_value = (*COL.get(m, (.8, .8, .8)), 1)
    last = d.outputs[0]
    if m in ("isik", "vitray"):
        e = t.nodes.new("ShaderNodeEmission"); emis[m] = e; ad = t.nodes.new("ShaderNodeAddShader"); t.links.new(d.outputs[0], ad.inputs[0]); t.links.new(e.outputs[0], ad.inputs[1]); last = ad.outputs[0]
        if m == "vitray":   # güneş camın renginden geçer
            t.links.new(im.outputs[0], e.inputs[0]); tr = t.nodes.new("ShaderNodeBsdfTransparent"); t.links.new(im.outputs[0], tr.inputs[0]); lp = t.nodes.new("ShaderNodeLightPath"); mx_ = t.nodes.new("ShaderNodeMixShader"); t.links.new(lp.outputs["Is Shadow Ray"], mx_.inputs[0]); t.links.new(last, mx_.inputs[1]); t.links.new(tr.outputs[0], mx_.inputs[2]); last = mx_.outputs[0]
        else: e.inputs[0].default_value = (1, .74, .42, 1)
    t.links.new(last, out.inputs[0]); tgt = t.nodes.new("ShaderNodeTexImage"); bakeimg.append(tgt); t.nodes.active = tgt; me.materials.append(k)
me.polygons.foreach_set("material_index", mi.astype("i"))
# Eğri yüzeyler yumuşak
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
l2 = me.uv_layers.new(name="k"); me.uv_layers.active = l2
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=.0012, area_weight=0.0, correct_aspect=True, scale_to_bounds=False); bpy.ops.object.mode_set(mode="OBJECT")
me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); bpy.ops.object.modifier_add(type="WEIGHTED_NORMAL") if False else None
try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32))
except Exception as e: print("yumuşak", e)
print("UV", round(time.time() - t0), flush=True)
sun = bpy.data.objects.new("g", bpy.data.lights.new("g", "SUN")); bpy.context.collection.objects.link(sun); sun.data.color = (1, .88, .7); sun.data.angle = .012
from mathutils import Vector
sun.rotation_euler = Vector((-.80, -.22, -.56)).to_track_quat("-Z", "Y").to_euler()   # sağ pencerelerden süzülür
sc.render.bake.use_pass_direct = sc.render.bake.use_pass_indirect = True; sc.render.bake.use_pass_color = False; sc.render.bake.margin = 6
def bake(name, sunE, winE, bulbE, passes, n, spp):
    im = bpy.data.images.new(name, n, n, float_buffer=True); sc.cycles.samples = spp
    for b in bakeimg: b.image = im
    sun.data.energy = sunE; emis["vitray"].inputs[1].default_value = winE; emis["isik"].inputs[1].default_value = bulbE
    bpy.ops.object.bake(type="DIFFUSE", pass_filter=passes, margin=5); a = np.empty(n * n * 4, "f"); im.pixels.foreach_get(a); a = a.reshape(n, n, 4)[::-1, :, :3]
    print(name, "ort", a.mean((0, 1)), "95", np.percentile(a, 95), round(time.time() - t0), flush=True); return a
from scipy.ndimage import gaussian_filter, zoom, median_filter
def soft(a, r=1.5):
    """Kum tanelerini siler; adaların dışındaki siyah içeri sızmaz."""
    k = (a.sum(2) > 0).astype("f"); a = np.stack([median_filter(a[..., i], 3) for i in range(3)], 2); w = np.maximum(gaussian_filter(k, r), 1e-3); a = np.stack([gaussian_filter(a[..., i] * k, r) / w for i in range(3)], 2); return np.stack([zoom(a[..., i], 2, order=1) for i in range(3)], 2)
def save(a, n): Image.fromarray((np.sqrt(np.clip(a / 4, 0, 1)) * 255).astype("u1")).save(f"{OUT}/{n}.jpg", quality=92)
H_ = LM // 2; D_, I_ = {"DIRECT"}, {"INDIRECT"}
if "gunduz" in PARTS: save(soft(bake("dolayli", 7, 26, 14, I_, H_, SPP)) + soft(bake("pencere", 0, 26, 14, D_, H_, SPP)) + bake("gunes", 7, 0, 0, D_, LM, 12), "isik_gunduz")
if "gece" in PARTS: save(soft(bake("gece", 0, .1, 75, D_ | I_, H_, SPP)), "isik_gece")
for m in list(bpy.data.materials):
    if m.name in names: m.node_tree.nodes.clear()
bpy.data.objects.remove(sun)
bpy.ops.export_scene.gltf(filepath=OUT + "/ic.glb", export_yup=True, export_animations=False, export_materials="EXPORT", export_image_format="NONE")
print("BİTTİ", len(me.vertices), os.path.getsize(OUT + "/ic.glb") // 1024, "KB", round(time.time() - t0), flush=True)
