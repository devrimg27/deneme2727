"""Haritanın doğusu: köprü yolu (viyadük), köprüdeki şantiye ve ücretli test pisti. Biçim ve engel haritası birlikte çıkar.
python -I tools/make_dogu.py  ->  models/sehir/dogu.glb, dogu.jpg (levhalar), dogu_yer.png (0 asfalt, 3 çim, 2 engel, 255 burası değil), scripts/dogu_data.gd"""
import json, math, random, struct, numpy as np
from PIL import Image, ImageDraw, ImageFont
R = random.Random(41)
ASF, ASF2, PARKE, PLAKA, BETON, SIVA, ESKI, TUGLA, KIREMIT, CIM, GRANIT, MOZAIK, MERMER, CAKIL, KUM, ORMAN, YAMA = range(17)
SCALE = {ASF: 5.0, BETON: 3.0, SIVA: 3.4, CIM: 3.0, CAKIL: 2.5, KUM: 4.0, ORMAN: 4.0, KIREMIT: 1.8}
V = lambda *a: np.array(a, float); UP = V(0, 1, 0); SUN = V(-.52, .72, .46); SUN /= np.linalg.norm(SUN)
chunks = {}; cur = "yol"
def q(mat, a, b, c, d, uv=None, l=0, t=0, sc=None):
    """a b c d: önden bakınca saatin tersine. uv yoksa dünyaya göre döşenir."""
    p = [np.asarray(v, float) for v in (a, b, c, d)]; n = np.cross(p[1] - p[0], p[3] - p[0]); m = np.linalg.norm(n)
    if m < 1e-9: n = np.cross(p[2] - p[1], p[3] - p[1]); m = np.linalg.norm(n)
    n = n / max(m, 1e-9); s = sc or SCALE.get(l, 3.0)
    if uv is None:
        uv = [(v[0] / s, v[2] / s) for v in p] if abs(n[1]) > .6 else [((v[2] if abs(n[0]) > abs(n[2]) else v[0]) / s, -v[1] / s) for v in p]
    e = .34 if mat == "levha2" else (.6 if n[1] > .6 else (.3 if n[1] < -.5 else .6))
    chunks.setdefault((cur, mat), []).append((p, n, uv, (l, t), (e, e, e * 1.02, 1.0 if n @ SUN > .05 else 0.0)))
def up(mat, a, b, c, d, *k, **w):
    if np.cross(np.subtract(b, a), np.subtract(d, a))[1] < 0: a, b, c, d = d, c, b, a
    q(mat, a, b, c, d, *k, **w)
def box(c, s, l, t, yaw=0.0, skip="", mat="yuzey"):
    cs, sn = math.cos(yaw), math.sin(yaw); ux, uz = V(cs, 0, -sn), V(sn, 0, cs); hx, hy, hz = [v / 2 for v in s]; c = np.asarray(c, float); k = SCALE.get(l, 3.0)
    def f(o, u, v, hu, hv): q(mat, o - u * hu - v * hv, o + u * hu - v * hv, o + u * hu + v * hv, o - u * hu + v * hv, [(-hu / k, hv / k), (hu / k, hv / k), (hu / k, -hv / k), (-hu / k, -hv / k)], l, t)
    if "a" not in skip: f(c + ux * hx, -uz, UP, hz, hy)
    if "b" not in skip: f(c - ux * hx, uz, UP, hz, hy)
    if "c" not in skip: f(c + UP * hy, ux, -uz, hx, hz)
    if "d" not in skip: f(c - UP * hy, ux, uz, hx, hz)
    if "e" not in skip: f(c + uz * hz, ux, UP, hx, hy)
    if "f" not in skip: f(c - uz * hz, -ux, UP, hx, hy)
def tube(a, b, r, l, t, n=8, r2=None):
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d); d = d / L; r2 = r if r2 is None else r2
    s = np.cross(d, UP if abs(d[1]) < .9 else V(1, 0, 0)); s /= np.linalg.norm(s); w = np.cross(d, s); ring = [s * math.cos(i * math.tau / n) + w * math.sin(i * math.tau / n) for i in range(n + 1)]
    for i in range(n): q("yuzey", a + ring[i] * r, a + ring[i + 1] * r, b + ring[i + 1] * r2, b + ring[i] * r2, [(i / n, 0), ((i + 1) / n, 0), ((i + 1) / n, L), (i / n, L)], l, t)

# --- Engel haritası ---
X0, Z0, X1, Z1, PX = 895, -115, 1475, 160, 4
G = np.full(((Z1 - Z0) * PX, (X1 - X0) * PX), 255, "u1"); GX, GZ = np.meshgrid((np.arange(G.shape[1]) + .5) / PX + X0, (np.arange(G.shape[0]) + .5) / PX + Z0)
def seg_d(P, w=None):
    """Izgaranın her noktasının çizgiye uzaklığı."""
    d = np.full(G.shape, 1e9, "f4")
    for a, b in zip(P[:-1], P[1:]):
        lo = np.minimum(a, b) - 40; hi = np.maximum(a, b) + 40; i0, i1 = [int(np.clip((v - Z0) * PX, 0, G.shape[0])) for v in (lo[1], hi[1])]; j0, j1 = [int(np.clip((v - X0) * PX, 0, G.shape[1])) for v in (lo[0], hi[0])]
        if i0 >= i1 or j0 >= j1: continue
        x, z = GX[i0:i1, j0:j1] - a[0], GZ[i0:i1, j0:j1] - a[1]; u = b - a; k = np.clip((x * u[0] + z * u[1]) / max(u @ u, 1e-9), 0, 1); d[i0:i1, j0:j1] = np.minimum(d[i0:i1, j0:j1], np.hypot(x - u[0] * k, z - u[1] * k))
    return d
def mark(x0, z0, x1, z1, v): G[max(0, int((z0 - Z0) * PX)):max(0, int((z1 - Z0) * PX)), max(0, int((x0 - X0) * PX)):max(0, int((x1 - X0) * PX))] = v
def solid(x, z, r): G[np.hypot(GX - x, GZ - z) < r] = 2

# --- Çizgiler boyunca şerit ---
def frame(P, closed=False):
    P = np.asarray(P, float); N = len(P); T = [(P[(i + 1) % N] - P[i - 1]) if closed else P[min(i + 1, N - 1)] - P[max(i - 1, 0)] for i in range(N)]
    return P, np.array([t / np.linalg.norm(t) for t in T])
