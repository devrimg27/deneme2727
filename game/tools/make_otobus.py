"""Halk otobüsü (8,4 m alçak tabanlı belediye midibüsü): gövde, gerçek camlar, koltuklar, tutamaklar, açılan kapılar.
python -I tools/make_otobus.py models/otobus.glb ; x ileri, y yukarı, z sağ. Koltuk yerleri scripts/otobus.gd ile aynıdır."""
import json, struct, sys, math, numpy as np
L, W, RF, RR, BEL, CATI, KR = 4.2, 1.18, .40, .2, 1.12, 2.62, .26
ONT, ARKAT, TR, AR = 2.2, -2.0, .46, .56
TABAN = .40
lin = lambda h: [(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))]
class G:
    def __init__(s): s.v, s.n, s.c, s.i = [], [], [], []
    def quad(s, p, col, n=None, m=0., up=None):
        p = [np.array(q, float) for q in p]
        if n is None:
            k = np.cross(p[1] - p[0], p[2] - p[0])
            if np.linalg.norm(k) < 1e-9: k = np.cross(p[2] - p[0], p[3] - p[0])
            k /= np.linalg.norm(k) + 1e-12; n = [k] * 4
        b = len(s.v); s.v += p; s.n += list(n); s.c += [list(col) + [m]] * 4; s.i += [b, b + 1, b + 2, b, b + 2, b + 3]
    def box(s, lo, hi, col, m=0., rz=0., at=None):
        """rz: z ekseni etrafında eğim (derece), at: dönme merkezi"""
        x0, y0, z0 = lo; x1, y1, z1 = hi; P = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        if rz:
            a = math.radians(rz); c, d = math.cos(a), math.sin(a); o = at or ((x0 + x1) / 2, (y0 + y1) / 2)
            P = [(o[0] + (x - o[0]) * c - (y - o[1]) * d, o[1] + (x - o[0]) * d + (y - o[1]) * c, z) for x, y, z in P]
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): s.quad([P[k] for k in f], col, m=m)
    def boru(s, a, b, r, col, k=6, m=0.):
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [.3, .9, .2]); u /= np.linalg.norm(u); w = np.cross(d, u)
        q = [u * math.cos(t) + w * math.sin(t) for t in np.linspace(0, 2 * math.pi, k + 1)]
        for i in range(k): s.quad([a + q[i] * r, a + q[i + 1] * r, b + q[i + 1] * r, b + q[i] * r], col, [q[i], q[i + 1], q[i + 1], q[i]], m)
    def halka(s, o, eks, R, r, col, k=20, j=6):
        o, e = np.array(o, float), np.array(eks, float); e /= np.linalg.norm(e); u = np.cross(e, [0, 0, 1.]); u /= np.linalg.norm(u); w = np.cross(e, u)
        def nk(t, f): d = u * math.cos(t) + w * math.sin(t); n = d * math.cos(f) + e * math.sin(f); return o + d * R + n * r, n
        T = np.linspace(0, 2 * math.pi, k + 1); F = np.linspace(0, 2 * math.pi, j + 1)
        for a in range(k):
            for b in range(j):
                q = [nk(T[a], F[b]), nk(T[a + 1], F[b]), nk(T[a + 1], F[b + 1]), nk(T[a], F[b + 1])]; s.quad([x[0] for x in q], col, [x[1] for x in q])
    def disk(s, o, n, r, col, m=0., k=16):
        o, n = np.array(o, float), np.array(n, float); u = np.cross(n, [0, 1., 0]); u /= np.linalg.norm(u); w = np.cross(n, u); T = np.linspace(0, 2 * math.pi, k + 1)
        for a in range(0, k, 2): s.quad([o] + [o + (u * math.cos(t) + w * math.sin(t)) * r for t in T[a:a + 3]], col, [n] * 4, m)
