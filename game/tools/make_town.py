"""Mahalleyi kurar, ışığını pişirir, GLB + yerleşim dosyalarını yazar. Harita scripts/world.gd içindeki TOWN'dur.
python -I tools/make_town.py <hedef klasör> [örnek sayısı]"""
import bpy, sys, os, re, json, math, random
import numpy as np
OUT = sys.argv[1]; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 96
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(HERE + "/../scripts/world.gd", encoding="utf8").read()
TOWN = re.findall(r'"([^"]+)"', src.split("const TOWN := [")[1].split("]")[0])
PARKS = [[int(v) for v in m.split(",")] for m in re.findall(r"\[(\d+, \d+, \d+, -?\d+), \"", src)]
T = 14.0; K = 5.2; H = 0.15; ROWS, COLS = len(TOWN), len(TOWN[0])
SUN = np.array([-0.52, 0.72, 0.46]); SUN = SUN / np.linalg.norm(SUN)   # güneşe doğru
R = random.Random(2727)
(ASF, ASF2, PARKE, PLAKA, BETON, SIVA, ESKI, TUGLA, KIREMIT, CIM, GRANIT, MOZAIK, MERMER, CAKIL) = range(14)
SCALE = {ASF: 5.0, ASF2: 9.0, PARKE: 1.6, PLAKA: 2.4, BETON: 3.0, SIVA: 3.4, ESKI: 3.0, TUGLA: 1.5, KIREMIT: 1.8, CIM: 3.0, GRANIT: 1.6, MOZAIK: 1.4, MERMER: 1.8, CAKIL: 2.5}
# Boya paleti: shader ile aynı sıra (sehir.gdshader)
PAL = [(1, 1, 1), (.93, .88, .76), (.89, .82, .69), (.86, .76, .62), (.84, .69, .59), (.77, .60, .53), (.80, .84, .80), (.66, .74, .70), (.70, .78, .84), (.56, .64, .70), (.92, .90, .86), (.76, .74, .70),
       (.88, .78, .74), (.62, .58, .52), (.95, .92, .70), (.50, .52, .50), (.27, .28, .29), (.37, .38, .39), (.62, .20, .17), (.18, .38, .50), (.20, .38, .27), (.75, .52, .10), (.95, .95, .93), (.36, .22, .13)]
WALLS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 10, 1, 2]

class Buf:
    def __init__(s): s.p, s.uv, s.lt = [], [], []
    def q(s, a, b, c, d, uv, l=0, t=0):
        s.p.append((a, b, c, d)); s.uv.append(uv); s.lt.append((l, t))
MATS = ["yuzey", "pencere", "vitrin", "tabela", "raf", "demir", "boya", "zemin", "isik"]
chunks = {}
cur = (0, 0)
def B(m): return chunks.setdefault((cur, m), Buf())
V = lambda *a: np.array(a, float)
UP = V(0, 1, 0)

def wall(o, u, w, y0, y1, l, t, n_off=0.0, mat="yuzey"):
    """o: başlangıç (zemin), u: yatay yön; dışa bakan yüz u × yukarı tersidir."""
    if w <= 0.001 or y1 - y0 <= 0.001: return
    a = o + UP * y0; b = a + u * w; c = o + u * w + UP * y1; d = o + UP * y1
    s = SCALE.get(l, 3.0); k = o @ u
    B(mat).q(a, b, c, d, [(k / s, -y0 / s), ((k + w) / s, -y0 / s), ((k + w) / s, -y1 / s), (k / s, -y1 / s)], l, t)

def flat(x0, z0, x1, z1, y, l, t=0, mat="yuzey", down=False):
    s = SCALE.get(l, 3.0)
    p = [V(x0, y, z1), V(x1, y, z1), V(x1, y, z0), V(x0, y, z0)]
    if down: p = p[::-1]
    B(mat).q(*p, [(q[0] / s, q[2] / s) for q in p], l, t)

def box(c, s, l, t, yaw=0.0, skip="", mat="yuzey"):
    """c: merkez, s: boy. skip: çizilmeyecek yüzler (+x -x +y -y +z -z → a b c d e f)."""
    cs, sn = math.cos(yaw), math.sin(yaw)
    ux, uz = V(cs, 0, -sn), V(sn, 0, cs); hx, hy, hz = [v / 2 for v in s]; c = np.asarray(c, float); k = SCALE.get(l, 3.0)
    def f(o, u, v, hu, hv):
        B(mat).q(o - u * hu - v * hv, o + u * hu - v * hv, o + u * hu + v * hv, o - u * hu + v * hv, [(-hu / k, hv / k), (hu / k, hv / k), (hu / k, -hv / k), (-hu / k, -hv / k)], l, t)
    if "a" not in skip: f(c + ux * hx, -uz, UP, hz, hy)
    if "b" not in skip: f(c - ux * hx, uz, UP, hz, hy)
    if "c" not in skip: f(c + UP * hy, ux, -uz, hx, hz)
    if "d" not in skip: f(c - UP * hy, ux, uz, hx, hz)
    if "e" not in skip: f(c + uz * hz, ux, UP, hx, hy)
    if "f" not in skip: f(c - uz * hz, -ux, UP, hx, hy)

def tube(a, b, r, l, t, n=6, r2=None):
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d); d = d / L; r2 = r if r2 is None else r2
    s = np.cross(d, UP if abs(d[1]) < 0.9 else V(1, 0, 0)); s /= np.linalg.norm(s); q = np.cross(d, s)
    ring = [(s * math.cos(i * math.tau / n) + q * math.sin(i * math.tau / n)) for i in range(n + 1)]
    for i in range(n):
        B("yuzey").q(a + ring[i + 1] * r, a + ring[i] * r, b + ring[i] * r2, b + ring[i + 1] * r2, [((i + 1) / n, 0), (i / n, 0), (i / n, L), ((i + 1) / n, L)], l, t)

def picture(mat, o, u, w, y0, y1, cell, cols, rows, flip=False):
    a = o + UP * y0; b = a + u * w; c = o + u * w + UP * y1; d = o + UP * y1
    x, y = cell % cols, cell // cols; e = 0.002
    U0, U1, V0, V1 = x / cols + e, (x + 1) / cols - e, y / rows + e, (y + 1) / rows - e
    B(mat).q(a, b, c, d, [(U0, V1), (U1, V1), (U1, V0), (U0, V0)])

place = {}; posts = []; solid = []; block = []   # block: canlı gölge için kaba kutular
def put(kind, x, y, z, yaw=0.0, s=1.0): place.setdefault(kind, []).append([round(float(v), 3) for v in (x, y, z, yaw, s)])
def post(x, z, r): posts.append([round(x, 2), round(z, 2), r])

def opening(o, u, n, x, y, w, h, wl, wt, cell, deep=0.16, sill=True, lod=0):
    """Duvardaki pencere: pervaz derinliği, cam ve mermer denizlik."""
    p = o + u * x
    if lod:
        picture("pencere", p + n * 0.1, u, w, y, y + h, cell, 8, 2); return
    q = p - n * deep
    picture("pencere", q, u, w, y, y + h, cell, 8, 2)
    def f(a, b, c, d): B("yuzey").q(a, b, c, d, [(0, 0), (.1, 0), (.1, .1), (0, .1)], wl, wt)
    y0, y1 = UP * y, UP * (y + h)
    f(p + y0, q + y0, q + y1, p + y1); f(q + u * w + y0, p + u * w + y0, p + u * w + y1, q + u * w + y1)
    f(q + y1, q + u * w + y1, p + u * w + y1, p + y1); f(p + y0, p + u * w + y0, q + u * w + y0, q + y0)
    if sill: box(p + u * w / 2 + n * 0.05 + UP * (y - 0.03), (w + 0.16 if abs(u[0]) > .5 else 0.22, 0.06, 0.22 if abs(u[0]) > .5 else w + 0.16), MERMER, 10, skip="d")

def cell_wall(o, u, w, y0, y1, l, t, holes):
    """Delikli duvar parçası: holes = [(x, y, w, h)] soldan sağa, aynı hücrede tek delik."""
    for x, y, hw, hh in holes:
        wall(o, u, x, y0, y1, l, t)
        wall(o + u * x, u, hw, y0, y, l, t); wall(o + u * x, u, hw, y + hh, y1, l, t)
        wall(o + u * (x + hw), u, w - x - hw, y0, y1, l, t); return
    wall(o, u, w, y0, y1, l, t)

