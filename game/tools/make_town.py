"""Mahalleyi kurar, ışığını pişirir, GLB + yerleşim dosyalarını yazar. Harita scripts/world.gd içindeki TOWN'dur.
python -I tools/make_town.py <hedef klasör> [örnek sayısı]"""
import bpy, sys, os, re, json, math, random
import numpy as np
OUT = sys.argv[1]; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 96
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.environ.get("HARITA", HERE + "/../scripts/world.gd"), encoding="utf8").read()
TOWN = re.findall(r'"([^"]+)"', src.split("const TOWN := [")[1].split("]")[0])
PARKS = [[int(v) for v in m.split(",")] for m in re.findall(r"\[(\d+, \d+, \d+, -?\d+), \"", src)]
T = 14.0; K = 5.2; H = 0.15; ROWS, COLS = len(TOWN), len(TOWN[0])
OX, OY = [int(v) for v in re.search(r"ORIGIN := Vector2i\((\d+), (\d+)\)", src).groups()]; LOW = -0.08
CX, CZ = 14, 14   # eski mahallenin sol üst karesi
SUN = np.array([-0.52, 0.72, 0.46]); SUN = SUN / np.linalg.norm(SUN)   # güneşe doğru
R = random.Random(2727); Z = random.Random(34)   # Z: sonradan eklenen ayrıntılar; binaların yeri değişmesin
(ASF, ASF2, PARKE, PLAKA, BETON, SIVA, ESKI, TUGLA, KIREMIT, CIM, GRANIT, MOZAIK, MERMER, CAKIL, KUM, ORMAN, YAMA) = range(17)
SCALE = {ASF: 5.0, ASF2: 9.0, PARKE: 1.6, PLAKA: 2.4, BETON: 3.0, SIVA: 3.4, ESKI: 3.0, TUGLA: 1.5, KIREMIT: 1.8, CIM: 3.0, GRANIT: 1.6, MOZAIK: 1.4, MERMER: 1.8, CAKIL: 2.5, KUM: 4.0, ORMAN: 4.0, YAMA: 1.0}
# Boya paleti: shader ile aynı sıra (sehir.gdshader)
PAL = [(1, 1, 1), (.93, .88, .76), (.89, .82, .69), (.86, .76, .62), (.84, .69, .59), (.77, .60, .53), (.80, .84, .80), (.66, .74, .70), (.70, .78, .84), (.56, .64, .70), (.92, .90, .86), (.76, .74, .70),
       (.88, .78, .74), (.62, .58, .52), (.95, .92, .70), (.50, .52, .50), (.27, .28, .29), (.37, .38, .39), (.62, .20, .17), (.18, .38, .50), (.20, .38, .27), (.75, .52, .10), (.95, .95, .93), (.36, .22, .13), (.60, .625, .64), (0.40, 0.57, 0.59), (0.77, 0.60, 0.42), (0.77, 0.63, 0.60), (0.84, 0.74, 0.55), (0.51, 0.64, 0.72)]
WALLS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 10, 1, 2]

class Buf:
    def __init__(s): s.p, s.uv, s.lt, s.n = [], [], [], []
    def q(s, a, b, c, d, uv, l=0, t=0, n=None):
        s.p.append((a, b, c, d)); s.uv.append(uv); s.lt.append((l, t)); s.n.append(n)
MATS = ["yuzey", "pencere", "vitrin", "tabela", "raf", "demir", "boya", "zemin", "isik", "kule", "levha", "cami", "camicam", "kilise", "kilisecam"]
chunks = {}
cur = (0, 0)
def B(m):
    # Zemin ayrı durur: uzaktan da çizilir.
    k = ("z%d" % cur[0], cur[1]) if m in ("zemin", "boya", "kule") and isinstance(cur[0], int) else cur
    return chunks.setdefault((k, m), Buf())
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

def frame(o, u, n, x, y, w, h, t, hood):
    """Pencerenin çevresindeki kabartma pervaz; eski evlerde üstünde silme."""
    b, d = .13, .05; p = o + u * x + UP * y; X, Y = lambda a, c: p + u * a + UP * c, n * d
    f = lambda a, c, e, g: B("yuzey").q(a, c, e, g, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, t)
    f(X(-b, 0) + Y, X(0, 0) + Y, X(0, h) + Y, X(-b, h) + Y); f(X(w, 0) + Y, X(w + b, 0) + Y, X(w + b, h) + Y, X(w, h) + Y); f(X(-b, h) + Y, X(w + b, h) + Y, X(w + b, h + b) + Y, X(-b, h + b) + Y)
    f(X(-b, 0), X(-b, 0) + Y, X(-b, h + b) + Y, X(-b, h + b)); f(X(w + b, 0) + Y, X(w + b, 0), X(w + b, h + b), X(w + b, h + b) + Y)
    if hood: s = w + 2 * b + .16; box(X(w / 2, h + b + .05) + n * .08, (s, .1, .16) if abs(u[0]) > .5 else (.16, .1, s), SIVA, t)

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
    c4 = SHELF.get(s, 0); x0, v0 = c4 % 4 / 4, c4 // 4 / 2; uv = [(x0, v0 + .5), (x0 + .25, v0 + .5), (x0 + .25, v0), (x0, v0)]
    B("raf").q(p, b, b + top, p + top, uv); B("raf").q(b + u * w, p + u * w, p + u * w + top, b + u * w + top, uv)
    f(p + UP * .02, p + u * w + UP * .02, b + u * w + UP * .02, b + UP * .02, MERMER, 0)
    B("isik").q(b + top, b + u * w + top, p + u * w + top, p + top, [(0, 0), (1, 0), (1, 1), (0, 1)])
    fr = R.choice([16, 17, 22, 23])
    def bar(px, py, sx, sy): box(p + u * px + UP * py - n * 0.05, (sx if hz else .08, sy, .08 if hz else sx), SIVA, fr)
    for q in (0.04, w * 0.36, w * 0.68, w - 0.04): bar(q, g / 2, 0.08, g)
    bar(w / 2, g, w, 0.09); bar(w / 2, 0.16, w, 0.32)
    if sign is None and Z.random() < .13:   # kepenk inik
        for k in range(3): picture("pencere", p + u * w * k / 3 - n * .03, u, w / 3, .1, g, 9, 8, 2)
    else: B("vitrin").q(p - n * .05, p + u * w - n * .05, p + u * w - n * .05 + UP * g, p - n * .05 + UP * g, [(0, 0), (w, 0), (w, g), (0, g)])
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
            for i in range(bays): 
                x = i * bw + bw / 2 - .7; y = y0 + f * fh + .95
                if look["frame"]: a = o + u * (x - .13) + n * .06 + UP * y; B("yuzey").q(a, a + u * 1.66, a + u * 1.66 + UP * 1.58, a + UP * 1.58, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, look["trim"])
                opening(o, u, n, x, y, 1.4, 1.45, l, t, 4 + look["win"] % 4 if look["old"] else ((0, 1, 3, 0) if look["win"] % 4 else (2, 10, 8, 2))[(i * 5 + f * 3 + look["id"]) % 4], lod=1)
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
            if look["old"]: c = 4 + look["win"] % 4 if kinds[i] == "w" else 14
            elif kinds[i] == "w": c = (0, 1, 3, 9, 1, 0, 0, 3, 11 if look["win"] % 3 == 0 else 1, 0, 1, 9)[c] if look["win"] % 4 else (2, 10, 8, 2, 10, 2, 10, 8, 2, 10, 2, 10)[c]
            if look["frame"]: frame(q, u, n, x, y + by, w, h, look["trim"], look["old"] and kinds[i] == "w")
            opening(q, u, n, x, y + by, w, h, SIVA, look["trim"], c, sill=kinds[i] == "w")
            if kinds[i] == "b": balcony(q, u, n, .25, bw - .5, y, look["par"], look["rail"])
            elif R.random() < .16: 
                p = q + u * (bw / 2) + n * .02 + UP * (y + .18); put("klima", *p, math.atan2(n[0], n[2]))
        if look["band"]: box(o + u * W / 2 + n * .03 + UP * (y + .02), (W + .04 if abs(u[0]) > .5 else .1, .2, .1 if abs(u[0]) > .5 else W + .04), SIVA, look["trim"])

SIDES = [(V(1, 0, 0), 1, 0), (V(0, 0, -1), 0, -1), (V(-1, 0, 0), -1, 0), (V(0, 0, 1), 0, 1)]
def at(c, r): return TOWN[r][c] if 0 <= r < ROWS and 0 <= c < COLS else " "
def road(c, r): return at(c, r) in ("#", "=")
NATURE = "nhfs="
def low(c, r): return at(c, r) in NATURE and not (at(c, r) == "=" and not chain(c, r))
def chain(c, r): return at(c, r) == "=" and sum(road(c + q[1], r + q[2]) for q in SIDES) == 2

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
            tube(p + V(-.7, 1.5, -.5), p + V(.7, 1.5, -.5), .28, SIVA, 22, 16)
            B("yuzey").q(p + V(-.7, .5, .7), p + V(.7, .5, .7), p + V(.7, 1.3, -.2), p + V(-.7, 1.3, -.2), [(0, 0), (.5, 0), (.5, .5), (0, .5)], GRANIT, 19)
    for i in range(R.randrange(1, 4)):   # çanak anten
        p = V(R.uniform(x0 + 1, x1 - 1), y + (1.1 if look["roof"] != "kiremit" else 1.2), z1 - .4); tube(p - UP * 1.1, p, .025, SIVA, 17, 4); tube(p, p + V(.05, .06, .1), .05, SIVA, 11, 10, .38)

BID = 0
def new_look(style=None):
    k = look_base(style); k["l"] = SIVA if k["l"] == ESKI and Z.random() < .6 else k["l"]; old = Z.random() < .38 and k["l"] in (SIVA, ESKI); k.update(old=old, win=Z.randrange(100), frame=old or Z.random() < .4)
    if old: k.update(trim=Z.choice([22, 22, 10]), band=True, l=SIVA, t=Z.choice([25, 26, 27, 28, 29, 25, 27, 29, 8, 1, 4, 6]), roof="kiremit" if Z.random() < .7 else k["roof"], rail=Z.choice([1, 2]))
    return k
def look_base(style=None):
    global BID; BID += 1
    t = R.choice(WALLS); rl = R.choice([0, 0, 1, 1, 2])
    return {"id": BID, "t": t, "l": R.choices([SIVA, MOZAIK, TUGLA, ESKI], [12, 2, 1.6, .8])[0], "trim": R.choice([10, 22, 11, 1]), "rail": rl, "par": R.choice([t, t, 10, 18, 19]), "band": R.random() < .6, "sym": R.random() < .7,
            "balk": R.choice([[1, 0], [0, 1], [1, 0, 0], [0, 1, 1], [0], [1]]), "ww": R.choice([1.2, 1.35, 1.6]), "wh": R.choice([1.4, 1.5]), "roof": R.choices(["kiremit", "duz"], [1.5, 1])[0], "jut": R.choice([0, .7, .7, .9]), "base": R.choice([GRANIT, MERMER, MERMER, BETON])}