SIYAH, GRI, ACIK, TAVAN = lin("15171a"), lin("5c6065"), lin("b4b6b4"), lin("d2d2cc")
paint, glass, trim, ic, uzak, golge, lampl, lampr, brake = (G() for _ in range(9))
# --- Kabuk: çevre noktaları x yükseklik sıraları ---
SOL = [(3.72, 2.78), (2.70, 1.46), (1.38, .14), (.06, -1.18), (-1.26, -2.5), (-2.58, -3.82)]
KAPI = [(3.72, 2.92), (.60, -.62)]
SAG = [(2.84, 1.66), (1.58, .68), (-.70, -1.62), (-1.70, -2.62), (-2.70, -3.82)]
ist = set(round(x, 3) for w in SOL + SAG + KAPI for x in w) | {L - RF, -L + RR}
for c in (ONT, ARKAT): ist |= {round(c + AR * math.cos(a), 3) for a in np.linspace(0, math.pi, 13)}
ist = sorted(ist); ist = [x for k, x in enumerate(ist) if k == 0 or x - ist[k - 1] > .012 or x in (L - RF, -L + RR)]
halk = []                                                              # (tür, x, z, nx, nz)
for x in ist: halk.append(("sag", x, W, 0, 1))
for a in np.linspace(0, 90, 7)[1:-1]: a = math.radians(a); halk.append(("onk", L - RF + RF * math.sin(a), W - RF + RF * math.cos(a), math.sin(a), math.cos(a)))
for z in np.linspace(W - RF, -(W - RF), 7): halk.append(("on", L + .05 * (1 - (z / W) ** 2), z, 1, .09 * z))
for a in np.linspace(90, 0, 7)[1:-1]: a = math.radians(a); halk.append(("onk", L - RF + RF * math.sin(a), -(W - RF + RF * math.cos(a)), math.sin(a), -math.cos(a)))
for x in ist[::-1]: halk.append(("sol", x, -W, 0, -1))
for a in np.linspace(0, 90, 5)[1:-1]: a = math.radians(a); halk.append(("arkk", -(L - RR + RR * math.sin(a)), -(W - RR + RR * math.cos(a)), -math.sin(a), -math.cos(a)))
for z in np.linspace(-(W - RR), W - RR, 5): halk.append(("arka", -L, z, -1, 0))
for a in np.linspace(90, 0, 5)[1:-1]: a = math.radians(a); halk.append(("arkk", -(L - RR + RR * math.sin(a)), W - RR + RR * math.cos(a), -math.sin(a), math.cos(a)))
Y = [.30, .36, .62, .95, BEL, 1.20, 2.34, 2.40, CATI]; NY = len(Y)
def etek(x):
    for c in (ONT, ARKAT):
        if abs(x - c) < AR: return max(.30, TR + math.sqrt(AR * AR - (x - c) ** 2))
    return .30
def nokta(h, k, ice=0.):
    t, x, z, nx, nz = h; n = np.array([nx, 0, nz], float); n /= np.linalg.norm(n); x -= n[0] * ice; z -= n[2] * ice
    if k < NY:
        y = Y[k]
        if y < BEL and t in ("sag", "sol"): b = etek(h[1]); y = b + (y - .30) * (BEL - b) / (BEL - .30)
        if t in ("on", "onk"): x -= .20 * max(0, (y - 1.0) / 1.7) ** 1.4 * max(0, n[0])
        return np.array([x, y, z]), n
    a = (k - NY + 1) / 4 * math.pi / 2; d = KR * (1 - math.cos(a)); x0 = x - (.20 * max(0, (CATI - 1.0) / 1.7) ** 1.4 * max(0, n[0]) if t in ("on", "onk") else 0)
    return np.array([x0 - n[0] * d, CATI + KR * math.sin(a) - ice, z - n[2] * d]), n * math.cos(a) + np.array([0, math.sin(a), 0])