SHELF = {0: 0, 1: 1, 2: 7, 3: 2, 4: 7, 5: 5, 6: 7, 7: 3, 8: 3, 9: 4, 10: 7, 11: 6, 12: 7, 13: 5, 14: 4, 15: 6, 16: 5, 17: 1, 18: 4, 19: 7, 20: 3, 21: 7, 22: 7, 23: 2, 28: 0}
free_signs = []
def shop(o, u, n, x, w, h, sign=None):
    global free_signs
    if not free_signs: free_signs = [i for i in range(24) if i not in (8, 23)]; R.shuffle(free_signs)
    s = free_signs.pop() if sign is None else sign; p = o + u * x; d = 1.7; g = 2.72; hz = abs(u[0]) > .5
    b = p - n * d
    picture("raf", b, u, w, 0.0, h - 0.25, SHELF.get(s, 0), 4, 2)
    def f(a, bb, c, dd, l, t): B("yuzey").q(a, bb, c, dd, [(0, 0), (w / 2, 0), (w / 2, d / 2), (0, d / 2)], l, t)
    top = UP * (h - 0.25)
    f(p, b, b + top, p + top, SIVA, 10); f(b + u * w, p + u * w, p + u * w + top, b + u * w + top, SIVA, 10)
    f(p + UP * .02, p + u * w + UP * .02, b + u * w + UP * .02, b + UP * .02, MERMER, 0)
    B("isik").q(b + top, b + u * w + top, p + u * w + top, p + top, [(0, 0), (1, 0), (1, 1), (0, 1)])
    fr = R.choice([16, 17, 22, 23])
    def bar(px, py, sx, sy): box(p + u * px + UP * py - n * 0.05, (sx if hz else .08, sy, .08 if hz else sx), SIVA, fr)
    for q in (0.04, w * 0.36, w * 0.68, w - 0.04): bar(q, g / 2, 0.08, g)
    bar(w / 2, g, w, 0.09); bar(w / 2, 0.16, w, 0.32)
    B("vitrin").q(p - n * .05, p + u * w - n * .05, p + u * w - n * .05 + UP * g, p - n * .05 + UP * g, [(0, 0), (w, 0), (w, g), (0, g)])
    y = g + 0.1; sh = min(0.66, h - y - 0.05)
    box(p + u * w / 2 + n * .06 + UP * (y + sh / 2), (w if hz else .14, sh, .14 if hz else w), SIVA, 17)
    sw = min(w - 0.1, sh * 8); picture("tabela", p + u * (w - sw) / 2 + n * .137, u, sw, y + (sh - sw / 8) / 2, y + (sh + sw / 8) / 2, s, 2, 16)
    if sign is None and R.random() < 0.5:      # tente
        t = R.choice([18, 19, 20, 21, 22]); a0 = p + UP * (y + 0.02) + n * .14; a1 = a0 + n * 1.25 - UP * 0.42
        for k in range(int(w / 0.5)):
            q0, q1 = u * k * .5, u * min(w, (k + 1) * .5); tt = t if k % 2 else 22
            B("yuzey").q(a1 + q0, a1 + q1, a0 + q1, a0 + q0, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, tt)
            B("yuzey").q(a0 + q0, a0 + q1, a1 + q1, a1 + q0, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, tt)
            B("yuzey").q(a1 + q0 - UP * .2, a1 + q1 - UP * .2, a1 + q1, a1 + q0, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, tt)
    front = p + u * w / 2 + n * 0.75
    if s in (2, 22, 21, 6):   # kahvehane masaları
        for k in (-1, 1): put("masa", *(front + u * k * w * .27 + n * .25), math.atan2(u[0], u[2])); post(*(front + u * k * w * .27 + n * .25)[[0, 2]], .5)
    elif s in (13, 16, 0):
        for k in range(-2, 3):
            for m in (0, 1):
                c = front + u * k * .56 - n * (.1 - m * .45); y = .62 - m * .24; box(c + UP * y / 2, (.52, y, .42) if hz else (.42, y, .52), SIVA, 20 if (k + m) % 2 else 21, skip="cd")
                e = c + UP * y - u * .26 + n * .21; cc = 5; x0 = (cc % 4 + .1 + .16 * (k + 2)) / 4; y0 = (1 + .1 + .4 * m) / 2
                B("raf").q(e, e + u * .52, e + u * .52 - n * .42 + UP * .05, e - n * .42 + UP * .05, [(x0, y0 + .1), (x0 + .04, y0 + .1), (x0 + .04, y0), (x0, y0)])
        post(*(front + n * .1)[[0, 2]], .5); post(*(front + u * .9 + n * .1)[[0, 2]], .5); post(*(front - u * .9 + n * .1)[[0, 2]], .5)

def balcony(o, u, n, x, w, y, t, style):
    hz = abs(u[0]) > .5; d = 1.15; c = o + u * (x + w / 2) + n * d / 2
    S = lambda a, h, b: (a, h, b) if hz else (b, h, a)
    box(c + UP * (y - .07), S(w, .16, d), SIVA, 10)
    if style == 0:
        for (cc, s) in ((c + n * (d / 2 - .05), S(w, .92, .1)), (c - u * (w / 2 - .05), S(.1, .92, d)), (c + u * (w / 2 - .05), S(.1, .92, d))): box(cc + UP * (y + .47), s, SIVA, t, skip="d")
    else:
        e = o + n * d + UP * 0
        def rail(a, uu, ww): 
            for uv, q in ((1, 0), (-1, 1)):
                p0, p1 = a + UP * y, a + uu * ww + UP * y; q0, q1 = p0 + UP * 1.0, p1 + UP * 1.0
                if q: p0, p1, q0, q1 = p1, p0, q1, q0
                B("demir").q(p0, p1, q1, q0, [(0, 0), (ww, 0), (ww, 1), (0, 1)], 0, style)
        rail(e + u * x, u, w); rail(o + u * x, n, d); rail(o + u * (x + w), n, d)
    if R.random() < 0.3:      # çamaşır
        q = 0.25
        while q < w - 0.5:
            ww = R.uniform(.3, .6); hh = R.uniform(.45, .85); a = o + u * (x + q) + n * (d + .12) + UP * (y + 1.0)
            for uu, s0 in ((u, 0), (-u, ww)):
                b0 = a + u * s0; B("yuzey").q(b0 - UP * hh, b0 + uu * ww - UP * hh, b0 + uu * ww, b0, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, [22, 18, 19, 8, 14, 12, 6][(int(q * 10)) % 7])
            q += ww + R.uniform(.05, .3)

def facade(o, u, n, W, y0, floors, fh, l, t, look, lod=0, holes=None):
    bays = max(1, round(W / 3.3)); bw = W / bays
    kinds = [("b" if look["balk"][i % len(look["balk"])] and bw > 2.6 else "w") for i in range(bays)]
    if bays >= 3 and look["sym"]: kinds = [kinds[min(i, bays - 1 - i)] for i in range(bays)]
    if lod:
        wall(o, u, W, y0, y0 + floors * fh, l, t)
        for f in range(floors):
            for i in range(bays): opening(o, u, n, i * bw + bw / 2 - .7, y0 + f * fh + .95, 1.4, 1.45, l, t, (i * 5 + f * 3 + look["id"]) % 12, lod=1)
        return
    for f in range(floors):
        y = y0 + f * fh
        for i in range(bays):
            q = o + u * i * bw; c = R.randrange(12)
            if kinds[i] == "b":
                w, h, by = 1.7, 2.2, .04; c = 12 + R.randrange(4)
            else:
                w, h, by = look["ww"], look["wh"], .92
            x = (bw - w) / 2
            cell_wall(q, u, bw, y, y + fh, l, t, [(x, y + by, w, h)])
            opening(q, u, n, x, y + by, w, h, SIVA, look["trim"], c, sill=kinds[i] == "w")
            if kinds[i] == "b": balcony(q, u, n, .25, bw - .5, y, look["par"], look["rail"])
            elif R.random() < .16: 
                p = q + u * (bw / 2) + n * .02 + UP * (y + .18); put("klima", *p, math.atan2(n[0], n[2]))
        if look["band"]: box(o + u * W / 2 + n * .03 + UP * (y + .02), (W + .04 if abs(u[0]) > .5 else .1, .2, .1 if abs(u[0]) > .5 else W + .04), SIVA, look["trim"])

SIDES = [(V(1, 0, 0), 1, 0), (V(0, 0, -1), 0, -1), (V(-1, 0, 0), -1, 0), (V(0, 0, 1), 0, 1)]
def at(c, r): return TOWN[r][c] if 0 <= r < ROWS and 0 <= c < COLS else " "
def road(c, r): return at(c, r) == "#"

def roof(x0, x1, z0, z1, y, look):
    if look["roof"] == "kiremit":
        e = .55; x0 -= e; x1 += e; z0 -= e; z1 += e; W, D = x1 - x0, z1 - z0; h = min(W, D) / 2 * .42; k = SCALE[KIREMIT]
        flat(x0, z0, x1, z1, y - .02, SIVA, 10, down=True)
        if W >= D: r0, r1 = V(x0 + D / 2, y + h, (z0 + z1) / 2), V(x1 - D / 2, y + h, (z0 + z1) / 2)
        else: r0, r1 = V((x0 + x1) / 2, y + h, z0 + W / 2), V((x0 + x1) / 2, y + h, z1 - W / 2)
        c = [V(x0, y, z1), V(x1, y, z1), V(x1, y, z0), V(x0, y, z0)]
        top = (r0, r0, r1, r1) if W >= D else (r1, r1, r0, r0)
        fs = [(c[0], c[1], r1, r0), (c[1], c[2], r1, r1), (c[2], c[3], r0, r1), (c[3], c[0], r0, r0)] if W >= D else [(c[0], c[1], r1, r1), (c[1], c[2], r0, r1), (c[2], c[3], r0, r0), (c[3], c[0], r1, r0)]
        for a, b, p, q in fs:
            u = (b - a) / np.linalg.norm(b - a); v = np.cross(np.cross(b - a, p - a), u); v = v / np.linalg.norm(v)
            B("yuzey").q(a, b, p, q, [(float((w - a) @ u) / k, float((w - a) @ v) / k) for w in (a, b, p, q)], KIREMIT, 0)
            box((a + b) / 2 - UP * .06, (abs(b - a)[0] + .06, .16, abs(b - a)[2] + .06), SIVA, 17)
        box(V((x0 + x1) / 2 + W * .18, y + h * .8, (z0 + z1) / 2 + D * .16), (.8, 1.7, .6), TUGLA, 0)
    else:
        flat(x0, z0, x1, z1, y, CAKIL, 11)
        t = .18
        for c, s in ((((x0 + x1) / 2, z0 + t / 2), (x1 - x0, t)), (((x0 + x1) / 2, z1 - t / 2), (x1 - x0, t)), ((x0 + t / 2, (z0 + z1) / 2), (t, z1 - z0)), ((x1 - t / 2, (z0 + z1) / 2), (t, z1 - z0))):
            box((c[0], y + .45, c[1]), (s[0], .9, s[1]), SIVA, look["trim"], skip="d")
        box(((x0 + x1) / 2, y + 1.2, (z0 + z1) / 2), (min(3, x1 - x0 - 2), 2.4, min(3, z1 - z0 - 2)), SIVA, look["t"], skip="d")
        for i in range(2):   # güneş enerjisi: depo + panel
            p = V(x0 + 1.6 + i * 2.2, y, z1 - 2.4)
            if p[0] > x1 - 1: break
            tube(p + V(-.7, 1.5, -.5), p + V(.7, 1.5, -.5), .28, SIVA, 22, 8)
            B("yuzey").q(p + V(-.7, .5, .7), p + V(.7, .5, .7), p + V(.7, 1.3, -.2), p + V(-.7, 1.3, -.2), [(0, 0), (.5, 0), (.5, .5), (0, .5)], GRANIT, 19)
    for i in range(R.randrange(1, 4)):   # çanak anten
        p = V(R.uniform(x0 + 1, x1 - 1), y + (1.1 if look["roof"] != "kiremit" else 1.2), z1 - .4); tube(p - UP * 1.1, p, .025, SIVA, 17, 4); tube(p, p + V(.05, .06, .1), .05, SIVA, 11, 10, .38)

