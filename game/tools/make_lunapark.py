"""Lunapark: dönme dolap, çarpışan arabalar, gondol, fincanlar, atış kulübesi, pamuk şekerci, giriş takı, ampul dizileri.
python -I tools/make_lunapark.py models/lunapark/lunapark.glb
Ölçüler gerçek gezici lunaparklardan: dolap 24 m, pist 20x13 m, gondol 11 m. Renk köşelerdedir; gölgede kalan yer koyu boyanır."""
import sys, math, json, struct, numpy as np
V = lambda *a: np.array(a, float); TAU = math.tau; UP = V(0, 1, 0)
R = np.random.default_rng(4)
M = {}   # (parça, malzeme) -> [konum, normal, renk, uv]
def lin(h):
    c = V(*[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); return np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
class P:
    """Şimdi çizilen parça, malzeme, renk, yer."""
    part = "x"; mat = "boya"; col = lin("ffffff"); o = V(0, 0, 0); yaw = 0.0
def use(part=None, col=None, mat=None):
    if part: P.part = part
    if col: P.col = lin(col)
    P.mat = mat or ("boya" if col else P.mat)
def tri(p, n, uv=None, k=None):
    b = M.setdefault((P.part, P.mat), [[], [], [], []])
    for i in range(3): b[0].append(p[i]); b[1].append(n[i]); b[2].append(P.col * (1 if k is None else k[i])); b[3].append(uv[i] if uv else (0, 0))
def nrm(v): return v / max(np.linalg.norm(v), 1e-9)
def quad(a, b, c, d, n=None, uv=None, k=None):
    """Köşeler dışarıdan bakınca saat yönünün tersine."""
    p = [np.asarray(x, float) for x in (a, b, c, d)]; f = nrm(np.cross(p[1] - p[0], p[2] - p[0])); n = n or [f] * 4; uv = uv or [(0, 1), (1, 1), (1, 0), (0, 0)]
    for t in ((0, 1, 2), (0, 2, 3)): tri([p[i] for i in t], [n[i] for i in t], [uv[i] for i in t], [k[i] for i in t] if k else None)
def box(c, s, yaw=0.0, rx=0.0, ao=True):
    c = V(*c); h = V(*s) / 2; cs, sn = math.cos(yaw), math.sin(yaw); X, Y, Z = V(cs, 0, -sn), UP, V(sn, 0, cs)
    if rx: Y, Z = Y * math.cos(rx) + Z * math.sin(rx), Z * math.cos(rx) - Y * math.sin(rx)
    for a, b, n, i, j, k in ((X, Y, Z, 0, 1, 2), (-X, Y, -Z, 0, 1, 2), (-Z, Y, X, 2, 1, 0), (Z, Y, -X, 2, 1, 0), (X, -Z, Y, 0, 2, 1), (X, Z, -Y, 0, 2, 1)):
        o = c + n * h[k]; u, v = a * h[i], b * h[j]; g = .8 if ao and abs(n[1]) < .5 and not rx else 1; quad(o - u - v, o + u - v, o + u + v, o - u + v, k=[g, g, 1, 1] if n[1] > -.5 else [.45] * 4)
def rod(a, b, r, n=8, r2=None, cap=False):
    a, b = V(*a), V(*b); f = nrm(b - a); u = nrm(np.cross(f, V(.3, 1, .2) if abs(f[1]) < .95 else V(1, 0, .1))); v = np.cross(f, u); r2 = r if r2 is None else r2
    d = [u * math.cos(i * TAU / n) + v * math.sin(i * TAU / n) for i in range(n + 1)]
    for i in range(n): quad(a + d[i] * r, a + d[i + 1] * r, b + d[i + 1] * r2, b + d[i] * r2, [d[i], d[i + 1], d[i + 1], d[i]])
    if cap:
        for i in range(n): tri([b, b + d[i] * r2, b + d[i + 1] * r2], [f] * 3); tri([a, a + d[i + 1] * r, a + d[i] * r], [-f] * 3)
def lathe(c, prof, n=24, a0=0.0, a1=TAU, k=None, sq=(1, 1), cols=None):
    """prof: (yarıçap, yükseklik) aşağıdan yukarı; dış yüz."""
    c = V(*c); P_ = [V(x, y) for x, y in prof]; N = []
    for i in range(len(P_)):
        t = P_[min(i + 1, len(P_) - 1)] - P_[max(i - 1, 0)]; N.append(nrm(V(t[1], -t[0])))
    at = lambda i, a: c + V(math.cos(a) * P_[i][0] * sq[0], P_[i][1], math.sin(a) * P_[i][0] * sq[1]); nn = lambda i, a: nrm(V(math.cos(a) * N[i][0] / sq[0], N[i][1], math.sin(a) * N[i][0] / sq[1])); old = P.col
    for j in range(n):
        a, b = a0 + (a1 - a0) * j / n, a0 + (a1 - a0) * (j + 1) / n
        if cols: P.col = cols[j % len(cols)]
        for i in range(len(P_) - 1): quad(at(i, b), at(i, a), at(i + 1, a), at(i + 1, b), [nn(i, b), nn(i, a), nn(i + 1, a), nn(i + 1, b)], k=[k[i], k[i], k[i + 1], k[i + 1]] if k else None)
    P.col = old
def torus(c, r, q, n=40, m=6, ax="z"):
    f = {"z": lambda a, d, h: V(math.cos(a) * d, math.sin(a) * d, h), "y": lambda a, d, h: V(math.cos(a) * d, h, -math.sin(a) * d)}[ax]; c = V(*c)
    for i in range(n):
        a, b = i * TAU / n, (i + 1) * TAU / n
        for j in range(m):
            e, g = j * TAU / m, (j + 1) * TAU / m; pt = lambda x, y: c + f(x, r + q * math.cos(y), q * math.sin(y)); nn = lambda x, y: f(x, math.cos(y), math.sin(y)); quad(pt(a, e), pt(b, e), pt(b, g), pt(a, g), [nn(a, e), nn(b, e), nn(b, g), nn(a, g)])
def bulb(p, ph, c="ffd58a", r=.055):
    """Ampul: uv.x sıradaki yeri (ışık koşar), uv.y 0."""
    o, om = P.col, P.mat; P.col, P.mat = lin(c), "ampul"; p = V(*p); q = [V(r, 0, 0), V(0, 0, r), V(-r, 0, 0), V(0, 0, -r)]
    for i in range(4):
        for s in (1, -1): t = [q[i], q[(i + 1) % 4], V(0, s * r, 0)]; t = t if s < 0 else t[::-1]; tri([p + x for x in t], [nrm(x) for x in t], [(ph, 0)] * 3)
    P.col, P.mat = o, om
def bulbs(a, b, gap=.34, c="ffd58a", r=.05, ph=0.0):
    a, b = V(*a), V(*b); n = max(1, int(np.linalg.norm(b - a) / gap))
    for i in range(n + 1): bulb(a + (b - a) * i / n, ph + i / 4, c, r)
def wire(a, b, sag, gap=.9, cols=("ffd58a",), r=.07):
    """Direkten direğe sarkan ampul dizisi."""
    a, b = V(*a), V(*b); n = max(6, int(np.linalg.norm(b - a) / gap)); f = lambda k: a + (b - a) * k - UP * sag * 4 * k * (1 - k); use(col="20242a")
    for i in range(n): rod(f(i / n), f((i + 1) / n), .012, 3)
    for i in range(1, n): bulb(f(i / n) - UP * .07, i / 3, cols[i % len(cols)], r)
def sign(a, b, h, name):
    """Yazı levhası: resmi oyunda verilir."""
    P.mat = name; P.col = V(1, 1, 1); a, b = V(*a), V(*b); quad(a, b, b + UP * h, a + UP * h)
RED, YEL, BLU, WHT, TEA, PNK, GRN, ORG, PUR, STL, DRK, WOD = "c8202a", "f2b21b", "1f5fb4", "ece8de", "17908c", "e0559a", "3f9b4c", "ee7420", "6a3fa0", "9aa2a8", "24282d", "8a623c"

# === Dönme dolap === ekseni z, göbek 12,6 m, yarıçap 10,4
H, RW, N = 12.6, 10.4, 16
use("dolap_ayak", WHT)
for z in (-1.75, 1.75):
    for s in (-1, 1):
        rod((s * 6.2, 0, z * 1.9), (s * .25, H, z), .2, 10, .15)
        for k in (.28, .55, .78): a = V(s * 6.2, 0, z * 1.9) * (1 - k) + V(s * .25, H, z) * k; b = a * V(-1, 1, 1); s > 0 and rod(a, b, .07, 6)
        for k, g in ((.0, .28), (.28, .55), (.55, .78)): A = lambda q, w: V(w * 6.2, 0, z * 1.9) * (1 - q) + V(w * .25, H, z) * q; rod(A(k, s), A(g, -s), .045, 5)
    use(col=RED); rod((0, H, z * .72), (0, H, z * 1.18), .55, 20, cap=True); use(col=WHT)
for s in (-1, 1): use(col=DRK); box((s * 6.2, .12, 0), (1.5, .24, 8.2)); use(col=WHT); rod((s * 6.2, .3, -3.3), (s * 6.2, .3, 3.3), .07, 6)
for z in (-1.75, 1.75):
    for s in (-1, 1): bulbs(V(s * 6.2, 0, z * 1.9) * .97 + V(s * .25, H, z) * .03 + V(0, 0, math.copysign(.22, z)), V(s * .25, H, z) + V(0, 0, math.copysign(.2, z)), .5, "fff0c8", .05)
# biniş yeri: basamaklı sahanlık ve korkuluk
use(col=STL); box((0, .3, 3.9), (5.6, .6, 2.4)); box((0, .15, 5.4), (2.6, .3, .6)); use(col=RED)
for x in (-2.7, 2.7): rod((x, .6, 2.8), (x, 1.6, 2.8), .035); rod((x, .6, 5.0), (x, 1.6, 5.0), .035); rod((x, 1.6, 2.8), (x, 1.6, 5.0), .035); rod((x, 1.1, 2.8), (x, 1.1, 5.0), .025)
for a, b in ((-2.7, -1.2), (1.2, 2.7)): rod((a, 1.6, 5.0), (b, 1.6, 5.0), .035); rod((a, 1.1, 5.0), (b, 1.1, 5.0), .025)
use("dolap_cark", WHT)
for z in (-1.05, 1.05):
    for r, q in ((RW, .075), (RW * .78, .055), (RW * .4, .045)): torus((0, 0, z), r, q, 48 if r > 5 else 32, 6)
    for i in range(N): a = i * TAU / N; d = V(math.cos(a), math.sin(a), 0); use(col=RED if i % 2 else WHT); rod(d * .5 + V(0, 0, z), d * RW + V(0, 0, z), .05, 5)
    use(col=BLU)
    for i in range(N): a, b = i * TAU / N, (i + .5) * TAU / N; c = (i + 1) * TAU / N; D = lambda e, r: V(math.cos(e) * r, math.sin(e) * r, z); rod(D(a, RW * .78), D(b, RW), .03, 4); rod(D(b, RW), D(c, RW * .78), .03, 4)
    use(col=YEL); rod((0, 0, z * .9), (0, 0, z * 1.25), .95, 24, .8, cap=True)
    zz = z * 1.1
    for i in range(96): a = i * TAU / 96; bulb((math.cos(a) * RW, math.sin(a) * RW, zz), i / 4, ("ffd58a", "ff5a48")[i // 6 % 2], .07)
    for i in range(N):
        a = i * TAU / N; d = V(math.cos(a), math.sin(a), 0)
        for k in range(1, 15): bulb(d * (1.0 + k * .62) + V(0, 0, zz), k / 4, ("fff0c8", "6ec6ff")[i % 2], .055)
use(col=STL)
for i in range(N): a = i * TAU / N; d = V(math.cos(a), math.sin(a), 0) * RW; rod(d + V(0, 0, -1.1), d + V(0, 0, 1.1), .06, 6)
# kabin: askısı (0,0,0), oturma yeri aşağıda; gövdesi beyaz, oyunda renk verilir
use("kabin", WHT); lathe((0, -2.02, 0), [(.0, 0), (.55, .0), (.86, .12), (.95, .42), (.96, .74)], 20, k=[.5, .55, .7, .95, 1]); lathe((0, -2.02, 0), [(.9, .74), (.88, .42), (.8, .14), (.0, .1)], 20, k=[.8, .5, .35, .3]); use(col=WHT); torus((0, -1.26, 0), .93, .045, 24, 6, "y")
use(col="6b4a2e"); lathe((0, -2.02, 0), [(.45, .44), (.82, .44)][::-1], 20, k=[.8, .7]); lathe((0, -2.02, 0), [(.45, .1), (.45, .44)][::-1], 20, k=[.6, .4])
use(col=STL); [rod((math.cos(a) * .9, -1.28, math.sin(a) * .9), (math.cos(a) * .78, -.3, math.sin(a) * .78), .022, 5) for a in (.78, 2.36, 3.93, 5.5)]; rod((0, -.05, -1.0), (0, -.05, 1.0), .05, 6); [rod((0, -.05, s * .5), (0, -.3, s * .5), .04, 5) for s in (-1, 1)]
use(col=WHT); lathe((0, -.36, 0), [(1.02, .0), (.98, .06), (.55, .24), (.08, .36), (0, .37)], 20, k=[.8, 1, 1, 1, 1]); lathe((0, -.36, 0), [(0, .2), (1.02, 0)], 20, k=[.35, .5])

# === Çarpışan arabalar === pist 20 x 13
W, D, T = 10.0, 6.5, 4.3
use("pist", DRK); box((0, .16, 0), (2 * W + 1.6, .32, 2 * D + 1.6)); P.mat = "sac"; P.col = lin("8b9298"); quad((-W, .33, D), (W, .33, D), (W, .33, -D), (-W, .33, -D), uv=[(0, 2 * D / 2), (2 * W / 2, 2 * D / 2), (2 * W / 2, 0), (0, 0)])
for s in (-1, 1):
    use(col=YEL); box((0, .5, s * (D + .12)), (2 * W + .5, .34, .24)); box((s * (W + .12), .5, 0), (.24, .34, 2 * D)); use(col=DRK); box((0, .5, s * (D - .03)), (2 * W, .2, .08)); box((s * (W - .03), .5, 0), (.08, .2, 2 * D))
for x in (-W - .4, -W / 3, W / 3, W + .4):
    for z in (-D - .4, D + .4): use(col=RED); rod((x, .3, z), (x, T, z), .09, 10); use(col=YEL); lathe((x, T - .5, z), [(.09, 0), (.22, .3), (.26, .5)], 12); use(col=WHT); lathe((x, .32, z), [(.17, 0), (.17, .16), (.1, .24)], 12)
# tavan: tel ızgara, altında lamba sıraları; kenarında renkli alınlık
use(col="2d3238"); box((0, T + .1, 0), (2 * W + 1.4, .08, 2 * D + 1.4)); use(col=STL)
for i in range(21): rod((-W + i, T - .02, -D), (-W + i, T - .02, D), .014, 3)
for i in range(14): rod((-W, T - .03, -D + i), (W, T - .03, -D + i), .014, 3)
for z in (-4, 0, 4): bulbs((-W + .5, T - .12, z), (W - .5, T - .12, z), .8, "fff0c8", .07)
X0, Z0 = W + .9, D + .9
for s in (-1, 1):
    for i in range(22):   # dalgalı alınlık, iki renk
        a, b = -X0 + i * 2 * X0 / 22, -X0 + (i + 1) * 2 * X0 / 22; P.col = lin((RED, WHT)[i % 2]); P.mat = "boya"; q = [V(a, T - .25, s * Z0), V(b, T - .25, s * Z0), V(b, T + 1.0, s * Z0), V(a, T + 1.0, s * Z0)]; m_ = V((a + b) / 2, T - .5, s * Z0); e = [1, -1][s < 0]
        for o in (1, -1): r = q if o * e > 0 else [q[1], q[0], q[3], q[2]]; quad(*r, k=[.85, .85, 1, 1]); tri([m_, r[1], r[0]], [V(0, 0, o)] * 3)
    for i in range(14):
        a, b = -Z0 + i * 2 * Z0 / 14, -Z0 + (i + 1) * 2 * Z0 / 14; P.col = lin((RED, WHT)[i % 2]); q = [V(s * X0, T - .25, a), V(s * X0, T - .25, b), V(s * X0, T + 1.0, b), V(s * X0, T + 1.0, a)]; m_ = V(s * X0, T - .5, (a + b) / 2)
        for o in (1, -1): r = q if o * s < 0 else [q[1], q[0], q[3], q[2]]; quad(*r, k=[.85, .85, 1, 1]); tri([m_, r[1], r[0]], [V(-o, 0, 0)] * 3)
    bulbs((-X0, T + 1.06, s * Z0), (X0, T + 1.06, s * Z0), .36, "ffd58a", .065); bulbs((s * X0, T + 1.06, -Z0), (s * X0, T + 1.06, Z0), .36, "ffd58a", .065); bulbs((-X0, T - .2, s * (Z0 + .05)), (X0, T - .2, s * (Z0 + .05)), .36, "6ec6ff", .055)
use(col=BLU); box((0, T + 1.75, Z0), (9.4, 1.5, .2)); sign((-4.5, T + 1.1, Z0 + .11), (4.5, T + 1.1, Z0 + .11), 1.3, "yazi_araba"); bulbs((-4.75, T + 2.55, Z0 + .1), (4.75, T + 2.55, Z0 + .1), .3, "ff5a48")
use(col=STL); box((0, .12, D + 1.5), (4.0, .24, 1.0))
# araba: boyu 1,9 m, burnu +x; gövdesi beyaz, lastiği kara
use("araba", DRK)
def oval(y, r, q):
    for i in range(36):
        a, b = i * TAU / 36, (i + 1) * TAU / 36; f = lambda e: V((abs(math.cos(e)) ** .75) * math.copysign(.95, math.cos(e)), y, (abs(math.sin(e)) ** .75) * math.copysign(.62, math.sin(e)))
        for j in range(6): g, h = j * TAU / 6, (j + 1) * TAU / 6; nn = lambda e, u: nrm(V(math.cos(e), 0, math.sin(e)) * math.cos(u) + UP * math.sin(u)); quad(f(b) + nn(b, g) * q, f(a) + nn(a, g) * q, f(a) + nn(a, h) * q, f(b) + nn(b, h) * q, [nn(b, g), nn(a, g), nn(a, h), nn(b, h)])
oval(.2, 1, .12); use(col=WHT)
SX = lambda e: V((abs(math.cos(e)) ** .75) * math.copysign(1, math.cos(e)), 0, (abs(math.sin(e)) ** .75) * math.copysign(1, math.sin(e)))
def shell(prof, n=36, k=None):
    """prof: (boy, en, yükseklik, kaydırma) halkaları."""
    g = [[SX(i * TAU / n) * V(a, 0, b) + V(d, y, 0) for i in range(n + 1)] for a, b, y, d in prof]
    for j in range(len(g) - 1):
        for i in range(n): q = [g[j][i + 1], g[j][i], g[j + 1][i], g[j + 1][i + 1]]; c = nrm(np.cross(q[1] - q[0], q[3] - q[0])); quad(*q, k=[k[j], k[j], k[j + 1], k[j + 1]] if k else None, n=[nrm(c * .5 + nrm(q[t] * V(1, 0, 1) - V(prof[j][3], 0, 0)) * (1 if prof[j + 1][0] <= prof[j][0] and prof[j + 1][2] > prof[j][2] else -.0) * .5) for t in range(4)])
shell([(.9, .57, .28, 0), (.88, .56, .44, 0), (.8, .5, .56, 0), (.62, .42, .6, -.06)], k=[.7, .9, 1, 1]); use(col="2b2e33"); shell([(.62, .42, .6, -.06), (.58, .38, .3, -.06), (.0, .0, .28, -.06)], k=[.9, .5, .4])
use(col=WHT); lathe((.42, .5, 0), [(.42, 0), (.4, .14), (.28, .25), (.0, .29)], 18, sq=(1, .95)); use(col=YEL); box((.55, .785, 0), (.5, .02, .1)); use(col="1c1e22"); box((-.34, .44, 0), (.46, .12, .66)); box((-.62, .74, 0), (.12, .56, .66), 0, 0)
use(col=WHT); box((-.7, .74, 0), (.06, .6, .72)); use(col=STL); rod((.2, .62, 0), (.02, .8, 0), .022, 6); use(col="1c1e22"); n_ = nrm(V(-.55, .65, 0)); u_ = V(0, 0, 1); v_ = np.cross(n_, u_)
for i in range(18): a, b = i * TAU / 18, (i + 1) * TAU / 18; f = lambda e: V(.0, .82, 0) + (u_ * math.cos(e) + v_ * math.sin(e)) * .17; rod(f(a), f(b), .018, 5)
rod(V(0, .82, 0) - u_ * .17, V(0, .82, 0) + u_ * .17, .014, 4); use(col=STL); rod((-.78, .5, 0), (-.86, T - .1 - .33, 0), .022, 6, .012); use(col=DRK); box((-.86, T - .42, 0), (.16, .04, .03)); P.col = lin("fff2cc"); [lathe((.84, .44, s * .3), [(.0, -.07), (.07, -.02), (.07, .03), (.0, .07)], 10) for s in (-1, 1)]

# === Gondol (sallanan gemi) === ekseni z, mil 8,2 m
GH = 8.2
use("gemi_ayak", TEA)
for z in (-2.3, 2.3):
    for s in (-1, 1): rod((s * 4.4, 0, z * 1.25), (s * .2, GH, z), .19, 10, .14)
    rod((-2.5, GH * .44, z * 1.14), (2.5, GH * .44, z * 1.14), .08, 6); use(col=YEL); rod((0, GH, z * .86), (0, GH, z * 1.16), .42, 18, cap=True); use(col=TEA)
    for s in (-1, 1): bulbs((s * 4.3, .3, z * 1.25 + math.copysign(.2, z)), (s * .25, GH, z + math.copysign(.18, z)), .45, "ffd58a", .05)
use(col=DRK); [box((s * 4.4, .1, 0), (1.2, .2, 7.0)) for s in (-1, 1)]; use(col=STL); box((0, .3, 3.9), (4.6, .6, 1.6)); box((0, .15, 5.0), (2.4, .3, .6)); use(col=YEL)
for x in (-2.2, 2.2): rod((x, .6, 3.2), (x, 1.6, 3.2), .03); rod((x, .6, 4.6), (x, 1.6, 4.6), .03); rod((x, 1.6, 3.2), (x, 1.6, 4.6), .03)
use("gemi", RED); L = 5.4; RO = GH - 1.15   # karina, milin çevresinde bir yay; alt noktası yerden 1,15 m
def hull(t): return -math.pi / 2 + t * L / RO * 1.02
def sec(t):
    e = hull(t); w = 1.32 * (1 - abs(t) ** 3.2 * .82); rise = .55 * abs(t) ** 2.4; c = lambda r: V(math.cos(e) * r, math.sin(e) * r, 0); return [(c(RO), .12), (c(RO - .18), w * .72), (c(RO - .5), w * .95), (c(RO - 1.15 - rise), w * 1.04)]
ts = np.linspace(-1, 1, 29)
for i in range(28):
    A, B = sec(ts[i]), sec(ts[i + 1])
    for s in (-1, 1):
        for j in range(3):
            P.col = lin((WOD, RED, YEL)[j] if j != 1 else RED); z = V(0, 0, s); q = [A[j][0] + z * A[j][1], B[j][0] + z * B[j][1], B[j + 1][0] + z * B[j + 1][1], A[j + 1][0] + z * A[j + 1][1]]; q = q if s > 0 else [q[1], q[0], q[3], q[2]]; quad(*q); P.col = lin("5d4028"); i_ = [x - z * .05 for x in q]; j and quad(i_[1], i_[0], i_[3], i_[2], k=[.5, .5, .9, .9])
        use(col=WOD); rod(A[3][0] + V(0, 0, s * A[3][1]), B[3][0] + V(0, 0, s * B[3][1]), .06, 6); bulb((A[3][0] + A[2][0]) / 2 + V(0, 0, s * (A[3][1] + .07)), i / 4, "ffd58a", .06)
    use(col="5d4028"); a, b = A[1][0] * .985, B[1][0] * .985; quad(a + V(0, 0, 1) * A[1][1], b + V(0, 0, 1) * B[1][1], b - V(0, 0, 1) * B[1][1], a - V(0, 0, 1) * A[1][1], k=[.45] * 4)
for t in (-.72, -.54, -.36, -.18, .18, .36, .54, .72):   # oturma sıraları ve tutamaklar, yüzleri ortaya dönük
    e = hull(t); d = V(math.cos(e), math.sin(e), 0); f = V(-math.sin(e), math.cos(e), 0) * (-1 if t > 0 else 1); w = 1.0 * (1 - abs(t) ** 3.2 * .8); c = d * (RO - .62); use(col=BLU); z = V(0, 0, 1)
    for p0, p1, g in ((c - f * .22, c + f * .22, -d), (c - f * .24, c - f * .34 - d * .55, f)): q = [p0 - z * w, p0 + z * w, p1 + z * w, p1 - z * w]; quad(*q, n=[g] * 4); quad(*q[::-1], n=[-g] * 4)
    use(col=STL); h = c + f * .42 - d * .42; rod(h - z * w, h + z * w, .028, 6)
for s in (-1, 1):   # pruva başlığı
    e = hull(s); c = V(math.cos(e) * (RO - 1.55), math.sin(e) * (RO - 1.55), 0); use(col=YEL); lathe(c, [(0, -.42), (.2, -.3), (.34, 0), (.24, .3), (0, .46)], 14); use(col=WOD); rod(c - UP * .3, V(math.cos(e) * (RO - .6), math.sin(e) * (RO - .6), 0), .12, 8)
use(col=WHT)
for z in (-1.1, 1.1):
    for t in (-.55, .55): e = hull(t); rod((0, 0, z), (math.cos(e) * (RO - 1.2), math.sin(e) * (RO - 1.2), z), .09, 8)
    rod((0, 0, z), (0, -RO + 1.15, z * 1.15), .07, 6)
rod((0, 0, -2.0), (0, 0, 2.0), .14, 12)

# === Fincanlar === tabla 5,2 m
use("fincan_ayak", DRK); lathe((0, 0, 0), [(5.6, 0), (5.6, .2), (5.3, .26)], 40); use(col=YEL); torus((0, .3, 0), 5.5, .05, 48, 5, "y"); [bulb((math.cos(i * TAU / 72) * 5.62, .16, math.sin(i * TAU / 72) * 5.62), i / 4, "ff5a48", .06) for i in range(72)]
use("fincan_tabla", WHT); C2 = [lin(PNK), lin(WHT)]; lathe((0, .3, 0), [(5.25, 0), (5.2, .06), (.0, .06)], 40, cols=C2); use(col=PNK); lathe((0, .36, 0), [(.9, 0), (.8, .3), (.3, .6), (.26, 2.3), (.5, 2.6), (.3, 2.9), (0, 3.0)], 20)
for i in range(8): a = i * TAU / 8; d = V(math.cos(a), 0, math.sin(a)); use(col=(YEL, TEA)[i % 2]); rod(V(0, 3.0, 0), d * 1.3 + UP * 2.5, .03, 5); bulbs(V(0, 3.1, 0), d * 1.3 + UP * 2.6, .25, "ffd58a", .045)
use("fincan", WHT); lathe((0, .0, 0), [(.3, 0), (1.25, .05), (1.32, .12), (1.2, .1), (.5, .08)], 28); lathe((0, .08, 0), [(.5, 0), (.85, .12), (1.02, .45), (1.08, .86)], 28, k=[.6, .8, 1, 1]); lathe((0, .08, 0), [(1.03, .86), (.97, .45), (.8, .16), (0, .14)], 28, k=[.8, .5, .4, .35]); torus((0, .94, 0), 1.055, .035, 32, 6, "y")
use(col=YEL); lathe((0, .08, 0), [(1.06, .5), (1.085, .56), (1.075, .66)], 28); use(col="7a5434"); lathe((0, .08, 0), [(.96, .42), (.62, .42)], 28, k=[.7, .9]); lathe((0, .08, 0), [(.62, .42), (.62, .14)], 28, k=[.6, .4])
use(col=WHT)
for i in range(12): a, b = -1.15 + i * 2.3 / 12, -1.15 + (i + 1) * 2.3 / 12; f = lambda e: V(1.02 + math.cos(e) * .36, .55 + math.sin(e) * .3, 0); rod(f(a), f(b), .06, 8)
use(col=STL); rod((0, .2, 0), (0, .78, 0), .06, 8); lathe((0, .78, 0), [(.3, 0), (.34, .03), (.3, .06), (0, .07)], 20)

# === Atış kulübesi === tezgâhı +z yönünde, 6 x 3,2
use("atis", BLU); box((0, 1.5, -1.6), (6.2, 3.0, .1)); box((-3.05, 1.5, 0), (.1, 3.0, 3.2)); box((3.05, 1.5, 0), (.1, 3.0, 3.2)); use(col=WOD); box((0, .06, 0), (6.2, .12, 3.3)); use(col=RED); box((0, .55, 1.55), (6.2, .98, .12)); use(col=WOD); box((0, 1.07, 1.55), (6.3, .07, .5)); use(col=DRK); box((0, 1.6, -1.5), (5.9, 2.2, .04))
for i in range(12): use(col=(WHT, YEL)[i % 2]); box((-2.84 + i * .516, .55, 1.62), (.516, .9, .03))
for y in (.95, 1.5, 2.05): use(col=WOD); box((0, y, -1.28), (5.7, .05, .36)); use(col=YEL); box((0, y - .03, -1.09), (5.7, .1, .03))
for i in range(13):   # çizgili tente
    a, b = -3.25 + i * .5, -3.25 + (i + 1) * .5; P.col = lin((RED, WHT)[i % 2]); P.mat = "boya"; q = [V(a, 2.75, 2.5), V(b, 2.75, 2.5), V(b, 3.35, -1.7), V(a, 3.35, -1.7)]; quad(*q); quad(*[v - UP * .03 for v in q[::-1]], k=[.5] * 4); e = [V(a, 2.45, 2.52), V(b, 2.45, 2.52), V(b, 2.76, 2.52), V(a, 2.76, 2.52)]; quad(*e); quad(*[v - V(0, 0, .02) for v in (e[1], e[0], e[3], e[2])]); tri([V((a + b) / 2, 2.3, 2.52), e[1], e[0]], [V(0, 0, 1)] * 3)
use(col=WHT); [rod((x, 1.1, 1.6), (x, 2.8, 2.3), .035, 6) for x in (-3.05, 3.05)]; use(col=YEL); box((0, 3.75, 1.7), (5.2, .95, .14)); sign((-2.5, 3.33, 1.78), (2.5, 3.33, 1.78), .84, "yazi_atis"); bulbs((-2.6, 4.28, 1.75), (2.6, 4.28, 1.75), .26); bulbs((-3.2, 2.84, 2.5), (3.2, 2.84, 2.5), .32, "6ec6ff", .045); bulbs((-2.9, 2.62, -1.4), (2.9, 2.62, -1.4), .45, "fff0c8", .05)
def bear(c, s, col):
    c = V(*c); use(col=col); S_ = lambda p, r, q=(1, 1): lathe(c + V(*p) * s, [(0, -r * s), (r * .7 * s, -r * .7 * s), (r * s, 0), (r * .7 * s, r * .7 * s), (0, r * s)], 12, sq=q)
    S_((0, .32, 0), .3); S_((0, .78, .02), .22); [S_((k * .17, .96, 0), .08) for k in (-1, 1)]; [S_((k * .3, .42, .1), .1) for k in (-1, 1)]; [S_((k * .17, .1, .2), .13) for k in (-1, 1)]; use(col="f3e3c8"); S_((0, .73, .19), .09); use(col="1a1512"); S_((0, .76, .27), .03); [S_((k * .08, .84, .2), .025) for k in (-1, 1)]
for i, c in enumerate(("b5763a", PNK, "e8dcc4", BLU, "b5763a")): bear((-2.3 + i * 1.15, 2.1, 1.15 - 1.9), .42, c)
use("ayi"); bear((0, 0, 0), .5, "c98a4a")
use("teneke", WHT); lathe((0, 0, 0), [(.055, 0), (.06, .01), (.06, .165), (.055, .175), (0, .175)], 12); use(col=STL); torus((0, .012, 0), .06, .004, 12, 4, "y"); torus((0, .165, 0), .06, .004, 12, 4, "y")
use("balon", WHT); lathe((0, 0, 0), [(.012, -.15), (.05, -.12), (.105, -.04), (.115, .03), (.085, .1), (.035, .13), (0, .135)], 14)
use("tufek", "4a2f1c"); box((0, -.02, .28), (.045, .11, .34), 0, -.12); box((0, .0, -.08), (.042, .06, .42)); use(col="1d2024"); rod((0, .045, .05), (0, .045, -.75), .013, 10, cap=True); box((0, .045, .05), (.034, .05, .3)); box((0, .072, -.72), (.006, .022, .02)); box((0, .078, .1), (.026, .014, .014)); rod((0, -.02, .1), (0, -.07, .13), .008, 5)

# === Pamuk şekerci ===
use("seker", PNK); box((0, .55, 0), (2.4, 1.0, 1.5)); use(col=WHT); box((0, 1.07, 0), (2.6, .06, 1.7)); use(col=STL); lathe((-.55, 1.1, .1), [(.4, 0), (.46, .1), (.46, .26), (.43, .26), (.4, .1), (.1, .06), (.1, .2), (0, .2)], 24); [(use(col=(PNK, WHT)[i % 2]), box((-1.08 + i * .24, .55, .77), (.24, .98, .03))) for i in range(10)]
use(col=DRK); [(rod((x, .28, .8 * z), (x, .28, .92 * z), .28, 18, cap=True)) for x in (-.8, .8) for z in (-1, 1)]; use(col=WHT); [rod((x, 1.1, z), (x, 2.5, z), .03, 6) for x in (-1.15, 1.15) for z in (-.7, .7)]
lathe((0, 2.5, 0), [(1.75, 0), (1.0, .35), (.1, .75), (0, .78)], 16, cols=[lin(PNK), lin(WHT)]); lathe((0, 2.46, 0), [(0, .5), (1.75, 0)], 16, k=[.4, .6]); [bulb((math.cos(i * TAU / 24) * 1.76, 2.48, math.sin(i * TAU / 24) * 1.76), i / 4, "ffd58a", .05) for i in range(24)]
use(col=PNK); box((0, 2.1, .78), (1.9, .5, .06)); sign((-.92, 1.88, .815), (.92, 1.88, .815), .44, "yazi_seker")
def floss(c, r, col):
    use(col="f3ead6"); rod(V(*c) - UP * .34, c, .008, 5); P.col = lin(col); c = V(*c) + UP * r * .7; n, m = 14, 9; g = lambda i, j: (lambda a, e, k: c + V(math.cos(a) * math.cos(e), math.sin(e) * 1.15, math.sin(a) * math.cos(e)) * r * k)(i * TAU / n, -math.pi / 2 + j * math.pi / m, 1 + .12 * math.sin(i * 5.3 + j * 3.1) * (0 < j < m) + .07 * math.cos(i * 2.1 - j * 7.7) * (0 < j < m))
    for j in range(m):
        for i in range(n): q = [g(i + 1, j), g(i, j), g(i, j + 1), g(i + 1, j + 1)]; quad(*q, n=[nrm(x - c) for x in q], k=[.72 + .28 * j / m] * 2 + [.72 + .28 * (j + 1) / m] * 2)
[floss((.25 + (i % 4) * .26, 1.5 + (i // 4) * .02, -.25 + (i // 4) * .45), .15, ("f3a6c8", "f7c9dc", "a8d8f0")[i % 3]) for i in range(8)]
use("pamuk"); floss((0, .2, 0), .15, "f3a6c8")

# === Giriş takı, ışık direkleri, çit, gişe ===
use("tak", RED)
for s in (-1, 1):
    use(col=RED); box((s * 5.2, 2.6, 0), (.9, 5.2, .9)); use(col=YEL); box((s * 5.2, .25, 0), (1.15, .5, 1.15)); box((s * 5.2, 5.3, 0), (1.15, .24, 1.15)); use(col=WHT); [box((s * 5.2, 1.0 + k * .9, 0), (.94, .3, .94)) for k in range(5)]; use(col=YEL); lathe((s * 5.2, 5.4, 0), [(.5, 0), (.42, .5), (.1, 1.1), (0, 1.5)], 12)
    for dx in (-.49, .49): bulbs((s * 5.2 + dx, .6, .49), (s * 5.2 + dx, 5.1, .49), .3)
for i in range(20):
    a, b = math.pi * i / 20, math.pi * (i + 1) / 20; f = lambda e, r, z: V(-math.cos(e) * 5.0 * r, 5.1 + math.sin(e) * 2.5 * r + (0 if r > .9 else 0), z); use(col=(BLU, TEA)[i % 2])
    quad(f(a, 1, .3), f(b, 1, .3), f(b, 1.17, .3), f(a, 1.17, .3)) if 0 else None
    for z, o in ((.28, 1), (-.28, -1)): q = [V(f(a, 1, z)[0], 5.0, z), V(f(b, 1, z)[0], 5.0, z), f(b, 1, z), f(a, 1, z)]; q = q if o > 0 else [q[1], q[0], q[3], q[2]]; quad(*q)
    use(col=YEL); q = [f(a, 1, .32), f(b, 1, .32), f(b, 1, -.32), f(a, 1, -.32)]; quad(*q); bulb(f(a, 1.03, .3), i / 2, "ff5a48", .08); bulb(f((a + b) / 2, 1.03, .3), i / 2 + .5, "ffd58a", .08)
use(col=YEL); box((0, 4.95, 0), (9.6, .14, .66)); sign((-4.1, 5.12, .3), (4.1, 5.12, .3), 1.64, "yazi_tak"); sign((4.1, 5.12, -.3), (-4.1, 5.12, -.3), 1.64, "yazi_tak"); bulbs((-4.7, 4.93, .36), (4.7, 4.93, .36), .3)
use("direk", DRK); lathe((0, 0, 0), [(.3, 0), (.3, .12), (.1, .2)], 12); use(col=WHT); rod((0, 0, 0), (0, 5.6, 0), .065, 8, .045); use(col=RED); lathe((0, 5.55, 0), [(.0, 0), (.14, .1), (.0, .24)], 10)
use("isik"); PO = [(-7, 26), (7, 26), (-8, 12), (8, 12), (-8, -3), (8, -3), (-9, -16), (9, -16)]; CO = ("ffd58a", "ff5a48", "6ec6ff", "8be08a")
for i in range(0, 8, 2):
    A, B = PO[i], PO[i + 1]; wire((A[0], 5.6, A[1]), (B[0], 5.6, B[1]), .7, cols=CO)
    if i < 6: [wire((p[0], 5.6, p[1]), (q[0], 5.6, q[1]), .6, cols=CO) for p, q in ((A, PO[i + 2]), (B, PO[i + 3]))]; wire((A[0], 5.6, A[1]), (PO[i + 3][0], 5.6, PO[i + 3][1]), .8, cols=CO)
use("cit", YEL)   # 2 m'lik seyyar bariyer
for y in (.25, 1.05): rod((-.98, y, 0), (.98, y, 0), .024, 6)
for x in (-.98, .98): rod((x, .08, 0), (x, 1.05, 0), .024, 6); box((x, .03, 0), (.06, .05, .5))
[rod((-.84 + i * .21, .25, 0), (-.84 + i * .21, 1.05, 0), .011, 4) for i in range(9)]
use("gise", WHT); box((0, 1.25, 0), (1.5, 2.5, 1.5)); use(col=DRK); box((0, 1.6, .74), (1.1, .9, .06)); use(col=RED); box((0, 1.08, .85), (1.3, .06, .35)); [(use(col=(RED, WHT)[i % 2]), box((-.63 + i * .21, .5, .765), (.21, 1.0, .03))) for i in range(7)]; use(); P.mat = "boya"; lathe((0, 2.5, 0), [(1.25, 0), (.7, .4), (.0, .8)], 12, cols=[lin(RED), lin(WHT)]); [bulb((math.cos(i * TAU / 16) * 1.24, 2.5, math.sin(i * TAU / 16) * 1.24), i / 4) for i in range(16)]; sign((-.55, 2.12, .785), (.55, 2.12, .785), .3, "yazi_gise")
# Römork: jeneratör ve malzeme kamyonu
use("romork", TEA); box((0, 1.75, 0), (6.4, 2.3, 2.4)); use(col=WHT); box((0, 1.75, 0), (6.45, .5, 2.44)); use(col=DRK); box((0, .52, 0), (6.2, .18, 2.0)); [rod((x, .42, z), (x, .42, z * 1.25), .42, 18, cap=True) for x in (-1.9, -.9) for z in (-.95, .95)]; rod((3.1, .5, 0), (4.3, .5, 0), .07, 6); [rod((2.5, 0, z), (2.5, .5, z), .05, 6) for z in (-.8, .8)]

# --- Yaz ---
names = sorted({k[1] for k in M}); parts = {}
for (p, m), b in M.items(): parts.setdefault(p, []).append((m, b))
bins = b""; views, acc = [], []
def put(a, comp, typ, tgt, mm=False, norm=False):
    global bins; raw = a.tobytes(); raw += b"\0" * (-len(raw) % 4); views.append({"buffer": 0, "byteOffset": len(bins), "byteLength": len(raw), "target": tgt}); bins += raw; d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": typ}
    if mm: d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
    if norm: d["normalized"] = True
    acc.append(d); return len(acc) - 1
ms, nodes = [], []
for p, l in parts.items():
    pr = []; n = 0
    for m, b in l:
        pos, nor, col, uv = [np.array(x, "f4") for x in b]; key = np.concatenate([pos.round(4), nor.round(2), col.round(3), uv.round(3)], 1); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); idx = inv.reshape(-1).astype("u4"); n += len(idx) // 3
        idx = idx.reshape(-1, 3); idx = idx[(idx[:, 0] != idx[:, 1]) & (idx[:, 1] != idx[:, 2]) & (idx[:, 0] != idx[:, 2])].reshape(-1)
        c4 = np.concatenate([col[first], np.ones((len(first), 1))], 1); pr.append({"attributes": {"POSITION": put(pos[first], 5126, "VEC3", 34962, True), "NORMAL": put(nor[first], 5126, "VEC3", 34962), "TEXCOORD_0": put(uv[first], 5126, "VEC2", 34962), "COLOR_0": put((np.clip(c4, 0, 1) * 65535).astype("<u2"), 5123, "VEC4", 34962, norm=True)}, "indices": put(idx, 5125, "SCALAR", 34963), "material": names.index(m)})
    ms.append({"name": p, "primitives": pr}); nodes.append({"name": p, "mesh": len(ms) - 1}); print("%-13s %6d üçgen" % (p, n))
j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": ms, "materials": [{"name": n} for n in names], "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(bins)}]}
t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); open(sys.argv[1], "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(bins)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(bins), 0x004E4942) + bins)