icinde = lambda x, l: next((1 for a, b in l if b - 1e-4 <= x <= a + 1e-4), 0)
def tur(h, g, k):
    t = h[0] if h[0] == g[0] else ("onk" if "on" in h[0][:2] + g[0][:2] else "arkk"); x = (h[1] + g[1]) / 2; z = (h[2] + g[2]) / 2; y = Y[k] + .01 if k < NY - 1 else 9
    if y > CATI: return "p"
    if t == "sag" and icinde(x, KAPI) and .36 <= y < 2.40: return "-"
    if t == "onk":
        if y < .95: return "p"
        return "c" if 1.2 <= y < 2.34 and h[3] + g[3] > 1.25 else "t"
    if t == "on": return "c" if 1.2 <= y < 2.34 else "t" if y >= .95 else "p"
    if t in ("sag", "sol"):
        if 1.2 <= y < 2.34: return "c" if icinde(x, SAG if t == "sag" else SOL) else "t"
        return "t" if 2.34 <= y < 2.4 or BEL <= y < 1.2 else "p"
    if t == "arka": return "c" if 1.2 <= y < 2.34 else "p"
    return "p"
for i in range(len(halk)):
    h, g = halk[i], halk[(i + 1) % len(halk)]
    for k in range(NY + 3):
        if k >= NY - 1: t = "p"
        else: t = tur(h, g, k)
        if t == "-": continue
        q = [nokta(h, k), nokta(h, k + 1), nokta(g, k + 1), nokta(g, k)]; P, N = [a[0] for a in q], [a[1] for a in q]
        yer = {"p": paint, "c": glass, "t": trim}[t]; yer.quad(P, SIYAH, N)
        if t != "p": uzak.quad(P, lin("1d242a") if t == "c" else SIYAH, N)
        if t != "c":                                                   # iç kaplama
            q = [nokta(h, k, .05), nokta(g, k, .05), nokta(g, k + 1, .05), nokta(h, k + 1, .05)]
            col = TAVAN if k >= NY - 2 else GRI if t == "t" else ACIK
            ic.quad([a[0] for a in q], col, [-a[1] for a in q])
t = [nokta(h, NY + 3) for h in halk]; c = np.array([0, CATI + KR, 0])
for i in range(len(t)):
    a, b = t[i][0], t[(i + 1) % len(t)][0]; paint.quad([c, b, a, a], SIYAH, [np.array([0, 1., 0])] * 4); ic.quad([c - [0, .05, 0], a - [0, .05, 0], b - [0, .05, 0], b - [0, .05, 0]], TAVAN, [np.array([0, -1., 0])] * 4)
golge.box((-4.12, .36, -1.1), (4.05, 2.8, 1.1), SIYAH)
# --- Taban, teker yuvası ---
trim.quad([(-4.1, .33, -1.12), (4.0, .33, -1.12), (4.0, .33, 1.12), (-4.1, .33, 1.12)], SIYAH)
ZEM = lin("60656a")
ic.quad([(-2.95, TABAN, -1.14), (-2.95, TABAN, 1.14), (3.95, TABAN, 1.14), (3.95, TABAN, -1.14)], ZEM)
for z in (-.33, .33): ic.quad([(-2.9, TABAN + .003, z - .02), (-2.9, TABAN + .003, z + .02), (3.2, TABAN + .003, z + .02), (3.2, TABAN + .003, z - .02)], lin("c9a21c"))
ic.box((-4.14, TABAN, -1.13), (-2.95, .72, 1.13), ZEM); ic.box((-2.97, .69, -1.13), (-2.93, .725, 1.13), lin("d8b020"))
for c in (ONT, ARKAT):
    for s in (-1, 1):
        A = np.linspace(0, math.pi, 13)
        for a, b in zip(A[:-1], A[1:]):
            p = lambda t, z: (c + AR * math.cos(t), max(TR + AR * math.sin(t), .33), z); n = lambda t: np.array([-math.cos(t), -math.sin(t), 0])
            q = [p(a, s * W), p(b, s * W), p(b, s * .74), p(a, s * .74)]; N = [n(a), n(b), n(b), n(a)]
            if s < 0: q, N = q[::-1], N[::-1]
            trim.quad(q, SIYAH, N)
        trim.quad([(c - AR, .33, s * .74), (c + AR, .33, s * .74), (c + AR, TR + AR, s * .74), (c - AR, TR + AR, s * .74)][::s], SIYAH)
        if not (c == ONT and s > 0) or 1: ic.box((c - AR - .04, TABAN, min(s * .70, s * 1.13)), (c + AR + .04, TR + AR + .05, max(s * .70, s * 1.13)), lin("8d9092"))