BID = 0
def new_look(style=None):
    global BID; BID += 1
    t = R.choice(WALLS); rl = R.choice([0, 0, 1, 1, 2])
    return {"id": BID, "t": t, "l": R.choices([SIVA, MOZAIK, TUGLA, ESKI], [12, 2, 1.6, .8])[0], "trim": R.choice([10, 22, 11, 1]), "rail": rl, "par": R.choice([t, t, 10, 18, 19]), "band": R.random() < .6, "sym": R.random() < .7,
            "balk": R.choice([[1, 0], [0, 1], [1, 0, 0], [0, 1, 1], [0], [1]]), "ww": R.choice([1.2, 1.35, 1.6]), "wh": R.choice([1.4, 1.5]), "roof": R.choices(["kiremit", "duz"], [1.5, 1])[0], "jut": R.choice([0, .7, .7, .9]), "base": R.choice([GRANIT, MERMER, MERMER, BETON])}

def building(x0, x1, z0, z1, side, floors, look, shops=True):
    """side: her yüz için [boşluk, tür]; tür: yol, park, kor (bitişik), arka."""
    g = [side[1 * k][0] for k in range(4)]
    X0, X1, Z0, Z1 = x0 + g[2], x1 - g[0], z0 + g[1], z1 - g[3]
    solid.append([X0, Z0, X1, Z1]); G = 3.55; fh = 2.95; block.append([X0, Z0, X1, Z1, 0, G + floors * fh]); l, t = look["l"], look["t"]; tl = 0 if l in (MOZAIK, TUGLA, ESKI) else t
    j = [look["jut"] if side[k][1] == "yol" else 0 for k in range(4)]
    U = (X0 - j[2], X1 + j[0], Z0 - j[1], Z1 + j[3])
    if max(j) > 0: flat(U[0], U[2], U[1], U[3], G, SIVA, 10, down=True)
    def edge(b, k):
        return [(V(b[1], 0, b[3]), V(0, 0, -1), b[3] - b[2]), (V(b[1], 0, b[2]), V(-1, 0, 0), b[1] - b[0]), (V(b[0], 0, b[2]), V(0, 0, 1), b[3] - b[2]), (V(b[0], 0, b[3]), V(1, 0, 0), b[1] - b[0])][k]
    done = False
    for k in range(4):
        n = SIDES[k][0]; kind = side[k][1]; o, u, W = edge((X0, X1, Z0, Z1), k)
        o = o + UP * H
        if kind == "yol":
            nb = max(1, round(W / 4.3)); bw = W / nb; door = R.randrange(nb) if not done else -1; done = True
            for i in range(nb):
                q = o + u * i * bw
                if i == door and nb > 1 or not shops:
                    if i == door:
                        cell_wall(q, u, bw, 0, G - H, look["base"], 0, [(bw / 2 - .8, 0.02, 1.6, 2.5)]); opening(q, u, n, bw / 2 - .8, .02, 1.6, 2.5, SIVA, 17, 12 + R.randrange(4), .35, False)
                        box(q + u * bw / 2 + n * .35 + UP * 2.75, (2.4 if abs(u[0]) > .5 else .9, .12, .9 if abs(u[0]) > .5 else 2.4), SIVA, 10)
                    else:
                        wall(q, u, bw, 0, .9, look["base"], 0); w = 1.4
                        cell_wall(q, u, bw, .9, G - H, l, tl, [(bw / 2 - w / 2, 1.05, w, 1.45)]); opening(q, u, n, bw / 2 - w / 2, 1.05, w, 1.45, SIVA, look["trim"], R.randrange(12))
                        p = q + u * (bw / 2 - w / 2) + n * .06 + UP * 1.05; B("demir").q(p, p + u * w, p + u * w + UP * 1.45, p + UP * 1.45, [(0, 0), (w, 0), (w, 1), (0, 1)], 0, 1)
                else:
                    m = .22
                    wall(q, u, m, 0, G - H, look["base"], 0); wall(q + u * (bw - m), u, m, 0, G - H, look["base"], 0); wall(q + u * m, u, bw - 2 * m, G - H - .25, G - H, l, tl); shop(q, u, n, m, bw - 2 * m, G - H)
        elif kind == "park":
            wall(o, u, W, 0, .7, look["base"], 0); nb = max(1, round(W / 3.5)); bw = W / nb
            for i in range(nb):
                q = o + u * i * bw; cell_wall(q, u, bw, .7, G - H, l, tl, [(bw / 2 - .7, 1.05, 1.4, 1.45)]); opening(q, u, n, bw / 2 - .7, 1.05, 1.4, 1.45, SIVA, look["trim"], R.randrange(12))
        else: wall(o, u, W, 0, G - H, ESKI if kind == "kor" else SIVA, 0 if kind == "kor" else t)
        o, u, W = edge(U, k)
        if kind in ("yol", "park"): facade(o, u, n, W, G, floors, fh, l, tl, look)
        elif kind == "arka":
            for f in range(floors): wall(o, u, W, G + f * fh, G + (f + 1) * fh, SIVA, 11)
        else:
            m = TUGLA if look["id"] % 3 == 0 else SIVA
            for f in range(floors): wall(o, u, W, G + f * fh, G + (f + 1) * fh, m, 0 if m == TUGLA else 11)
        if kind == "yol": tube(o + n * .07 + u * .12 + UP * H, o + n * .07 + u * .12 + UP * (G + floors * fh), .055, SIVA, 11, 5) if max(j) == 0 else None
    roof(U[0], U[1], U[2], U[3], G + floors * fh, look)

def lot(c, r):
    x, z = (c - 6) * T, (r - 7) * T; side = []
    for k in range(4):
        q = at(c + SIDES[k][1], r + SIDES[k][2])
        side.append([1.7, "yol"] if q == "#" else [.9, "park"] if q in "TtgFPSWDG" else [0, "kor"])
    roads = [k for k in range(4) if side[k][1] == "yol"]
    if roads:   # yolun karşı tarafındaki bitişik yüz avluya bakar
        k = (roads[0] + 2) % 4
        if side[k][1] == "kor": side[k] = [2.6, "arka"]
    x0, x1, z0, z1 = x - 7, x + 7, z - 7, z + 7
    busy = r in (5, 4, 6, 7, 8, 9, 10, 11) and 2 < c < 10
    fl = R.choice([2, 3, 3, 4, 4, 5]); shops = busy or R.random() < .35
    if len(roads) == 1 and R.random() < .6:
        k = roads[0]; m = R.uniform(-1, 1)
        a, b = [list(s) for s in side], [list(s) for s in side]
        if k in (1, 3):
            a[0] = [0, "kor"]; b[2] = [0, "kor"]; building(x0, x + m, z0, z1, a, fl, new_look(), shops); building(x + m, x1, z0, z1, b, R.choice([2, 3, 4, 5]), new_look(), shops)
        else:
            a[3] = [0, "kor"]; b[1] = [0, "kor"]; building(x0, x1, z0, z + m, a, fl, new_look(), shops); building(x0, x1, z + m, z1, b, R.choice([2, 3, 4, 5]), new_look(), shops)
    else: building(x0, x1, z0, z1, side, fl, new_look(), shops)

# --- Yollar ---
GR = 56; grid = np.ones((ROWS * GR, COLS * GR), "uint8")
def gmark(x0, z0, x1, z1, v):
    f = lambda a, o: int(round((a / T + o) * GR))
    grid[max(0, f(z0, 7.5)):f(z1, 7.5), max(0, f(x0, 6.5)):f(x1, 6.5)] = v
DRIVE = "GSWDMXH"
def kerb(pts, y=H):
    """Bordür taşı: çizgi boyunca, solu kaldırım."""
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = V(a[0], 0, a[1]), V(b[0], 0, b[1]); d = b - a; L = np.linalg.norm(d)
        if L < .01: continue
        d /= L; m = np.cross(UP, d); w = .22
        n = max(1, int(L / 3.5)); 
        for i in range(n):
            p, q = a + d * L * i / n, a + d * L * (i + 1) / n
            B("yuzey").q(q, p, p + UP * y, q + UP * y, [(0, 0), (L / n / 2, 0), (L / n / 2, .08), (0, .08)], BETON, 10)
            B("zemin").q(p + UP * (y + .004), p + m * w + UP * (y + .004), q + m * w + UP * (y + .004), q + UP * (y + .004), [(0, 0), (.1, 0), (.1, L / n / 2), (0, L / n / 2)][::1], BETON, 10)
def poly(pts, y, l, t=0):
    """Dışbükey zemin parçası (saat yönünün tersi, yukarıdan)."""
    s = SCALE[l]; P = [V(p[0], y, p[1]) for p in pts]
    a = sum((pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]) for i in range(len(pts)))
    if a > 0: P = P[::-1]
    for i in range(1, len(P) - 1, 2):
        q = [P[0], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]]
        B("zemin").q(*q, [(p[0] / s, p[2] / s) for p in q], l, t)