def strip(P, T, a, b, ya, yb, mat, l, t, closed=False, uv=None, pick=None):
    """P'nin sağında a..b metre arası; ya, yb: o kenarların yüksekliği (sayı ya da işlev i->y)."""
    fy = lambda y, i: y(i) if callable(y) else y; g = lambda i, o, y: V(P[i][0] - T[i][1] * o, fy(y, i), P[i][1] + T[i][0] * o); N = len(P)
    for i in range(N if closed else N - 1):
        j = (i + 1) % N
        if pick and not pick(i): continue
        up(mat, g(i, a, ya), g(i, b, yb), g(j, b, yb), g(j, a, ya), None, l, t)
def dashes(P, T, o, on, off, w, y, closed=False):
    s = 0.0
    for i in range(len(P) - 1 + closed):
        L = np.linalg.norm(P[(i + 1) % len(P)] - P[i])
        if s % (on + off) < on: strip(P, T, o - w, o + w, y, y, "boya", 0, 0, closed, pick=lambda k, i=i: k == i)
        s += L

# === Köprü yolu ===
BX, TOP, BZ0, BZ1, BLOCK = 979.0, 20.0, 140.0, 580.0, 292.0   # köprü: x, üst yüzey, başı, sonu, şantiyenin başladığı yer
ARC, ZA, ZB = 60.0, -84.0, -28.0; S0, S1, BL = 12.0, 268.0, 45.0   # viraj yarıçapı; köprü yolunun ve pist yolunun çıktığı sokaklar; tırmanışın başı, sonu, yumuşatması
L0 = BX - ARC - 903.5; L1 = L0 + ARC * math.pi / 2; LB = L1 + BZ0 - (ZA + ARC)
def at(s):
    if s < L0: return V(903.5 + s, ZA)
    if s < L1: a = (s - L0) / ARC; return V(BX - ARC + ARC * math.sin(a), ZA + ARC - ARC * math.cos(a))
    return V(BX, ZA + ARC + s - L1)
def rise(s):
    k = TOP / (S1 - S0 - BL); u = min(max(s - S0, 0), S1 - S0); e = S1 - S0
    if u < BL: return k * u * u / 2 / BL
    if u > e - BL: return TOP - k * (e - u) ** 2 / 2 / BL
    return k * (u - BL / 2)
def hump(x): return .165 * min(max((x - 899.2) / 2.0, 0), 1) * min(max((907.5 - x) / 3.0, 0), 1)   # sokağın kaldırımının üstünden aşar
HW = 5.6   # asfaltın yarısı
ss = [-4.3, -3.3, -2.3, -1.2, 0, 1, 2, 3, 4, 6, 9, S0] + list(np.arange(15, L0, 3)) + list(np.arange(L0, L1, 3.0)) + list(np.arange(L1, LB, 6.0)) + [LB]
A = np.array([at(s) for s in ss]); PA, TA = frame(A); hA = [rise(s) if s > 5 else hump(903.5 + s) for s in ss]; yA = lambda d: (lambda i: hA[i] + d)
cur = "viyaduk"; strip(PA, TA, -HW, HW, yA(.004), yA(.004), "zemin", ASF, 0)
for o in (-HW + .3, HW - .3): strip(PA, TA, o - .07, o + .07, yA(.016), yA(.016), "boya", 0, 0, pick=lambda i: ss[i] > 1)
strip(PA, TA, -.17, -.06, yA(.016), yA(.016), "boya", 0, 14, pick=lambda i: ss[i] > 4); strip(PA, TA, .06, .17, yA(.016), yA(.016), "boya", 0, 14, pick=lambda i: ss[i] > 4)
D = [min(1.1, max(0.0, h + .1)) for h in hA]
for s in (-1, 1):   # beton korkuluk, yan yüz, alt
    e, f = s * HW, s * (HW + .5); on = lambda i: ss[i] >= 9
    g = lambda i, o, y: V(PA[i][0] - TA[i][1] * o, y, PA[i][1] + TA[i][0] * o)
    for i in range(len(ss) - 1):
        if not on(i): continue
        j = i + 1; a, b = hA[i], hA[j]; w = [(g(i, e, a), g(j, e, b), g(j, e + s * .12, b + .82), g(i, e + s * .12, a + .82)), (g(i, e + s * .12, a + .82), g(j, e + s * .12, b + .82), g(j, f, b + .82), g(i, f, a + .82)),
            (g(i, f, a + .82), g(j, f, b + .82), g(j, f, b - D[j] if a > 4.6 else -.2), g(i, f, a - D[i] if a > 4.6 else -.2))]
        L = np.linalg.norm(PA[j] - PA[i])
        for n, c in enumerate(w):
            c = c if s < 0 else (c[1], c[0], c[3], c[2]); u = ss[i] / 3, ss[j] / 3; hh = [np.linalg.norm(c[0] - c[3]) / 3] * 2; uv = [(u[0], 0), (u[1], 0), (u[1], hh[0]), (u[0], hh[0])] if s < 0 else [(u[1], 0), (u[0], 0), (u[0], hh[0]), (u[1], hh[0])]; q("yuzey", *c, uv, BETON, 24 if n < 2 else 10)
    if s > 0:
        for i in range(len(ss) - 1):
            if hA[i] > 4.6: q("yuzey", g(i, -HW - .5, hA[i] - D[i]), g(i + 1, -HW - .5, hA[i + 1] - D[i + 1]), g(i + 1, HW + .5, hA[i + 1] - D[i + 1]), g(i, HW + .5, hA[i] - D[i]), None, BETON, 11)
dA = seg_d(A)
G[(dA < 40) & (GX > 912.5) & (GX < 945) & (dA < HW + .8)] = 2
near = np.full(G.shape, 0.0, "f4")   # her noktanın köprü yolundaki yüksekliği
sG = np.where(GX < BX - ARC, GX - 903.5, np.where(GZ > ZA + ARC, L1 + GZ - ZA - ARC, L0 + ARC * np.arctan2(GX - BX + ARC, ZA + ARC - GZ)))
k_ = TOP / (S1 - S0 - BL); u_ = np.clip(sG - S0, 0, S1 - S0); e_ = S1 - S0; near = np.where(u_ < BL, k_ * u_ ** 2 / 2 / BL, np.where(u_ > e_ - BL, TOP - k_ * (e_ - u_) ** 2 / 2 / BL, k_ * (u_ - BL / 2)))
# ayaklar
cur = "viyaduk"
for s in list(np.arange(80, LB - 4, 26)):
    p = at(s); h = rise(s); t = at(s + .1) - at(s - .1); yaw = math.atan2(-t[1], t[0])
    if h < 5.4 or abs(p[1] - ZB) < 9: continue
    low = -2.6 if p[1] > 100 else -.3
    box((p[0], (h - 1.1 + low) / 2, p[1]), (1.5, h - 1.1 - low, 4.6), BETON, 10, yaw, skip="cd"); box((p[0], h - 1.5, p[1]), (2.0, .9, 10.6), BETON, 10, yaw); G[np.hypot(GX - p[0], GZ - p[1]) < 2.6] = 2