# --- Koltuklar: lacivert döşeme, gri kabuk, sarı tutamak ---
KOL = [(1.15, -.90, 0), (1.15, -.47, 0), (.38, -.90, 0), (.38, -.47, 0), (-.39, -.90, 0), (-.39, -.47, 0), (-1.98, -.90, .66), (-1.98, -.47, 0), (1.15, .90, 0), (1.15, .47, 0), (-1.98, .90, .66), (-1.98, .47, 0),
       (-3.35, -.90, .32), (-3.35, -.45, .32), (-3.35, 0, .32), (-3.35, .45, .32), (-3.35, .90, .32)]
KOL = [(x, z, 0 if abs(z) < .6 and y == 0 else y) for x, z, y in KOL]
LAC, KIR, KAB, SARI = lin("2a3350"), lin("7c2c34"), lin("3a3d42"), lin("e0ac12")
for x, z, y in KOL:
    o = TABAN + y; s = .46 if y < .5 else .44
    if y >= .5: o = TR + AR + .05 - .30; s = .42
    ic.box((x - .19, o + s - .085, z - .205), (x + .23, o + s, z + .205), LAC); ic.box((x - .2, o + s - .11, z - .215), (x + .235, o + s - .08, z + .215), KAB)
    ic.box((x - .27, o + s - .02, z - .2), (x - .215, o + s + .62, z + .2), LAC, rz=8, at=(x - .24, o + s)); ic.box((x - .30, o + s - .06, z - .212), (x - .265, o + s + .645, z + .212), KAB, rz=8, at=(x - .24, o + s))
    ic.box((x - .262, o + s + .40, z - .12), (x - .205, o + s + .56, z + .12), KIR, rz=8, at=(x - .24, o + s))
    if y < .2: ic.box((x - .1, TABAN, z - .03), (x + .06, o + s - .1, z + .03), KAB)
    ic.boru((x - .37, o + s + .66, z - .17), (x - .37, o + s + .66, z + .17), .014, SARI, 5)
for x, z in ((.68, .62), (-.70, .62), (2.84, .60), (1.62, -.24), (.0, -.22), (-1.42, .24), (-2.5, -.24), (-2.5, .24), (.0, .30)): ic.boru((x, TABAN, z), (x, 2.80, z), .017, SARI, 7)
for z in (-.42, .42):
    ic.boru((2.6, 2.12, z), (-3.3, 2.12, z), .016, SARI, 6)
    for x in np.arange(-2.9, 2.5, .48):
        ic.box((x - .012, 1.98, z - .012), (x + .012, 2.11, z + .012), KAB); ic.boru((x, 1.90, z - .055), (x, 1.90, z + .055), .010, lin("d9dbd8"), 5)
        for k in (-1, 1): ic.boru((x, 1.90, z + k * .055), (x, 1.985, z), .008, lin("d9dbd8"), 4)