def road_tile(c, r):
    x, z = (c - 6) * T, (r - 7) * T
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], 0, ASF)
    gmark(x - 7, z - 7, x + 7, z + 7, 0)
    op = {(1, 0): road(c + 1, r), (-1, 0): road(c - 1, r), (0, 1): road(c, r + 1), (0, -1): road(c, r - 1)}
    drv = {k: at(c + k[0], r + k[1]) in DRIVE for k in op}
    for sx in (1, -1):
        for sz in (1, -1):
            ox, oz = op[(sx, 0)], op[(0, sz)]; P = lambda a, b: (x + sx * a, z + sz * b)
            fwd = sx * sz > 0
            def ke(pts): kerb(pts if fwd else pts[::-1])
            if ox and oz:
                rr = 1.8; arc = [P(7 - rr * math.sin(i / 6 * math.pi / 2), 7 - rr * math.cos(i / 6 * math.pi / 2)) for i in range(7)]
                poly(arc + [P(7, 7)], H, PARKE); ke(arc)
                for a, b in [(i / 8 * 1.8 + 5.2 + .1, j / 8 * 1.8 + 5.2 + .1) for i in range(8) for j in range(8)]:
                    if (7 - a) ** 2 + (7 - b) ** 2 < rr * rr: q = P(a, b); gmark(q[0] - .13, q[1] - .13, q[0] + .13, q[1] + .13, 1)
            elif ox or oz:
                k = (0, sz) if ox else (sx, 0); Q = P if ox else (lambda a, b: P(b, a)); dv = drv[k]
                poly([Q(0, K), Q(7, K), Q(7, 7), Q(0, 7)], .02 if dv else H, BETON if dv else PARKE, 11 if dv else 0)
                e, f = Q(0, K), Q(7, 7); gmark(min(e[0], f[0]), min(e[1], f[1]), max(e[0], f[0]), max(e[1], f[1]), 0 if dv else 1)
                if not dv: (ke if ox else (lambda p: ke(p[::-1])))([Q(7, K), Q(0, K)])
            else:
                rr = 2.6; arc = [P(K - rr + rr * math.sin(i / 6 * math.pi / 2), K - rr + rr * math.cos(i / 6 * math.pi / 2)) for i in range(7)]
                for i in range(6): poly([arc[i], arc[i + 1], P(7, 7)], H, PARKE)
                poly([P(0, K), arc[0], P(7, 7), P(0, 7)], H, PARKE); poly([arc[6], P(K, 0), P(7, 0), P(7, 7)], H, PARKE)
                ke([P(K, 0)] + arc[::-1] + [P(0, K)])
                for i in range(28):
                    for j in range(28):
                        a, b = (i + .5) * .25, (j + .5) * .25
                        if a > K or b > K or (a > K - rr and b > K - rr and (a - K + rr) ** 2 + (b - K + rr) ** 2 > rr * rr): q = P(a, b); gmark(q[0] - .13, q[1] - .13, q[0] + .13, q[1] + .13, 1)
    n = sum(op.values())
    def paint(x0, z0, x1, z1, t=0): 
        p = [V(x0, .012, z1), V(x1, .012, z1), V(x1, .012, z0), V(x0, .012, z0)]; B("boya").q(*p, [(q[0], q[2]) for q in p], 0, t)
    if n == 2 and op[(1, 0)] == op[(-1, 0)]:
        for i in range(-2, 2):
            a = i * 3.5 + .6
            if op[(1, 0)]: paint(x + a, z - .07, x + a + 2.2, z + .07)
            else: paint(x - .07, z + a, x + .07, z + a + 2.2)
    if n >= 3:
        for (dx, dz), v in op.items():
            if not v: continue
            for i in range(10):
                s = -4.7 + i * 1.0
                if dx: paint(*sorted((x + dx * 5.8, x + dx * 8.2))[:1], z + s, sorted((x + dx * 5.8, x + dx * 8.2))[1], z + s + .5)
                else: a, b = sorted((z + dz * 5.8, z + dz * 8.2)); paint(x + s, a, x + s + .5, b)
            a, b = sorted((9.2, 9.6))   # dur çizgisi: gelen şerit (sağdan akan trafik)
            if dx: xs = sorted((x + dx * a, x + dx * b)); zz = sorted((z, z - dx * K * .97)); paint(xs[0], zz[0], xs[1], zz[1])
            else: zs = sorted((z + dz * a, z + dz * b)); xx = sorted((x, x + dz * K * .97)); paint(xx[0], zs[0], xx[1], zs[1])

LIGHTS = [(6, 5), (6, 8), (6, 2), (6, 11), (10, 5), (2, 8)]
stands = [((c - 6) * T + (2.5 if a == 0 else 4.15 * s), (r - 7) * T + (4.15 * s if a == 0 else 2.5)) for c, r, a, s in PARKS]
def near_stand(x, z, d=4.2): return any((x - a) ** 2 + (z - b) ** 2 < d * d for a, b in stands)
def furniture(c, r):
    x, z = (c - 6) * T, (r - 7) * T
    op = [road(c + s[1], r + s[2]) for s in SIDES]
    if op not in ([True, False, True, False], [False, True, False, True]): return
    along = V(1, 0, 0) if op[0] else V(0, 0, 1); off = V(0, 0, 1) if op[0] else V(1, 0, 0); o = V(x, H, z)
    for s in (1, -1):
        q = at(c + int(off[0]) * s, r + int(off[2]) * s)
        if q in DRIVE or q == "": continue
        lamp = (c + r) % 2 == (0 if s > 0 else 1)
        p = o + off * s * 5.85 + along * (-4.6 if s > 0 else 4.6)
        if lamp and not near_stand(p[0], p[2], 1.5): put("lamba", *p, math.atan2(-off[0] * s, -off[2] * s)); post(p[0], p[2], .16)
        for k in (-1.6, 3.2):
            p = o + off * s * 6.05 + along * k * s
            if R.random() < .62 and not near_stand(p[0], p[2], 1.9) and c not in (0, 12): put("agac", *p, R.uniform(0, 6.28), R.uniform(.62, .86)); post(p[0], p[2], .2); box(p + UP * .004, (.95, .02, .95), CAKIL, 13, skip="d")
        if R.random() < .3: p = o + off * s * 6.1 + along * 5.6 * s; put(R.choice(["cop", "kutu", "poset"]), *p, math.atan2(-off[0] * s, -off[2] * s)); post(p[0], p[2], .4)

def park(c, r, k):
    x, z = (c - 6) * T, (r - 7) * T
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .01, CIM if k in "Ttg" else PLAKA, 0)
    if k in "Ttg":
        for a in (0, 1):
            w = 1.1; e = [(x - 7, z - w), (x + 7, z - w), (x + 7, z + w), (x - 7, z + w)] if a else [(x - w, z - 7), (x + w, z - 7), (x + w, z + 7), (x - w, z + 7)]
            poly(e, H + .004 + a * .002, PARKE)
        for i in range(4 if k != "g" else 2):
            a = [(-4, -4), (4, 4), (4, -4), (-4, 4)][i]; p = (x + a[0] + R.uniform(-1, 1), z + a[1] + R.uniform(-1, 1))
            put("agac", p[0], H, p[1], R.uniform(0, 6), R.uniform(.8, 1.15)); post(*p, .25)
        for s in (1, -1): put("bank", x + 2.6 * s, H, z + 1.75 * s, 0 if s < 0 else math.pi); post(x + 2.6 * s, z + 1.75 * s, .6)
        for i in range(5):
            p = (x + R.choice([-1, 1]) * R.uniform(2, 6.2), z + R.choice([-1, 1]) * R.uniform(5.2, 6.3)); put("cali", p[0], H, p[1], R.uniform(0, 6), R.uniform(.7, 1.1))
        if k == "g":   # çocuk parkı: salıncak ve kaydırak
            for q in (-4.6, -1.9): 
                for d in (-.7, .7): tube(V(x + q, H, z - 4.2 + d), V(x + q, 2.4, z - 4.2), .04, SIVA, 18, 6)
            tube(V(x - 4.6, 2.4, z - 4.2), V(x - 1.9, 2.4, z - 4.2), .04, SIVA, 18, 6)
            for q in (-3.9, -2.6):
                for d in (-.2, .2): tube(V(x + q + d, .65, z - 4.2), V(x + q + d, 2.4, z - 4.2), .012, SIVA, 17, 3)
                box((x + q, .63, z - 4.2), (.45, .05, .2), SIVA, 16)
            for q in (0, .7): tube(V(x + 3 + q, H, z - 3), V(x + 3 + q, 2.6, z - 3), .04, SIVA, 19, 6)
            box((x + 3.35, 1.7, z - 3.3), (.75, .06, .75), SIVA, 21)
            a, b = V(x + 3.05, 1.72, z - 3.6), V(x + 3.05, .4, z - 6); w = V(.6, 0, 0)
            B("yuzey").q(b, b + w, a + w, a, [(0, 0), (.3, 0), (.3, 1), (0, 1)], SIVA, 21); B("yuzey").q(a, a + w, b + w, b, [(0, 0), (.3, 0), (.3, 1), (0, 1)], SIVA, 21)
            post(x - 3.2, z - 4.2, .5); post(x + 3.35, z - 3.5, .6)
    elif k == "F":
        n = 20
        for i in range(n):
            a, b = i * math.tau / n, (i + 1) * math.tau / n; P = lambda t, rr, y: V(x + math.cos(t) * rr, y, z + math.sin(t) * rr)
            uv = [(0, 0), (.4, 0), (.4, .3), (0, .3)]
            B("yuzey").q(P(b, 2.6, H), P(a, 2.6, H), P(a, 2.6, .62), P(b, 2.6, .62), uv, MERMER, 0); B("yuzey").q(P(b, 2.6, .62), P(a, 2.6, .62), P(a, 2.25, .62), P(b, 2.25, .62), uv, MERMER, 0)
            B("yuzey").q(P(a, 2.25, .3), P(b, 2.25, .3), P(b, 2.25, .62), P(a, 2.25, .62), uv, MERMER, 0); B("yuzey").q(P(b, 2.25, .48), P(a, 2.25, .48), P(a, .1, .48), P(b, .1, .48), uv, MOZAIK, 19)
        tube(V(x, .3, z), V(x, 1.6, z), .22, MERMER, 0, 10); tube(V(x, 1.5, z), V(x, 1.8, z), .3, MERMER, 0, 12, .95); post(x, z, 2.6)
        put("fiskiye", x, 1.8, z)
        for s in range(4): a = s * math.pi / 2 + .78; put("bank", x + math.cos(a) * 4.6, H, z + math.sin(a) * 4.6, -a - math.pi / 2); post(x + math.cos(a) * 4.6, z + math.sin(a) * 4.6, .6); 
        for a, b in ((-5.6, -5.6), (5.6, -5.6), (5.6, 5.6), (-5.6, 5.6)): put("agac", x + a, H, z + b, R.uniform(0, 6), .8); post(x + a, z + b, .22)
    elif k == "P" and r == 12:   # çay bahçesi
        for a, b in ((-4.4, -3.6), (0, -3.6), (4.4, -3.6), (-4.4, 1), (0, 1), (4.4, 1)):
            put("masa", x + a, H, z + b, R.uniform(-.3, .3)); post(x + a, z + b, .6)
            if R.random() < .7:
                tube(V(x + a, H, z + b), V(x + a, 2.5, z + b), .03, SIVA, 17, 5); t = R.choice([18, 19, 20, 1])
                for i in range(8):
                    q0, q1 = i * math.tau / 8, (i + 1) * math.tau / 8; P = lambda q: V(x + a + math.cos(q) * 1.5, 2.15, z + b + math.sin(q) * 1.5); top = V(x + a, 2.65, z + b)
                    for tri in ((P(q1), P(q0), top, top), (P(q0), P(q1), top, top)): B("yuzey").q(*tri, [(0, 0), (.2, 0), (.1, .2), (.1, .2)], SIVA, t if i % 2 else 22)
        for a in (-5.6, 5.6): put("agac", x + a, H, z + 5.4, R.uniform(0, 6), .9); post(x + a, z + 5.4, .22)
    elif k == "P":
        for a in (-3.5, 3.5):
            if r == 14: put("bank", x + a, H, z + 3.2, 0); post(x + a, z + 3.2, .6)
        if r == 14: put("agac", x, H, z - 3.5, R.uniform(0, 6), R.uniform(.7, 1)); post(x, z - 3.5, .22); put("lamba", x + 6.9, H, z + 4.4, math.pi); post(x + 6.9, z + 4.4, .16)