# === Köprünün üstü ===
cur = "kopru"; zz = list(np.arange(BZ0, BLOCK + 13, 6.0)); K = np.array([(BX, z) for z in zz]); PK, TK = frame(K); strip(PK, TK, -HW, HW, TOP + .004, TOP + .004, "zemin", ASF, 0)
for o in (-HW + .3, HW - .3): strip(PK, TK, o - .07, o + .07, TOP + .016, TOP + .016, "boya", 0, 0)
fine = np.array([(BX, z) for z in np.arange(BZ0, 258, 3.0)]); PF, TF = frame(fine); dashes(PF, TF, 0, 3, 6, .07, TOP + .016)
strip(PK, TK, -.17, -.06, TOP + .016, TOP + .016, "boya", 0, 14, pick=lambda i: zz[i] > 255); strip(PK, TK, .06, .17, TOP + .016, TOP + .016, "boya", 0, 14, pick=lambda i: zz[i] > 255)
for s in (-1, 1):
    for z in np.arange(BZ0, BZ1 - 1, 8.0):
        box((BX + s * 5.85, TOP + .41, z + 4), (.46, .82, 8), BETON, 24, skip="def" if False else "d")
        box((BX + s * 6.38, TOP + 1.12, z + 4), (.08, .09, 8), SIVA, 11, skip="ef"); box((BX + s * 6.38, TOP + .72, z + 4), (.06, .06, 8), SIVA, 11, skip="ef")
        for k in (0, 4): box((BX + s * 6.38, TOP + .58, z + k + .1), (.1, 1.16, .1), SIVA, 11, skip="d")
    for z in np.arange(BZ0 + 14, BZ1, 32.0):   # aydınlatma direkleri
        tube((BX + s * 6.2, TOP, z), (BX + s * 6.2, TOP + 8.6, z), .1, SIVA, 24, 8, .06); tube((BX + s * 6.2, TOP + 8.55, z), (BX + s * 4.4, TOP + 8.9, z), .05, SIVA, 24, 6); box((BX + s * 4.1, TOP + 8.88, z), (.9, .12, .3), SIVA, 16)
q("yuzey", (BX - HW, TOP - .02, BLOCK + 12), (BX - HW, TOP + .02, BLOCK + 12), (BX + HW, TOP + .02, BLOCK + 12), (BX + HW, TOP - .02, BLOCK + 12), None, BETON, 11)
# --- Şantiye ---
cur = "santiye"
def jersey(x, z, yaw, t, y=TOP, L=2.4):
    cs, sn = math.cos(yaw), math.sin(yaw); u, w = V(cs, 0, -sn), V(sn, 0, cs); o = V(x, y, z); pr = [(.31, 0), (.31, .1), (.14, .36), (.09, .86), (-.09, .86), (-.14, .36), (-.31, .1), (-.31, 0)]
    for a, b in zip(pr[:-1], pr[1:]): q("yuzey", o - u * L / 2 + w * a[0] + UP * a[1], o + u * L / 2 + w * a[0] + UP * a[1], o + u * L / 2 + w * b[0] + UP * b[1], o - u * L / 2 + w * b[0] + UP * b[1], [(0, 0), (L / 3, 0), (L / 3, .1), (0, .1)], BETON, t)
    for e in (-1, 1):
        for a, b in ((0, 7), (1, 6), (2, 5)):
            c = [o + u * e * L / 2 + w * pr[k][0] + UP * pr[k][1] for k in (a, a + 1, b - 1, b)]; q("yuzey", *(c if e < 0 else c[::-1]), [(0, 0), (.1, 0), (.1, .1), (0, .1)], BETON, t)
for i in range(5): jersey(BX - 4.9 + i * 2.45, BLOCK, 0, 18 if i % 2 else 22)
for i in range(5): jersey(BX - 4.9 + i * 2.45, BLOCK + 3.2, 0, 24)
for i in range(4): jersey(BX - 4.4 + i * .42, BLOCK - 15 + i * 3.6, math.pi / 2 - .12, 18 if i % 2 else 22); jersey(BX + 4.4 - i * .42, BLOCK - 15 + i * 3.6, math.pi / 2 + .12, 22 if i % 2 else 18)
def board(o, u, w, y0, y1, cell, posts=True, back=24):
    """cell: levha resmindeki (x0, y0, x1, y1), 2048 x 1024. u: yazının soldan sağa yönü."""
    o = np.asarray(o, float); u = np.asarray(u, float); n = np.cross(u, UP); a = o - u * w / 2; e = 3; U0, V0, U1, V1 = (cell[0] + e) / 2048, (cell[1] + e) / 1024, (cell[2] - e) / 2048, (cell[3] - e) / 1024
    q("levha2", a + UP * y0 + n * .05, a + u * w + UP * y0 + n * .05, a + u * w + UP * y1 + n * .05, a + UP * y1 + n * .05, [(U0, V1), (U1, V1), (U1, V0), (U0, V0)])
    yaw = math.atan2(-u[2], u[0]); box(o + UP * (y0 + y1) / 2, (w, y1 - y0, .07), SIVA, back, yaw)
    if posts:
        for s in (-1, 1): tube(o + u * s * w * .36 - n * .08, o + u * s * w * .36 - n * .08 + UP * (y1 - .1), .05, SIVA, 24, 6)
PROJE, KAZI, KAPALI, TAK, UCRET, OK_P, OK_K = (0, 0, 1024, 512), (1024, 0, 1536, 512), (1536, 0, 2048, 512), (0, 512, 1024, 768), (1024, 512, 1536, 1024), (0, 768, 512, 1024), (512, 768, 1024, 1024)
F150, F100, F50 = [(1536 + 171 * i, 512, 1536 + 171 * (i + 1), 768) for i in range(3)]
W_ = V(-1, 0, 0)   # köprüde +z yönüne giden, yazıyı sağdan sola -x yönünde okur
board((BX, TOP + .15, BLOCK + 3.6), W_, 5.6, 1.0, 3.8, PROJE); board((BX + 4.1, TOP, BLOCK - .7), W_, 1.5, .95, 2.45, KAPALI); board((BX - 4.1, TOP, BLOCK - .7), W_, 1.5, .95, 2.45, KAPALI)
board((BX - 6.55, TOP, 262), W_, 1.7, 1.5, 3.2, KAZI); board((BX - 6.55, TOP, 215), W_, 1.7, 1.5, 3.2, KAZI)
def sand(x, z, r, h, t, l=KUM, y=TOP):
    n = 22; ring = lambda k: [V(x + math.cos(i * math.tau / n) * r * k * (1 + .1 * math.sin(i * 2.1 + k * 5)), y + h * (1 - k) ** .85 + .06 * math.sin(i * 1.7 + k * 9) * (0 < k < 1), z + math.sin(i * math.tau / n) * r * k * (1 + .1 * math.cos(i * 1.3 + k * 7))) for i in range(n)]
    lv = [ring(k) for k in (0.02, .3, .6, .85, 1)]
    for a, b in zip(lv[:-1], lv[1:]):
        for i in range(n): j = (i + 1) % n; up("yuzey", a[i], b[i], b[j], a[j], None, l, t)