def dress(o, u, n, W, y0, y1, look, shops, k):
    """Cephenin sonradan takılanları: yağmur borusu, saçak silmesi, dikey tabela, sarmaşık."""
    hz = abs(u[0]) > .5
    if Z.random() < .7: a = o + u * (W - .16) + n * .08; tube(a + UP * y0, a + UP * y1, .05, SIVA, Z.choice([11, 17, look["t"]]), 5)
    if look["old"]: box(o + u * W / 2 + n * .09 + UP * (y1 - .14), (W + .1, .28, .2) if hz else (.2, .28, W + .1), SIVA, look["trim"])
    if shops and Z.random() < .4:
        s = Z.choice([3, 4, 5, 6, 10, 12, 14, 15, 17, 19, 21]); h = 3.4; w = h / 8; a = o + u * Z.choice([.35, W - .55]) + n * .28; b = y0 + .35; c = a + n * w / 2 + UP * (b + h / 2)
        box(c, (.12, h + .06, w + .06) if hz else (w + .06, h + .06, .12), SIVA, 17)
        x0 = (s % 2) / 2; v0 = (s // 2) / 16
        for q in (1, -1):   # yazı yukarıdan aşağı okunur
            p0 = a + u * .066 * q + (n * w if q < 0 else 0); p1 = a + u * .066 * q + (0 if q < 0 else n * w)
            p0, p1 = (p1, p0) if (np.cross(p1 - p0, UP) @ (u * q)) < 0 else (p0, p1)
            B("tabela").q(p0 + UP * b, p1 + UP * b, p1 + UP * (b + h), p0 + UP * (b + h), [(x0 + .5, v0 + 1 / 16), (x0 + .5, v0), (x0, v0), (x0, v0 + 1 / 16)])
    if look["old"] and Z.random() < .35:
        a = o + u * Z.choice([.3, W - .3]) + n * .12; y = .4
        while y < y1 - Z.uniform(.5, 3): put("cali", *(a + u * Z.uniform(-.35, .35) + UP * y), Z.uniform(0, 6), Z.uniform(.34, .6)); y += .42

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
        if kind in ("yol", "park"):
            facade(o, u, n, W, G, floors, fh, l, tl, look)
            if kind == "yol": dress(o, u, n, W, G, G + floors * fh, look, shops, k)
        elif kind == "arka": wall(o, u, W, G, G + floors * fh, SIVA, 11)
        else:
            m = TUGLA if look["id"] % 3 == 0 else SIVA
            wall(o, u, W, G, G + floors * fh, m, 0 if m == TUGLA else 11)
        if kind == "yol": tube(o + n * .07 + u * .12 + UP * H, o + n * .07 + u * .12 + UP * (G + floors * fh), .055, SIVA, 11, 5) if max(j) == 0 else None
    roof(U[0], U[1], U[2], U[3], G + floors * fh, look)
    st = R.getstate(); far_copy(U, G + floors * fh, floors, look, tl, [side[k][1] for k in range(4)]); R.setstate(st)

def far_copy(U, top, floors, look, tl, kinds):
    """Uzaktan görünen sade bina: düz duvar, resim pencere, düz çatı."""
    global cur
    keep = cur; cur = ("L%d" % cur[0], cur[1]); X0, X1, Z0, Z1 = U; fh = 2.95; y0 = top - floors * fh
    E = [(V(X1, 0, Z1), V(0, 0, -1), Z1 - Z0), (V(X1, 0, Z0), V(-1, 0, 0), X1 - X0), (V(X0, 0, Z0), V(0, 0, 1), Z1 - Z0), (V(X0, 0, Z1), V(1, 0, 0), X1 - X0)]
    for k in range(4):
        o, u, W = E[k]; wall(o, u, W, 0, y0, GRANIT, 11)
        if kinds[k] in ("kor", "arka"): wall(o, u, W, y0, top, SIVA, 11)
        else: facade(o, u, SIDES[k][0], W, y0, floors, fh, look["l"], tl, look, lod=1)
    if look["roof"] == "kiremit":
        e = .55; a, b, c, d = X0 - e, X1 + e, Z0 - e, Z1 + e; w, dd = b - a, d - c; h = min(w, dd) / 2 * .42; k = SCALE[KIREMIT]
        r0, r1 = (V(a + dd / 2, top + h, (c + d) / 2), V(b - dd / 2, top + h, (c + d) / 2)) if w >= dd else (V((a + b) / 2, top + h, c + w / 2), V((a + b) / 2, top + h, d - w / 2))
        q = [V(a, top, d), V(b, top, d), V(b, top, c), V(a, top, c)]
        for f in ([(q[0], q[1], r1, r0), (q[1], q[2], r1, r1), (q[2], q[3], r0, r1), (q[3], q[0], r0, r0)] if w >= dd else [(q[0], q[1], r1, r1), (q[1], q[2], r0, r1), (q[2], q[3], r0, r0), (q[3], q[0], r1, r0)]):
            B("yuzey").q(*f, [(p[0] / k, (p[2] + p[1]) / k) for p in f], KIREMIT, 0)
    else: flat(X0, Z0, X1, Z1, top + .5, CAKIL, 11)
    cur = keep

def lot(c, r):
    x, z = (c - OX) * T, (r - OY) * T; side = []
    for k in range(4):
        q = at(c + SIDES[k][1], r + SIDES[k][2])
        side.append([1.7, "yol"] if q in ("#", "=") else [0, "kor"] if q != " " and q in "abcdMXHYB" else [.9, "park"])
    roads = [k for k in range(4) if side[k][1] == "yol"]
    if roads:   # yolun karşı tarafındaki bitişik yüz avluya bakar
        k = (roads[0] + 2) % 4
        if side[k][1] == "kor": side[k] = [2.6, "arka"]
    x0, x1, z0, z1 = x - 7, x + 7, z - 7, z + 7
    busy = r - CZ in (5, 4, 6, 7, 8, 9, 10, 11) and 2 < c - CX < 10; new = not (0 <= c - CX < 13)
    fl = R.choice([4, 5, 5, 6, 7] if new else [2, 3, 3, 4, 4, 5]); shops = busy or R.random() < (.6 if new else .35)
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
    grid[max(0, f(z0, OY + .5)):max(0, f(z1, OY + .5)), max(0, f(x0, OX + .5)):max(0, f(x1, OX + .5))] = v
DRIVE = "GSWDMXHLIJp"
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
    x, z = (c - OX) * T, (r - OY) * T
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
    def patch(a, b, s, cell, turn=0):
        q = [(-s, s), (s, s), (s, -s), (-s, -s)]; uv = [(0, 1), (1, 1), (1, 0), (0, 0)]; uv = uv[turn:] + uv[:turn]
        B("zemin").q(*[V(x + a + e, .007, z + b + f) for e, f in q], [((cell % 2 + .01 + .98 * e) / 2, (cell // 2 + .01 + .98 * f) / 2) for e, f in uv], YAMA, 0)
    if Z.random() < .5: patch(Z.uniform(-3, 3), Z.uniform(-3, 3), .75, 0, Z.randrange(4))
    for _ in range(Z.choice([0, 1, 1, 2])): patch(Z.uniform(-4, 4), Z.uniform(-4, 4), Z.uniform(1.0, 1.9), Z.choice([2, 2, 3]), Z.randrange(4))
    if n == 2 and (op[(1, 0)] == op[(-1, 0)]):
        e = Z.choice([1, -1]); f = Z.uniform(-4, 4)
        if Z.random() < .5: patch(f, e * (K - .45), .45, 1, 1) if op[(1, 0)] else patch(e * (K - .45), f, .45, 1)
        A = (c, r + 1), (c, r - 1); A = A if op[(1, 0)] else ((c + 1, r), (c - 1, r))
        if all(at(*q) in "abcdMXHYB" for q in A) and Z.random() < .3:   # karşıdan karşıya kablolar
            dv_ = V(0, 0, 1) if op[(1, 0)] else V(1, 0, 0); al = V(1, 0, 0) if op[(1, 0)] else V(0, 0, 1)
            for m in range(Z.choice([1, 2, 3])):
                h0, h1 = Z.uniform(6.2, 9), Z.uniform(6.2, 9); a0 = V(x, 0, z) + al * Z.uniform(-5, 5); a1 = a0 + al * Z.uniform(-3, 3); P0 = a0 - dv_ * 8.6 + UP * h0; P1 = a1 + dv_ * 8.6 + UP * h1; last = P0
                for i in range(1, 9): t = i / 8; q = P0 + (P1 - P0) * t - UP * 2.4 * t * (1 - t); tube(last, q, .026, SIVA, 16, 3); last = q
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

LIGHTS = [(20, 19), (20, 22), (20, 16), (20, 25), (24, 19), (16, 22), (30, 19), (36, 19), (42, 19), (30, 23), (36, 23), (30, 15), (36, 15), (9, 19), (36, 11),
    (49, 19), (55, 15), (61, 15), (67, 15), (55, 19), (61, 19), (67, 19), (73, 19), (79, 19), (61, 23), (73, 23), (67, 11), (55, 11), (67, 27)]
stands = [((c - OX) * T + (2.5 if a == 0 else 4.15 * s), (r - OY) * T + (4.15 * s if a == 0 else 2.5)) for c, r, a, s in PARKS]
def near_stand(x, z, d=4.2): return any((x - a) ** 2 + (z - b) ** 2 < d * d for a, b in stands)
def furniture(c, r):
    x, z = (c - OX) * T, (r - OY) * T
    op = [road(c + s[1], r + s[2]) for s in SIDES]
    if op not in ([True, False, True, False], [False, True, False, True]): return
    along = V(1, 0, 0) if op[0] else V(0, 0, 1); off = V(0, 0, 1) if op[0] else V(1, 0, 0); o = V(x, H, z)
    for s in (1, -1):
        q = at(c + int(off[0]) * s, r + int(off[2]) * s)
        if q in DRIVE + "LIp" or q in " " + NATURE: continue
        lamp = (c + r) % 2 == (0 if s > 0 else 1)
        p = o + off * s * 5.85 + along * (-4.6 if s > 0 else 4.6)
        if lamp and not near_stand(p[0], p[2], 1.5): put("lamba", *p, math.atan2(-off[0] * s, -off[2] * s)); post(p[0], p[2], .16)
        for k in (-1.6, 3.2):
            p = o + off * s * 6.05 + along * k * s
            if R.random() < .62 and q not in "EAQK" and not near_stand(p[0], p[2], 1.9) and c not in (0, COLS - 1): put("agac", *p, R.uniform(0, 6.28), R.uniform(.62, .86)); post(p[0], p[2], .2); box(p + UP * .004, (.95, .02, .95), CAKIL, 13, skip="d")
        if R.random() < .3: p = o + off * s * 6.1 + along * 5.6 * s; put(R.choice(["cop", "kutu", "poset"]), *p, math.atan2(-off[0] * s, -off[2] * s)); post(p[0], p[2], .4)

def park(c, r, k):
    x, z = (c - OX) * T, (r - OY) * T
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
    elif k == "P" and r == 26:   # çay bahçesi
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
            if r == 28: put("bank", x + a, H, z + 3.2, 0); post(x + a, z + 3.2, .6)
        if r == 28 or r < 26: put("agac", x, H, z - 3.5, R.uniform(0, 6), R.uniform(.7, 1)); post(x, z - 3.5, .22); put("lamba", x + 6.9, H, z + 4.4, math.pi); post(x + 6.9, z + 4.4, .16)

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

# --- Çevre yolu: karelerin içinden kıvrılarak geçen şerit ---
DV = {0: (1, 0), 1: (0, 1), 2: (-1, 0), 3: (0, -1)}   # scripts/city.gd DIRS ile aynı
HW = 6.2
def arms(c, r): return [d for d, (a, b) in DV.items() if road(c + a, r + b)]
def mid(c, r, d): return np.array([(c - OX) * T + DV[d][0] * 7, (r - OY) * T + DV[d][1] * 7], float)
TANG = {}
def tang(c, r, d):
    """(c, r) karesinden d yönüne çıkarken yolun doğrultusu."""
    a, b = c + DV[d][0], r + DV[d][1]
    if not (chain(c, r) and chain(a, b)): return np.array(DV[d], float)
    e = next(q for q in arms(c, r) if q != d); f = next(q for q in arms(a, b) if q != (d + 2) % 4)
    t = mid(a, b, f) - mid(c, r, e); return t / np.linalg.norm(t)
def path(c, r, n=8):
    """Karenin orta çizgisi: [(nokta, doğrultu)]"""
    e, f = arms(c, r); p0, p1 = mid(c, r, e), mid(c, r, f); t0, t1 = -tang(c, r, e), tang(c, r, f); L = np.linalg.norm(p1 - p0); out = []
    for i in range(n + 1):
        u = i / n; q = (2*u**3 - 3*u*u + 1) * p0 + (u**3 - 2*u*u + u) * t0 * L + (3*u*u - 2*u**3) * p1 + (u**3 - u*u) * t1 * L
        d = (6*u*u - 6*u) * p0 + (3*u*u - 4*u + 1) * t0 * L + (6*u - 6*u*u) * p1 + (3*u*u - 2*u) * t1 * L; out.append((q, d / np.linalg.norm(d)))
    return out
def ribbon(pts, a, b, ya, yb, mat, l, t, uv=None):
    s = SCALE.get(l, 3.0); g = lambda q, o, y: V(q[0][0] - q[1][1] * o, y, q[0][1] + q[1][0] * o)
    for p, q in zip(pts[:-1], pts[1:]):
        c = [g(p, b, yb), g(q, b, yb), g(q, a, ya), g(p, a, ya)]
        if np.cross(c[1] - c[0], c[3] - c[0])[1] < 0: c = c[::-1]
        B(mat).q(*c, [(w[0] / s, w[2] / s) for w in c], l, t)
RAIL = []; SPINE = []
def highway(c, r):
    x, z = (c - OX) * T, (r - OY) * T; pts = path(c, r); straight = arms(c, r)[0] % 2 == arms(c, r)[1] % 2 and abs(pts[4][1] @ np.array(DV[arms(c, r)[1]])) > .999 and abs(pts[0][1] @ pts[8][1]) > .999
    if straight: pts = pts[::4]
    ground(c, r); ribbon(pts, -HW, HW, 0, 0, "zemin", ASF, 0)
    for s in (-1, 1): ribbon(pts, s * HW, s * (HW + 1.1), 0, LOW - .02, "zemin", CAKIL, 13)
    for o in (-5.75, 5.75, -.16, .16): ribbon(pts, o - .06, o + .06, .012, .012, "boya", 0, 14 if abs(o) < 1 else 0)
    n = len(pts)
    for o in (-3, 3):   # kesik şerit çizgileri
        if straight:
            d = pts[0][1]; m = pts[0][0]
            for k in (.8, 7.8): ribbon([(m + d * k, d), (m + d * (k + 3), d)], o - .06, o + .06, .012, .012, "boya", 0, 0)
        else:
            for k in range(0, 8, 4): ribbon(pts[k:k + 2] + [pts[k + 2]] if k < 7 else pts[k:k + 2], o - .06, o + .06, .012, .012, "boya", 0, 0)
    SPINE.extend(p[0] for p in path(c, r, 40))
    if not straight:
        for s in (-1, 1):
            q = [(p[0] + np.array([-p[1][1], p[1][0]]) * s * 7.0, p[1]) for p in pts]
            for a, b in zip(q[:-1], q[1:]):
                A, C = V(a[0][0], 0, a[0][1]), V(b[0][0], 0, b[0][1]); d = C - A; w = np.linalg.norm(d); yaw = math.atan2(-d[2], d[0])
                box((A + C) / 2 + UP * .58, (w + .03, .3, .07), SIVA, 11, yaw, skip="ab"); RAIL.extend(A + d * k / 6 for k in range(7))
            for a in q[::4]: box((a[0][0], .3, a[0][1]), (.1, .76, .1), SIVA, 17, skip="d")
    else:
        d = pts[0][1]
        for s in (-1, 1):   # yansıtıcı direkler
            p = pts[1][0] + np.array([-d[1], d[0]]) * s * 6.9; box((p[0], .42, p[1]), (.1, .95, .1), SIVA, 22, skip="d"); box((p[0], .78, p[1]), (.115, .13, .115), SIVA, 18, skip="cd")
def ground(c, r, l=CIM, t=0):
    x, z = (c - OX) * T, (r - OY) * T; poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], LOW, l, t); gmark(x - 7, z - 7, x + 7, z + 7, 3)
def skirt(c, r):
    """Yüksek kare alçak kırla komşuysa kenarına taş örülür."""
    if low(c, r): return
    x, z = (c - OX) * T, (r - OY) * T
    for n, dc, dr in SIDES:
        if 0 <= c + dc < COLS and 0 <= r + dr < ROWS and low(c + dc, r + dr) and not (road(c, r) and road(c + dc, r + dr)):
            u = V(n[2], 0, -n[0]); o = V(x, 0, z) + n * 7 - u * 7; wall(o, u, 14, LOW - .05, H, BETON, 10)
        elif road(c, r) and chain(c + dc, r + dr):   # kaldırım başları
            u = V(n[2], 0, -n[0]); o = V(x, 0, z) + n * 7
            for s in (-1, 1): wall(o + u * (s * 6.1 - .9), u, 1.8, LOW - .05, H, BETON, 10)

# --- Kır ---
def hh(c, r):
    """Kare köşesinin tepe yüksekliği."""
    d = 9
    for a in range(-4, 4):
        for b in range(-4, 4):
            k = at(c + a, r + b)
            if k != "h" and k != " ": d = min(d, math.hypot(max(0, a + .5 - .5 if a >= 0 else a + 1), max(0, b if b >= 0 else 0) if b >= 0 else b + 1))
    return d
def hy(x, z):
    """Tepe yüksekliği: tepe olmayan en yakın kareye uzaklıkla büyür."""
    c0, r0 = x / T + OX + .5, z / T + OY + .5; d = 5.
    for r in range(int(r0) - 5, int(r0) + 6):
        for c in range(int(c0) - 5, int(c0) + 6):
            if at(c, r) not in ("h", " "): d = min(d, math.hypot(max(c - c0, 0, c0 - c - 1), max(r - r0, 0, r0 - r - 1)))
    f = min(d / 2.6, 1); f = f * f * (3 - 2 * f)
    return LOW + f * (11 + 5 * math.sin(x * .031 + 1) + 4 * math.sin(z * .043 + x * .017) + 1.6 * math.sin(x * .13 + z * .09)) + min(d, .6) * .8 * (math.sin(x * .41) * math.sin(z * .37) + .4)
_hy = {}
def HY(x, z):
    k = (round(x, 2), round(z, 2))
    if k not in _hy: _hy[k] = hy(*k)
    return _hy[k]
def hn(x, z): e = .8; n = V(HY(x - e, z) - HY(x + e, z), 2 * e, HY(x, z - e) - HY(x, z + e)); return n / np.linalg.norm(n)
def hill(c, r):
    global cur
    keep = cur; cur = ("z%d" % cur[0], cur[1])
    x, z = (c - OX) * T, (r - OY) * T; n = 5; w = T / n; gmark(x - 7, z - 7, x + 7, z + 7, 3)
    for i in range(14):
        for j in range(14):
            a, b = x - 7 + i, z - 7 + j
            if HY(a + .5, b + .5) > .5: gmark(a, b, a + 1, b + 1, 2)
    for i in range(n):
        for j in range(n):
            a, b = x - 7 + i * w, z - 7 + j * w; q = [(a, b + w), (a + w, b + w), (a + w, b), (a, b)]; N = [hn(*p) for p in q]; m = np.mean(N, 0)
            B("yuzey").q(*[V(p[0], HY(*p), p[1]) for p in q], [(p[0] / 5, p[1] / 5) for p in q], ORMAN if (i * 7 + j * 3 + c + r) % 11 == 0 and m[1] < .9 else CIM, 0, n=N)
    for i in range(6):
        a, b = x + R.uniform(-6.5, 6.5), z + R.uniform(-6.5, 6.5); put(R.choice(["cam", "cam", "selvi", "agac", "cam"]), a, HY(a, b) - .15, b, R.uniform(0, 6), R.uniform(.8, 1.35))
    cur = keep
def clear_of_road(x, z, d): 
    if not SP.size: return True
    return ((SP - [x, z]) ** 2).sum(1).min() > d * d
def country(c, r, k):
    x, z = (c - OX) * T, (r - OY) * T; ground(c, r, KUM if k == "s" else CIM, 14 if k == "f" else 0)
    if k == "f":
        for i in range(7): poly([(x - 7, z - 6.4 + i * 2), (x + 7, z - 6.4 + i * 2), (x + 7, z - 5.6 + i * 2), (x - 7, z - 5.6 + i * 2)], LOW + .02, ORMAN, 1)
        if R.random() < .5:
            a, b = x + R.uniform(-4, 4), z + R.uniform(-4, 4); w = R.uniform(0, 3); e = V(math.cos(w), 0, math.sin(w)) * .75; p = V(a, .62, b); tube(p - e, p + e, .7, KUM, 2, 14); post(a, b, .9)
            for s in (-1, 1):
                q = p + e * s
                for i in range(7):
                    f = lambda t: q + (UP * math.sin(t) + V(-e[2], 0, e[0]) / .75 * math.cos(t)) * .7; t0, t1 = i * math.tau / 7, (i + 1) * math.tau / 7; tri = (q, f(t0), f(t1), f(t1)) if s < 0 else (q, f(t1), f(t0), f(t0))
                    B("yuzey").q(*tri, [(0, 0), (.1, 0), (.1, .1), (.1, .1)], KUM, 3)
        return
    if k == "s":
        for i in range(2):
            a, b = x + (i * 7 - 3.5), z + R.uniform(-2.5, 1.5); tube(V(a, LOW, b), V(a, 2.3, b), .03, SIVA, 22, 5); t = R.choice([18, 19, 21, 22]); post(a, b, .3)
            for j in range(8):
                q0, q1 = j * math.tau / 8, (j + 1) * math.tau / 8; P_ = lambda q: V(a + math.cos(q) * 1.6, 2.0, b + math.sin(q) * 1.6); top = V(a, 2.5, b)
                for tri in ((P_(q1), P_(q0), top, top), (P_(q0), P_(q1), top, top)): B("yuzey").q(*tri, [(0, 0), (.2, 0), (.1, .2), (.1, .2)], SIVA, t if j % 2 else 22)
            for s in (-1.1, 1.1): box((a + s, .2, b + .4), (.62, .1, 1.9), SIVA, 22); box((a + s, .42, b - .75), (.62, .5, .08), SIVA, 22, skip="d")
        return
    n = R.choice([1, 2, 2, 3])
    for i in range(n):
        a, b = x + R.uniform(-6.3, 6.3), z + R.uniform(-6.3, 6.3)
        if clear_of_road(a, b, 10): put(R.choice(["cam", "cam", "selvi", "agac", "agac"]), a, LOW, b, R.uniform(0, 6), R.uniform(.8, 1.3)); post(a, b, .28)
    for i in range(3):
        a, b = x + R.uniform(-6.3, 6.3), z + R.uniform(-6.3, 6.3)
        if clear_of_road(a, b, 8.6): put("cali", a, LOW, b, R.uniform(0, 6), R.uniform(.6, 1.3))
def smooth_ring(c, prof, l, t, n=28, mat="yuzey"):
    """Dönel yüzey: prof = [(yarıçap, yükseklik)] aşağıdan yukarı."""
    c = V(*c)
    for (r0, y0), (r1, y1) in zip(prof[:-1], prof[1:]):
        ny = r0 - r1; nr = y1 - y0; L = math.hypot(ny, nr) or 1
        for i in range(n):
            a, b = i * math.tau / n, (i + 1) * math.tau / n; P_ = lambda q, rr, y: c + V(math.cos(q) * rr, y, math.sin(q) * rr); N_ = lambda q: V(math.cos(q) * nr / L, ny / L, math.sin(q) * nr / L)
            B(mat).q(P_(b, r0, y0), P_(a, r0, y0), P_(a, r1, y1), P_(b, r1, y1), [(b, y0 / 2), (a, y0 / 2), (a, y1 / 2), (b, y1 / 2)], l, t, n=[N_(b), N_(a), N_(a), N_(b)])
def dome(c, rad, l, t, n=28, k=7, flat_=.92): smooth_ring(c, [(rad * math.cos(i / k * math.pi / 2), rad * flat_ * math.sin(i / k * math.pi / 2)) for i in range(k + 1)], l, t, n)
def grass_yard(x, z, l=CIM): poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .002, l)

def villa(c, r):
    x, z = (c - OX) * T, (r - OY) * T; grass_yard(x, z); st = [k for k in range(4) if road(c + SIDES[k][1], r + SIDES[k][2])]; f = st[0] if st else 1; n = SIDES[f][0]; u = V(-n[2], 0, n[0])
    look = dict(new_look(), roof="kiremit" if R.random() < .75 else "duz", l=R.choice([SIVA, SIVA, SIVA, TUGLA]), t=R.choice([1, 10, 22, 2, 12, 6]), jut=0, band=False, balk=[1, 0], base=MERMER)
    q = [[2.6, "park"] for _ in range(4)]; q[f] = [4.4, "park"]; q[(f + 2) % 4] = [1.6, "park"]; building(x - 7, x + 7, z - 7, z + 7, q, 1, look, False)
    p = V(x, H, z) + n * 4.6; g = V(x, H, z) + n * 6.8
    for s in (-1, 1):   # bahçe duvarı, orta kapı
        a = g + u * s * 4.2; box(a + UP * .45, (5.4 if abs(u[0]) > .5 else .2, .9, .2 if abs(u[0]) > .5 else 5.4), SIVA, look["t"], skip="d"); solid.append([a[0] - (2.7 if abs(u[0]) > .5 else .1), a[2] - (.1 if abs(u[0]) > .5 else 2.7), a[0] + (2.7 if abs(u[0]) > .5 else .1), a[2] + (.1 if abs(u[0]) > .5 else 2.7)])
        a = p + u * s * R.uniform(4.6, 5.8) + n * .6; put(R.choice(["selvi", "agac", "cam", "selvi"]), *a, R.uniform(0, 6), R.uniform(.6, .85)); post(a[0], a[2], .22)
        for i in range(2): a = p + u * s * R.uniform(1.6, 5.5) - n * 1.2; put("cali", *a, R.uniform(0, 6), R.uniform(.6, .9))
    w = V(x, H + .004, z) + n * 4.6; e = [w - u * .8 - n * 2.4, w + u * .8 - n * 2.4, w + u * .8 + n * 2.4, w - u * .8 + n * 2.4]; poly([(v[0], v[2]) for v in e], H + .004, PLAKA)

def glass_tower(x, z, w, d, y0, y1, tint):
    for o, u, W in ((V(x + w / 2, 0, z + d / 2), V(0, 0, -1), d), (V(x + w / 2, 0, z - d / 2), V(-1, 0, 0), w), (V(x - w / 2, 0, z - d / 2), V(0, 0, 1), d), (V(x - w / 2, 0, z + d / 2), V(1, 0, 0), w)):
        B("kule").q(o + UP * y0, o + u * W + UP * y0, o + u * W + UP * y1, o + UP * y1, [(0, y0), (W, y0), (W, y1), (0, y1)], tint, 0)
def tower(c, r):
    x, z = (c - OX) * T + 7, (r - OY) * T + 7; poly([(x - 14, z - 14), (x + 14, z - 14), (x + 14, z + 14), (x - 14, z + 14)], H - .002, GRANIT, 10); st = R.randrange(4); fl = R.randint(13, 27); h = 6 + fl * 3.6; tint = R.randrange(6)
    w, d = R.uniform(16, 20), R.uniform(16, 20); solid.append([x - 11, z - 11, x + 11, z + 11]); block.append([x - w / 2, z - d / 2, x + w / 2, z + d / 2, 0, h]); global cur; keep = cur; cur = ("z%d" % cur[0], cur[1])
    glass_tower(x, z, 22, 22, H, 5.4, (tint + 2) % 6); box((x, 5.7, z), (22.8, .7, 22.8), SIVA, 17); flat(x - 11.4, z - 11.4, x + 11.4, z + 11.4, 6.06, CAKIL, 11)
    if st == 0: glass_tower(x, z, w, d, 6, h, tint)
    elif st == 1: glass_tower(x, z, w, d, 6, h * .66, tint); flat(x - w / 2, z - d / 2, x + w / 2, z + d / 2, h * .66, CAKIL, 11); glass_tower(x - 1.5, z + 1, w * .7, d * .7, h * .66, h, tint); w, d, x, z = w * .7, d * .7, x - 1.5, z + 1
    elif st == 2:
        glass_tower(x, z, w, d, 6, h, tint)
        for s in range(-3, 4): box((x + s * w / 6.4, h / 2 + 4, z), (.35, h - 4, d + .9), SIVA, 22, skip="cd")
    else:
        glass_tower(x, z, w, d, 6, h, tint)
        for i in range(2, fl, 4): box((x, 6 + i * 3.6, z), (w + .7, .5, d + .7), SIVA, 17)
    for s, sz in (((x, h + .4, z), (w + .5, .8, d + .5)), ((x + 1, h + 2, z - 1), (w * .5, 3.4, d * .45))): box(s, sz, SIVA, 17 if sz[1] < 1 else 11, skip="d")
    tube((x, h + 3, z), (x, h + 13, z), .12, SIVA, 18, 6, .04) if fl > 20 else None
    cur = keep; x, z = (c - OX) * T + 7, (r - OY) * T + 7
    for a, b in ((-12.4, -8), (-12.4, 8), (12.4, -8), (12.4, 8), (-6, 12.4), (6, 12.4), (-6, -12.4), (6, -12.4)):
        if R.random() < .7: put(R.choice(["selvi", "agac"]), x + a, H, z + b, R.uniform(0, 6), R.uniform(.55, .8)); post(x + a, z + b, .22); box((x + a, H + .2, z + b), (1.3, .4, 1.3), MERMER, 0, skip="d")

def warehouse(c, r, w):
    x, z = (c + (w - 1) / 2 - OX) * T, (r + .5 - OY) * T; X, D = w * 7, 14
    poly([(x - X, z - D), (x + X, z - D), (x + X, z + D), (x - X, z + D)], .02, BETON, 11); gmark(x - X, z - D, x + X, z + D, 0)
    south = road(c, r + 2); s = 1 if south else -1; t = R.choice([9, 11, 6, 19]); h = 8.6; W2 = X - 3; z0, z1 = sorted((z - s * 12.6, z + s * 4)); zf = z + s * 4
    solid.append([x - W2, z0, x + W2, z1]); block.append([x - W2, z0, x + W2, z1, 0, h]); box((x, h / 2, (z0 + z1) / 2), (2 * W2, h, z1 - z0), SIVA, 10, skip="d"); box((x, h - .6, (z0 + z1) / 2), (2 * W2 + .15, 1.3, z1 - z0 + .15), SIVA, t, skip="d")
    for i in range(int(W2)): box((x - W2 + i * 2 + 1, h / 2 - .7, zf + s * .03), (.12, h - 1.4, .1), SIVA, 11, skip="cd")
    n = w + 1
    for i in range(n):
        a = x + (i - (n - 1) / 2) * 9
        for k in range(8): box((a, .25 + k * .52, zf + s * (.08 + .05 * (k % 2))), (5, .53, .1), SIVA, 9 if i % 2 else 17, skip="d")
        box((a, 4.5, zf + s * .8), (5.8, .14, 1.7), SIVA, t); box((a, .55, zf + s * .5), (5.0, 1.1, .5), BETON, 16) if i % 2 else None
    u = V(s, 0, 0); picture("levha", V(x - s * 6, 0, zf + s * .2), u, 12, 5.6, 7.1, R.choice([1, 2, 3]), 2, 16)
    for i in range(R.randint(2, 4)):   # konteynerler
        a, b = x + (i - 1.5) * 6.6, z + s * 11.4; tt = [18, 19, 21, 20][i % 4]
        for k in range(R.choice([1, 1, 2])):
            box((a, 1.32 + k * 2.6, b), (6.0, 2.56, 2.4), SIVA, tt if k == 0 else 9)
            for q in range(10): box((a - 2.7 + q * .6, 1.32 + k * 2.6, b), (.1, 2.3, 2.48), SIVA, tt if k == 0 else 9, skip="cd")
        solid.append([a - 3, b - 1.2, a + 3, b + 1.2]); block.append([a - 3, b - 1.2, a + 3, b + 1.2, 0, 2.6])

def parking(c, r):
    x, z = (c - OX) * T, (r - OY) * T; slab(x, z, ASF, 0)
    for s in (-1, 1):
        for i in range(6):
            a = x - 7 + i * 2.8; q = [V(a - .05, .032, z + s * 6.8), V(a + .05, .032, z + s * 6.8), V(a + .05, .032, z + s * 2.2), V(a - .05, .032, z + s * 2.2)]; q = q if s > 0 else q[::-1]; B("boya").q(*q, [(p[0], p[2]) for p in q], 0, 0)
    if (c + r) % 2: put("lamba", x + 6.9, .02, z, 0); post(x + 6.9, z, .16)

def cami_pic(o, u, w, y0, y1, x0, x1, v0, v1, mat="cami"):
    """tools/make_mosque_art.js dis.png içinden bir parça (piksel, 2048x1024)."""
    e = 1.5; U0, U1, V0, V1 = (x0 + e) / 2048, (x1 - e) / 2048, (v0 + e) / 1024, (v1 - e) / 1024
    B(mat).q(o + UP * y0, o + u * w + UP * y0, o + u * w + UP * y1, o + UP * y1, [(U0, V1), (U1, V1), (U1, V0), (U0, V0)])
def niche(o, u, x, y, w, h, x0, mat, deep=.24, t=10):
    n = np.cross(u, UP); p = o + u * x; q = p - n * deep; cami_pic(q, u, w, y, y + h, x0, x0 + 512, 0, 1024, mat)
    def f(a, b, c, d): B("yuzey").q(a, b, c, d, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, t)
    y0, y1 = UP * y, UP * (y + h); f(p + y0, q + y0, q + y1, p + y1); f(q + u * w + y0, p + u * w + y0, p + u * w + y1, q + u * w + y1); f(q + y1, q + u * w + y1, p + u * w + y1, p + y1); f(p + y0, p + u * w + y0, q + u * w + y0, q + y0)
    hz = abs(u[0]) > .5; S_ = lambda a, b: (a, b, .1) if hz else (.1, b, a)
    for c, k in ((u * w / 2 + UP * (y - .07), (w + .3, .14)), (u * w / 2 + UP * (y + h + .06), (w + .3, .12)), (-u * .07 + UP * (y + h / 2), (.14, h)), (u * (w + .07) + UP * (y + h / 2), (.14, h))): box(p + c + n * .04, S_(*k), SIVA, t)
def arch(a, b, d, y0, y1, top, th, l, t, N=12):
    """İki sütun arası sivri kemer: a-b yatay noktalar, d: kalınlık yönü."""
    u = b - a; w = np.linalg.norm(u); f = lambda k: y0 + (y1 - y0) * (1 - abs(2 * k - 1) ** 1.9) ** .72; sc = SCALE[l]
    for i in range(N):
        k0, k1 = i / N, (i + 1) / N; p0, p1 = a + u * k0, a + u * k1; h0, h1 = f(k0), f(k1); tt = t if i % 2 or l != SIVA else 5
        for s_ in (1, -1):
            e = d * th / 2 * s_; q = [p0 + e + UP * h0, p1 + e + UP * h1, p1 + e + UP * top, p0 + e + UP * top]; uv = [(k0 * w / sc, -h0 / sc), (k1 * w / sc, -h1 / sc), (k1 * w / sc, -top / sc), (k0 * w / sc, -top / sc)]
            if np.cross(q[1] - q[0], q[3] - q[0]) @ (d * s_) < 0: q = [q[1], q[0], q[3], q[2]]; uv = [uv[1], uv[0], uv[3], uv[2]]
            B("yuzey").q(*q, uv, l, t)
        e = d * th / 2; q = [p0 + e + UP * h0, p0 - e + UP * h0, p1 - e + UP * h1, p1 + e + UP * h1]
        if np.cross(q[1] - q[0], q[3] - q[0])[1] > 0: q = q[::-1]
        B("yuzey").q(*q, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, tt)
def prism(c, prof, l, t, n=8, a0=0.0):
    c = V(*c); s_ = SCALE.get(l, 3.0)
    for (r0, y0), (r1, y1) in zip(prof[:-1], prof[1:]):
        for i in range(n):
            a, b = a0 + i * math.tau / n, a0 + (i + 1) * math.tau / n; P_ = lambda q, r, y: c + V(math.cos(q) * r, y, math.sin(q) * r); w = 2 * max(r0, r1) * math.sin(math.pi / n) / s_; h0, h1 = (y0, y1) if y1 != y0 else (r0, r1)
            B("yuzey").q(P_(b, r0, y0), P_(a, r0, y0), P_(a, r1, y1), P_(b, r1, y1), [(w * (i + 1), -h0 / s_), (w * i, -h0 / s_), (w * i, -h1 / s_), (w * (i + 1), -h1 / s_)], l, t)
KUR = 24   # kurşun kaplama
def lead(c, rad, n, k, ribs, flat_=.92):
    dome(c, rad, SIVA, KUR, n, k, flat_); c = V(*c)
    for i in range(ribs):   # kurşun levhaların kenet çizgileri
        q = i * math.tau / ribs; s = V(-math.sin(q), 0, math.cos(q)) * (.035 if rad > 4 else .022)
        for j in range(k):
            f0, f1 = j / k * math.pi / 2, (j + 1) / k * math.pi / 2; P_ = lambda f: c + V(math.cos(q) * math.cos(f), math.sin(f) * flat_, math.sin(q) * math.cos(f)) * (rad + .035); a, b = P_(f0), P_(f1); tt = 1 - .8 * j / k; u2 = 1 - .8 * (j + 1) / k
            B("yuzey").q(a + s * tt, a - s * tt, b - s * u2, b + s * u2, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 17)
def alem(c, k=1.0):
    c = V(*c); smooth_ring(tuple(c), [(.02, 0), (.10 * k, .1 * k), (.05 * k, .3 * k), (.2 * k, .52 * k), (.05 * k, .78 * k), (.13 * k, .96 * k), (.035 * k, 1.14 * k), (.03 * k, 1.5 * k)], SIVA, 21, 10)
    m = c + UP * 1.82 * k   # hilal
    for i in range(14):
        W_ = lambda j: .09 * k * math.sin(math.pi * j / 14) + .004; a = math.radians(120 + 300 * i / 14); b = math.radians(120 + 300 * (i + 1) / 14); P_ = lambda q, r: m + V(math.cos(q) * r, math.sin(q) * r, 0)
        ro = .33 * k; p = [P_(a, ro - W_(i) * 1.6), P_(b, ro - W_(i + 1) * 1.6), P_(b, ro), P_(a, ro)]
        for z_ in (.03, -.03):
            q = [v + V(0, 0, z_ * k) for v in p]; q = q if np.cross(q[1] - q[0], q[3] - q[0])[2] * z_ > 0 else q[::-1]; B("yuzey").q(*q, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 21)
def column(x, z, y1, r, l=SIVA, t=22, y0=H):
    smooth_ring((x, y0, z), [(r * 1.55, 0), (r * 1.55, .14), (r * 1.2, .2), (r * 1.28, .27), (r, .34), (r * .9, y1 - y0 - .5), (r * 1.08, y1 - y0 - .46), (r * .95, y1 - y0 - .4), (r * 1.7, y1 - y0 - .08), (r * 1.7, y1 - y0)], l, t, 18)
def mosque(c, r):
    x, z = (c + 1 - OX) * T, (r + 1 - OY) * T; poly([(x - 21, z - 21), (x + 21, z - 21), (x + 21, z + 21), (x - 21, z + 21)], H - .002, PLAKA, 10); poly([(x - 10.4, z + 6.4), (x + 10.4, z + 6.4), (x + 10.4, z + 20.9), (x - 10.4, z + 20.9)], H + .004, MERMER, 10)
    for i in range(4): poly([(x - 10.4, z + 11 + i * 3), (x + 10.4, z + 11 + i * 3), (x + 10.4, z + 11.18 + i * 3), (x - 10.4, z + 11.18 + i * 3)], H + .008, GRANIT, 22)
    Z = z - 3; w = 9.5; h = 9.5; ST_ = MERMER; tc = 0; block.append([x - w, Z - w, x + w, Z + w, 0, h + 5]); solid.append([x - w - .2, Z - w - .2, x + w + .2, Z + w + .2])
    for s, (o, u) in enumerate(((V(x + w, H, Z + w), V(0, 0, -1)), (V(x + w, H, Z - w), V(-1, 0, 0)), (V(x - w, H, Z - w), V(0, 0, 1)), (V(x - w, H, Z + w), V(1, 0, 0)))):
        n = np.cross(u, UP); hz = abs(u[0]) > .5; S_ = lambda a, b, d: (a, b, d) if hz else (d, b, a)
        for i in range(5):
            q = o + u * i * 3.8
            if s == 3 and i == 2: wall(q, u, 3.8, 0, 4.9, ST_, tc)
            else: cell_wall(q, u, 3.8, 0, 4.9, ST_, tc, [(1.0, .75, 1.8, 3.6)]); niche(q, u, 1.0, .75, 1.8, 3.6, 0, "cami")
            cell_wall(q, u, 3.8, 4.9, h, ST_, tc, [(1.2, 5.6, 1.4, 2.8)]); niche(q, u, 1.2, 5.6, 1.4, 2.8, 512, "camicam")
        for i in range(6):   # payandalar
            a = o + u * min(max(i * 3.8, .45), 18.55); d = .5 if i in (0, 5) else .22; ww = 1.0 if i in (0, 5) else .56
            if s == 3 and 0 < i < 5: box(a + n * .06 + UP * 7.2, S_(ww, 4.4, .12), ST_, tc, skip="d")
            else: box(a + n * d / 2 + UP * h / 2, S_(ww, h, d), ST_, tc, skip="d"); 
        if s != 3: box(o + u * w + n * .1 + UP * .25, S_(19.3, .5, .24), ST_, 11, skip="d")
        else: [box(o + u * k + n * .1 + UP * .25, S_(7.6, .5, .24), ST_, 11, skip="d") for k in (3.65, 15.35)]
        if s != 3: box(o + u * w + n * .1 + UP * 4.95, S_(19.2, .16, .26), SIVA, 10)
        for k, (yy, d, hh) in enumerate(((h - .25, .26, .2), (h, .4, .22), (h + .22, .56, .24))): box(o + u * w + n * d / 2 + UP * yy, S_(19 + 2 * d, hh, d), SIVA, 10)
        for i in range(38): box(o + u * (i * .5 + .25) + n * .16 + UP * (h - .48), S_(.22, .24, .3), SIVA, 10, skip="c")   # saçak altı dişler
    flat(x - w, Z - w, x + w, Z + w, h + H + .3, SIVA, KUR); y = h + H + .3
    prism((x, y, Z), [(9.6, 0), (9.6, .9), (9.8, .95), (9.8, 1.12)], ST_, tc, 8, math.pi / 8); prism((x, y + 1.12, Z), [(9.8, 0), (7.9, .55)], SIVA, KUR, 8, math.pi / 8); y += 1.5
    smooth_ring((x, y, Z), [(7.7, 0), (7.7, 2.5)], ST_, tc, 48); smooth_ring((x, y + 2.5, Z), [(7.7, 0), (7.95, .08), (7.95, .22), (8.12, .3), (8.12, .44), (7.6, .5)], SIVA, 10, 48)
    for i in range(24):
        q = (i + .5) * math.tau / 24; d = V(math.cos(q), 0, math.sin(q)); u = V(d[2], 0, -d[0]); p = V(x, 0, Z) + d * 7.74 - u * .5; cami_pic(p, u, 1.0, y + .35, y + 2.3, 512, 1024, 0, 1024, "camicam")
        q = i * math.tau / 24; box((x + math.cos(q) * 7.85, y + 1.2, Z + math.sin(q) * 7.85), (.62, 2.4, .5), ST_, tc, -q, skip="bd"); box((x + math.cos(q) * 7.9, y + 2.44, Z + math.sin(q) * 7.9), (.72, .1, .6), SIVA, KUR, -q, skip="bd")
    lead((x, y + 2.95, Z), 7.75, 64, 12, 48); alem((x, y + 2.95 + 7.75 * .92 - .05, Z), 1.25)
    for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)):   # köşe kuleleri
        m = (x + a * 7.9, h + H + .3, Z + b * 7.9); prism(m, [(1.45, 0), (1.45, 2.3), (1.6, 2.36), (1.6, 2.55), (1.4, 2.6)], ST_, tc, 8, math.pi / 8); lead((m[0], m[1] + 2.58, m[2]), 1.42, 24, 6, 16, 1.05); alem((m[0], m[1] + 4.05, m[2]), .5)
        for i in range(8): q = i * math.tau / 8; d = V(math.cos(q), 0, math.sin(q)); u = V(d[2], 0, -d[0]); cami_pic(V(*m) + d * 1.35 - u * .3, u, .6, .55, 1.95, 512, 1024, 0, 1024, "camicam")
    for s in (-1, 1):   # minareler
        m = (x + s * 11.2, H, Z + 9.2); post(m[0], m[2], 1.7); block.append([m[0] - 1, m[2] - 1, m[0] + 1, m[2] + 1, 0, 30])
        prism(m, [(1.75, 0), (1.75, .5), (1.62, .56), (1.62, 6.6), (1.74, 6.66), (1.74, 6.9), (1.62, 6.95)], ST_, tc, 8, math.pi / 8); prism((m[0], m[1] + 6.95, m[2]), [(1.62, 0), (1.12, 2.0)], ST_, tc, 16, math.pi / 16)
        smooth_ring((m[0], m[1] + 8.95, m[2]), [(1.12, 0), (1.22, .08), (1.22, .24), (1.05, .32)], SIVA, 10, 24)
        for i in range(16):   # yivli gövde
            q = i * math.tau / 16; d = V(math.cos(q), 0, math.sin(q)); u = V(-d[2], 0, d[0]); e = V(math.cos(q + math.pi / 16), 0, math.sin(q + math.pi / 16)); f0 = V(math.cos(q - math.pi / 16), 0, math.sin(q - math.pi / 16)); b0 = V(*m) + UP * 9.27; b1 = V(*m) + UP * 20.6
            for a_, b_, k in ((e, d, 0), (d, f0, 1)): r0, r1 = (.94, 1.05) if k == 0 else (1.05, .94); B("yuzey").q(b0 + a_ * r0, b0 + b_ * r1, b1 + b_ * r1 * .95, b1 + a_ * r0 * .95, [(i * .11 + .05 * (1 - k), 0), (i * .11 + .05 * (2 - k), 0), (i * .11 + .05 * (2 - k), -6.3), (i * .11 + .05 * (1 - k), -6.3)], ST_, tc)
        yy = 20.6
        for j in range(4):   # şerefe altı mukarnas
            r0 = 1.02 + j * .2; nn_ = 16
            for i in range(nn_): q = (i + (j % 2) * .5) * math.tau / nn_; box((m[0] + math.cos(q) * (r0 + .06), m[1] + yy + .12 + j * .25, m[2] + math.sin(q) * (r0 + .06)), (.3, .25, r0 * .3), SIVA, 10, -q, skip="b")
            smooth_ring((m[0], m[1] + yy + j * .25, m[2]), [(r0 - .04, 0), (r0 + .1, .25)], SIVA, 10, 24)
        yy = 21.6; smooth_ring((m[0], m[1] + yy, m[2]), [(1.7, 0), (1.9, .05), (1.9, .2), (1.0, .2)], SIVA, 10, 32)
        for i in range(16): q = (i + .5) * math.tau / 16; box((m[0] + math.cos(q) * 1.8, m[1] + yy + .68, m[2] + math.sin(q) * 1.8), (.08, .82, .6), SIVA, 22, -q); q = i * math.tau / 16; box((m[0] + math.cos(q) * 1.83, m[1] + yy + .7, m[2] + math.sin(q) * 1.83), (.14, 1.02, .14), SIVA, 10, -q)
        smooth_ring((m[0], m[1] + yy + 1.1, m[2]), [(1.72, 0), (1.72, .1), (1.92, .1), (1.92, 0)][::-1], SIVA, 10, 32); smooth_ring((m[0], m[1] + yy + .02, m[2]), [(1.93, 0), (1.93, .07)], SIVA, 22, 32, "isik")
        q = math.pi / 2; box((m[0], m[1] + yy + 1.1, m[2] + .86), (.62, 1.8, .16), SIVA, 23); smooth_ring((m[0], m[1] + yy, m[2]), [(.92, .2), (.86, 5.4), (1.05, 5.55), (1.05, 5.75), (1.2, 5.85), (1.2, 6.0)], ST_, tc, 24)
        smooth_ring((m[0], m[1] + yy + 6.0, m[2]), [(1.2, 0), (1.12, .3), (.62, 3.2), (.06, 6.4)], SIVA, KUR, 24); alem((m[0], m[1] + yy + 12.35, m[2]), .75)
    # Son cemaat yeri: altı mermer sütun, beş kemer, beş kubbe
    zc = Z + w + 4; cx = [x + (i - 2.5) * 3.9 for i in range(6)]; D3 = V(0, 0, 1); D1 = V(1, 0, 0)
    for i, a in enumerate(cx): column(a, zc, 3.25, .23); post(a, zc, .34); arch(V(a, 0, Z + w), V(a, 0, zc), D1, 3.25, 4.5, 4.95, .36, SIVA, 10, 10)
    for a, b in zip(cx[:-1], cx[1:]): arch(V(a, 0, zc), V(b, 0, zc), D3, 3.25, 4.62, 4.95, .4, SIVA, 10, 14); lead(((a + b) / 2, 5.62, Z + w + 2.05), 1.78, 32, 7, 20, .8); prism(((a + b) / 2, 5.32, Z + w + 2.05), [(1.9, 0), (1.9, .3), (1.7, .34)], SIVA, 10, 16); alem(((a + b) / 2, 7.0, Z + w + 2.05), .36)
    box((x, 5.14, Z + w + 2.1), (20.1, .38, 4.6), SIVA, 10, skip="c"); box((x, 5.24, zc + .34), (20.5, .14, .5), SIVA, 10); box((x, 4.86, zc + .24), (20.1, .1, .1), SIVA, 10); flat(x - 10.05, Z + w, x + 10.05, zc + .25, 5.33, SIVA, KUR)
    for i in range(5): a = V((cx[i] + cx[i + 1]) / 2, 0, Z + w + 2.05); tube(a + UP * 4.2, a + UP * 4.95, .012, SIVA, 17, 4); smooth_ring((a[0], 3.86, a[2]), [(.05, 0), (.17, .08), (.2, .2), (.13, .34)], SIVA, 22, 12, "isik")
    # Taç kapı
    f = Z + w; pz = f + .5; o = V(x - 2.05, H, pz)
    for s in (-1, 1): box((x + s * 1.62, H + 2.4, f + .25), (.86, 4.8, .5), SIVA, 22); smooth_ring((x + s * 1.12, H, pz - .02), [(.1, 0), (.1, .16), (.07, .22), (.065, 2.5), (.11, 2.72), (.11, 2.8)], SIVA, 10, 12); cami_pic(V(x + s * 1.62 - .28, H, pz + .012), D1, .56, 1.2, 1.76, 1536, 2048, 384, 896); cami_pic(V(x + s * 1.62 - .28, H, pz + .012), D1, .56, 2.9, 3.46, 1536, 2048, 384, 896); box((x + s * 1.62, H + .3, pz + .03), (.92, .6, .1), SIVA, 10)
    box((x, H + 4.42, f + .25), (2.5, .76, .5), SIVA, 22); box((x, H + 4.8, f + .3), (4.3, .14, .7), SIVA, 10)
    cami_pic(V(x - .95, H, f + .03), D1, .95, 0, 2.62, 1024, 1536, 0, 1024); cami_pic(V(x, H, f + .03), D1, .95, 0, 2.62, 1024, 1536, 0, 1024)
    for s in (-1, 1): box((x + s * 1.02, H + 1.32, f + .08), (.16, 2.64, .16), SIVA, 10); box((x + s * .06, H + 1.25, f + .07), (.03, .34, .05), SIVA, 21)
    box((x, H + 2.72, f + .08), (2.2, .18, .16), SIVA, 10); cami_pic(V(x - .76, H, f + .05), D1, 1.52, 2.82, 3.2, 1536, 2048, 256, 384)
    for t_ in range(4):   # mukarnas
        for i in range(8 - t_ % 2): a = x + (i - (7 - t_ % 2) / 2) * .29; prism((a, H + 3.37 + t_ * .165, f + .06 + t_ * .11), [(.015, -.16), (.09, 0), (.155, .1), (.155, .18)], SIVA, 10 if t_ % 2 else 22, 8, math.pi / 8)
        box((x, H + 3.36 + t_ * .18, f + .02 + t_ * .055), (2.4, .18, .06 + t_ * .11), SIVA, 10, skip="c")
    cami_pic(V(x - .72, H, pz + .012), D1, 1.44, 4.06, 4.78, 1536, 2048, 0, 256)
    # Şadırvan
    q = V(x, H, Z + 16.5); prism(tuple(q), [(1.86, 0), (1.86, .12), (1.73, .16), (1.73, 1.02), (1.84, 1.06), (1.84, 1.2), (1.5, 1.2)], SIVA, 22); prism((q[0], q[1] + 1.2, q[2]), [(1.42, 0), (.9, .5), (.1, .72)], MERMER, 10); post(q[0], q[2], 1.8)
    for i in range(8):
        e = (i + .5) * math.tau / 8; d = V(math.cos(e), 0, math.sin(e)); u = V(d[2], 0, -d[0]); cami_pic(q + d * 1.605 - u * .56, u, 1.12, .3, .9, 1536, 2048, 384, 658)
        e0, e1 = i * math.tau / 8, (i + 1) * math.tau / 8; a, b = [V(q[0] + math.cos(k) * 2.05, 0, q[2] + math.sin(k) * 2.05) for k in (e0, e1)]; column(a[0], a[2], 2.55, .095); arch(a, b, d, 2.55, 3.1, 3.3, .2, SIVA, 10, 10)
    prism((q[0], 3.28, q[2]), [(1.7, .02), (3.05, -.06), (3.05, .04), (2.2, .38), (2.2, .55), (2.0, .6)], SIVA, KUR); smooth_ring((q[0], 3.24, q[2]), [(.05, .02), (3.0, 0)], SIVA, 13, 8); lead((q[0], 3.86, q[2]), 2.05, 40, 8, 24, .8); alem((q[0], 5.45, q[2]), .55)
    for a, b in ((-16, -14), (16, -14), (-17, 0), (17, 0), (-16, 14), (16, 14), (-9, 17.5), (9, 17.5)): put(R.choice(["selvi", "agac"]), x + a, H, z + b, R.uniform(0, 6), R.uniform(.9, 1.25)); post(x + a, z + b, .28)
    for s in (-1, 1): put("bank", x + s * 7, H, z + 16.5, math.pi / 2 * s); post(x + s * 7, z + 16.5, .6)