def garage(x, z):
    """Usta Garaj: güneye bakan tuğla dükkân."""
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], .02, BETON, 11); gmark(x - 7, z - 7, x + 7, z + 7, 0)
    X0, X1, Z0, Z1 = x - 7, x + 7, z - 5.4, z + 3.2; solid.append([X0, Z0, X1, Z1]); h = 4.9; block.append([X0, Z0, X1, Z1, 0, h]); o = V(X0, 0, Z1); u = V(1, 0, 0); n = V(0, 0, 1)
    d = [(1.0, 0, 4.0, 3.4), (6.0, 0, 4.0, 3.4), (11.2, 0, 1.2, 2.3)]
    e = 0
    for i, (a, _, w, hh) in enumerate(d):
        nx = d[i + 1][0] if i < 2 else 14; m = e; b = (a + w + nx) / 2 if i < 2 else 14
        cell_wall(o + u * m, u, b - m, 0, h, TUGLA, 0, [(a - m, 0, w, hh)]); e = b
        q = o + u * a - n * .25
        if i < 2:
            for k in range(12): box(q + u * w / 2 + UP * (hh * (k + .5) / 12), (w, hh / 12 + .01, .05 + .03 * (k % 2)), SIVA, 9, skip="ab")
        else: picture("pencere", q, u, w, 0, hh, 13, 8, 2)
        for s in (0, w): box(o + u * (a + s) - n * .1 + UP * hh / 2, (.14, hh, .34), SIVA, 17)
        box(o + u * (a + w / 2) - n * .1 + UP * hh, (w + .14, .2, .34), SIVA, 17)
    for k, (oo, uu, W) in enumerate([(V(X1, 0, Z1), V(0, 0, -1), Z1 - Z0), (V(X1, 0, Z0), V(-1, 0, 0), 14), (V(X0, 0, Z0), V(0, 0, 1), Z1 - Z0)]): wall(oo, uu, W, 0, h, TUGLA, 0)
    roof(X0, X1, Z0, Z1, h, {"roof": "duz", "trim": 17, "t": 11})
    box((x, 4.25, Z1 + .1), (9.2, 1.0, .16), SIVA, 16); picture("tabela", V(x - 3.9, 0, Z1 + .19), u, 7.8, 3.77, 4.74, 24, 2, 16)
    for a in (-6.3, -5.7): put("lastik", x + a, .02, Z1 + .75); 
    put("kutu", x + 6.4, .02, Z1 + .6, 0); post(x + 6.4, Z1 + .6, .5); post(x - 6, Z1 + .75, .6)

def station(x, z):
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], .02, BETON, 0); gmark(x - 7, z - 7, x + 7, z + 7, 0)
    box((x, 5.0, z - 1.8), (12.6, .75, 8.4), SIVA, 22); block.append([x - 6.3, z - 6, x + 6.3, z + 2.4, 4.6, 5.4]); block.append([x - 6.4, z + 5, x + 6.4, z + 6.9, 0, 3.5])
    for s in (-1, 1): box((x, 5.0, z - 1.8 + s * 4.22), (12.64, .5, .05), SIVA, 18); box((x + s * 6.32, 5.0, z - 1.8), (.05, .5, 8.4), SIVA, 18)
    picture("tabela", V(x + 2.9, 0, z - 6.06), V(-1, 0, 0), 5.8, 4.64, 5.36, 25, 2, 16)
    for a in (-3.2, 3.2):
        box((x + a, .11, z - 1.8), (1.3, .2, 5.2), BETON, 10); solid.append([x + a - .65, z - 4.4, x + a + .65, z + .8])
        for b in (-1.9, 1.9): box((x + a, 2.4, z - 1.8 + b), (.34, 4.6, .34), SIVA, 22); 
        for b in (-.75, .75):
            box((x + a, 1.05, z - 1.8 + b), (.62, 1.7, .9), SIVA, 22); box((x + a, 1.95, z - 1.8 + b), (.66, .34, .94), SIVA, 18)
            for s in (-1, 1): box((x + a + s * .32, 1.45, z - 1.8 + b), (.02, .4, .6), SIVA, 16); tube(V(x + a + s * .36, 1.2, z - 1.8 + b - .3), V(x + a + s * .36, .5, z - 1.8 + b + .1), .025, SIVA, 16, 5)
    for a in (-3, 0, 3): B("isik").q(*[V(x + a + p, 4.61, z - 1.8 + q) for p, q in ((-.6, -.6), (.6, -.6), (.6, .6), (-.6, .6))], [(0, 0), (1, 0), (1, 1), (0, 1)])
    X0, X1, Z0, Z1 = x - 6.4, x + 6.4, z + 3.4, z + 6.9; solid.append([X0, Z0, X1, Z1]); u = V(-1, 0, 0); o = V(X1, 0, Z0)
    wall(o, u, 1.2, 0, 3.5, SIVA, 22); wall(o + u * 11.6, u, 1.2, 0, 3.5, SIVA, 22); wall(o + u * 1.2, u, 10.4, 3.1, 3.5, SIVA, 22)
    b = o + u * 1.2 + V(0, 0, 1.9)
    for i in range(3): picture("raf", b + u * i * 10.4 / 3, u, 10.4 / 3, 0, 3.1, [0, 1, 0][i], 4, 2)
    q = o + u * 1.2; B("yuzey").q(b, q, q + UP * 3.1, b + UP * 3.1, [(0, 0), (1, 0), (1, 1), (0, 1)], SIVA, 22); q = q + u * 10.4; bb = b + u * 10.4; B("yuzey").q(q, bb, bb + UP * 3.1, q + UP * 3.1, [(0, 0), (1, 0), (1, 1), (0, 1)], SIVA, 22)
    f = o + u * 1.2; B("isik").q(*[p + UP * 3.1 for p in (b, b + u * 10.4, f + u * 10.4, f)], [(0, 0), (1, 0), (1, 1), (0, 1)]); flat(x - 5.2, Z0, x + 5.2, Z0 + 1.9, .05, MERMER)
    B("vitrin").q(f, f + u * 10.4, f + u * 10.4 + UP * 3.1, f + UP * 3.1, [(0, 0), (10.4, 0), (10.4, 3.1), (0, 3.1)])
    for i in range(6): box(f + u * i * 2.08 + UP * 1.55, (.08, 3.1, .08), SIVA, 17)
    picture("tabela", V(x + 1.8, 0, Z0 - .06), u, 3.6, 3.08, 3.52, 28, 2, 16)
    for oo, uu, W in ((V(X1, 0, Z1), V(0, 0, -1), 3.5), (V(X0, 0, Z1), V(1, 0, 0), 12.8), (V(X0, 0, Z0), V(0, 0, 1), 3.5)): wall(oo, uu, W, 0, 3.5, SIVA, 22)
    flat(X0, Z0, X1, Z1, 3.5, CAKIL, 11); box((x, 3.55, Z0), (12.8, .2, .2), SIVA, 18)

def wash(x, z):
    """Oto yıkama: kuzeye bakan üç kabin, ortası oyuncunun."""
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], .02, BETON, 11); gmark(x - 7, z - 7, x + 7, z + 7, 0)
    Z0, Z1 = z - 3.4, z + 4.2
    for i in range(4):
        a = x - 6.75 + i * 4.5; box((a, 1.5, (Z0 + Z1) / 2), (.22, 3.0, Z1 - Z0), MOZAIK, 0, skip="d"); solid.append([a - .11, Z0, a + .11, Z1]); box((a, 1.0, (Z0 + Z1) / 2), (.24, .28, Z1 - Z0 + .02), SIVA, 19)
    wall(V(x + 6.75, 0, Z1), V(-1, 0, 0), 13.5, 0, 3.0, MOZAIK, 0); wall(V(x - 6.75, 0, Z1 + .2), V(1, 0, 0), 13.5, 0, 3.0, SIVA, 11); solid.append([x - 6.75, Z1, x + 6.75, Z1 + .2])
    box((x, 3.35, (Z0 + Z1) / 2 - .3), (14, .7, Z1 - Z0 + 1.2), SIVA, 22); box((x, 3.35, Z0 - .93), (14.04, .46, .06), SIVA, 19)
    block.append([x - 7, Z0 - .9, x + 7, Z1 + .3, 3, 3.7])
    picture("tabela", V(x + 2.6, 0, Z0 - .97), V(-1, 0, 0), 5.2, 3.03, 3.68, 26, 2, 16)
    for i in range(3):
        c = x - 4.5 + i * 4.5; box((c, .025, (Z0 + Z1) / 2), (.5, .02, 5), SIVA, 16)
        B("isik").q(*[V(c + p, 2.99, z + .4 + q) for p, q in ((-.25, -2), (.25, -2), (.25, 2), (-.25, 2))], [(0, 0), (1, 0), (1, 1), (0, 1)])
        box((c + 1.95, 1.3, Z0 + 1.2), (.24, 1.3, .5), SIVA, 21); tube(V(c + 1.85, 1.4, Z0 + 1.2), V(c + 1.75, .3, Z0 + 1.9), .025, SIVA, 16, 5); tube(V(c + 1.75, .3, Z0 + 1.9), V(c + 1.85, 1.9, Z0 + 2.2), .025, SIVA, 16, 5)

def depot(x, z):
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], .02, BETON, 11); gmark(x - 7, z - 7, x + 7, z + 7, 0)
    X0, X1, Z0, Z1 = x - .6, x + 6.8, z - 6.9, z + 6.9; solid.append([X0, Z0, X1, Z1]); block.append([X0, Z0, X1, Z1, 0, 4.4]); o = V(X0, 0, Z0); u = V(0, 0, 1); n = V(-1, 0, 0)
    for i in range(4):
        q = o + u * i * 3.45; cell_wall(q, u, 3.45, 0, 4.4, BETON, 0, [(.35, 0, 2.75, 3.0)])
        for k in range(12): box(q + u * 1.725 - n * .18 + UP * (3.0 * (k + .5) / 12), (.06, .235, 2.75), SIVA, 21, skip="ef")
    for oo, uu, W in ((V(X1, 0, Z1), V(0, 0, -1), 13.8), (V(X1, 0, Z0), V(-1, 0, 0), 7.4), (V(X0, 0, Z1), V(1, 0, 0), 7.4)): wall(oo, uu, W, 0, 4.4, BETON, 0)
    flat(X0 - .3, Z0, X1, Z1, 4.4, CAKIL, 11); box((X0 - .1, 4.5, z), (.4, .35, 14), SIVA, 17)
    picture("tabela", V(X0 - .06, 0, z - 3.2), u, 6.4, 3.3, 4.1, 27, 2, 16)