sand(BX - 2.6, BLOCK + 12, 2.6, 1.7, 0); sand(BX + 3.0, BLOCK + 21, 2.2, 1.3, 11, CAKIL)
for i in range(3):   # inşaat demiri demetleri, kalaslar, borular
    for k in range(6): tube((BX + 1.4 + k * .12 + i * .9, TOP + .16, BLOCK + 8), (BX + 1.4 + k * .12 + i * .9, TOP + .16, BLOCK + 16), .035, SIVA, 23, 5)
    box((BX - 3.4 + i * 1.3, TOP + .35, BLOCK + 27), (1.1, .7, 4.2), SIVA, 28)
for k, (dx, y) in enumerate(((0, .4), (.82, .4), (1.64, .4), (.41, 1.1), (1.23, 1.1))): tube((BX - 4.6 + dx, TOP + y, BLOCK + 34), (BX - 4.6 + dx, TOP + y, BLOCK + 40), .4, BETON, 24, 14)
box((BX + 3.1, TOP + 1.3, BLOCK + 32), (2.5, 2.6, 6.0), SIVA, 21, 0); box((BX + 1.82, TOP + 1.05, BLOCK + 30.6), (.06, 2.0, .9), SIVA, 19); box((BX + 1.82, TOP + 1.55, BLOCK + 33.2), (.06, .8, 1.3), SIVA, 16)
for i in range(18):   # döşenmemiş demir ızgara
    box((BX, TOP + .06, BLOCK + 44 + i * .9), (10.8, .04, .04), SIVA, 23, skip="d")
for i in range(13): box((BX - 5.4 + i * .9, TOP + .09, BLOCK + 51.6), (.04, .04, 16), SIVA, 23, skip="d")
# Sarı kule vinç: uzaktan da "burada çalışma var" der
cur = "vinc"; cx, cz = BX + 2.0, BLOCK + 72
for y in np.arange(0, 34, 2.0):
    for a, b in ((-.7, -.7), (.7, -.7), (.7, .7), (-.7, .7)):
        box((cx + a, TOP + y + 1, cz + b), (.16, 2, .16), SIVA, 21, skip="cd")
    c = [(-.7, -.7), (.7, -.7), (.7, .7), (-.7, .7)]
    for i in range(4): a, b = c[i], c[(i + 1) % 4]; tube((cx + a[0], TOP + y, cz + a[1]), (cx + b[0], TOP + y + 2, cz + b[1]), .05, SIVA, 21, 4)
for i in range(16): box((cx - 3 - i * 1.8 + 8, TOP + 34.4, cz), (1.8, .14, .14), SIVA, 21); box((cx - 3 - i * 1.8 + 8, TOP + 35.6, cz), (1.8, .14, .14), SIVA, 21); tube((cx + 5.9 - i * 1.8, TOP + 34.4, cz), (cx + 4.1 - i * 1.8, TOP + 35.6, cz), .05, SIVA, 21, 4)
box((cx + 6.4, TOP + 34.2, cz), (2.0, 1.8, 1.4), BETON, 11); box((cx - 1.4, TOP + 33.2, cz), (1.4, 1.8, 1.3), SIVA, 22); tube((cx - 16, TOP + 34.4, cz), (cx - 16, TOP + 18, cz), .03, SIVA, 16, 4); box((cx - 16, TOP + 17.6, cz), (.5, .8, .3), SIVA, 21)
# Yol boyu levhalar: biri sokağın ağzında, biri viyadüğün başında
cur = "levhalar"; board((905.6, 0, ZA + 8.4), (0, 0, 1), 4.4, 1.5, 3.7, PROJE); board((905.6, 0, ZA - 7.6), (0, 0, 1), 2.6, 1.6, 2.9, OK_K)
p = at(52); board((p[0], rise(52), p[1] - 0) + V(0, 0, 0) + np.r_[0, 0, 0] if False else (at(40)[0], rise(40) - .1, at(40)[1] + 6.5), (0, 0, 1), 1.7, 1.6, 3.3, KAZI)
board((BX - 6.75, TOP - .6, 132), W_, 1.7, 2.0, 3.7, KAZI)

# === Pist yolu: sokağın ucundan köprünün altından geçip kapıya ===
cur = "yol"; GATE = 1000.0; xs = [899.2, 900.2, 901.2, 902.4, 903.5, 904.5, 905.5, 906.5, 907.5] + list(np.arange(912, 1031, 6.0)); P2 = np.array([(x, ZB) for x in xs]); PB, TB = frame(P2); hB = [hump(x) for x in xs]; yB = lambda d: (lambda i: hB[i] + d)
strip(PB, TB, -HW + .6, HW - .6, yB(.004), yB(.004), "zemin", ASF, 0)
for s in (-1, 1): strip(PB, TB, s * (HW - .6), s * (HW + .4), yB(.0), -.12, "zemin", CAKIL, 13, pick=lambda i: xs[i] > 903 and xs[i] < 1020)
for o in (-4.75, 4.75): strip(PB, TB, o - .06, o + .06, yB(.016), yB(.016), "boya", 0, 0, pick=lambda i: xs[i] > 905 and xs[i] < 1020)
dashes(*frame(np.array([(x, ZB) for x in np.arange(909, 994, 3.0)])), 0, 3, 6, .06, .016)
dB = seg_d(P2); dT = None
board((905.6, 0, ZB - 7.4), (0, 0, 1), 2.8, 1.6, 3.0, OK_P)
# Kapı: gişe, ücret levhası, tak
cur = "kapi"; box((GATE - 1.5, .02, ZB), (3.4, .06, .5), BETON, 14); 
bx_, bz_ = GATE - 3.0, ZB - 7.6; box((bx_, 1.35, bz_), (2.4, 2.7, 2.2), SIVA, 10, skip="d"); box((bx_, 2.8, bz_), (3.2, .2, 3.4), SIVA, 18); box((bx_, 1.65, bz_ + 1.12), (1.7, 1.0, .04), SIVA, 16); box((bx_, 1.1, bz_ + 1.22), (1.9, .07, .3), SIVA, 24); solid(bx_, bz_, 1.6)
board((GATE - 9, 0, ZB - 7.4), (0, 0, 1), 2.6, 1.0, 3.6, UCRET)
for s in (-1, 1): box((GATE + 2, 3.1, ZB + s * 6.3), (.5, 6.4, .5), SIVA, 18, skip="d"); solid(GATE + 2, ZB + s * 6.3, .4)
board((GATE + 1.68, 0, ZB), (0, 0, 1), 12.2, 5.1, 6.9, (0, 512, 1024, 768), posts=False, back=16); box((GATE + 2, 6.0, ZB), (.4, 2.0, 13.0), SIVA, 16)