# --- Kilise ve cami ile arasındaki meydan ---
def kil(o, u, w, y0, y1, x0, x1, v0, v1, mat="kilise"): cami_pic(o, u, w, y0, y1, x0, x1, v0, v1, mat)
def brick(o, u, w, y0, y1):
    """Almaşık duvar: atlasın tuğla-taş bölümü 3 m x 2,25 m karolarla döşenir."""
    a = 0
    while a < w - .01:
        b = min(w, a + 3.0); y = y0
        while y < y1 - .01: e = min(y1, y + 2.25); kil(o + u * a, u, b - a, y, e, 1536, 1536 + 512 * (b - a) / 3, 1024 - 384 * (e - y) / 2.25, 1024); y = e
        a = b
def brick_wall(o, u, W, y0, y1, holes):
    """holes: (orta, alt, genişlik, boy, cam mı)"""
    x = 0; n = np.cross(u, UP); hz = abs(u[0]) > .5
    for c, y, w, h in sorted(holes):
        a = c - w / 2; brick(o + u * x, u, a - x, y0, y1); brick(o + u * a, u, w, y0, y); brick(o + u * a, u, w, y + h, y1); x = a + w
        q = o + u * a - n * .3; kil(q, u, w, y, y + h, 40, 472, 20, 1020, "kilisecam")
        def f(a_, b_, c_, d_): B("yuzey").q(a_, b_, c_, d_, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 10)
        p = o + u * a; Y0, Y1 = UP * y, UP * (y + h); f(p + Y0, q + Y0, q + Y1, p + Y1); f(q + u * w + Y0, p + u * w + Y0, p + u * w + Y1, q + u * w + Y1); f(q + Y1, q + u * w + Y1, p + u * w + Y1, p + Y1); f(p + Y0, p + u * w + Y0, q + u * w + Y0, q + Y0)
        r = w / 2 + .12; m = o + u * c + UP * (y + h - w / 2) + n * .07
        for i in range(9): e = math.pi * (i + .5) / 9; d = u * math.cos(e) + UP * math.sin(e); tube(m + d * r, m + d * (r + .34), .13, SIVA if i % 2 else TUGLA, 10 if i % 2 else 0, 4)
        box(o + u * c + n * .09 + UP * (y - .07), (w + .5, .14, .3) if hz else (.3, .14, w + .5), MERMER, 10)
    brick(o + u * x, u, W - x, y0, y1)