for x in (-.70, .68): ic.boru((x, .95, .62), (x, .95, 1.1), .015, SARI, 6); ic.box((x - .008, .48, .66), (x + .008, .93, 1.1), lin("8f9aa0"))
for z in (-.28, .28): ic.box((-3.6, 2.80, z - .05), (3.0, 2.815, z + .05), lin("f4f4ee"))   # tavan ışığı
# --- Sürücü yeri ---
ic.box((3.42, TABAN, -1.08), (3.98, 1.12, .30), lin("2b2d30")); ic.box((3.36, 1.10, -1.06), (4.02, 1.20, .32), lin("34373b")); ic.box((3.30, 1.10, -.92), (3.44, 1.30, -.34), lin("1d1f22"), rz=-12)
ic.box((2.48, .42, -1.10), (3.45, .56, -.12), lin("4c5054")); ic.box((2.58, .56, -.84), (2.98, .82, -.42), KAB); ic.box((2.55, .82, -.86), (3.03, .93, -.40), LAC); ic.box((2.46, .90, -.85), (2.56, 1.62, -.41), LAC, rz=8); ic.box((2.43, 1.62, -.75), (2.52, 1.84, -.51), LAC, rz=8)
HX, HY = 3.25, 1.57
ic.halka((HX, HY, -.62), (-.55, .83, 0), .225, .014, SIYAH, 22, 6); ic.boru((HX, HY, -.62), (3.44, 1.18, -.62), .035, SIYAH, 6)
for a in (0, 1, 2): d = (math.cos(a * 2.094 + 1.57), math.sin(a * 2.094 + 1.57)); ic.boru((HX, HY, -.62), (HX - d[1] * .83 * .22, HY - d[1] * .55 * .22, -.62 + d[0] * .22), .013, SIYAH, 4)
ic.box((2.28, TABAN, -1.12), (2.31, 1.45, -.14), GRI); ic.box((3.02, TABAN, -.14), (3.05, 1.15, -.10), GRI); ic.box((3.05, 1.12, -.09), (3.25, 1.52, .10), lin("e8c022"))   # kart okuyucu
# --- Dış ayrıntı ---
for s in (-1, 1):
    trim.boru((4.02, 2.52, s * .98), (4.42, 2.42, s * 1.16), .018, SIYAH, 6); trim.box((4.30, 1.86, s * 1.20 - .10), (4.41, 2.34, s * 1.20 + .10), SIYAH)
    trim.quad([(4.299, 1.89, s * 1.20 - .08), (4.299, 1.89, s * 1.20 + .08), (4.299, 2.31, s * 1.20 + .08), (4.299, 2.31, s * 1.20 - .08)], lin("9fb2bf"), m=1.)
    g = lampl if s < 0 else lampr
    trim.disk((4.235, .785, s * .58), (1, 0, 0), .115, lin("c8ccd0"), 1.); trim.disk((4.20, .785, s * .83), (1, 0, s * .1), .095, lin("c8ccd0"), 1.)
    g.disk((4.240, .785, s * .58), (1, 0, 0), .092, lin("e8ecee")); g.disk((4.212, .785, s * .83), (1, 0, s * .1), .075, lin("e8ecee"))
    trim.box((4.10, .40, s * .86 - .07), (4.215, .47, s * .86 + .07), lin("e88a18"))
    for y, r in ((1.42, "b01818"), (1.24, "b01818"), (1.07, "d87818")):
        (brake if y > 1.2 else trim).disk((-4.208, y, s * .99), (-1, 0, 0), .075, lin(r)); trim.disk((-4.204, y, s * .99), (-1, 0, 0), .088, SIYAH)
    trim.boru((4.26, 1.12, s * .12), (4.19, 1.55, s * .66), .010, SIYAH, 4); trim.boru((4.265, 1.20, s * .28), (4.13, 1.98, s * .56), .008, SIYAH, 4)
for y in np.arange(.50, .96, .055): trim.box((-4.225, y, -.62), (-4.2, y + .03, .62), SIYAH)                 # motor ızgarası
for x in np.arange(-3.9, -3.1, .09): trim.box((x, .5, -1.19), (x + .045, .88, -1.178), SIYAH)
paint.box((-1.7, 2.84, -.72), (.6, 3.06, .72), SIYAH); trim.box((-1.5, 3.06, -.5), (.4, 3.075, .5), lin("8a8e90")); paint.box((1.5, 2.86, -.35), (2.2, 2.93, .35), SIYAH)
for s in (-1, 1): trim.box((-L + .3, .615, s * W - .012), (ARKAT - AR, .645, s * W + .012), SIYAH); trim.box((ARKAT + AR, .615, s * W - .012), (ONT - AR if s < 0 else -.66, .645, s * W + .012), SIYAH)
trim.box((.64, .615, W - .012), (ONT - AR, .645, W + .012), SIYAH)
for o, sx in ((ONT, 1), (ARKAT, 1)):
    for s in (-1, 1): uzak.disk((o, TR, s * 1.13), (0, 0, s), TR, SIYAH); uzak.disk((o, TR, s * 1.135), (0, 0, s), .26, lin("9a9da0"))