# === Test pisti ===
CP = [(1064, 128), (1150, 130), (1250, 130), (1340, 129), (1391, 119), (1413, 93), (1398, 64), (1360, 53), (1310, 58), (1262, 71), (1218, 66), (1186, 42), (1160, 16), (1131, 3), (1114, -20), (1104, -50), (1077, -70), (1046, -61), (1031, -28), (1046, 2), (1062, 30), (1048, 58), (1021, 77), (1013, 104), (1030, 124)]
def spline(P, step):
    P = np.array(P, float); N = len(P); out = []
    for i in range(N):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % N], P[(i + 2) % N]
        for u in np.arange(0, 1, .01): out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    o = np.array(out + [out[0]]); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(o, axis=0), axis=1))]; n = int(s[-1] / step); w = np.arange(n) * s[-1] / n
    return np.stack([np.interp(w, s, o[:, k]) for k in (0, 1)], 1), s[-1]
C, LEN = spline(CP, 3.0); PC, TC = frame(C, True); N = len(C); TW = 6.0
cr = lambda a, b: a[0] * b[1] - a[1] * b[0]; turn = np.array([cr(TC[i - 2], TC[(i + 2) % N]) for i in range(N)]) / 12; turn = np.convolve(np.r_[turn[-3:], turn, turn[:3]], np.ones(7) / 7, "valid")
print("pist %.0f m, en dar viraj %.0f m" % (LEN, 1 / np.abs(turn).max()))
cur = "pist"; strip(PC, TC, -TW, TW, .004, .004, "zemin", ASF, 0, True)
for s in (-1, 1):
    strip(PC, TC, s * (TW - .28), s * (TW - .14), .016, .016, "boya", 0, 0, True)
    strip(PC, TC, s * TW, s * (TW + 1.0), 0, -.1, "zemin", CAKIL, 13, True, pick=lambda i: abs(turn[i]) < .011)
    for i in range(N):   # virajda kırmızı beyaz taş
        if abs(turn[i]) < .011: continue
        j = (i + 1) % N; g = lambda k, u, o, y: (lambda p, t: V(p[0] - t[1] * o, y, p[1] + t[0] * o))(PC[k] * (1 - u) + PC[(k + 1) % N] * u, TC[k] * (1 - u) + TC[(k + 1) % N] * u)
        for k in (0, .5):
            t = 18 if (i * 2 + int(k * 2)) % 2 else 22; a0, a1 = s * TW, s * (TW + 1.1); up("yuzey", g(i, k, a0, .008), g(i, k, a1, .065), g(i, k + .5, a1, .065), g(i, k + .5, a0, .008), None, BETON, t)
            c = [g(i, k, a1, -.12), g(i, k + .5, a1, -.12), g(i, k + .5, a1, .065), g(i, k, a1, .065)]; q("yuzey", *(c if s < 0 else (c[1], c[0], c[3], c[2])), [(0, 0), (.3, 0), (.3, .1), (0, .1)], BETON, t)
# fren izleri gibi koyulaşan yarış çizgisi yerine: başlangıç damaları, sıra çizgileri
SX, SZ = 1200.0, 130.0
for k in range(24):
    for m in range(3):
        a, b = SX + m * .5, SZ - 6 + k * .5
        if (k + m) % 2: up("boya", (a, .018, b), (a + .5, .018, b), (a + .5, .018, b + .5), (a, .018, b + .5), None, 0, 0)
for i in range(8):
    x, z = SX - 6 - i * 7, SZ + (-2.6 if i % 2 else 2.6)
    for a in ((x, z - 1.1, x + .14, z + 1.1), (x - 2.4, z - 1.1, x, z - .97), (x - 2.4, z + .97, x, z + 1.1)): up("boya", (a[0], .016, a[1]), (a[2], .016, a[1]), (a[2], .016, a[3]), (a[0], .016, a[3]), None, 0, 0)
E_ = V(0, 0, 1)   # +x yönüne giden için yazının soldan sağa yönü
for s in (-1, 1): box((SX, 3.6, SZ + s * 8.2), (.6, 7.4, .6), SIVA, 18, skip="d"); solid(SX, SZ + s * 8.2, .5)
board((SX - .35, 0, SZ), E_, 15.6, 5.3, 7.3, TAK, posts=False, back=16); box((SX, 6.3, SZ), (.5, 2.2, 17), SIVA, 16)
for x, c in ((1240, F150), (1290, F100), (1340, F50)): board((x, 0, 138.6), E_, 1.0, .5, 2.0, c)
# Deneme şeridi: kasis ve çukur burada
LX0, LX1, LZ0, LZ1 = 1088, 1188, 101, 109
up("zemin", (LX0, 0, LZ0), (LX1, 0, LZ0), (LX1, 0, LZ1), (LX0, 0, LZ1), None, ASF, 0)
for x in (LX0, LX1 - 8): up("zemin", (x, 0, LZ1), (x + 8, 0, LZ1), (x + 8, 0, 124.6), (x, 0, 124.6), None, ASF, 0)   # piste bağlantılar
for z in (LZ0 + .2,): up("boya", (LX0, .014, z - .06), (LX1, .014, z - .06), (LX1, .014, z + .06), (LX0, .014, z + .06), None, 0, 0)
# Tribün ve kule: iç sahada, düzlüğe bakar
cur = "tribun"; tx0, tx1 = 1214, 1286
for r in range(7):
    z = 117 - r * 1.05; h = .5 + r * .42; box(((tx0 + tx1) / 2, h / 2, z), (tx1 - tx0, h, 1.05), BETON, 10, skip="d")
    for x in np.arange(tx0 + .6, tx1 - .4, .62):
        if abs((x - tx0) % 24 - 23) > 1.2: t = 18 if (int((x - tx0) / 24) + r) % 3 else 22; box((x, h + .22, z - .12), (.46, .05, .4), SIVA, t, skip="d"); box((x, h + .46, z - .33), (.46, .46, .05), SIVA, t, skip="d")