def slab(x, z, l, t):
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], .02, l, t); gmark(x - 7, z - 7, x + 7, z + 7, 0)

def shell(x, z, X0, X1, Z0, Z1, h, l, t, holes, depth):
    """Güneye bakan, önü açık dükkân: delikli ön duvar, içeride zemin, raflar ve lamba."""
    u = V(1, 0, 0); o = V(X0, 0, Z1); e = 0; W = X1 - X0
    solid.append([X0, Z0, X1, Z1]); block.append([X0, Z0, X1, Z1, 0, h])
    for i, (a, w, hh) in enumerate(holes):
        b = (a + w + holes[i + 1][0]) / 2 if i < len(holes) - 1 else W
        cell_wall(o + u * e, u, b - e, 0, h, l, t, [(a - e, 0, w, hh)]); e = b
        for s in (0, w): box(o + u * (a + s) + UP * hh / 2 + V(0, 0, -.12), (.16, hh, .3), SIVA, 17)
        box(o + u * (a + w / 2) + UP * hh + V(0, 0, -.12), (w + .16, .2, .3), SIVA, 17)
    for oo, uu, ww in ((V(X1, 0, Z1), V(0, 0, -1), Z1 - Z0), (V(X1, 0, Z0), V(-1, 0, 0), W), (V(X0, 0, Z0), V(0, 0, 1), Z1 - Z0)): wall(oo, uu, ww, 0, h, l, t)
    roof(X0, X1, Z0, Z1, h, {"roof": "duz", "trim": 17, "t": 11})
    zb = Z1 - depth; top = max(q[2] for q in holes) + .15
    wall(V(X0 + .1, 0, zb), u, W - .2, 0, top, SIVA, 10); wall(V(X0 + .15, 0, Z1), V(0, 0, -1), depth, 0, top, SIVA, 10); wall(V(X1 - .15, 0, zb), V(0, 0, 1), depth, 0, top, SIVA, 10)
    flat(X0, zb, X1, Z1 - .2, .035, BETON, 11); flat(X0, zb, X1, Z1 - .2, top, SIVA, 22, down=True)
    return zb, top

def lamp(x, z, y, w, d): B("isik").q(V(x - w, y, z - d), V(x + w, y, z - d), V(x + w, y, z + d), V(x - w, y, z + d), [(0, 0), (1, 0), (1, 1), (0, 1)])

def lift(x, z):
    for s in (-1, 1):
        box((x + s * 1.45, 1.35, z), (.28, 2.7, .34), SIVA, 21); box((x + s * 1.45, .08, z), (.6, .1, .8), SIVA, 16)
        for q in (-.7, .7): tube(V(x + s * 1.35, .22, z), V(x + s * .5, .22, z + q), .05, SIVA, 16, 5)
    box((x, 2.72, z), (3.1, .12, .2), SIVA, 21)

def mechanic(x, z):
    slab(x, z, BETON, 11); X0, X1, Z0, Z1 = x - 6.9, x + 6.9, z - 6.9, z + .6; h = 5.2
    zb, top = shell(x, z, X0, X1, Z0, Z1, h, ESKI, 7, [(.7, 5.8, 3.7), (7.3, 5.8, 3.7)], 6.2)
    u = V(1, 0, 0)
    for i in range(5): picture("raf", V(X0 + .5 + i * 2.58, 0, zb + .04), u, 2.5, .9, 2.9, 3, 4, 2)
    box((x, .45, zb + .5), (12.4, .9, .8), SIVA, 16); box((x, .93, zb + .5), (12.5, .06, .86), SIVA, 13)
    for s in (-1, 1): lamp(x + s * 3.3, z - 2.4, top - .02, .3, 1.8)
    lift(x + 3.3, z - 2.6)
    box((x, 4.55, Z1 + .1), (10.2, 1.15, .16), SIVA, 16); picture("tabela", V(x - 4.5, 0, Z1 + .19), u, 9.0, 4.0, 5.1, 29, 2, 16)
    for a, b in ((-6.4, 1.3), (-5.7, 1.2), (6.3, 1.2)): put("lastik", x + a, .02, z + b, a)
    post(x - 6.1, z + 1.2, .8); post(x + 6.3, z + 1.2, .5)
    put("kutu", x, .02, Z1 + .55, 0); post(x, Z1 + .55, .5)

def expert(x, z):
    slab(x, z, BETON, 10); X0, X1, Z0, Z1 = x - 6.9, x + 6.9, z - 6.9, z + .6; h = 4.9
    zb, top = shell(x, z, X0, X1, Z0, Z1, h, SIVA, 22, [(.7, 7.0, 3.5), (8.5, 4.6, 2.9)], 6.0); u = V(1, 0, 0)
    wall(V(x + 1.1, 0, zb), V(0, 0, 1), 6.0, 0, top, SIVA, 22); wall(V(x + 1.3, 0, Z1), V(0, 0, -1), 6.0, 0, top, SIVA, 22)
    for i in range(2): picture("raf", V(X0 + .5 + i * 3.3, 0, zb + .04), u, 3.2, .9, 2.7, 7, 4, 2)
    box((x - 2.8, .02, z - 2.4), (3.4, .05, 5.0), SIVA, 16)
    for s in (-.85, .85): box((x - 2.8 + s, .09, z - 2.4), (.5, .1, 4.6), SIVA, 21)   # fren test silindirleri
    lamp(x - 2.8, z - 2.4, top - .02, .35, 2); lamp(x + 4, z - 2, top - .02, .6, .6)
    f = V(X0 + 8.5, 0, Z1 - .08); B("vitrin").q(f, f + u * 4.6, f + u * 4.6 + UP * 2.9, f + UP * 2.9, [(0, 0), (4.6, 0), (4.6, 2.9), (0, 2.9)])
    for i in range(4): box(f + u * i * 4.6 / 3 + UP * 1.45, (.07, 2.9, .07), SIVA, 17)
    box((x + 4.2, .5, zb + 2.4), (2.4, 1.0, .7), SIVA, 8); picture("raf", V(x + 2.2, 0, zb + .05), u, 4.0, .6, 2.5, 4, 4, 2)
    box((x, 4.25, Z1 + .1), (13.8, .95, .16), SIVA, 19); picture("tabela", V(x - 3.5, 0, Z1 + .19), u, 7.0, 3.82, 4.68, 30, 2, 16)
    for s in (-3.2, 3.2): box((x + s, .026, z + 4.4), (.1, .012, 4.6), SIVA, 21)