# --- Kapı kanatları: menteşe kendi ucunda ---
kapi = {}
for n, (a, b) in enumerate(KAPI):
    o = (a + b) / 2
    for k, (h, w) in enumerate(((a, o - a), (b, o - b))):              # menteşe x'i, kanadın uzanımı
        f, c = G(), G(); x0, x1 = sorted((0, w * .985)); z0, z1 = -.045, -.008
        for lo, hi in (((x0, .37, z0), (x0 + .055, 2.40, z1)), ((x1 - .055, .37, z0), (x1, 2.40, z1)), ((x0, .37, z0), (x1, .50, z1)), ((x0, 2.30, z0), (x1, 2.40, z1))): f.box(lo, hi, SIYAH)
        f.boru((x0 + .1, 1.0, z0 - .03), (x1 - .1, 1.25, z0 - .03), .014, SARI, 5)
        c.quad([(x0 + .05, .49, -.02), (x1 - .05, .49, -.02), (x1 - .05, 2.31, -.02), (x0 + .05, 2.31, -.02)], SIYAH, [np.array([0, 0, 1.])] * 4)
        kapi[f"k{n}{k}"] = (h, f, c)
        uzak.quad([(h + x0, .37, W - .02), (h + x1, .37, W - .02), (h + x1, 2.4, W - .02), (h + x0, 2.4, W - .02)], lin("1d242a"), [np.array([0, 0, 1.])] * 4)
# --- GLB ---
o = dict(asset=dict(version="2.0", generator="make_otobus"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[dict(name="m", pbrMetallicRoughness=dict(roughnessFactor=.6, metallicFactor=0))], accessors=[], bufferViews=[]); R = b""
def add(a, t, ty):
    global R
    o["bufferViews"].append(dict(buffer=0, byteOffset=len(R), byteLength=a.nbytes)); R += a.tobytes(); R += b"\0" * (-len(R) % 4)
    d = dict(bufferView=len(o["bufferViews"]) - 1, componentType=t, count=len(a), type=ty)
    if ty == "VEC3": d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    o["accessors"].append(d); return len(o["accessors"]) - 1
def yaz(ad, g, at=None):
    v, n, c, i = np.array(g.v, "f4"), np.array(g.n, "f4"), np.array(g.c, "f4"), np.array(g.i).reshape(-1, 3)
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    f = v[i]; k = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); i = i[np.linalg.norm(k, axis=1) > 1e-8]
    f = v[i]; k = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); ters = (k * n[i].mean(1)).sum(1) < 0; i[ters] = i[ters][:, ::-1]   # yüzler normaline baksın
    t = np.round(np.hstack([v, n, c]), 4); u, ix, inv = np.unique(t, axis=0, return_index=True, return_inverse=True); i = inv.ravel()[i]
    u = u.astype("<f4"); at_ = dict(POSITION=add(u[:, :3], 5126, "VEC3"), NORMAL=add(u[:, 3:6], 5126, "VEC3"), TEXCOORD_0=add(np.full((len(u), 2), -9., "<f4"), 5126, "VEC2"), COLOR_0=add(u[:, 6:10], 5126, "VEC4"))
    o["meshes"].append(dict(name=ad, primitives=[dict(material=0, indices=add(i.astype("<u4").ravel(), 5125, "SCALAR"), attributes=at_)]))
    nd = dict(name=ad, mesh=len(o["meshes"]) - 1)
    if at: nd["translation"] = list(at)
    o["nodes"].append(nd); o["scenes"][0]["nodes"].append(len(o["nodes"]) - 1); print(ad, len(i))