def tiles(a, b, c, d):
    """Kiremit eğik yüz: a-b saçak (soldan sağa), c-d mahya."""
    w = np.linalg.norm(b - a); h = np.linalg.norm(d - a); s = SCALE[KIREMIT]; B("yuzey").q(a, b, c, d, [(0, 0), (w / s, 0), (w / s, -h / s), (0, -h / s)], KIREMIT, 0)
def cross(c, k=1.0):
    c = V(*c); box(c + UP * .75 * k, (.12 * k, 1.5 * k, .1 * k), SIVA, 21); box(c + UP * 1.0 * k, (.82 * k, .12 * k, .1 * k), SIVA, 21); smooth_ring(tuple(c - UP * .1 * k), [(.2 * k, 0), (.22 * k, .12 * k), (.08 * k, .24 * k)], SIVA, 21, 12)
def round_wall(x, y, z, r, h, a0, a1, n):
    for i in range(n):
        a, b = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n; p = V(x + math.cos(b) * r, y, z + math.sin(b) * r); q = V(x + math.cos(a) * r, y, z + math.sin(a) * r); w = np.linalg.norm(q - p); brick(p, (q - p) / w, w, 0, h)
def church(c, r):
    """3x3 kare. Kuzey sırası camiyle ortak meydan, kilise güneyde, kapısı meydana bakar."""
    x, z = (c + 1 - OX) * T, (r + 1 - OY) * T; Q = random.Random(12)
    poly([(x - 21, z - 21), (x + 21, z - 21), (x + 21, z + 21), (x - 21, z + 21)], H - .002, CIM, 0); poly([(x - 21, z - 21), (x + 21, z - 21), (x + 21, z - 5.2), (x - 21, z - 5.2)], H + .002, PARKE, 10)
    poly([(x - 2.2, z - 21), (x + 2.2, z - 21), (x + 2.2, z - 5), (x - 2.2, z - 5)], H + .006, MERMER, 10); poly([(x - 10.5, z - 5.2), (x + 10.5, z - 5.2), (x + 10.5, z + 17), (x - 10.5, z + 17)], H + .004, PLAKA, 10)
    for i in range(6): poly([(x - 2.2, z - 20.5 + i * 2.7), (x + 2.2, z - 20.5 + i * 2.7), (x + 2.2, z - 20.3 + i * 2.7), (x - 2.2, z - 20.3 + i * 2.7)], H + .01, GRANIT, 22)
    # Meydan: ortada çınar, mermer sekisi, çeşme, karşılıklı banklar
    a, b = x - 9.5, z - 13.2; prism((a, H, b), [(3.1, 0), (3.1, .42), (3.2, .44), (3.2, .54), (2.5, .54), (2.5, .3), (0, .3)], MERMER, 10, 12); put("agac", a, H + .25, b, .7, 1.75); post(a, b, 3.1)
    a = x + 9.5; solid.append([a - 1.7, b - 1.0, a + 1.7, b + 1.0]); box((a, H + 1.55, b), (2.6, 3.1, .9), MERMER, 10, skip="d"); box((a, H + 3.2, b), (3.1, .2, 1.3), MERMER, 11); box((a, H + 3.36, b), (2.7, .14, 1.0), SIVA, KUR)
    for s in (-1, 1):   # çeşmenin iki yüzü: biri camiye, biri kiliseye bakar
        u = V(s, 0, 0); o = V(a, 0, b + s * .46); kil(o - u * .8, u, 1.6, H + 1.45, H + 2.75, 1546, 2038, 60, 460); arch(V(a - .95, 0, b + s * .5), V(a + .95, 0, b + s * .5), V(0, 0, 1), H + 1.9, H + 2.8, H + 3.05, .16, MERMER, 10, 12)
        box((a, H + .32, b + s * .75), (1.9, .64, .6), MERMER, 11, skip="d"); box((a, H + .645, b + s * .75), (1.6, .01, .36), SIVA, 25); tube(V(a, H + 1.15, b + s * .44), V(a, H + 1.1, b + s * .66), .035, SIVA, 21, 6)
    for q, (bx, bz, yaw) in enumerate(((-9.5, -18.3, 0), (9.5, -18.3, 0), (-4.6, -13.2, math.pi / 2), (4.6, -13.2, -math.pi / 2), (-9.5, -8.1, math.pi), (9.5, -8.1, math.pi))): put("bank", x + bx, H, z + bz, yaw); post(x + bx, z + bz, .6)
    for bx, bz in ((-17, -18), (17, -18), (-17, -8), (17, -8)): put("lamba", x + bx, H, z + bz, 0); post(x + bx, z + bz, .16); 
    # Bina: ana nef, iki yan nef, çapraz kol, kubbe, apsis
    zf, zb = z - 3.0, z + 13.0; w, wa = 4.4, 7.8; h, ha = 8.4, 5.0; E = V(1, 0, 0); Nn = V(0, 0, 1)
    solid.append([x - wa - .2, zf - .2, x + wa + .2, zb + .2]); solid.append([x - 3.6, zb, x + 3.6, zb + 3.5]); block.append([x - w, zf, x + w, zb + 2, 0, h + 2]); block.append([x - wa, zf, x + wa, zb, 0, ha])
    L = zb - zf; wins = [L * k for k in (.14, .38, .62, .86)]
    brick_wall(V(x + wa, H, zb), -Nn, L, .6, ha, [(q, 1.5, 1.05, 2.5) for q in wins]); brick_wall(V(x - wa, H, zf), Nn, L, .6, ha, [(q, 1.5, 1.05, 2.5) for q in wins])
    brick_wall(V(x + w, H, zb), -Nn, L, ha + .9, h, [(q, ha + 1.35, .7, 1.45) for q in wins]); brick_wall(V(x - w, H, zf), Nn, L, ha + .9, h, [(q, ha + 1.35, .7, 1.45) for q in wins])
    for s in (-1, 1):   # ön ve arka: yan nefler
        o = V(x + wa, H, zf) if s > 0 else V(x - w, H, zf); brick_wall(o, -E, wa - w, .6, ha, [(1.7, 1.5, .95, 2.3)]); o = V(x - wa, H, zb) if s < 0 else V(x + w, H, zb); brick_wall(o, E, wa - w, .6, ha, [])
        # yan nefin çatısı ve ön-arka üçgenleri
        xa, xi = x + s * (wa + .4), x + s * w; y0, y1 = H + ha - .05, H + ha + 1.25; p = [V(xa, y0, zb + .35), V(xa, y0, zf - .35), V(xi, y1, zf - .35), V(xi, y1, zb + .35)]; tiles(*(p if s > 0 else [p[1], p[0], p[3], p[2]]))
        for zz, d in ((zf, -1), (zb, 1)):
            q = [V(x + s * wa, H + ha, zz), V(xi, H + ha, zz), V(xi, y1 - .05, zz), V(x + s * wa, H + ha, zz)]
            if np.cross(q[1] - q[0], q[2] - q[0])[2] * d < 0: q = [q[1], q[0], q[3], q[2]]
            B("yuzey").q(*q, [(0, 0), (1, 0), (1, .4), (0, 0)], TUGLA, 0)
        box((xa - s * .12, y0 - .1, (zf + zb) / 2), (.5, .16, L + .7), SIVA, 10)
        # eğik ana çatı
        p = [V(x + s * (w + .45), H + h - .1, zb + .4), V(x + s * (w + .45), H + h - .1, zf - .4), V(x, H + h + 2.5, zf - .4), V(x, H + h + 2.5, zb + .4)]; tiles(*(p if s > 0 else [p[1], p[0], p[3], p[2]])); box((x + s * (w + .22), H + h - .2, (zf + zb) / 2), (.5, .2, L + .8), SIVA, 10)
        for i in range(int(L / .55)): box((x + s * (w + .12), H + h - .42, zf + .3 + i * .55), (.26, .22, .24), SIVA, 10, skip="c")
    for zz, d in ((zf, -1), (zb, 1)):   # alınlıklar
        u = -E if d < 0 else E; o = V(x - u[0] * w, H, zz); N_ = 8
        if d < 0: brick_wall(o, u, 2 * w, .6, h, [(w, 4.9, 1.9, 3.3)])
        else: brick(o, u, 2 * w, .6, h)
        for i in range(N_):
            k0, k1 = i / N_, (i + 1) / N_; f = lambda k: h + 2.45 * (1 - abs(2 * k - 1)); a_, b_ = o + u * 2 * w * k0, o + u * 2 * w * k1; B("yuzey").q(a_ + UP * h, b_ + UP * h, b_ + UP * f(k1), a_ + UP * f(k0), [(k0 * 6, 0), (k1 * 6, 0), (k1 * 6, -(f(k1) - h) / 1.5), (k0 * 6, -(f(k0) - h) / 1.5)], TUGLA, 0)
        for s in (-1, 1): tube(V(x + s * (w + .45), H + h - .12, zz + d * .3), V(x, H + h + 2.46, zz + d * .3), .16, SIVA, 10, 4)
    cross((x, H + h + 2.5, zf - .1), 1.0)
    box((x, H + .3, (zf + zb) / 2), (2 * wa + .3, .6, L + .3), GRANIT, 11, skip="d")   # subasman
    for q in (ha - .02,): box((x, H + q, zf + .02), (2 * w + .1, .2, .3), SIVA, 10)
    # apsis
    round_wall(x, H, zb, 3.2, 6.0, 0, math.pi, 10); prism((x, H, zb), [(3.4, 0), (3.4, .6), (3.25, .62)], GRANIT, 11, 20); prism((x, H + 6.0, zb), [(3.25, 0), (3.5, .1), (3.5, .28), (0, 2.1)], KIREMIT, 0, 20)
    for e in (.5, 1.5708, 2.64): d = V(math.cos(e), 0, math.sin(e)); u = V(d[2], 0, -d[0]); kil(V(x, H, zb) + d * 3.2 - u * .45, u, .9, 2.0, 4.1, 40, 472, 20, 1020, "kilisecam")
    # kasnak ve kubbe
    m = z + 5.6; y = H + h + 1.0; box((x, y + .2, m), (6.6, 2.6, 6.6), SIVA, 10, skip="d"); tiles_ = None; prism((x, y + 1.5, m), [(3.3, 0), (3.3, .2), (2.95, .26)], SIVA, 10, 16)
    round_wall(x, y + 1.7, m, 2.9, 2.3, 0, math.tau, 16)
    for i in range(8): e = (i + .5) * math.tau / 8; d = V(math.cos(e), 0, math.sin(e)); u = V(d[2], 0, -d[0]); kil(V(x, y + 1.7, m) + d * 2.94 - u * .42, u, .84, .35, 2.1, 40, 472, 20, 1020, "kilisecam"); e = i * math.tau / 8; tube(V(x + math.cos(e) * 2.95, y + 1.7, m + math.sin(e) * 2.95), V(x + math.cos(e) * 2.95, y + 3.9, m + math.sin(e) * 2.95), .13, MERMER, 10, 8)
    prism((x, y + 3.95, m), [(2.95, 0), (3.25, .1), (3.25, .3), (3.05, .34)], SIVA, 10, 32); lead((x, y + 4.25, m), 3.05, 40, 9, 24, .86); cross((x, y + 4.25 + 3.05 * .86, m), 1.25)
    # Revak: dört mermer sütun, üç kemer, kiremit örtü
    zp = zf - 2.7; cx = [x - 4.2, x - 1.5, x + 1.5, x + 4.2]
    for i, a in enumerate(cx): column(a, zp, 2.9, .2); post(a, zp, .3); arch(V(a, 0, zf), V(a, 0, zp), E, 2.9, 3.7, 4.0, .3, SIVA, 10, 8)
    for a, b in zip(cx[:-1], cx[1:]): arch(V(a, 0, zp), V(b, 0, zp), Nn, 2.9, 3.75, 4.05, .32, TUGLA, 0, 12)
    tiles(V(x + 4.75, 4.0, zp - .4), V(x - 4.75, 4.0, zp - .4), V(x - 4.75, 4.95, zf), V(x + 4.75, 4.95, zf)); box((x, 4.02, zp - .14), (9.3, .14, .6), SIVA, 10); flat(x - 4.5, zp, x + 4.5, zf, 3.98, SIVA, 23, down=True)
    for s in (-1, 1): q = [V(x + s * 4.5, 4.0, zp - .2), V(x + s * 4.5, 4.0, zf), V(x + s * 4.5, 4.9, zf), V(x + s * 4.5, 4.05, zp - .2)]; q = q if s < 0 else [q[1], q[0], q[3], q[2]]; B("yuzey").q(*q, [(0, 0), (1, 0), (1, .4), (0, .1)], SIVA, 10)
    for k in range(3): box((x, H + .09 - k * .0 + k * .1, zf - .55 + k * .17), (3.4 - k * .1, .18, .9 - k * .34), MERMER, 10, skip="d")
    f = V(x + .95, H + .3, zf - .04); kil(f, -E, .95, 0, 2.5, 1024, 1536, 0, 1024); kil(f - E * .95, -E, .95, 0, 2.5, 1536, 1024 + 3, 0, 1024)
    for s in (-1, 1): box((x + s * 1.08, H + 1.6, zf - .1), (.26, 2.7, .24), MERMER, 10)
    box((x, H + 2.95, zf - .1), (2.5, .28, .28), MERMER, 10); kil(V(x + .85, H + 3.1, zf - .05), -E, 1.7, 0, .72, 1546, 2038, 90, 320)
    kil(V(x + 1.5, H, zp - .31), -E, 3.0, 3.72, 4.0, 1536, 2048, 512, 640) if False else kil(V(x + 1.35, 0, zp - .45), -E, 2.7, 3.93, 4.6, 1536, 2048, 512, 640); box((x, 4.27, zp - .41), (2.8, .74, .06), SIVA, 10)
    tube(V(x, 3.97, zf - 1.3), V(x, 3.5, zf - 1.3), .012, SIVA, 17, 4); smooth_ring((x, 3.2, zf - 1.3), [(.05, 0), (.15, .08), (.17, .2), (.1, .32)], SIVA, 22, 12, "isik")
    # Çan kulesi
    a, b, k = x - 11.2, z - 1.6, 1.75; solid.append([a - k, b - k, a + k, b + k]); block.append([a - k, b - k, a + k, b + k, 0, 19]); box((a, H + .35, b), (2 * k + .3, .7, 2 * k + .3), GRANIT, 11, skip="d")
    fc = ((V(a + k, H, b + k), -Nn), (V(a + k, H, b - k), -E), (V(a - k, H, b - k), Nn), (V(a - k, H, b + k), E))
    for o, u in fc:
        n = np.cross(u, UP); brick_wall(o, u, 2 * k, .7, 11.0, [(k, 5.6, .8, 2.0)]); 
        for s in (0, 2 * k): tube(o + u * s + UP * .7, o + u * s + UP * 11, .2, SIVA, 10, 4)
        arch(V(a, 0, b) + n * (k - .2) - u * (k - .3), V(a, 0, b) + n * (k - .2) + u * (k - .3), n, H + 13.6, H + 14.7, H + 15.2, .4, SIVA, 10, 12)
        box(V(a, H + 11.75, b) + n * (k - .1), (2 * k, .9, .16) if abs(u[0]) > .5 else (.16, .9, 2 * k), SIVA, 10)
    for y in (11.1, 15.3): box((a, H + y, b), (2 * k + .7, .26, 2 * k + .7), SIVA, 10)
    for s in (-1, 1):
        for q in (-1, 1): box((a + s * (k - .2), H + 13.2, b + q * (k - .2)), (.5, 4.0, .5), SIVA, 10)
    flat(a - k, b - k, a + k, b + k, H + 11.24, SIVA, 11); prism((a, H + 15.43, b), [(2.55, 0), (0, 3.4)], KIREMIT, 0, 4, math.pi / 4); cross((a, H + 18.7, b), 1.1)
    tube(V(a - k, H + 14.5, b), V(a + k, H + 14.5, b), .07, SIVA, 23, 6); smooth_ring((a, H + 13.15, b), [(.68, 0), (.62, .1), (.48, .4), (.42, .85), (.3, 1.1), (.05, 1.18)], SIVA, 21, 24)
    # Bahçe: selviler, güller, alçak taş duvar ve kapısı
    for bx, bz in ((-15, 3), (15, 3), (-15, 10), (15, 10), (-12, 17), (12, 17)): put("selvi", x + bx, H, z + bz, Q.uniform(0, 6), Q.uniform(.8, 1.1)); post(x + bx, z + bz, .28)
    for i in range(7): put("cali", x - 13 + i * 1.7 + (13.5 if i > 3 else 0), H, z + 15.5, Q.uniform(0, 6), .8)
    for s in (-1, 1): box((x + s * 20.2, H + .4, z + 8), (.3, .8, 25), ESKI, 10, skip="d"); box((x + s * 20.2, H + .84, z + 8), (.42, .1, 25.1), MERMER, 11); solid.append([x + s * 20.2 - .2, z - 4.5, x + s * 20.2 + .2, z + 20.5])
    box((x, H + .4, z + 20.4), (40.4, .8, .3), ESKI, 10, skip="d"); box((x, H + .84, z + 20.4), (40.5, .1, .42), MERMER, 11); solid.append([x - 20.3, z + 20.2, x + 20.3, z + 20.6])