box(((tx0 + tx1) / 2, 3.2, 109.6), (tx1 - tx0, 6.6, .3), SIVA, 24, skip="d")
for x in np.arange(tx0, tx1 + 1, 12): tube((x, 0, 109.9), (x, 7.6, 109.9), .13, SIVA, 24, 8); tube((x, 7.2, 109.9), (x, 8.2, 119), .1, SIVA, 24, 6)
q("yuzey", (tx0 - 1, 7.4, 109), (tx0 - 1, 8.4, 119.6), (tx1 + 1, 8.4, 119.6), (tx1 + 1, 7.4, 109), None, SIVA, 24); q("yuzey", (tx1 + 1, 7.36, 109), (tx1 + 1, 8.36, 119.6), (tx0 - 1, 8.36, 119.6), (tx0 - 1, 7.36, 109), None, SIVA, 17)
mark(tx0 - .3, 109.2, tx1 + .3, 117.9, 2)
kx, kz = 1196, 112; box((kx, 4.6, kz), (5, 9.2, 5), SIVA, 10, skip="d"); box((kx, 10.5, kz), (7.2, 2.6, 7.2), SIVA, 16); box((kx, 12.0, kz), (7.8, .4, 7.8), SIVA, 18); box((kx, 9.1, kz), (7.6, .3, 7.6), SIVA, 24); mark(kx - 2.6, kz - 2.6, kx + 2.6, kz + 2.6, 2)
box((kx, 1.1, kz + 2.52), (1.0, 2.1, .05), SIVA, 19)
for x in (1100, 1170, 1250, 1330, 1395):   # projektör direkleri
    z = 143 if x < 1390 else 131
    tube((x, 0, z), (x, 19, z), .24, SIVA, 24, 8, .13); solid(x, z, .5)
    for a in (-1.2, 0, 1.2):
        for y in (18.3, 19.1): box((x + a, y, z - .3), (1.0, .7, .25), SIVA, 22, 0)
for x, z in ((1090, -8), (1075, 52), (1290, 88), (1180, 74)):
    tube((x, 0, z), (x, 17, z), .24, SIVA, 24, 8, .13); solid(x, z, .5)
    for a in (-1.2, 0, 1.2):
        for y in (16.4, 17.2): box((x + a, y, z), (1.0, .7, .25), SIVA, 22, 0)
# Lastik duvarlar: dar virajların dışında
cur = "lastik"
def tyre(x, y, z, t, cap):
    n = 10; c = V(x, y, z); r, w = .32, .22; ring = [V(math.cos(i * math.tau / n), 0, math.sin(i * math.tau / n)) for i in range(n + 1)]
    for a, b in zip(ring[:-1], ring[1:]):
        q("yuzey", c + b * r, c + a * r, c + a * r + UP * w, c + b * r + UP * w, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, t)
        if cap: up("yuzey", c + a * r + UP * w, c + b * r + UP * w, c + b * r * .55 + UP * w, c + a * r * .55 + UP * w, None, SIVA, t)