def scrap(x, z):
    slab(x, z, CAKIL, 13); F = 2.5
    def fence(x0, z0, x1, z1):
        n = max(1, int(round((abs(x1 - x0) + abs(z1 - z0)) / 1.1)))
        for i in range(n):
            a, b = x0 + (x1 - x0) * (i + .5) / n, z0 + (z1 - z0) * (i + .5) / n; hh = F + R.uniform(-.15, .15)
            box((a, hh / 2, b), (abs(x1 - x0) / n + .02 or .1, hh, .08) if x0 != x1 else (.08, hh, abs(z1 - z0) / n + .02), SIVA, R.choice([23, 18, 17, 11, 23, 9]), skip="d")
        solid.append([min(x0, x1) - .1, min(z0, z1) - .1, max(x0, x1) + .1, max(z0, z1) + .1])
    fence(x - 6.8, z - 6.8, x + 6.8, z - 6.8); fence(x - 6.8, z - 6.8, x - 6.8, z + 6.6); fence(x + 6.8, z - 6.8, x + 6.8, z + 6.6)
    fence(x - 6.8, z + 6.6, x - 3.9, z + 6.6); fence(x + 3.9, z + 6.6, x + 6.8, z + 6.6)
    for s in (-1, 1): box((x + s * 3.9, 2.2, z + 6.6), (.22, 4.4, .22), SIVA, 17)
    box((x, 4.1, z + 6.6), (8.0, 1.0, .14), SIVA, 16); picture("tabela", V(x - 3.7, 0, z + 6.69), V(1, 0, 0), 7.4, 3.64, 4.56, 31, 2, 16)
    # baraka
    a, b = x - 4.6, z - 5.2; box((a, 1.25, b), (3.6, 2.5, 2.6), SIVA, 13, skip="d"); box((a, 2.56, b), (4.0, .1, 3.0), SIVA, 23); picture("pencere", V(a - 1.4, 0, b + 1.32), V(1, 0, 0), .9, 0, 2.1, 13, 8, 2); picture("pencere", V(a + .1, 0, b + 1.32), V(1, 0, 0), 1.2, .9, 2.0, 3, 8, 2)
    solid.append([a - 1.8, b - 1.3, a + 1.8, b + 1.3]); block.append([a - 1.8, b - 1.3, a + 1.8, b + 1.3, 0, 2.6])
    # preslenmiş araba balyaları
    for i in range(4):
        for k in range(3 if i < 3 else 2):
            c = (x - .9 + i * 2.0 + R.uniform(-.1, .1), .42 + k * .8, z - 5.6 + R.uniform(-.12, .12)); t0 = R.choice([18, 19, 21, 23, 9, 20, 22, 16])
            box(c, (1.75, .78, 1.35), ESKI, t0, R.uniform(-.09, .09))
            for q in range(5): box((c[0] + R.uniform(-.7, .7), c[1] + R.uniform(-.3, .3), c[2] + .68), (R.uniform(.2, .7), R.uniform(.05, .18), .1), ESKI, R.choice([16, 17, 23, t0]), R.uniform(-.3, .3))
    solid.append([x - 1.9, z - 6.5, x + 6.2, z - 4.8]); block.append([x - 1.9, z - 6.3, x + 6.0, z - 4.9, 0, 2.4])
    for i in range(6): put("lastik", x - 6.0 + (i % 3) * .75, .02, z - 1.6 - (i // 3) * .8, i)
    solid.append([x - 6.5, z - 2.9, x - 4.0, z - 1.1])
    tube(V(x + 5.9, 0, z - 3.4), V(x + 5.9, 5.6, z - 3.4), .16, SIVA, 21, 8); tube(V(x + 5.9, 5.4, z - 3.4), V(x + 2.2, 4.9, z - 4.6), .1, SIVA, 21, 6); tube(V(x + 2.2, 4.9, z - 4.6), V(x + 2.2, 3.3, z - 4.6), .02, SIVA, 16, 4); post(x + 5.9, z - 3.4, .3)

def parts_shop(x, z):
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .002, PARKE)
    X0, X1, Z0, Z1 = x - 6.6, x + 6.6, z - 6.0, z + 3.4; h = 4.7; u = V(1, 0, 0); n = V(0, 0, 1); o = V(X0, H, Z1)
    solid.append([X0, Z0, X1, Z1]); block.append([X0, Z0, X1, Z1, 0, h + H])
    wall(o, u, 1.1, 0, h, TUGLA, 0); wall(o + u * 12.1, u, 1.1, 0, h, TUGLA, 0); wall(o + u * 1.1, u, 11.0, 3.45, h, TUGLA, 0)
    for i in range(2): shop(o, u, n, 1.1 + i * 5.5, 5.5, 3.45, 8)
    for oo, uu, W in ((V(X1, H, Z1), V(0, 0, -1), Z1 - Z0), (V(X1, H, Z0), V(-1, 0, 0), 13.2), (V(X0, H, Z0), V(0, 0, 1), Z1 - Z0)): wall(oo, uu, W, 0, h, TUGLA, 0)
    roof(X0, X1, Z0, Z1, h + H, {"roof": "duz", "trim": 17, "t": 11})
    box((x, h + H + .55, Z1 - .2), (9.8, 1.25, .2), SIVA, 16); picture("tabela", V(x - 4.7, 0, Z1 - .09), u, 9.4, h + H - .02, h + H + 1.15, 8, 2, 16)
    for a in (-5.9, -5.1, 5.6): put("lastik", x + a, H, Z1 + .8, a); post(x + a, Z1 + .8, .45)

def bank(x, z):
    poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .002, PLAKA, 0)
    X0, X1, Z0, Z1 = x - 6.4, x + 6.4, z - 6.0, z + 2.4; h = 6.4; u = V(1, 0, 0); o = V(X0, H, Z1)
    solid.append([X0, Z0, X1, Z1 + 1.5]); block.append([X0, Z0, X1, Z1 + 1.4, 0, h + H])
    cell_wall(o, u, 4.4, 0, h, MERMER, 0, [(.7, .7, 3.0, 2.6)]); cell_wall(o + u * 4.4, u, 4.0, 0, h, MERMER, 0, [(.5, 0, 3.0, 3.3)]); cell_wall(o + u * 8.4, u, 4.4, 0, h, MERMER, 0, [(.7, .7, 3.0, 2.6)])
    for a, y, c in ((.7, .7, 0), (9.1, .7, 5)): picture("pencere", o + u * a - V(0, 0, .2), u, 3.0, y, y + 2.6, c, 8, 2)
    q = o + u * 4.9 - V(0, 0, 1.2); picture("raf", q, u, 3.0, 0, 3.3, 2, 4, 2); f = o + u * 4.9 - V(0, 0, .1); B("vitrin").q(f, f + u * 3, f + u * 3 + UP * 3.3, f + UP * 3.3, [(0, 0), (3, 0), (3, 3.3), (0, 3.3)])
    for i in range(3): box(f + u * i * 1.5 + UP * 1.65, (.08, 3.3, .08), SIVA, 16)
    lamp(x, Z1 - .7, H + 3.29, 1.4, .4)
    for a in (-6.0, -2.3, 2.3, 6.0): tube(V(x + a, H, Z1 + 1.1), V(x + a, H + 4.4, Z1 + 1.1), .27, MERMER, 0, 12, .23); box((x + a, H + .1, Z1 + 1.1), (.75, .2, .75), MERMER, 10); box((x + a, H + 4.45, Z1 + 1.1), (.7, .16, .7), MERMER, 10)
    box((x, H + 5.1, Z1 + .75), (13.2, 1.15, 1.5), MERMER, 10); picture("tabela", V(x - 4.2, 0, Z1 + 1.52), u, 8.4, H + 4.6, H + 5.62, 23, 2, 16)
    for oo, uu, W in ((V(X1, H, Z1), V(0, 0, -1), Z1 - Z0), (V(X1, H, Z0), V(-1, 0, 0), 12.8), (V(X0, H, Z0), V(0, 0, 1), Z1 - Z0)): wall(oo, uu, W, 0, h, GRANIT, 0)
    roof(X0, X1, Z0, Z1, h + H, {"roof": "duz", "trim": 10, "t": 10})
    box((x + 4.6, H + .95, Z1 + .3), (.9, 1.9, .6), SIVA, 19); box((x + 4.6, H + 1.3, Z1 + .61), (.6, .45, .02), SIVA, 16)   # bankamatik
    for a in (-5.2, 5.2): put("cali", x + a, H, z + 5.2, a, 1.0)

def far_block(x, z, w, d, floors, look):
    fh = 2.95
    for o, u, n, W in ((V(x + w / 2, 0, z + d / 2), V(0, 0, -1), V(1, 0, 0), d), (V(x + w / 2, 0, z - d / 2), V(-1, 0, 0), V(0, 0, -1), w), (V(x - w / 2, 0, z - d / 2), V(0, 0, 1), V(-1, 0, 0), d), (V(x - w / 2, 0, z + d / 2), V(1, 0, 0), V(0, 0, 1), w)):
        mid = (o + u * W / 2)
        if n @ (V(0, 0, 0) - mid) < 0: continue   # yalnız mahalleye bakan yüzler
        facade(o, u, n, W, 0, floors, fh, SIVA, look["t"], look, lod=1)
    look = dict(look); roof(x - w / 2, x + w / 2, z - d / 2, z + d / 2, floors * fh, look)

# --- Kur ---
for r in range(ROWS):
    for c in range(COLS):
        cur = (c // 4, r // 4); k = TOWN[r][c]; x, z = (c - 6) * T, (r - 7) * T
        touch = any(road(c + s[1], r + s[2]) for s in SIDES)
        ring = r < 12 and (c in (0, 1, 11, 12) or r in (0, 1))
        if k == "#": road_tile(c, r); furniture(c, r)
        elif k == "G": garage(x, z)
        elif k == "S": station(x, z)
        elif k == "W": wash(x, z)
        elif k == "D": depot(x, z)
        elif k in "MXHYB": {"M": mechanic, "X": expert, "H": scrap, "Y": parts_shop, "B": bank}[k](x, z)
        elif k in "abcd" or (ring and touch and (c * 7 + r * 3) % 5 != 0):
            poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .002, PARKE); lot(c, r)
        elif touch or r >= 12: park(c, r, k)
        else:
            poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .01, CIM); far_block(x + R.uniform(-1, 1), z + R.uniform(-1, 1), 11, 11, R.choice([4, 5, 6, 7]), new_look()); solid.append([x - 6, z - 6, x + 6, z + 6])
cur = ("uzak", 0)
for i in range(74):   # arka mahalle: yamaçta yükselen bloklar
    a = -math.pi * 1.06 + i * (math.pi * 1.12) / 73; rr = R.uniform(0, 1); x = math.cos(a) * (124 + rr * 80); z = math.sin(a) * (134 + rr * 80) + 4
    if z > 100: continue
    far_block(x, z, R.uniform(11, 17), R.uniform(11, 15), R.randint(5, 10), new_look())
def hills(cx, cz, r0, r1, a0, a1, hgt, seed, l=CIM, n=60):
    f = lambda a, k: hgt * k * (.55 + .28 * math.sin(a * 5 + seed) + .17 * math.sin(a * 13 + seed * 2) + .08 * math.sin(a * 31))
    P = lambda i, j: V(cx + math.cos(a0 + (a1 - a0) * i / n) * (r0 + (r1 - r0) * j / 4), -1.2 + f(a0 + (a1 - a0) * i / n, [0, .42, .72, .92, 1][j]), cz + math.sin(a0 + (a1 - a0) * i / n) * (r0 + (r1 - r0) * j / 4))
    for i in range(n):
        for j in range(4):
            q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]
            if np.cross(q[1] - q[0], q[3] - q[0])[1] < 0: q = [q[1], q[0], q[3], q[2]]
            B("yuzey").q(*q, [(p[0] / 9, p[2] / 9) for p in q], l, 15)
cur = ("tepe", 0)
hills(0, 0, 200, 330, -math.pi * 1.08, math.pi * .08, 62, 1.3); hills(0, 0, 470, 640, math.pi * .16, math.pi * .84, 66, 4.1)
for i in range(46):   # karşı kıyı
    a = math.pi * (.2 + .6 * i / 45); rr = R.uniform(476, 520); far_block(math.cos(a) * rr, math.sin(a) * rr, R.uniform(12, 22), 12, R.randint(3, 7), new_look())
for s in solid: gmark(s[0], s[1], s[2], s[3], 2)
# Rıhtım
cur = ("sahil", 0)
for i in range(13):
    x = (i - 6) * T; wall(V(x - 7, 0, 105), V(1, 0, 0), 14, -2.0, H, GRANIT, 0); box((x, H + .05, 104.8), (14, .16, .5), BETON, 10, skip="d")
    for k in (-1, 1): B("demir").q(*[V(x + p, y + H, 104.6) for p, y in (((-7, 0), (7, 0), (7, 1), (-7, 1)) if k > 0 else ((7, 0), (-7, 0), (-7, 1), (7, 1)))], [(0, 0), (14, 0), (14, 1), (0, 1)], 0, 2)
# Trafik lambaları
sig = []
for c, r in LIGHTS:
    x, z = (c - 6) * T, (r - 7) * T
    for s in SIDES:
        if road(c + s[1], r + s[2]):
            d = s[0]; right = V(d[2], 0, -d[0]); p = V(x, H, z) + d * 9.75 + right * 5.65   # gelen araca göre sağ kaldırım
            sig.append([c, r, round(float(p[0]), 2), round(float(p[2]), 2), int(d[0]), int(d[2])]); post(p[0], p[2], .12)

# --- Blender'a aktar, ışığı pişir ---
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = SPP; sc.cycles.max_bounces = 4; sc.cycles.diffuse_bounces = 3; sc.cycles.use_denoising = False
keys = [k for k in chunks if chunks[k].p]
P = np.concatenate([np.array(chunks[k].p) for k in keys]); LT = np.concatenate([np.array(chunks[k].lt) for k in keys]); UV = np.concatenate([np.array(chunks[k].uv, float) for k in keys])
cid = np.concatenate([np.full(len(chunks[k].p), i) for i, k in enumerate(keys)]); nq = len(P)
print("DÖRTGEN", nq, "yerleşim", {k: len(v) for k, v in place.items()}, flush=True)
MEAN = {ASF: (.12, .12, .12), ASF2: (.12, .12, .13), PARKE: (.24, .23, .21), PLAKA: (.2, .16, .12), BETON: (.33, .33, .27), SIVA: (.75, .75, .75), ESKI: (.5, .5, .47), TUGLA: (.2, .09, .07), KIREMIT: (.38, .12, .05), CIM: (.1, .13, .04), GRANIT: (.05, .05, .06), MOZAIK: (.7, .68, .6), MERMER: (.5, .4, .25), CAKIL: (.45, .37, .27)}
def mesh_of(pp, name, uv=None):
    me = bpy.data.meshes.new(name); n = len(pp); v = pp.reshape(-1, 3)
    co = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
    me.vertices.add(n * 4); me.vertices.foreach_set("co", co.ravel()); me.loops.add(n * 4); me.loops.foreach_set("vertex_index", np.arange(n * 4)); me.polygons.add(n); me.polygons.foreach_set("loop_start", np.arange(n) * 4)
    try: me.polygons.foreach_set("loop_total", np.full(n, 4))
    except Exception: pass
    me.update(calc_edges=True); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