for ad, g in dict(paint=paint, glass=glass, trim=trim, ic=ic, lampl=lampl, lampr=lampr, brake=brake, uzak=uzak, golge=golge).items(): yaz(ad, g)
for ad, (h, f, c) in kapi.items(): yaz(ad + "_cerceve", f, (h, 0, W)); yaz(ad + "_cam", c, (h, 0, W))
o["buffers"] = [dict(byteLength=len(R))]; t = json.dumps(o).encode(); t += b" " * (-len(t) % 4)
open(sys.argv[1], "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(t) + len(R)) + struct.pack("<I", len(t)) + b"JSON" + t + struct.pack("<I", len(R)) + b"BIN\0" + R)
# --- Durak (models/durak.glb): ön yüzü +z yola bakar, 3,4 m; ayrıca direk levhası ---
o = dict(asset=dict(version="2.0", generator="make_otobus"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[dict(name="m", pbrMetallicRoughness=dict(roughnessFactor=.6, metallicFactor=0))], accessors=[], bufferViews=[]); R = b""
g, c = G(), G(); MET, AHS = lin("3c4247"), lin("8a5a34")
for x in (-1.7, 1.7):
    g.box((x - .035, 0, -.55), (x + .035, 2.42, -.48), MET); g.box((x - .03, 0, .42), (x + .03, 2.46, .48), MET); g.box((x - .03, .18, -.5), (x + .03, .23, .45), MET); g.box((x - .03, 2.36, -.5), (x + .03, 2.44, .45), MET)
g.box((-1.85, 2.44, -.68), (1.85, 2.52, .72), lin("2c5f8f")); g.box((-1.87, 2.50, -.70), (1.87, 2.535, .74), MET); g.box((-1.84, 2.425, -.66), (1.84, 2.44, .70), lin("d8dad8"))
g.box((-1.7, .2, -.53), (1.7, .25, -.50), MET); g.box((-1.7, 2.3, -.53), (1.7, 2.36, -.50), MET); g.box((-.02, .2, -.53), (.02, 2.35, -.50), MET)
c.quad([(-1.67, .25, -.515), (1.67, .25, -.515), (1.67, 2.3, -.515), (-1.67, 2.3, -.515)], SIYAH, [np.array([0, 0, 1.])] * 4)
c.quad([(-1.7, .23, -.48), (-1.7, .23, .42), (-1.7, 2.36, .42), (-1.7, 2.36, -.48)], SIYAH, [np.array([-1., 0, 0])] * 4)
for k in range(4): g.box((-1.35, .445, -.42 + k * .095), (.75, .475, -.345 + k * .095), AHS)
for k in range(2): g.box((-1.35, .66 + k * .11, -.475), (.75, .745 + k * .11, -.45), AHS)
for x in (-1.15, -.3, .55): g.box((x - .025, 0, -.42), (x + .025, .445, -.36), MET); g.box((x - .025, 0, -.10), (x + .025, .445, -.05), MET); g.box((x - .025, .42, -.46), (x + .025, .85, -.43), MET)
g.box((1.66, .35, -.48), (1.76, 2.25, .42), MET); g.box((1.15, .9, -.50), (1.6, 1.7, -.485), lin("e9e9e2")); g.box((1.18, 1.5, -.486), (1.57, 1.67, -.480), lin("1d5fa8"))
for k in range(9): g.box((1.2, .96 + k * .055, -.486), (1.55 - (k * 7 % 4) * .05, .975 + k * .055, -.481), lin("55585c"))
g.boru((2.35, 0, .55), (2.35, 2.75, .55), .035, lin("9a9ea2"), 8); g.box((2.06, 2.15, .535), (2.64, 2.73, .565), lin("1d5fa8")); g.box((2.06, 1.72, .54), (2.64, 2.12, .56), lin("f0f0ea"))
yaz("durak", g); yaz("cam", c)
o["buffers"] = [dict(byteLength=len(R))]; t = json.dumps(o).encode(); t += b" " * (-len(t) % 4)
open(sys.argv[1].replace("otobus", "durak"), "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(t) + len(R)) + struct.pack("<I", len(t)) + b"JSON" + t + struct.pack("<I", len(R)) + b"BIN\0" + R)