dT = seg_d(np.r_[C, C[:1]])
tyres = 0
for i in range(N):
    if abs(turn[i]) < .022 : continue
    s = -np.sign(turn[i]); o = s * (TW + 9.5)
    for k in (0, .25, .5, .75):
        p = PC[i] * (1 - k) + PC[(i + 1) % N] * k; t = TC[i]; x, z = p[0] - t[1] * o, p[1] + t[0] * o
        if np.min(np.hypot(C[:, 0] - x, C[:, 1] - z)) < TW + 7 or math.hypot(x - GATE - 8, z - ZB) < 22: continue
        if abs(z - ZB) < 7 and x < 1034: continue
        for y in range(3): tyre(x, y * .22 - .08, z, 22 if (i // 2) % 4 == 0 else 16, y == 2)
        solid(x, z, .42); tyres += 1
# Çevre: alçak beton duvar, üstünde tel
cur = "cevre"; PL = [(1002, -34.3), (1002, -92), (1112, -92), (1121, -62), (1131, -34), (1150, -14), (1176, 6), (1212, 30), (1300, 36), (1428, 38), (1436, 60), (1436, 124), (1418, 146), (1002, 146), (1002, -21.7)]
inside = np.zeros(G.shape, bool); poly = np.array(PL)
for a, b in zip(poly, np.roll(poly, -1, 0)):
    c = ((a[1] > GZ) != (b[1] > GZ)) & (GX < (b[0] - a[0]) * (GZ - a[1]) / (b[1] - a[1] if b[1] != a[1] else 1e-9) + a[0]); inside ^= c
dP = seg_d(poly)
Gm = G.copy(); base = np.where(inside, 3, 2).astype("u1"); region = GX >= 945; out = np.where(region, base, 255).astype("u1"); keep = Gm == 2; out[keep] = 2; out[(dP < .35) & region] = 2
road = (dT < TW) | ((GX > LX0) & (GX < LX1) & (GZ > LZ0) & (GZ < LZ1)) | ((((GX > LX0) & (GX < LX0 + 8)) | ((GX > LX1 - 8) & (GX < LX1))) & (GZ > LZ1 - 1) & (GZ < 126)); out[road & (out != 2)] = 0
b_ = (np.abs(GZ - ZB) < HW + .4) & (GX > 899.2) & (GX < 1032); out[b_ & (np.abs(GZ - ZB) < HW - .6)] = 0; out[b_ & (np.abs(GZ - ZB) >= HW - .6) & (GX > 903) & (out != 0)] = 3
out[(np.abs(np.abs(GZ - ZB) - HW - .5) < .2) & (GX > 912) & (GX < 1002)] = 2   # yan korkuluk
a_ = dA < HW; low_ = near < 5.2; out[(dA < HW + .75) & low_ & (GX > 908)] = 2; out[a_ & (GX > 899.2) & (GX < 903.5 + 9)] = 0
out[(np.abs(GZ - ZB) < HW - .6) & (GX > 960) & (GX < 995)] = 0
G[:] = out
for a, b in zip(poly[:-1], poly[1:]):
    L = np.linalg.norm(b - a); u = (b - a) / L; yaw = math.atan2(-u[1], u[0]); n = max(1, int(round(L / 4)))
    for i in range(n):
        p = a + u * (i + .5) * L / n; box((p[0], .4, p[1]), (L / n - .03, 1.0, .3), BETON, 18 if i % 4 == 0 else 24, yaw, skip="d")
        if i % 2 == 0: g = a + u * i * L / n; box((g[0], 1.75, g[1]), (.08, 1.8, .08), SIVA, 24, yaw, skip="d")
    c = [V(a[0], .9, a[1]), V(b[0], .9, b[1]), V(b[0], 2.6, b[1]), V(a[0], 2.6, a[1])]
    for w in (c, [c[1], c[0], c[3], c[2]]): q("tel", *w, [(0, 0), (L, 0), (L, 1.7), (0, 1.7)])
cur = "yol"
for s in (-1, 1):   # pist yolunun bariyeri
    for x in np.arange(914, 1000, 4.0): box((x + 2, .56, ZB + s * (HW + .5)), (4.02, .3, .07), SIVA, 11, skip="ab"); box((x, .3, ZB + s * (HW + .5)), (.1, .8, .1), SIVA, 17, skip="d")
# === Arazi ===
cur = "arazi"; GY = -.085
def land(x0, z0, x1, z1, n=40.0):
    xs_ = np.linspace(x0, x1, max(2, int((x1 - x0) / n) + 1)); zs_ = np.linspace(z0, z1, max(2, int((z1 - z0) / n) + 1))
    for a, b in zip(xs_[:-1], xs_[1:]):
        for c, d in zip(zs_[:-1], zs_[1:]): up("zemin", (a, GY, c), (b, GY, c), (b, GY, d), (a, GY, d), None, CIM, 0)
land(945, -110, 1475, 105); land(1000, 105, 1475, 150)
def beach(a, b, o):   # çimden denize inen kumsal
    a, b, o = V(*a), V(*b), V(*o); n = max(1, int(np.linalg.norm(b - a) / 20))
    for i in range(n):
        p, r = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; up("zemin", p, r, r + o * .35 - UP * .25, p + o * .35 - UP * .25, None, KUM, 0); up("zemin", p + o * .35 - UP * .25, r + o * .35 - UP * .25, r + o - UP * 2.2, p + o - UP * 2.2, None, KUM, 0)
beach((945, GY, 105), (1000, GY, 105), (0, 0, 14)); beach((1000, GY, 150), (1475, GY, 150), (0, 0, 14)); beach((1000, GY, 105), (1000, GY, 150), (-14, 0, 0))
# Ağaçlar: çevre duvarının dışında ve kapının iki yanında
trees = []
dd = np.minimum(dA, np.minimum(dB, dP))
for _ in range(4000):
    x, z = R.uniform(950, 1465), R.uniform(-106, 146); i, j = int((z - Z0) * PX), int((x - X0) * PX)
    if inside[i, j] or dd[i, j] < 6 or (x > BX - 9 and x < BX + 9 and z > -30) or any(math.hypot(x - t[0], z - t[1]) < 6.5 for t in trees) or R.random() > (.75 if dd[i, j] < 26 else .3): continue
    trees.append((round(x, 2), round(z, 2), round(R.uniform(0, 6.28), 2), round(R.uniform(.85, 1.3), 2), R.choice(["agac", "agac2", "agac", "cam", "selvi"])))
print("ağaç", len(trees), "lastik", tyres)

# === Yazım ===
def glb(path):
    bin_ = bytearray(); acc = []; views = []; mats = []; nodes = []; meshes = []
    def put(a, typ, ct, tgt, mm=False):
        while len(bin_) % 4: bin_.append(0)
        views.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": a.nbytes, "target": tgt}); bin_.extend(a.tobytes()); d = {"bufferView": len(views) - 1, "componentType": ct, "count": len(a) if typ != "SCALAR" else a.size, "type": typ}
        if mm: d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    for nm in dict.fromkeys(k[0] for k in chunks):
        prims = []
        for (c, mat), L in chunks.items():
            if c != nm: continue
            if mat not in mats: mats.append(mat)
            P = np.array([v for f in L for v in f[0]], "<f4"); n = np.repeat(np.array([f[1] for f in L], "<f4"), 4, 0); uv = np.array([v for f in L for v in f[2]], "<f4"); lt = np.repeat(np.array([f[3] for f in L], "<f4"), 4, 0); col = np.repeat(np.array([f[4] for f in L], "<f4"), 4, 0)
            I = (np.arange(len(L))[:, None] * 4 + np.array([0, 1, 2, 0, 2, 3])).astype("<u4").ravel()
            prims.append({"attributes": {"POSITION": put(P, "VEC3", 5126, 34962, True), "NORMAL": put(n, "VEC3", 5126, 34962), "TEXCOORD_0": put(uv, "VEC2", 5126, 34962), "TEXCOORD_1": put(lt, "VEC2", 5126, 34962), "COLOR_0": put(col, "VEC4", 5126, 34962)}, "indices": put(I, "SCALAR", 5125, 34963), "material": mats.index(mat)})
        meshes.append({"name": nm, "primitives": prims}); nodes.append({"name": nm, "mesh": len(meshes) - 1})
    while len(bin_) % 4: bin_.append(0)
    J = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": [{"name": m} for m in mats], "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(bin_)}]}).encode(); J += b" " * (-len(J) % 4)
    open(path, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(J) + len(bin_)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(bin_), b"BIN\0") + bin_)
    print("üçgen", {n: sum(len(L) * 2 for (c, m), L in chunks.items() if c == n) for n in dict.fromkeys(k[0] for k in chunks)}, len(bin_) // 1024, "KB")
glb("models/sehir/dogu.glb"); G[(GX > 902.5) & (GX < 912.5) & (GZ > -91) & (GZ < -77) & (G != 0) & ((G == 2) | (abs(GZ - ZA) < HW + .8))] = 3   # korkuluk 912.5 metrede başlar
Image.fromarray(G).save("models/sehir/dogu_yer.png", optimize=True)
fmt = lambda P: "[" + ", ".join("Vector2(%.1f, %.1f)" % tuple(p) for p in P) + "]"
open("scripts/dogu_data.gd", "w").write("""class_name DoguData
## tools/make_dogu.py yazar, elle değiştirilmez.
const X0 := %d
const Z0 := %d
const PX := %d
const LEN := %.1f
const TRACK := %s
const TREES := %s
""" % (X0, Z0, PX, LEN, fmt(C[::3]), json.dumps(trees)))

# --- Levhalar ---
F = lambda px: ImageFont.truetype("fonts/Baloo2.ttf", int(px)); M = Image.new("RGB", (4096, 2048), (120, 124, 126)); d = ImageDraw.Draw(M)
W, K, SARI, TUR, MAVI = (244, 243, 238), (22, 24, 26), (247, 184, 20), (236, 104, 24), (18, 74, 150)
def panel(c, bg, fg): x0, y0, x1, y1 = [v * 2 for v in c]; d.rectangle([x0, y0, x1, y1], fill=bg); d.rounded_rectangle([x0 + 18, y0 + 18, x1 - 18, y1 - 18], 44, outline=fg, width=14); return x0, y0, x1, y1
def txt(x, y, s, px, c, bold=0, w=None):
    f = F(px)
    while w and f.getlength(s) > w: px -= 4; f = F(px)
    d.text((x, y), s, font=f, fill=c, anchor="mm", stroke_width=bold, stroke_fill=c)
def digger(cx, cy, s):   # çalışan adam üçgeni
    d.polygon([(cx, cy - 210 * s), (cx + 240 * s, cy + 190 * s), (cx - 240 * s, cy + 190 * s)], fill=(196, 22, 28)); d.polygon([(cx, cy - 130 * s), (cx + 172 * s, cy + 152 * s), (cx - 172 * s, cy + 152 * s)], fill=SARI)
    L = lambda p, w: d.line([(cx + a * s, cy + b * s) for a, b in p], fill=K, width=int(w * s), joint="curve")
    d.ellipse([cx - 22 * s, cy - 78 * s, cx + 20 * s, cy - 36 * s], fill=K); L([(-4, -28), (-34, 50)], 40); L([(-34, 50), (-8, 90), (-20, 140)], 24); L([(-34, 50), (-62, 140)], 24); L([(-2, -18), (30, 24), (62, 30)], 18); L([(18, 6), (92, 96)], 11); d.pieslice([cx + 58 * s, cy + 84 * s, cx + 152 * s, cy + 196 * s], 180, 360, fill=K)
x0, y0, x1, y1 = panel(PROJE, MAVI, W); txt((x0 + x1) / 2, y0 + 150, "KÖPRÜ YAPIM ÇALIŞMASI", 170, W, 4, 1860)
m = (x0 + x1) // 2; by = y0 + 520   # köprü çizimi
for s in (-1, 1): d.rectangle([m + s * 330 - 14, by - 230, m + s * 330 + 14, by + 60], fill=W)
pts = [(m + u * 330, by - 220 + 190 * (1 - u * u)) for u in np.linspace(-1, 1, 40)]; d.line(pts, fill=W, width=10); d.line([(m - 720, by), (m - 330, by - 225)], fill=W, width=10); d.line([(m + 720, by), (m + 330, by - 225)], fill=W, width=10); d.rectangle([m - 780, by, m + 780, by + 22], fill=W)
for x, y in pts[2:-2:2]: d.line([(x, y), (x, by)], fill=W, width=4)
d.rounded_rectangle([x0 + 90, y0 + 640, x1 - 90, y0 + 900], 40, fill=SARI); txt(m, y0 + 780, "YAKINDA HİZMETE AÇILACAKTIR", 170, K, 5, 1700)
x0, y0, x1, y1 = panel(KAZI, TUR, K); m = (x0 + x1) / 2; digger(m, y0 + 290, 1.05); txt(m, y0 + 610, "YOL ÇALIŞMASI", 150, K, 4, 900); txt(m, y0 + 770, "YAKINDA HİZMETE", 118, K, 3, 880); txt(m, y0 + 890, "AÇILACAKTIR", 118, K, 3, 880)
x0, y0, x1, y1 = panel(KAPALI, W, K); m = (x0 + x1) / 2; d.ellipse([m - 210, y0 + 70, m + 210, y0 + 490], fill=(196, 22, 28)); d.ellipse([m - 142, y0 + 138, m + 142, y0 + 422], fill=W); txt(m, y0 + 610, "YOL KAPALI", 170, (196, 22, 28), 5, 900); txt(m, y0 + 770, "YAKINDA HİZMETE", 118, K, 3, 880); txt(m, y0 + 890, "AÇILACAKTIR", 118, K, 3, 880)
x0, y0, x1, y1 = [v * 2 for v in TAK]; d.rectangle([x0, y0, x1, y1], fill=(24, 26, 30))
for i in range(32):
    for k in range(2):
        for s in (y0, y1 - 64): d.rectangle([x0 + i * 64, s + k * 32, x0 + i * 64 + 64, s + k * 32 + 32], fill=W if (i + k) % 2 else K)
txt((x0 + x1) / 2, (y0 + y1) / 2 + 20, "TEST PİSTİ", 330, SARI, 8)
x0, y0, x1, y1 = panel(UCRET, (24, 60, 66), W); m = (x0 + x1) / 2; txt(m, y0 + 150, "TEST PİSTİ", 200, SARI, 5, 900)
for i, s in enumerate(["GİRİŞ ÜCRETLİDİR", "Tur süreni ölç", "0 - 100 hızlan", "Kasis, çukur, slalom"]): txt(m, y0 + 370 + i * 150, s, 118 if i else 122, W, 3 if i == 0 else 1, 880)
for c, s in ((OK_P, "TEST PİSTİ"), (OK_K, "KÖPRÜ YOLU")):
    x0, y0, x1, y1 = panel(c, (20, 104, 62) if c == OK_K else (112, 60, 26), W); txt((x0 + x1) / 2, y0 + 190, s, 190, W, 5, 920); m = (x0 + x1) / 2; d.line([(m, y0 + 460), (m, y0 + 360)], fill=W, width=44); d.polygon([(m, y0 + 290), (m + 80, y0 + 385), (m - 80, y0 + 385)], fill=W)
for c, s in ((F150, "150"), (F100, "100"), (F50, "50")): x0, y0, x1, y1 = [v * 2 for v in c]; d.rectangle([x0, y0, x1, y1], fill=W); txt((x0 + x1) / 2, (y0 + y1) / 2 + 20, s, 190, K, 6)
x0, y0 = 3072, 1536   # kasis üçgeni
d.rectangle([x0, y0, x0 + 512, y0 + 512], fill=(196, 22, 28)); d.polygon([(x0 + 256, y0 + 110), (x0 + 430, y0 + 440), (x0 + 82, y0 + 440)], fill=W); d.pieslice([x0 + 150, y0 + 320, x0 + 362, y0 + 480], 180, 360, fill=K); d.rectangle([x0 + 116, y0 + 398, x0 + 396, y0 + 422], fill=K)
M.resize((2048, 1024), Image.LANCZOS).save("models/sehir/dogu.jpg", quality=90)