name = np.array([MATS.index(k[1]) for k in keys])[cid]
glassy = np.isin(name, [MATS.index("vitrin"), MATS.index("demir")])
o = mesh_of(P[~glassy], "hepsi"); me = o.data
mm = name[~glassy]; lt = LT[~glassy]
alb = np.array([np.array(MEAN[int(l)]) * np.array(PAL[int(t)]) ** 2.2 if m in (0, 7) else (.25, .25, .25) if m == 1 else (.8, .8, .8) if m == 6 else (.35, .3, .25) for m, (l, t) in zip(mm, lt)])
at_ = me.color_attributes.new("alb", "FLOAT_COLOR", "CORNER"); at_.data.foreach_set("color", np.repeat(np.concatenate([alb, np.ones((len(alb), 1))], 1), 4, 0).astype("f").ravel())
def mat(n, emit=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial")
    if emit: e = t.nodes.new("ShaderNodeEmission"); e.inputs[1].default_value = emit
    else: e = t.nodes.new("ShaderNodeBsdfDiffuse"); a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "alb"; t.links.new(a.outputs[0], e.inputs[0])
    t.links.new(e.outputs[0], out.inputs[0]); return m
me.materials.append(mat("kat")); me.materials.append(mat("isik", 14)); me.polygons.foreach_set("material_index", (mm == MATS.index("isik")).astype("i"))
# Ağaç gölgesi: ışık hesabı için kaba taç
if "agac" in place:
    for x, y, z, a, s in place["agac"]:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=(x, -z, y + 4.9 * s)); q = bpy.context.object; q.scale = (2.5 * s, 2.5 * s, 2.0 * s); q.data.materials.append(bpy.data.materials.get("tac") or mat("tac"))
        c = q.data.color_attributes.new("alb", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", [.05, .09, .03, 1] * len(q.data.loops))
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (.80, .92, 1.0, 1)
sun = bpy.data.lights.new("s", "SUN"); sun.angle = .01; so = bpy.data.objects.new("s", sun); sc.collection.objects.link(so)
from mathutils import Vector
so.rotation_euler = Vector((SUN[0], -SUN[2], SUN[1])).to_track_quat("Z", "Y").to_euler()
def bake(ob, passes, wo, su, spp, target):
    bg.inputs[1].default_value = wo; sun.energy = su; sc.cycles.samples = spp
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type="DIFFUSE", pass_filter=passes, target=target, margin=4)
# 1) köşe ışığı: köşenin kendisi hep kuytuda kalır, o yüzden biraz içeriden ölçülür
Q = P[~glassy]; ctr = Q.mean(1, keepdims=True); dv = ctr - Q; ln = np.linalg.norm(dv, axis=2, keepdims=True); nn = np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0]); bad = np.linalg.norm(nn, axis=1) < 1e-9
nn[bad] = np.cross(Q[bad][:, 2] - Q[bad][:, 0], Q[bad][:, 3] - Q[bad][:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
ro = mesh_of(Q + dv * np.minimum(.3, .55 / np.maximum(ln, 1e-6)) + nn[:, None] * .015, "olcum"); rm = ro.data; ro.visible_diffuse = False; ro.visible_shadow = False
rm.color_attributes.new("alb", "FLOAT_COLOR", "CORNER").data.foreach_set("color", np.ones(len(rm.loops) * 4, "f")); rm.materials.append(bpy.data.materials["kat"])
ca = rm.color_attributes.new("isik", "FLOAT_COLOR", "CORNER"); rm.color_attributes.active_color = ca
def read():
    a = np.empty(len(rm.loops) * 4, "f"); rm.color_attributes["isik"].data.foreach_get("color", a); return a.reshape(-1, 4)[:, :3].copy()
import time; t0 = time.time()
bake(ro, {"DIRECT", "INDIRECT"}, 1.0, 0, SPP, "VERTEX_COLORS"); A = read(); print("gök", round(time.time() - t0), A.mean(0), flush=True)
bake(ro, {"INDIRECT"}, 0, 3.14159, SPP // 2, "VERTEX_COLORS"); S = read()
bake(ro, {"DIRECT"}, 0, 3.14159, 8, "VERTEX_COLORS"); D = read(); print("köşe bitti", round(time.time() - t0), flush=True)
bpy.data.objects.remove(ro)
# 2) zemin haritası
gsel = np.where(mm == MATS.index("zemin"))[0]; gp = P[~glassy][gsel]
G = 2048; X0, Z0, XW, ZW = -91.0, -105.0, 182.0, 210.0
plane = mesh_of(np.array([[(X0, H + .02, Z0 + ZW), (X0 + XW, H + .02, Z0 + ZW), (X0 + XW, H + .02, Z0), (X0, H + .02, Z0)]]), "duz"); plane.data.materials.append(mat("duz")); 
ga = plane.data.color_attributes.new("alb", "FLOAT_COLOR", "CORNER"); ga.data.foreach_set("color", [.2, .2, .2, 1] * 4)
uvl = plane.data.uv_layers.new(name="u"); uvl.data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
nd = plane.data.materials[0].node_tree; tn = nd.nodes.new("ShaderNodeTexImage"); nd.nodes.active = tn
def gi_(n): i = bpy.data.images.new("z%d" % n, n, n, float_buffer=True); tn.image = i; return i
def ri():
    i = tn.image; n = i.size[0]; a = np.empty(n * n * 4, "f"); i.pixels.foreach_get(a); a = a.reshape(n, n, 4)[::-1, :, :3]; return np.repeat(np.repeat(a, G // n, 0), G // n, 1)
gi_(1024)
bake(plane, {"DIRECT", "INDIRECT"}, 1.0, 0, max(16, SPP // 3), "IMAGE_TEXTURES"); gA = ri()
bake(plane, {"INDIRECT"}, 0, 3.14159, max(8, SPP // 6), "IMAGE_TEXTURES"); gS = ri()
gi_(G); bake(plane, {"DIRECT"}, 0, 3.14159, 4, "IMAGE_TEXTURES"); gD = ri(); print("zemin bitti", round(time.time() - t0), flush=True)
from PIL import Image, ImageFilter
SB = 1.6   # güneşten seken ışığın gücü
enc = lambda e: np.sqrt(np.clip(e * .6, 0, 1))
gE = enc(gA + gS * SB)
Image.fromarray((gE * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2.4)).resize((1024, 1024), Image.LANCZOS).save(OUT + "/isik.jpg", quality=93)
Image.fromarray((np.clip(gD.mean(2) / SUN[1], 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.7)).save(OUT + "/golge.jpg", quality=90)
# 3) parçaları yaz
N_ = np.cross(P[~glassy][:, 1] - P[~glassy][:, 0], P[~glassy][:, 2] - P[~glassy][:, 0]); N_ /= np.maximum(np.linalg.norm(N_, axis=1, keepdims=True), 1e-9)
nl = np.repeat(np.maximum(N_ @ SUN, .05), 4)
E = np.maximum(A + S * SB, .03)
key = np.round(np.concatenate([P[~glassy].reshape(-1, 3), np.repeat(N_, 4, 0)], 1), 2)   # aynı köşeler aynı ışık
_, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); cnt = np.bincount(inv); E = np.stack([np.bincount(inv, E[:, i])[inv] / cnt[inv] for i in range(3)], 1)
C = np.full((nq * 4, 4), .5); idx = np.repeat(~glassy, 4); C[idx] = np.concatenate([enc(E), np.clip(D.mean(1) / nl, 0, 1)[:, None]], 1)
for x in list(bpy.data.objects): bpy.data.objects.remove(x)
mats = {m: bpy.data.materials.new(m) for m in MATS}
for m in mats.values(): m.use_nodes = True
groups = {}
for i, k in enumerate(keys): groups.setdefault(k[0], []).append(i)
for g, ids in groups.items():
    f = np.isin(cid, ids); ob = mesh_of(P[f], "p_%s_%s" % g); me = ob.data; sel = np.repeat(f, 4)
    for ln, a in (("u", UV[f].reshape(-1, 2) * [1, -1] + [0, 1]), ("k", np.repeat(LT[f], 4, 0) * [1, -1] + [0, 1])): l = me.uv_layers.new(name=ln); l.data.foreach_set("uv", a.astype("f").ravel())
    ca = me.color_attributes.new("c", "FLOAT_COLOR", "CORNER"); ca.data.foreach_set("color", C[sel].astype("f").ravel()); me.color_attributes.active_color = ca
    used = sorted(set(name[f])); [me.materials.append(mats[MATS[u]]) for u in used]; me.polygons.foreach_set("material_index", np.searchsorted(used, name[f]).astype("i"))
bpy.ops.export_scene.gltf(filepath=OUT + "/mahalle.glb", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT")
import io, base64
bio = io.BytesIO(); Image.fromarray(grid).save(bio, "PNG", optimize=True)
J = lambda v: json.dumps(v, separators=(",", ":"))
open(OUT + "/town_data.gd", "w", encoding="utf8").write("""class_name TownData
## tools/make_town.py üretir, elle değiştirilmez.
const N := %d
## PNG: 0 asfalt, 1 kaldırım ya da çim, 2 engel.
const GRID := "%s"
## Eşya -> [x, y, z, dönüş, boy]
const PLACES := %s
const POSTS := %s
## Trafik lambası: [sütun, satır, x, z, geliş yönü x, z]
const SIGNALS := %s
## Canlı gölge kutuları: [x0, z0, x1, z1, y0, y1]
const BLOCKS := %s
""" % (GR, base64.b64encode(bio.getvalue()).decode(), J(place), J(posts), J(sig), J([[round(float(v), 2) for v in b] for b in block])))
print("BİTTİ", os.path.getsize(OUT + "/mahalle.glb") // 1024, "KB", round(time.time() - t0), "sn", flush=True)