def scrapyard(c, r):
    """3x2 kare açık hurdalık. Girişi güneydeki yola bakar; hurda yığınlarını oyun koyar (scripts/hurda.gd)."""
    x, z = (c + 1 - OX) * T, (r + 1 - OY) * T; X0, X1, Z0, Z1 = x - 20.6, x + 20.6, z - 20.6, z + 6.6; Q = random.Random(5)
    poly([(x - 21, z - 21), (x + 21, z - 21), (x + 21, z + 7), (x - 21, z + 7)], .02, CAKIL, 13); gmark(x - 21, z - 21, x + 21, z + 7, 0)
    poly([(x - 3.2, z - 14), (x + 3.2, z - 14), (x + 3.2, z + 7), (x - 3.2, z + 7)], .035, CAKIL, 11); poly([(X0 + .6, z - .4), (X0 + 9.4, z - .4), (X0 + 9.4, z + 6), (X0 + .6, z + 6)], .04, BETON, 11)
    def fence(x0, z0, x1, z1, F=2.9):
        n = max(1, int(round((abs(x1 - x0) + abs(z1 - z0)) / .95))); hz = x0 != x1
        for i in range(n):
            a, b = x0 + (x1 - x0) * (i + .5) / n, z0 + (z1 - z0) * (i + .5) / n; hh = F + Q.uniform(-.18, .18); w = abs(x1 - x0 + z1 - z0) / n; t = Q.choice([23, 18, 17, 11, 23, 9, 13, 23])
            box((a, hh / 2, b), (w - .02, hh, .05) if hz else (.05, hh, w - .02), SIVA, t, skip="d")
            for k in range(3): d = (k - 1) * w * .3; box((a + (d if hz else 0), hh / 2, b + (0 if hz else d)), (.07, hh - .04, .11) if hz else (.11, hh - .04, .07), SIVA, t, skip="d")   # oluklar
            if i % 3 == 0: box((a - (w / 2 if hz else 0), 1.6, b - (0 if hz else w / 2)), (.12, 3.2, .12), SIVA, 16)
        solid.append([min(x0, x1) - .1, min(z0, z1) - .1, max(x0, x1) + .1, max(z0, z1) + .1])
    fence(X0, Z0, X1, Z0); fence(X0, Z0, X0, Z1); fence(X1, Z0, X1, Z1); fence(X0, Z1, x - 4.6, Z1); fence(x + 4.6, Z1, X1, Z1)
    for s in (-1, 1):
        box((x + s * 4.6, 2.7, Z1), (.3, 5.4, .3), SIVA, 17); post(x + s * 4.6, Z1, .3)
        for k in range(8): box((x + s * (4.75 + k * .5), 1.35, Z1 - .2), (.06, 2.5, .05), SIVA, 16)   # içeri açık duran kapı kanadı
        for y in (.2, 1.4, 2.6): box((x + s * 6.5, y, Z1 - .2), (3.7, .07, .07), SIVA, 16)
    box((x, 4.95, Z1), (9.6, 1.3, .16), SIVA, 16); picture("tabela", V(x - 4.5, 0, Z1 + .09), V(1, 0, 0), 9.0, 4.38, 5.5, 31, 2, 16); picture("tabela", V(x + 4.5, 0, Z1 - .09), V(-1, 0, 0), 9.0, 4.38, 5.5, 31, 2, 16)
    # Şeref'in barakası: kapının solunda, sundurmalı
    a, b = X0 + 4.6, z + 2.6; box((a, 1.5, b), (6.4, 3.0, 4.2), SIVA, 26, skip="d"); u = V(1, 0, 0); 
    for i in range(16): box((a - 3.0 + i * .4, 1.5, b - 2.12), (.05, 2.9, .05), SIVA, 23); box((a + 3.22, 1.5, b - 1.9 + i * .25), (.05, 2.9, .05), SIVA, 23)
    B("yuzey").q(V(a - 3.6, 2.95, b + 2.5), V(a + 3.9, 2.95, b + 2.5), V(a + 3.9, 3.5, b - 3.9), V(a - 3.6, 3.5, b - 3.9), [(0, 0), (4, 0), (4, 3), (0, 3)], SIVA, 11); B("yuzey").q(V(a - 3.6, 3.42, b - 3.9), V(a + 3.9, 3.42, b - 3.9), V(a + 3.9, 2.87, b + 2.5), V(a - 3.6, 2.87, b + 2.5), [(0, 0), (4, 0), (4, 3), (0, 3)], SIVA, 23); box((a + .15, 3.46, b - 3.9), (7.5, .14, .06), SIVA, 16)
    for s in (-1, 1): box((a + .1 + s * 3.4, 1.7, b - 3.7), (.12, 3.4, .12), SIVA, 23); post(a + .1 + s * 3.4, b - 3.7, .12)
    picture("pencere", V(a + 1.0, 0, b - 2.16), -u, 1.0, .02, 2.2, 13, 8, 2); picture("pencere", V(a + 3.0, 0, b - 2.16), -u, 1.5, .95, 2.15, 3, 8, 2); picture("pencere", V(a + 3.26, 0, b + .8), V(0, 0, -1), 1.5, .95, 2.15, 5, 8, 2)
    solid.append([a - 3.3, b - 2.2, a + 3.3, b + 2.2]); block.append([a - 3.2, b - 2.1, a + 3.2, b + 2.1, 0, 3.1])
    # Doğu yanında sundurma: raflarda motor ve parça
    sx0, sx1 = X1 - 4.4, X1 - .3; sz0, sz1 = z - 13.0, z + 1.0
    for i in range(5): zz = sz0 + i * (sz1 - sz0) / 4; box((sx0, 1.6, zz), (.14, 3.2, .14), SIVA, 16); post(sx0, zz, .15); box(((sx0 + sx1) / 2, 3.2, zz), (4.2, .14, .1), SIVA, 16)
    B("yuzey").q(V(sx0 - .7, 3.15, sz1 + .5), V(sx1 + .2, 3.7, sz1 + .5), V(sx1 + .2, 3.7, sz0 - .5), V(sx0 - .7, 3.15, sz0 - .5), [(0, 0), (3, 0), (3, 8), (0, 8)], SIVA, 11); B("yuzey").q(V(sx0 - .7, 3.1, sz0 - .5), V(sx1 + .2, 3.65, sz0 - .5), V(sx1 + .2, 3.65, sz1 + .5), V(sx0 - .7, 3.1, sz1 + .5), [(0, 0), (3, 0), (3, 8), (0, 8)], SIVA, 23); block.append([sx0 - .7, sz0 - .5, sx1, sz1 + .5, 3.1, 3.6])
    for k in range(4):
        zz = sz0 + 1.8 + k * 3.45
        for y in (.5, 1.35, 2.2): box((sx1 - .6, y, zz), (.9, .06, 3.1), SIVA, 21)
        for s in (-1, 1):
            for d in (-1, 1): box((sx1 - .6 + d * .42, 1.25, zz + s * 1.52), (.06, 2.5, .06), SIVA, 16)
    solid.append([sx1 - 1.1, sz0, sx1, sz1])
    # Kuzeyde pres balyaları duvarı, köşede vinç
    for i in range(12):
        for k in range(Q.choice([2, 3, 3, 4])):
            c_ = (x - 10.5 + i * 1.95 + Q.uniform(-.1, .1), .44 + k * .84, Z0 + 1.35 + Q.uniform(-.15, .15)); t0 = Q.choice([18, 19, 21, 23, 9, 20, 22, 16]); box(c_, (1.8, .82, 1.5), ESKI, t0, Q.uniform(-.09, .09))
            for q in range(7): box((c_[0] + Q.uniform(-.7, .7), c_[1] + Q.uniform(-.32, .32), c_[2] + .76), (Q.uniform(.2, .8), Q.uniform(.05, .2), .12), ESKI, Q.choice([16, 17, 23, t0, 11]), Q.uniform(-.3, .3))
    solid.append([x - 11.6, Z0, x + 12, Z0 + 2.3]); block.append([x - 11.4, Z0 + .5, x + 11.8, Z0 + 2.1, 0, 2.6])
    a, b = X0 + 4.2, Z0 + 4.6; prism((a, 0, b), [(1.6, 0), (1.6, .5), (1.2, .5), (1.2, .9)], SIVA, 17, 12); box((a, 1.9, b), (2.0, 2.0, 2.4), SIVA, 21); picture("pencere", V(a + .9, 0, b + 1.22), V(-1, 0, 0), 1.7, 1.7, 2.7, 3, 8, 2) if False else picture("pencere", V(a - .85, 0, b + 1.22), V(1, 0, 0), 1.7, 1.7, 2.7, 3, 8, 2); post(a, b, 2.0); block.append([a - 1, b - 1.2, a + 1, b + 1.2, 0, 2.9])
    tip = V(a + 6.2, 8.6, b + 1.6); root = V(a, 2.6, b - .6); d = tip - root; side = np.cross(d / np.linalg.norm(d), UP) * .32
    for s in (-1, 1):
        for q in (0, .5): tube(root + side * s + UP * q, tip + side * s * .5 + UP * q * .5, .055, SIVA, 21, 5)
    for i in range(12):
        p, q = root + d * i / 12, root + d * (i + 1) / 12; k0, k1 = 1 - .5 * i / 12, 1 - .5 * (i + 1) / 12
        for s in (-1, 1): tube(p + side * s * k0, q + side * s * k1 + UP * .5 * k1, .025, SIVA, 21, 4)
        tube(p + side * k0, q - side * k1, .025, SIVA, 21, 4)
    tube(tip, tip - UP * 4.1, .03, SIVA, 16, 4); smooth_ring(tuple(tip - UP * 4.6), [(.0, .02), (.8, 0), (.85, .1), (.85, .34), (.5, .46), (.12, .5)], SIVA, 16, 20)
    for i in range(9): put("lastik", X0 + 1.4 + (i % 3) * .78, .02, z - 6.8 - (i // 3) * .8, i)
    solid.append([X0 + .8, z - 8.9, X0 + 3.6, z - 6.2])

def pitch(c, r):
    x, z = (c + 1.5 - OX) * T, (r + 1 - OY) * T; poly([(x - 28, z - 21), (x + 28, z - 21), (x + 28, z + 21), (x - 28, z + 21)], H - .002, PARKE)
    for i in range(10): poly([(x - 25 + i * 5, z - 16), (x - 20 + i * 5, z - 16), (x - 20 + i * 5, z + 16), (x - 25 + i * 5, z + 16)], H + .01, CIM, 6 if i % 2 else 0)
    def pl(x0, z0, x1, z1): q = [V(x0, H + .025, z1), V(x1, H + .025, z1), V(x1, H + .025, z0), V(x0, H + .025, z0)]; B("boya").q(*q, [(p[0], p[2]) for p in q], 0, 0)
    for s in (-1, 1): pl(x - 23, z + s * 14 - .06, x + 23, z + s * 14 + .06); pl(x + s * 23 - .06, z - 14, x + s * 23 + .06, z + 14); pl(x + s * 17 - .06, z - 7, x + s * 17 + .06, z + 7); pl(*sorted((x + s * 17, x + s * 23))[:1], z - 7.06, sorted((x + s * 17, x + s * 23))[1], z - 6.94); pl(sorted((x + s * 17, x + s * 23))[0], z + 6.94, sorted((x + s * 17, x + s * 23))[1], z + 7.06)
    pl(x - .06, z - 14, x + .06, z + 14)
    for i in range(24): a = i * math.tau / 24; q = V(x + math.cos(a) * 4, H + .025, z + math.sin(a) * 4); e = V(-math.sin(a), 0, math.cos(a)) * .5; f = V(math.cos(a), 0, math.sin(a)) * .05; w = [q - e + f, q + e + f, q + e - f, q - e - f]; w = w if np.cross(w[1] - w[0], w[3] - w[0])[1] > 0 else w[::-1]; B("boya").q(*w, [(p[0], p[2]) for p in w], 0, 0)
    for s in (-1, 1):
        for q in (-3, 3): tube((x + s * 23, H, z + q), (x + s * 23, 2.6, z + q), .06, SIVA, 22, 6)
        tube((x + s * 23, 2.6, z - 3), (x + s * 23, 2.6, z + 3), .06, SIVA, 22, 6)
    E = [(V(x + 25.2, H, z + 16.2), V(0, 0, -1), 32.4), (V(x + 25.2, H, z - 16.2), V(-1, 0, 0), 50.4), (V(x - 25.2, H, z - 16.2), V(0, 0, 1), 32.4), (V(x - 25.2, H, z + 16.2), V(1, 0, 0), 50.4)]
    for o, u, w in E:
        for y in (0, 1.6, 3.2):
            for a, b in ((o, u), (o + u * w, -u)): B("demir").q(a + UP * y, a + b * w + UP * y, a + b * w + UP * (y + 1.6), a + UP * (y + 1.6), [(0, 0), (w, 0), (w, 1), (0, 1)], 0, 1)
        for i in range(int(w // 6) + 1): p = o + u * min(i * 6, w); tube(p, p + UP * 4.9, .05, SIVA, 20, 5)
        q = o + u * w; solid.append([min(o[0], q[0]) - .1, min(o[2], q[2]) - .1, max(o[0], q[0]) + .1, max(o[2], q[2]) + .1])
    for a in (-1, 1):
        for b in (-1, 1):
            p = V(x + a * 18, H, z + b * 17.4); tube(p, p + UP * 11, .13, SIVA, 11, 6, .08); box(p + V(0, 11, -b * .3), (2.4, .9, .25), SIVA, 22); post(p[0], p[2], .2)
    picture("levha", V(x - 5, 0, z - 16.4), V(-1, 0, 0), 0.01, 3, 3.01, 6, 2, 16)
    o = V(x + 6, 0, z + 16.4) - V(12, 0, 0) ; picture("levha", o, V(1, 0, 0), 9, 2.4, 3.525, 6, 2, 16); picture("levha", V(x + 4.5, 0, z - 16.4), V(-1, 0, 0), 9, 2.4, 3.525, 6, 2, 16)

def always(f):
    """Uzaktan da olduğu gibi çizilen yapı (sade hâli yoktur)."""
    def g(c, r, *a):
        global cur; keep = cur; cur = ("z%d" % cur[0], cur[1]); f(c, r, *a); cur = keep
    return g
def disk(c, n, r, l, t, k=20):
    a = np.cross(UP, n); P_ = lambda i: c + (a * math.cos(i * math.tau / k) + UP * math.sin(i * math.tau / k)) * r
    for i in range(0, k, 2): B("yuzey").q(c, P_(i), P_(i + 1), P_(i + 2), [(0, 0), (.1, 0), (.1, .1), (0, .1)], l, t)
def flag(p, u, h, w, y):
    """Ay yıldızlı bayrak, iki yüzü de görünür."""
    tube(p, p + UP * (y + h + .3), .07, SIVA, 22, 6); prism(p + UP * (y + h + .3), [(.12, 0), (.12, .2), (0, .25)], SIVA, 21, 6)
    for s in (1, -1):
        n = np.cross(u, UP) * s; o = p + UP * y; q = [o, o + u * w, o + u * w + UP * h, o + UP * h]; q = q if s > 0 else [q[1], q[0], q[3], q[2]]
        B("yuzey").q(*[v + n * .02 for v in q], [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 18)
        m = o + UP * h / 2 + u * h * .5; disk(m + n * .05, n, h * .25, SIVA, 22); disk(m + u * h * .0625 + n * .08, n, h * .2, SIVA, 18)
        e = m + u * h * .36 + n * .05; P_ = lambda k, r: e - u * math.cos(k * math.pi / 5) * r + UP * math.sin(k * math.pi / 5) * r * s
        for k in range(0, 10, 2):
            t = [e, P_(k - 1, h * .048), P_(k, h * .125), P_(k + 1, h * .048)]; t = t if np.cross(t[1] - t[0], t[2] - t[0]) @ n > 0 else t[::-1]; B("yuzey").q(*t, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 22)
def faces(x, z, w, d): return [(V(x + w / 2, 0, z + d / 2), V(0, 0, -1), V(1, 0, 0), d), (V(x + w / 2, 0, z - d / 2), V(-1, 0, 0), V(0, 0, -1), w), (V(x - w / 2, 0, z - d / 2), V(0, 0, 1), V(-1, 0, 0), d), (V(x - w / 2, 0, z + d / 2), V(1, 0, 0), V(0, 0, 1), w)]
def civic(x, z, w, d, floors, fh, t, trim):
    """Kamu binası: düz cepheler, pencere kuşakları, çatı parapeti."""
    h = H + .5 + floors * fh; look = new_look(); look["sym"] = 1
    for o, u, n, W in faces(x, z, w, d):
        wall(o, u, W, 0, H + .5, SIVA, 11); facade(o, u, n, W, H + .5, floors, fh, SIVA, t, look, lod=1)
        for f in range(floors + 1): box(o + u * W / 2 + n * .05 + UP * (H + .5 + f * fh), (W + .1 if abs(u[0]) > .5 else .22, .24, .22 if abs(u[0]) > .5 else W + .1), SIVA, trim)
        box(o + u * W / 2 - n * .12 + UP * (h + .45), (W if abs(u[0]) > .5 else .24, .9, .24 if abs(u[0]) > .5 else W), SIVA, t)
    flat(x - w / 2, z - d / 2, x + w / 2, z + d / 2, h, CAKIL, 11); box((x + w * .2, h + 1.2, z), (4.5, 2.4, 3.6), SIVA, 11, skip="d")
    solid.append([x - w / 2, z - d / 2, x + w / 2, z + d / 2]); block.append([x - w / 2, z - d / 2, x + w / 2, z + d / 2, 0, h])
    return h
def entrance(x, z, w, s, sign, sw=9.0, y=4.1, t=22):
    """Giriş: cam kapı, saçak, basamak ve tabela. s: baktığı yön (+1 güney)."""
    u = V(s, 0, 0); p = V(x, 0, z); B("vitrin").q(*[p + u * a + V(0, b, s * .12) for a, b in ((-w / 2, H), (w / 2, H), (w / 2, 3.1), (-w / 2, 3.1))], [(0, 0), (w, 0), (w, 3), (0, 3)])
    box((x, 3.3, z + s * 1.6), (w + 2, .3, 3.4), SIVA, t, skip=""); box((x, H + .1, z + s * 1.2), (w + 1.4, .2, 2.4), GRANIT, 10, skip="d")
    for a in (-1, 1): tube((x + a * (w / 2 + .7), H, z + s * 2.9), (x + a * (w / 2 + .7), 3.2, z + s * 2.9), .11, SIVA, 11, 8); post(x + a * (w / 2 + .7), z + s * 2.9, .2)
    picture("levha", p - u * sw / 2 + V(0, 0, s * .16), u, sw, y, y + sw / 8, sign, 2, 16)
@always
def hospital(c, r):
    x, z = (c + 1 - OX) * T, (r + .5 - OY) * T; poly([(x - 21, z - 14), (x + 21, z - 14), (x + 21, z + 14), (x - 21, z + 14)], H - .002, PLAKA, 10)
    civic(x, z + 3, 34, 15, 5, 3.6, 22, 19); entrance(x - 4, z - 4.5, 7, -1, 17, 12, 4.15)
    civic(x + 13, z - 8, 8.5, 7, 1, 3.6, 10, 18); entrance(x + 13, z - 11.5, 4, -1, 29, 4.6, 3.55, 18)
    for a in (-1, 1): put("cali", x - 4 + a * 6.4, H, z - 6.2, 0, 1.1); put("agac", x - 4 + a * 11.4, H, z - 9.5, a, .8); post(x - 4 + a * 11.4, z - 9.5, .22)
    flag(V(x - 18.6, H, z - 7), V(1, 0, 0), 1.6, 2.4, 6.5); post(x - 18.6, z - 7, .2)
@always
def school(c, r):
    x, z = (c + 1 - OX) * T, (r + .5 - OY) * T; poly([(x - 21, z - 14), (x + 21, z - 14), (x + 21, z + 14), (x - 21, z + 14)], H - .002, PARKE, 10)
    civic(x, z + 5.5, 36, 13, 3, 3.7, 1, 18); entrance(x, z - 1, 5.5, -1, 18, 11, 4.2, 18)
    flag(V(x - 9, H, z - 5), V(1, 0, 0), 1.7, 2.55, 7.0); post(x - 9, z - 5, .2)
    for a, b in ((x - 20.4, x - 4), (x + 4, x + 20.4)):   # bahçe parmaklığı
        for o, u in ((V(a, H, z - 12.6), V(1, 0, 0)), (V(b, H, z - 12.6), V(-1, 0, 0))): B("demir").q(o, o + u * (b - a), o + u * (b - a) + UP * 1.5, o + UP * 1.5, [(0, 0), (b - a, 0), (b - a, 1), (0, 1)], 0, 1)
        solid.append([a, z - 12.7, b, z - 12.5]); [box((v, H + .85, z - 12.6), (.4, 1.7, .4), SIVA, 1, skip="d") for v in (a, b)]
    for a in (-17, -12.5, 13, 17.5): put("agac", x + a, H, z - 9.5, a, .85); post(x + a, z - 9.5, .22)
    for s in (-1, 1): tube((x + 9 + s * 4.5, H, z - 7), (x + 9 + s * 4.5, 3.1, z - 7), .06, SIVA, 17, 6); box((x + 9 + s * 4.1, 3.0, z - 7), (.06, .9, 1.4), SIVA, 22); post(x + 9 + s * 4.5, z - 7, .15)
@always
def stadium(c, r):
    x, z = (c + 2 - OX) * T, (r + 3 - OY) * T; X, D, h = 31, 45, 11.5; poly([(x - 35, z - 49), (x + 35, z - 49), (x + 35, z + 49), (x - 35, z + 49)], H - .002, PLAKA, 10)
    solid.append([x - X, z - D, x + X, z + D]); block.append([x - X, z - D, x + X, z + D, 0, 6.2]); flat(x - 22, z - 35, x + 22, z + 35, .157, SIVA, 4)
    for i in range(11): flat(x - 20, z - 33 + i * 6, x + 20, z - 27 + i * 6, .17, CIM, 6 if i % 2 else 0)
    def ln(x0, z0, x1, z1): q = [V(x0, .19, z1), V(x1, .19, z1), V(x1, .19, z0), V(x0, .19, z0)]; B("yuzey").q(*q, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 22)
    for s in (-1, 1): ln(x + s * 18 - .08, z - 31, x + s * 18 + .08, z + 31); ln(x - 18, z + s * 31 - .08, x + 18, z + s * 31 + .08); ln(x - 10, z + s * 21 - .08, x + 10, z + s * 21 + .08); [ln(x + q * 10 - .08, min(z + s * 21, z + s * 31), x + q * 10 + .08, max(z + s * 21, z + s * 31)) for q in (-1, 1)]
    ln(x - 18, z - .08, x + 18, z + .08)
    for i in range(9):   # tribün basamakları
        a, b, y = 22 + i, 35 + i, .6 + i * .62; t = [18, 22, 19][i // 3]
        for x0, z0, x1, z1 in ((x - a - 1, z - b - 1, x - a, z + b + 1), (x + a, z - b - 1, x + a + 1, z + b + 1), (x - a, z - b - 1, x + a, z - b), (x - a, z + b, x + a, z + b + 1)): flat(x0, z0, x1, z1, y, SIVA, t)
        for o, u, W in ((V(x - a, 0, z - b), V(0, 0, 1), 2 * b), (V(x + a, 0, z + b), V(0, 0, -1), 2 * b), (V(x - a, 0, z + b), V(1, 0, 0), 2 * a), (V(x + a, 0, z - b), V(-1, 0, 0), 2 * a)): wall(o + u * W, -u, W, y - .62, y, SIVA, 11)
    for o, u, n, W in faces(x, z, 2 * X, 2 * D):
        wall(o, u, W, 0, h, SIVA, 22); wall(o + u * W - n * .3, -u, W, 6, h, SIVA, 10); hz = abs(u[0]) > .5
        box(o + u * W / 2 - n * .15 + UP * (h + .1), (W + .5 if hz else .7, .3, .7 if hz else W + .5), SIVA, 17); box(o + u * W / 2 + n * .06 + UP * 8.6, (W + .2 if hz else .3, 1.5, .3 if hz else W + .2), SIVA, 18); box(o + u * W / 2 + n * .06 + UP * 7.55, (W + .2 if hz else .28, .4, .28 if hz else W + .2), SIVA, 19)
        for i in range(int(W // 6) + 1): p = o + u * (i * W / (W // 6)); box(p + n * .3 + UP * h / 2, (.5, h, .9) if hz else (.9, h, .5), SIVA, 11, skip="d")
        for i in range(int(W // 6)):   # giriş kapıları ve gişeler
            p = o + u * ((i + .5) * W / (W // 6) - 1.5) + n * .05
            if i % 2 == 0: B("yuzey").q(p + UP * H, p + u * 3 + UP * H, p + u * 3 + UP * 3.4, p + UP * 3.4, [(0, 0), (1, 0), (1, 1), (0, 1)], SIVA, 17); [box(p + u * (q + .5) + UP * 1.7 + n * .05, (.07, 3.3, .07), SIVA, 11, skip="cd") for q in range(3)]
            else: picture("pencere", p + n * .04, u, 3, 3.9, 6.4, (i * 5) % 12, 8, 2)
        w = 16 if hz else 20; picture("levha", o + u * (W - w) / 2 + n * .85, u, w, 8.9, 8.9 + w / 8, 19, 2, 16)
        q = o + u * (W - w) / 2 + n * .8; B("yuzey").q(q + u * w + UP * 8.9, q + UP * 8.9, q + UP * (8.9 + w / 8), q + u * w + UP * (8.9 + w / 8), [(0, 0), (1, 0), (1, .3), (0, .3)], SIVA, 17)
    for s in (-1, 1):   # tribün çatıları
        box((x + s * 26.2, 13.2, z), (11, .35, 2 * D - 6), SIVA, 22)
        for i in range(9): a = z - D + 5 + i * 10; tube((x + s * 30.6, 6, a), (x + s * 30.6, 15.6, a), .16, SIVA, 11, 6); tube((x + s * 30.6, 15.6, a), (x + s * 21, 13.4, a), .09, SIVA, 11, 5)
        for q in (-1, 1):   # ışık direkleri
            p = V(x + s * 32.6, H, z + q * 46.5); tube(p, p + UP * 27, .34, SIVA, 11, 8, .2); f = V(-s, 0, -q) / math.sqrt(2); yaw = math.atan2(f[0], f[2]); post(p[0], p[2], .45)
            box(p + UP * 27.5, (5.4, 3.4, .3), SIVA, 17, yaw); rt = np.cross(UP, f)
            for i in range(4):
                for j in range(3): e = p + UP * (26.45 + j * 1.05) + rt * (i - 1.5) * 1.25 + f * .18; B("yuzey").q(e - rt * .45 - UP * .4, e + rt * .45 - UP * .4, e + rt * .45 + UP * .4, e - rt * .45 + UP * .4, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 22)
    for a in (-24, -12, 12, 24): [(put("agac", x + a, H, z + s * 47.4, a, .7), post(x + a, z + s * 47.4, .2)) for s in (-1, 1)]
CLOCK = []
@always
def clock_tower(c, r):
    x, z = (c - OX) * T, (r - OY) * T; poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .01, PLAKA, 0); a0 = math.pi / 8; ST, TR = 3, 22
    prism((x, 0, z), [(5.2, H), (5.2, .45), (4.6, .45), (4.6, .75), (4.0, .75), (4.0, 1.05), (0, 1.05)], MERMER, 0, 8, a0)
    for i in range(8): q = a0 + i * math.tau / 8; column(x + math.cos(q) * 3.1, z + math.sin(q) * 3.1, 4.7, .24, y0=1.05)
    for i in range(8): p, q = [V(x + math.cos(a0 + k * math.tau / 8) * 3.1, 0, z + math.sin(a0 + k * math.tau / 8) * 3.1) for k in (i, i + 1)]; d = (p + q) / 2 - V(x, 0, z); arch(p, q, d / np.linalg.norm(d), 4.7, 5.7, 6.1, .5, SIVA, ST, 10)
    prism((x, 0, z), [(3.6, 6.1), (3.75, 6.5), (3.75, 6.75), (0, 6.75)], SIVA, TR, 8, a0); prism((x, 0, z), [(0, 6.05), (3.6, 6.1)][::1], SIVA, TR, 8, a0)
    for i in range(8): q = a0 + (i + .5) * math.tau / 8; box((x + math.cos(q) * 3.35, 7.1, z + math.sin(q) * 3.35), (.1, .75, 2.3), SIVA, TR, -q, skip="d")
    prism((x, 0, z), [(1.95, 1.05), (1.9, 12.2), (2.35, 12.6), (2.35, 12.9), (1.95, 13.1)], SIVA, ST, 8, a0)
    for y in (8.6, 10.4): prism((x, 0, z), [(1.9, y), (2.04, y + .06), (2.04, y + .24), (1.9, y + .3)], SIVA, TR, 8, a0)
    for i in range(4): q = i * math.pi / 2; n = V(math.sin(q), 0, math.cos(q)); u = np.cross(UP, n); o = V(x, 0, z) + n * 1.83; picture("pencere", o - u * .45, u, .9, 9.0, 10.2, 12 + i, 8, 2); picture("pencere", o - u * .45, u, .9, 7.1, 8.4, i, 8, 2)
    box((x, 14.6, z), (3.3, 3.2, 3.3), SIVA, ST); box((x, 16.3, z), (3.9, .28, 3.9), SIVA, TR); box((x, 13.1, z), (3.7, .22, 3.7), SIVA, TR)
    for i in range(4):
        q = i * math.pi / 2; n = V(math.sin(q), 0, math.cos(q)); e = V(x, 14.7, z) + n * 1.67; disk(e, n, 1.36, SIVA, 17); disk(e + n * .03, n, 1.22, SIVA, 22, 24); u = np.cross(UP, n)
        for k in range(12): a = k * math.pi / 6; g = u * math.sin(a) + UP * math.cos(a); w = np.cross(n, g); L_ = .26 if k % 3 == 0 else .13; b = e + n * .06 + g * (1.12 - L_); B("yuzey").q(b - w * -.04, b + w * -.04, b + w * -.04 + g * L_, b - w * -.04 + g * L_, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 16) if np.cross(-w, g) @ n > 0 else B("yuzey").q(b + w * -.04, b - w * -.04, b - w * -.04 + g * L_, b + w * -.04 + g * L_, [(0, 0), (.1, 0), (.1, .1), (0, .1)], SIVA, 16)
        CLOCK.append([round(float(v), 3) for v in (*(e + n * .09), *n)])
    for i in range(8): q = a0 + i * math.tau / 8; tube((x + math.cos(q) * 1.35, 16.4, z + math.sin(q) * 1.35), (x + math.cos(q) * 1.35, 18.2, z + math.sin(q) * 1.35), .11, SIVA, TR, 6)
    prism((x, 0, z), [(1.75, 18.2), (1.85, 18.45), (0, 18.5)], SIVA, TR, 8, a0); prism((x, 0, z), [(0, 18.15), (1.75, 18.2)], SIVA, TR, 8, a0); smooth_ring((x, 17.0, z), [(.05, 0), (.5, .1), (.32, .7), (.1, .9)], SIVA, 21, 12); lead((x, 18.5, z), 1.55, 24, 6, 12, 1.15); alem((x, 20.2, z), .9); post(x, z, 4.9); block.append([x - 1.7, z - 1.7, x + 1.7, z + 1.7, 6, 16.3])
def container(x, y, z, t, w=6.06, yaw=0):
    box((x, y + 1.3, z), (w, 2.58, 2.44) if not yaw else (2.44, 2.58, w), SIVA, t, skip="" if y > .5 else "d")
@always
def quay(c, r):
    x, z = (c - OX) * T, (r - OY) * T; poly([(x - 7, z - 7), (x + 7, z - 7), (x + 7, z + 7), (x - 7, z + 7)], H - .002, BETON, 11); Q = random.Random(c)
    for a in (.6, 5.6): box((x, H + .02, z + a), (14, .05, .14), SIVA, 11, skip="d")
    box((x, H + .01, z + 6.3), (14, .03, .3), SIVA, 14, skip="d"); tube((x - 3.5, H, z + 6.5), (x - 3.5, .7, z + 6.5), .22, SIVA, 16, 8); tube((x + 3.5, H, z + 6.5), (x + 3.5, .7, z + 6.5), .22, SIVA, 16, 8)
    if c % 5 != 2 and c not in (67, 81):
        for a in (-3.2, 3.2):
            for j, b in enumerate((-4.9, -2.3)):
                n = Q.choice([1, 2, 2, 3]) if j else Q.choice([1, 2])
                for k in range(n): container(x + a, H + k * 2.6, z + b, Q.choice([18, 19, 20, 21, 8, 22, 5]))
        solid.append([x - 6.3, z - 6.2, x + 6.3, z - 1]); block.append([x - 6.2, z - 6.1, x + 6.2, z - 1.1, 0, 2.7])
    if c in (70, 75, 80):   # rıhtım vinci
        t = {70: 18, 75: 19, 80: 21}[c]; Y = 24
        for a in (-4.4, 4.4):
            for b in (.6, 5.6): box((x + a, Y / 2, z + b), (.7, Y, .7), SIVA, t); box((x + a, .45, z + b), (1.8, .7, .8), SIVA, 17); solid.append([x + a - .9, z + b - .5, x + a + .9, z + b + .5])
            box((x + a, 8, z + 3.1), (.55, .7, 5.4), SIVA, t); box((x + a * .55, Y + .3, z + 14), (.6, 1.1, 48), SIVA, t); tube((x + a, 8, z + .6), (x + a, Y, z + 5.6), .16, SIVA, t, 5)
            tube((x + a, Y, z + 3.1), (x + a * .3, Y + 11, z + 3.1), .3, SIVA, t, 6)
            for e in (34, 20, -8): tube((x + a * .3, Y + 11, z + 3.1), (x + a * .55, Y + .8, z + e), .07, SIVA, 17, 4)
        for b in (.6, 5.6): box((x, Y - .4, z + b), (9.4, .9, .7), SIVA, t); box((x, 8, z + b), (9, .6, .5), SIVA, t)
        for i in range(12): box((x, Y + .2, z - 9 + i * 4.2), (4.9, .25, .25), SIVA, t)
        box((x, Y + 1.6, z - 5), (4, 2.6, 5), SIVA, 22); box((x, Y - 1.4, z + 16), (2.2, 2.2, 2.4), SIVA, 17); [tube((x + a, Y - 2, z + 16), (x + a, 15.3, z + 16), .03, SIVA, 17, 3) for a in (-1, 1)]; box((x, 14.0, z + 16), (6.06, 2.58, 2.44), SIVA, 18 if t != 18 else 19)
def ship(x, z):
    """Rıhtıma bağlı konteyner gemisi; pruvası doğuya bakar."""
    L, w, yb, yd = 40, 6.6, -1.7, 4.2; P_ = [(-L, w * .86), (-L + 5, w), (L - 14, w), (L - 5, w * .55), (L + 3, .05)]
    for (a, p), (b, q) in zip(P_[:-1], P_[1:]):
        for s in (1, -1):
            m = lambda e, v: e - (3.5 if e > L - 6 else 0) * v
            for y0, y1, t in ((yb, .2, 18), (.2, yd + (1.2 if a >= L - 14 else 0), 19)):
                k0, k1 = (y0 < .3) * 1.0, (y1 < .3) * 1.0; f = [V(x + m(a, k0), y0, z + s * p), V(x + m(b, k0), y0, z + s * q), V(x + m(b, k1), y1, z + s * q), V(x + m(a, k1), y1, z + s * p)]; f = f if s > 0 else [f[1], f[0], f[3], f[2]]
                B("yuzey").q(*f, [(0, 0), (4, 0), (4, 1), (0, 1)], SIVA, t)
        B("yuzey").q(V(x + a, yd, z + p), V(x + b, yd, z + q), V(x + b, yd, z - q), V(x + a, yd, z - p), [(0, 0), (4, 0), (4, 4), (0, 4)], SIVA, 5)
    wall(V(x - L, 0, z - w * .86), V(0, 0, 1), 2 * w * .86, yb, yd, SIVA, 19); picture("levha", V(x - 12, 0, z - w - .03) + V(24, 0, 0), V(-1, 0, 0), 24, 0.6, 3.6, 28, 2, 16); Q = random.Random(7)
    for a, b, y0, y1 in ((8, 12, yd, yd + 8.5), (7, 13.2, yd + 8.5, yd + 11)):
        for o, u, n, W in faces(x - L + 8, z, a, b):
            wall(o, u, W, y0, y1, SIVA, 22)
            for i in range(int((y1 - y0) // 2.7) or 1): [picture("pencere", o + u * (.5 + j * 2) + n * .05, u, 1.2, y0 + .7 + i * 2.7, y0 + 1.9 + i * 2.7, (i + j) % 12, 8, 2) for j in range(int((W - .6) // 2))]
        flat(x - L + 8 - a / 2, z - b / 2, x - L + 8 + a / 2, z + b / 2, y1, SIVA, 22)
    box((x - L + 5.6, yd + 13, z), (2.4, 4.4, 3), SIVA, 18); tube((x - L + 9, yd + 11, z), (x - L + 9, yd + 17, z), .15, SIVA, 22, 6)
    for i in range(9):
        n = Q.choice([2, 3, 3, 4])
        for k in range(n):
            for j in range(5): container(x - L + 17 + i * 6.4, yd + k * 2.6, z + (j - 2) * 2.5, Q.choice([18, 19, 20, 21, 8, 22, 5, 9]))
def lighthouse(x, z):
    """Dalgakıran ve ucundaki fener."""
    Q = random.Random(3)
    for i in range(20):
        a = 104 + i * 2.4
        for s in (-1, 1): box((x + s * Q.uniform(2.2, 4), Q.uniform(-1.6, -.4), a), (Q.uniform(2.2, 3.6), Q.uniform(1.6, 2.6), Q.uniform(2.2, 3.6)), GRANIT, 11, Q.uniform(0, 3))
    box((x, -.5, 127), (3.4, 1.5, 50), BETON, 10); prism((x, 0, z), [(6, -2), (5.4, .9), (0, .9)], GRANIT, 11, 12); y = .9
    for i in range(6): r0, r1 = 2.4 - i * .17, 2.4 - (i + 1) * .17; smooth_ring((x, y, z), [(r0, 0), (r1, 2.5)], SIVA, 18 if i % 2 else 22, 20); y += 2.5
    prism((x, y, z), [(1.4, 0), (2.1, .3), (2.1, .55), (0, .55)], SIVA, 17, 16); smooth_ring((x, y + .55, z), [(1.0, 0), (1.0, 1.9)], SIVA, 14, 16, "isik"); [tube((x + math.cos(q * math.pi / 4) * 1.95, y + .5, z + math.sin(q * math.pi / 4) * 1.95), (x + math.cos(q * math.pi / 4) * 1.95, y + 1.5, z + math.sin(q * math.pi / 4) * 1.95), .04, SIVA, 22, 4) for q in range(8)]
    prism((x, y + 2.45, z), [(1.3, 0), (1.3, .15), (.15, 1.2), (0, 1.25)], SIVA, 18, 16)

def gallery(c, r, sign=0, t1=16, t2=21):
    """Oyuncunun galerisi: kuzeye bakan cam salon. İçi oyunda arabayla dolar."""
    x, z = (c + 1 - OX) * T, (r + .5 - OY) * T; poly([(x - 21, z - 14), (x + 21, z - 14), (x + 21, z + 14), (x - 21, z + 14)], .02, PLAKA, 0); gmark(x - 21, z - 14, x + 21, z + 14, 0)
    X, Z0, Z1, h = 18.5, z - 5.5, z + 12.5, 5.2; flat(x - X, Z0, x + X, Z1, .05, MERMER, 22); block.append([x - X, Z0 - 2, x + X, Z1, h, h + 1.4])
    wall(V(x - X, 0, Z1 + .3), V(1, 0, 0), 2 * X, 0, h, SIVA, 17); wall(V(x + X, 0, Z1), V(-1, 0, 0), 2 * X, 0, h, SIVA, 22); solid.append([x - X, Z1, x + X, Z1 + .3])
    box((x, h + .65, (Z0 + Z1) / 2 - 1), (2 * X + 1, 1.3, Z1 - Z0 + 2.6), SIVA, 16); flat(x - X, Z0, x + X, Z1, h - .01, SIVA, 22, down=True)
    box((x, h + .1, Z0 - 2.32), (2 * X + 1.04, .16, .1), SIVA, t2); picture("levha", V(x + 5.2, 0, Z0 - 2.33), V(-1, 0, 0), 10.4, h + .02, h + 1.3, sign, 2, 16)
    for a, b, w in ((x + X, x + 4, X - 4), (x - 4, x - X, X - 4)):
        p = V(a, .05, Z0); u = V(-1, 0, 0); B("vitrin").q(p, p + u * w, p + u * w + UP * h, p + UP * h, [(0, 0), (w, 0), (w, h), (0, h)]); solid.append([b, Z0 - .1, a, Z0 + .1])
        for i in range(5): box(p + u * i * w / 4 + UP * h / 2, (.09, h, .12), SIVA, 16)
    for s in (-1, 1):
        p = V(x + s * X, .05, Z1 if s > 0 else Z0); u = V(0, 0, -s); w = Z1 - Z0; B("vitrin").q(p, p + u * w, p + u * w + UP * h, p + UP * h, [(0, 0), (w, 0), (w, h), (0, h)]); solid.append([x + s * X - .1, Z0, x + s * X + .1, Z1])
        for i in range(5): box(p + u * i * w / 4 + UP * h / 2, (.12, h, .09), SIVA, 16)
        for b in (-14, 14): tube((x + s * b * .2 + s * 14, 0, z - 12.6), (x + s * b * .2 + s * 14, 7.5, z - 12.6), .06, SIVA, 11, 6); q = V(x + s * b * .2 + s * 14, 0, z - 12.6); post(q[0], q[2], .12); [B("yuzey").q(*w_, [(0, 0), (.4, 0), (.4, .3), (0, .3)], SIVA, t2 if b > 0 else 18) for w_ in ((q + V(0, 5.9, 0), q + V(2, 5.8, .2), q + V(2, 7.2, .2), q + V(0, 7.3, 0)), (q + V(2, 5.8, .2), q + V(0, 5.9, 0), q + V(0, 7.3, 0), q + V(2, 7.2, .2)))]
    for i in range(4):
        for j in range(2): lamp(x - 13.5 + i * 9, Z0 + 5 + j * 8, h - .03, 2.4, .22)
    box((x + 14.5, .55, Z1 - 1.6), (4.5, 1.1, .8), SIVA, 16); solid.append([x + 12.2, Z1 - 2, x + 16.8, Z1 - 1.2]); picture("levha", V(x + 7, 0, Z1 - .02), V(-1, 0, 0), 12, 2.2, 3.7, sign, 2, 16)

def gantry(c, r, k1, k2):
    pts = path(c, r, 2); (q, d) = pts[1]; n = np.array([-d[1], d[0]]); u = V(n[0], 0, n[1]); p = V(q[0], 0, q[1]); f = V(d[0], 0, d[1])
    for s in (-1, 1): tube(p + u * s * 7.6, p + u * s * 7.6 + UP * 6.9, .16, SIVA, 11, 8); post(*(p + u * s * 7.6)[[0, 2]], .25)
    for y in (6.0, 6.8): tube(p - u * 7.6 + UP * y, p + u * 7.6 + UP * y, .09, SIVA, 11, 6)
    for s, k in ((1, k1), (-1, k2)):
        a = p + f * s * .2 + u * s * 6.4; w = u * -s
        w2 = np.cross(UP, f * s); w2 = w2 / np.linalg.norm(w2); a = p + f * s * .2 + w2 * .4 ; picture("levha", a, w2, 6.4, 5.7, 7.1, k, 2, 16)
        b = a + w2 * 6.4 + UP * 7.1; B("yuzey").q(a + w2 * 6.4 + UP * 5.7, a + UP * 5.7, a + UP * 7.1, b, [(0, 0), (1, 0), (1, .3), (0, .3)], SIVA, 11)

# --- Kur ---
SP = np.array([])
for r in range(ROWS):
    for c in range(COLS):
        if chain(c, r): cur = (c // 4, r // 4); highway(c, r)
SP = np.array(SPINE)[::6]
# Haritada sonradan değişen kareler (eski harfleri): kalan binaların rastgele seçimleri hiç değişmesin diye önce eski harita kurulur, her karenin zar durumu saklanır.
OLD = {(19, 18): "Y", (21, 18): "B", (33, 18): "T", (33, 22): "p", (19, 24): "X", (39, 18): "T", (22, 24): "H", (19, 23): "W", (39, 20): "c",
    (45, 17): "t", (46, 17): "n", (47, 17): "n", (45, 18): "t", (46, 18): "n", (47, 18): "n", **{(c, r): "c" for c in (27, 28, 29) for r in (16, 17, 18)}}
import copy
BAG = ("chunks", "place", "posts", "solid", "block", "free_signs", "RAIL", "LIGHTS", "CLOCK", "stands")
keep_ = {k: copy.deepcopy(globals()[k]) for k in BAG if k in globals()}; keep_grid = grid.copy(); DICE = {}; NEW = TOWN; TOWN = ["".join(OLD.get((c, r), k) for c, k in enumerate(row)) for r, row in enumerate(TOWN)]
def first(c, r, k): return not (at(c - 1, r) == k or at(c, r - 1) == k)
def lay(replay):
    global cur, BID
    used = set()
    for r in range(ROWS):
        for c in range(COLS):
            if replay: R.setstate(DICE[c, r][0]); Z.setstate(DICE[c, r][1]); free_signs[:] = DICE[c, r][2]; BID = DICE[c, r][3]
            else: DICE[c, r] = (R.getstate(), Z.getstate(), list(free_signs), BID)
            cur = (c // 4, r // 4); k = TOWN[r][c]; x, z = (c - OX) * T, (r - OY) * T; skirt(c, r)
            touch = any(road(c + s[1], r + s[2]) for s in SIDES); cc, rr = c - CX, r - CZ; core = 0 <= cc < 13 and rr >= 0
            ring = core and rr < 12 and (cc in (0, 1, 11, 12) or rr in (0, 1))
            if chain(c, r) or (c, r) in used: continue
            n_block = len(block); n_far = sum(len(b.p) for q, b in chunks.items() if str(q[0][0]).startswith("L")) if k in "IGMXHYBDLJV" else 0
            if k in "#=": road_tile(c, r); furniture(c, r)
            elif k == "G": garage(x, z)
            elif k == "S": station(x, z)
            elif k == "W": wash(x, z)
            elif k == "D": depot(x, z)
            elif k in "MXYB" or k == "H" and not replay: {"M": mechanic, "X": expert, "H": scrap, "Y": parts_shop, "B": bank}[k](x, z)
            elif k == "h": hill(c, r)
            elif k in "nfs": country(c, r, k)
            elif k == "V": villa(c, r)
            elif k == "p": parking(c, r)
            elif k == "K": clock_tower(c, r)
            elif k == "U": quay(c, r)
            elif k in "OICZLJEAQR" or k == "H" and replay:
                w, d = {"O": (2, 2), "I": (3, 2), "C": (3, 3), "Z": (4, 3), "L": (3, 2), "J": (3, 2), "E": (3, 2), "A": (3, 2), "Q": (5, 7), "R": (3, 3), "H": (3, 2)}[k]
                if k == "I" and at(c + 2, r) != "I": w = 2
                used |= {(c + a, r + b) for a in range(w) for b in range(d)}
                {"O": tower, "C": mosque, "Z": pitch, "L": gallery, "J": lambda c, r: gallery(c, r, 16, 16, 18), "E": hospital, "A": school, "Q": stadium, "R": church, "H": scrapyard}[k](c, r) if k != "I" else warehouse(c, r, w)
            elif k in "abcd" or (ring and touch and (cc * 7 + rr * 3) % 5 != 0): grass_yard(x, z, PARKE); lot(c, r)
            elif touch or rr >= 12 or not core: park(c, r, k)
            elif True:
                grass_yard(x, z); far_block(x + R.uniform(-1, 1), z + R.uniform(-1, 1), 11, 11, R.choice([4, 5, 6, 7]), new_look()); solid.append([x - 6, z - 6, x + 6, z + 6])
            if k in "IGMXHYBDLJV" and n_far == sum(len(b.p) for q, b in chunks.items() if str(q[0][0]).startswith("L")):   # uzaktan görünen kaba hâli
                cur = ("L%d" % cur[0], cur[1])
                for b in block[n_block:]:
                    if b[5] < 3: continue
                    w, d = b[2] - b[0] - .3, b[3] - b[1] - .3; q = ((b[0] + b[2]) / 2, (b[4] + b[5]) / 2, (b[1] + b[3]) / 2); t = {"I": 10, "J": 16, "L": 16}.get(k, 2)
                    box(q, (w, b[5] - b[4], d), SIVA, t, skip="d"); box((q[0], b[5] - .7, q[2]), (w + .15, 1.2, d + .15), SIVA, {"I": 19, "J": 18, "L": 21}.get(k, 11), skip="d")
lay(False); END = (R.getstate(), Z.getstate())
for k, v in keep_.items():
    g_ = globals()[k]
    if isinstance(g_, list): g_[:] = v
    else: g_.clear(); g_.update(v)
grid[:] = keep_grid; TOWN = NEW; lay(True); R.setstate(END[0]); Z.setstate(END[1])
for c, r, a, b in ((21, 4, 4, 5), (31, 7, 6, 7), (2, 17, 9, 4), (49, 17, 22, 8), (28, 27, 4, 9), (10, 27, 4, 9), (41, 2, 7, 4), (57, 8, 22, 9), (76, 8, 24, 26), (84, 13, 23, 25), (84, 21, 23, 27)): cur = (c // 4, r // 4); gantry(c, r, a, b)
for c in range(COLS):   # sahil yolu lambaları
    if at(c, 27) == "=" and chain(c, 27) and c % 2: x = (c - OX) * T; z = (27 - OY) * T - 7.4; put("lamba", x, 0, z, 0); post(x, z, .16)
cur = ("uzak", 0)
MX, MZ = (COLS / 2 - .5 - OX) * T, (ROWS / 2 - .5 - OY) * T; RX, RZ = COLS * T / 2, ROWS * T / 2; EX = RX - 364   # EX: ilk haritadan ne kadar geniş
def rim(a, k): return MX + math.cos(a) * (EX + 364 * k), MZ + math.sin(a) * RZ * k
for i in range(170):   # tepelerin ardındaki mahalleler
    a = -math.pi * 1.02 + i * math.pi * 1.04 / 169; x, z = rim(a, R.uniform(1.5, 1.85))
    if z > 92: continue
    far_block(x, z, R.uniform(12, 20), R.uniform(12, 18), R.randint(8, 16), new_look())
for i in range(20):   # ufuktaki gökdelenler
    a = -math.pi * R.uniform(.12, .42); x, z = rim(a, R.uniform(1.75, 2.2)); w = R.uniform(18, 26); h = R.uniform(70, 150); glass_tower(x, z, w, w, 0, h, R.randrange(6)); box((x, h + 2, z), (w * .6, 4, w * .6), SIVA, 17)
def hills(cx, cz, r0, r1, a0, a1, hgt, seed, l=CIM, n=130, sq=1.0, ex=0):
    f = lambda a, k: hgt * k * (.55 + .28 * math.sin(a * 5 + seed) + .17 * math.sin(a * 13 + seed * 2) + .08 * math.sin(a * 31))
    P_ = lambda i, j: V(cx + math.cos(a0 + (a1 - a0) * i / n) * (ex + r0 + (r1 - r0) * j / 4), -1.2 + f(a0 + (a1 - a0) * i / n, [0, .42, .72, .92, 1][j]), cz + math.sin(a0 + (a1 - a0) * i / n) * (r0 + (r1 - r0) * j / 4) * sq)
    def nn(i, j): q = np.cross(P_(i, min(j + 1, 4)) - P_(i, max(j - 1, 0)), P_(i + 1, j) - P_(i - 1, j)); q = q if q[1] > 0 else -q; return q / np.linalg.norm(q)
    for i in range(n):
        for j in range(4):
            I = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if np.cross(P_(*I[1]) - P_(*I[0]), P_(*I[3]) - P_(*I[0]))[1] < 0: I = [I[1], I[0], I[3], I[2]]
            q = [P_(*v) for v in I]; B("yuzey").q(*q, [(p[0] / 9, p[2] / 9) for p in q], l, 15, n=[nn(*v) for v in I])
cur = ("tepe", 0)
hills(MX, MZ, 560, 900, -math.pi * 1.06, math.pi * .06, 130, 1.3, sq=.72, ex=EX); hills(MX, 0, 520, 760, math.pi * .1, math.pi * .9, 82, 4.1, ex=EX)
for i in range(110):   # karşı kıyı
    a = math.pi * (.14 + .72 * i / 109); rr = R.uniform(526, 575); far_block(MX + math.cos(a) * (rr + EX), math.sin(a) * rr, R.uniform(12, 24), 12, R.randint(3, 8), new_look())
# Boğaz köprüsü
cur = ("kopru", 0); bx = MX + RX + 34; za, zb = 175, 395; dk = 30
box((bx, dk, 300), (13, 1.5, 440), SIVA, 11)
for zz in (za, zb):
    for s in (-1, 1): box((bx + s * 7.4, 44, zz), (2.2, 92, 3.2), SIVA, 9); 
    for y in (28, 58, 88): box((bx, y, zz), (13, 2.2, 2.4), SIVA, 9)
for zz in (95, 120, 145): box((bx, 14, zz), (8, 32, 2), BETON, 10)
for s in (-1, 1):
    cab = lambda zz: 90 - 56 * (1 - ((zz - 285) / 110) ** 2) if za <= zz <= zb else (90 - (za - zz) / 95 * 58 if zz < za else 90 - (zz - zb) / 95 * 58)
    zs = list(range(80, 491, 10))
    for a, b in zip(zs[:-1], zs[1:]): tube((bx + s * 7.4, cab(a), a), (bx + s * 7.4, cab(b), b), .45, SIVA, 11, 5)
    for a in zs[1:-1]:
        if za < a < zb: tube((bx + s * 7.4, cab(a), a), (bx + s * 7.4, dk, a), .13, SIVA, 11, 3)
hills(bx + 10, 100, 0.1, 75, 0, math.tau, -1, 2.2, n=2) if False else None
for s in solid: gmark(s[0], s[1], s[2], s[3], 2)
# yol şeridi ve bariyer ızgaraya
Gx, Gz = OX * T + 7, OY * T + 7
def disc(p, rad, v, only=None):
    a, b = (p[0] + Gx) / T * GR, (p[1] + Gz) / T * GR; k = rad / T * GR; y0, y1, x0, x1 = max(0, int(b - k)), int(b + k) + 2, max(0, int(a - k)), int(a + k) + 2; yy, xx = np.mgrid[y0:min(y1, grid.shape[0]), x0:min(x1, grid.shape[1])]; m = (xx - a) ** 2 + (yy - b) ** 2 <= k * k
    g_ = grid[y0:y1, x0:x1]; m = m & (g_ == only) if only is not None else m; g_[m] = v
for p in SPINE: disc(p, HW + .15, 0, 3)
for p in RAIL: disc((p[0], p[2]), .3, 2, 3)
gmark(-OX * T - 7, 103.6, (COLS - OX) * T, 105, 2)   # deniz kenarı
# Rıhtım
cur = ("sahil", 0)
for c in range(COLS):
    if at(c, 28) not in "PU": continue
    x = (c - OX) * T; wall(V(x - 7, 0, 105), V(1, 0, 0), 14, -2.0, H, GRANIT, 0); box((x, H + .05, 104.8), (14, .16, .5), BETON, 10, skip="d")
    for k in (-1, 1) if at(c, 28) == "P" else (): B("demir").q(*[V(x + p, y + H, 104.6) for p, y in (((-7, 0), (7, 0), (7, 1), (-7, 1)) if k > 0 else ((7, 0), (-7, 0), (-7, 1), (7, 1)))], [(0, 0), (14, 0), (14, 1), (0, 1)], 0, 2)
    if at(c - 1, 28) == "s": wall(V(x - 7, 0, 91), V(0, 0, 1), 28, -2, H, GRANIT, 0)
    if at(c + 1, 28) == "s": wall(V(x + 7, 0, 119), V(0, 0, -1), 28, -2, H, GRANIT, 0)
ship((74.5 - OX) * T, 113.6); lighthouse((85 - OX) * T, 153)
for c in range(COLS):
    if at(c, 28) == "s": x = (c - OX) * T; q = [V(x - 7, -1.9, 119), V(x + 7, -1.9, 119), V(x + 7, LOW, 105), V(x - 7, LOW, 105)]; B("yuzey").q(*q, [(p[0] / 4, p[2] / 4) for p in q], KUM, 0)
# Trafik lambaları
sig = []
for c, r in LIGHTS:
    x, z = (c - OX) * T, (r - OY) * T
    for s in SIDES:
        if road(c + s[1], r + s[2]):
            d = s[0]; right = V(d[2], 0, -d[0]); p = V(x, H, z) + d * 9.75 + right * 5.65   # gelen araca göre sağ kaldırım
            sig.append([c, r, round(float(p[0]), 2), round(float(p[2]), 2), int(d[0]), int(d[2])]); post(p[0], p[2], .12)

# --- Blender'a aktar, ışığı pişir ---
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = SPP; sc.cycles.max_bounces = 4; sc.cycles.diffuse_bounces = 3; sc.cycles.use_denoising = False
keys = [k for k in chunks if chunks[k].p]
P = np.concatenate([np.array(chunks[k].p) for k in keys]); LT = np.concatenate([np.array(chunks[k].lt) for k in keys]); UV = np.concatenate([np.array(chunks[k].uv, float) for k in keys]); CN = [n for k in keys for n in chunks[k].n]
cid = np.concatenate([np.full(len(chunks[k].p), i) for i, k in enumerate(keys)]); nq = len(P)
print("DÖRTGEN", nq, "yerleşim", {k: len(v) for k, v in place.items()}, flush=True)
MEAN = {ASF: (.12, .12, .12), ASF2: (.12, .12, .13), PARKE: (.24, .23, .21), PLAKA: (.2, .16, .12), BETON: (.33, .33, .27), SIVA: (.75, .75, .75), ESKI: (.5, .5, .47), TUGLA: (.2, .09, .07), KIREMIT: (.38, .12, .05), CIM: (.1, .13, .04), GRANIT: (.05, .05, .06), MOZAIK: (.7, .68, .6), MERMER: (.5, .4, .25), CAKIL: (.45, .37, .27), KUM: (.5, .42, .3), ORMAN: (.13, .11, .06), YAMA: (.08, .08, .08)}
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
alb = np.array([np.array(MEAN[int(l)]) * np.array(PAL[int(t)]) ** 2.2 if m in (0, 7) else (.12, .16, .2) if m == MATS.index("kule") else (.25, .25, .25) if m == 1 else (.8, .8, .8) if m == 6 else (.35, .3, .25) for m, (l, t) in zip(mm, lt)])
at_ = me.color_attributes.new("alb", "FLOAT_COLOR", "CORNER"); at_.data.foreach_set("color", np.repeat(np.concatenate([alb, np.ones((len(alb), 1))], 1), 4, 0).astype("f").ravel())
def mat(n, emit=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial")
    if emit: e = t.nodes.new("ShaderNodeEmission"); e.inputs[1].default_value = emit
    else: e = t.nodes.new("ShaderNodeBsdfDiffuse"); a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "alb"; t.links.new(a.outputs[0], e.inputs[0])
    t.links.new(e.outputs[0], out.inputs[0]); return m
me.materials.append(mat("kat")); me.materials.append(mat("isik", 14)); me.polygons.foreach_set("material_index", (mm == MATS.index("isik")).astype("i"))
# Ağaç gölgesi: ışık hesabı için kaba taç
TREES = [(x, y + 7.4 * s, z, 3.1 * s, 1.3 * s) for x, y, z, a, s in place.get("cam", [])] + [(x, y + 4.2 * s, z, .85 * s, 3.8 * s) for x, y, z, a, s in place.get("selvi", [])]
if "agac" in place:
    for x, y, z, a, s in place["agac"]:
        TREES.append((x, y + 4.9 * s, z, 2.5 * s, 2.0 * s))
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1); crown = bpy.context.object; crown.data.materials.append(mat("tac")); crown.data.color_attributes.new("alb", "FLOAT_COLOR", "CORNER").data.foreach_set("color", [.05, .09, .03, 1] * len(crown.data.loops))
for x, y, z, a, b in TREES: q = bpy.data.objects.new("tac", crown.data); q.location = (x, -z, y); q.scale = (a, a, b); sc.collection.objects.link(q)
bpy.data.objects.remove(crown)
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
X0, Z0, XW, ZW = -OX * T - 7, -OY * T - 7, COLS * T, ROWS * T; GW, GH = 6160, 2032   # scripts/sehir.gdshaderinc mapuv ile aynı alan
fold = lambda i: (lambda w, h, o: (o.paste(i.crop((0, 0, w // 2, h)), (0, 0)), o.paste(i.crop((w // 2, 0, w, h)), (0, h)), o)[2])(*i.size, Image.new(i.mode, (i.size[0] // 2, i.size[1] * 2)))
plane = mesh_of(np.array([[(X0, H + .02, Z0 + ZW), (X0 + XW, H + .02, Z0 + ZW), (X0 + XW, H + .02, Z0), (X0, H + .02, Z0)]]), "duz"); plane.data.materials.append(mat("duz")); 
ga = plane.data.color_attributes.new("alb", "FLOAT_COLOR", "CORNER"); ga.data.foreach_set("color", [.2, .2, .2, 1] * 4)
uvl = plane.data.uv_layers.new(name="u"); uvl.data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
nd = plane.data.materials[0].node_tree; tn = nd.nodes.new("ShaderNodeTexImage"); nd.nodes.active = tn
def gi_(n): i = bpy.data.images.new("z%d" % n, GW // n, GH // n, float_buffer=True); tn.image = i; return i
def ri():
    i = tn.image; w, h = i.size; a = np.empty(w * h * 4, "f"); i.pixels.foreach_get(a); a = a.reshape(h, w, 4)[::-1, :, :3]; n = GW // w; return np.repeat(np.repeat(a, n, 0), n, 1)
gi_(2)
bake(plane, {"DIRECT", "INDIRECT"}, 1.0, 0, max(16, SPP // 3), "IMAGE_TEXTURES"); gA = ri()
bake(plane, {"INDIRECT"}, 0, 3.14159, max(8, SPP // 6), "IMAGE_TEXTURES"); gS = ri()
gi_(1); bake(plane, {"DIRECT"}, 0, 3.14159, 4, "IMAGE_TEXTURES"); gD = ri(); print("zemin bitti", round(time.time() - t0), flush=True)
from PIL import Image, ImageFilter
SB = 1.6   # güneşten seken ışığın gücü
enc = lambda e: np.sqrt(np.clip(e * .6, 0, 1))
gE = enc(gA + gS * SB)
fold(Image.fromarray((gE * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.6)).resize((GW // 2, GH // 2), Image.LANCZOS)).save(OUT + "/isik.jpg", quality=93)
fold(Image.fromarray((np.clip(gD.mean(2) / SUN[1], 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.6))).save(OUT + "/golge.jpg", quality=90)
# 3) parçaları yaz
N_ = np.cross(P[~glassy][:, 1] - P[~glassy][:, 0], P[~glassy][:, 2] - P[~glassy][:, 0]); N_ /= np.maximum(np.linalg.norm(N_, axis=1, keepdims=True), 1e-9)
NC = np.repeat(N_, 4, 0); solidq = np.flatnonzero(~glassy)
for i, j in enumerate(solidq):
    if CN[j] is not None: NC[i * 4:i * 4 + 4] = CN[j]
NA = np.zeros((nq * 4, 3)); NA[np.repeat(~glassy, 4)] = NC
nl = np.maximum(NC @ SUN, .05)
E = np.maximum(A + S * SB, .03)
key = np.round(np.concatenate([P[~glassy].reshape(-1, 3), NC], 1), 2)   # aynı köşeler aynı ışık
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
    if any(CN[j] is not None for j in np.flatnonzero(f)):
        q_ = NA[sel]; bad_ = np.linalg.norm(q_, axis=1) < .1; me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); fn = np.empty(len(me.polygons) * 3); me.polygons.foreach_get("normal", fn); fn = np.repeat(fn.reshape(-1, 3), 4, 0); q_ = np.stack([q_[:, 0], -q_[:, 2], q_[:, 1]], 1); q_[bad_] = fn[bad_]; me.normals_split_custom_set([tuple(v) for v in q_])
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
## Çevre yolunun kare kenarındaki doğrultusu: [sütun, satır, çıkış yönü, x, z]
const TANGENTS := %s
## Saat kulesinin kadranları: [x, y, z, baktığı yön]
const CLOCK := %s
""" % (GR, base64.b64encode(bio.getvalue()).decode(), J(place), J(posts), J(sig), J([[round(float(v), 2) for v in b] for b in block]), J([[c, r_, d, *[round(float(v), 4) for v in tang(c, r_, d)]] for r_ in range(ROWS) for c in range(COLS) if chain(c, r_) for d in arms(c, r_) if chain(c + DV[d][0], r_ + DV[d][1]) and abs(max(tang(c, r_, d), key=abs)) < .9999]), J(CLOCK)))
print("BİTTİ", os.path.getsize(OUT + "/mahalle.glb") // 1024, "KB", round(time.time() - t0), "sn", flush=True)
