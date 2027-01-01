"""Bütün arabaların kapısı, kaputu, bagajı açılsın: gövde sacı kapı çizgilerinden kesilir, kapağa kalınlık ve iç sac,
gövdeye pervaz, kaputun altına motor, bagaja halı eklenir. Çıktı models/acik/<araba>.glb; oyun bunu yalnız bir şey açılınca gösterir.
python -I tools/make_kapak.py models scripts/kapak_meta.gd [araba …]"""
import sys, json, struct, os, re
import numpy as np
D, OUT = sys.argv[1], sys.argv[2]
unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
def mir(h): return h + [(-a, b) for a, b in h[::-1]]            # (yarım genişlik, y) -> iki yanlı
def top(h): return h + [(a, -b) for a, b in h[::-1]]           # (x, yarım genişlik) -> iki yanlı

# --- Kapak çizgileri: yandan (x, y), yukarıdan (x, z), arkadan (z, y). Model planlarından okundu. ---
KARA = dict(
    door=[(.835, .27), (.845, .55), (.845, .85), (.72, .945), (.12, 1.295), (-.345, 1.295), (-.24, .9), (-.225, .27)],
    rear=[(-.225, .27), (-.24, .9), (-.345, 1.295), (-.93, 1.295), (-1.06, .9), (-1.06, .69), (-1.0, .6), (-.92, .46), (-.87, .34), (-.85, .27)],
    hood=[(1.075, 0), (1.045, .3), (.99, .55), (.975, .70), (1.9, .655), (1.985, .45), (1.995, .34), (2.0, 0)], hy=.6)
MUS = dict(door=[(.595, .255), (.61, .5), (.60, .72), (.56, .83), (.15, 1.225), (.02, 1.245), (-.545, 1.245), (-.565, 1.1), (-.605, .86), (-.64, .72), (-.64, .5), (-.625, .255)],
    hood=[(.87, 0), (.84, .3), (.78, .5), (.72, .60), (.70, .67), (1.70, .67), (1.85, .585), (1.92, .35), (1.94, 0)], hy=.70, trunk=[(0, .765), (.61, .765), (.71, .87), (.6, 1.4), (0, 1.4)], tx=-.93, motor="v8")
low = lambda q, d: [(x, y - d) for x, y in q]
CARS = {
    "karayel": dict(KARA, trunk=[(0, .59), (.385, .59), (.405, .77), (.655, .775), (.655, 2), (0, 2)], tx=-1.47),
    "yayla": dict(KARA, trunk=[(0, .59), (.545, .59), (.55, .79), (.60, .86), (.575, 1.6), (0, 1.6)], tx=-1.69, hatch=1),
    "makam": dict(door=[(1.145, .27), (1.15, .86), (1.02, .95), (.87, 1.06), (.55, 1.21), (.22, 1.295), (-.505, 1.295), (-.34, .9), (-.31, .27)],
        rear=[(-.31, .27), (-.34, .9), (-.505, 1.295), (-1.23, 1.295), (-1.365, .9), (-1.365, .69), (-1.30, .6), (-1.22, .46), (-1.17, .34), (-1.155, .27)],
        hood=[(1.38, 0), (1.35, .3), (1.30, .55), (1.28, .70), (2.2, .655), (2.285, .45), (2.30, .34), (2.305, 0)], hy=.6, trunk=[(0, .59), (.385, .59), (.405, .77), (.655, .775), (.655, 2), (0, 2)], tx=-1.775, motor="v6"),
    "ruzgar": dict(door=[(.715, .29), (.76, .5), (.765, .7), (.75, .82), (.72, .91), (.20, 1.255), (0, 1.30), (-.365, 1.305), (-.285, .92), (-.27, .6), (-.255, .29)],
        rear=[(-.255, .29), (-.27, .6), (-.285, .92), (-.365, 1.305), (-1.1, 1.295), (-1.17, .95), (-1.16, .82), (-1.1, .74), (-.97, .66), (-.87, .55), (-.80, .42), (-.755, .32), (-.74, .29)],
        hood=[(1.10, 0), (1.07, .3), (1.01, .5), (.92, .63), (1.45, .63), (1.55, .58), (1.7, .42), (1.76, .35), (1.79, 0)], hy=.6, trunk=[(0, .575), (.49, .575), (.51, .74), (.27, .745), (.27, .91), (.63, .925), (.49, 1.6), (0, 1.6)], tx=-1.53, hatch=1),
    "fistik": dict(door=[(.60, .27), (.645, .42), (.66, .6), (.655, .86), (.60, .90), (.42, 1.07), (.22, 1.17), (-.05, 1.225), (-.365, 1.235), (-.32, .88), (-.31, .6), (-.305, .27)],
        rear=[(-.305, .27), (-.31, .6), (-.32, .88), (-.365, 1.235), (-.92, 1.225), (-1.05, 1.1), (-1.12, .95), (-1.13, .88), (-1.11, .72), (-1.03, .60), (-.9, .53), (-.83, .42), (-.77, .3), (-.755, .27)],
        hood=[(1.09, 0), (1.07, .2), (1.02, .42), (.94, .53), (1.12, .50), (1.26, .40), (1.37, .25), (1.41, 0)], hy=.45, trunk=[(0, .505), (.36, .505), (.46, .54), (.49, .6), (.495, .84), (.53, .87), (.465, 1.6), (0, 1.6)], tx=-1.28, hatch=1),
    "atmaca": dict(MUS, bay_y=.02), "akbaba": dict(MUS, door=low(MUS["door"], .045), hy=.655, trunk=low(MUS["trunk"], .045)),
    "kasirga": dict(door=[(.565, .25), (.59, .40), (.60, .66), (.36, .685), (.145, .935), (0, .945), (-.44, .94), (-.5, .72), (-.48, .60), (-.18, .255)],
        hood=[(1.09, 0), (1.09, .34), (1.15, .37), (1.35, .32), (1.54, .285), (1.56, 0)], hy=.45, deck=[(-.50, 0), (-.50, .42), (-.84, .43), (-1.66, .46), (-1.68, 0)], dy=.6, motor="v8"),
    "kafile": dict(door=[(1.045, .28), (1.08, .48), (1.15, .62), (1.15, .95), (1.135, 1.11), (1.10, 1.33), (.62, 1.625), (.45, 1.66), (.18, 1.67), (.19, 1.2), (.195, .28)],
        rear=[(.195, .28), (.19, 1.2), (.18, 1.67), (-.885, 1.67), (-.895, 1.1), (-.88, .75), (-.82, .28)], slide=.98,
        hood=[(1.64, 0), (1.61, .3), (1.56, .55), (1.50, .70), (1.8, .70), (1.95, .655), (2.06, .56), (2.10, .4), (2.11, 0)], hy=.8, trunk=[(0, .515), (.605, .515), (.605, 1.06), (.64, 1.1), (.595, 2.2), (0, 2.2)], tx=-2.03, hatch=1),
    "minibus": dict(door=[(1.515, .28), (1.55, .48), (1.62, .62), (1.62, .95), (1.60, 1.12), (1.56, 1.45), (1.1, 1.80), (.95, 1.85), (.435, 1.875), (.46, 1.2), (.465, .28)],
        rear=[(.465, .28), (.46, 1.2), (.435, 1.875), (-1.36, 1.875), (-1.37, 1.1), (-1.35, .75), (-1.29, .28)], slide=1.2,
        hood=[(2.12, 0), (2.09, .3), (2.04, .55), (1.98, .70), (2.28, .70), (2.43, .655), (2.54, .56), (2.58, .4), (2.59, 0)], hy=.8, trunk=[(0, .515), (.605, .515), (.605, 1.07), (.64, 1.12), (.59, 2.4), (0, 2.4)], tx=-2.51, hatch=1),
    "bozkir": dict(door=[(1.155, .41), (1.19, .6), (1.215, .85), (1.215, 1.1), (1.19, 1.15), (1.09, 1.2), (.95, 1.36), (.72, 1.565), (.5, 1.61), (.13, 1.63), (.045, 1.63), (.055, 1.1), (.06, .41)],
        rear=[(.06, .41), (.055, 1.1), (.045, 1.63), (-.565, 1.635), (-.60, 1.25), (-.65, 1.14), (-.655, 1.0), (-.65, .75), (-.60, .41)], suicide=1,
        hood=[(1.48, 0), (1.45, .3), (1.40, .6), (1.35, .755), (2.2, .755), (2.3, .72), (2.37, .54), (2.41, .45), (2.43, 0)], hy=.95, trunk=[(0, .56), (.62, .575), (.65, .8), (.655, 1.4), (0, 1.4)], tx=-2.38, bed=1, motor="v8"),
    "keci": dict(door=[(.47, .55), (.475, 1.1), (.41, 1.22), (.23, 1.495), (-.46, 1.495), (-.46, .85), (-.40, .68), (-.33, .55)],
        hood=[(.55, 0), (.55, .95), (1.585, .95), (1.585, 0)], hy=.985, trunk=[(0, .57), (.42, .57), (.44, 1.02), (.665, 1.03), (.66, 1.5), (0, 1.505)], tx=-1.44, side=1, hatch=1, motor="v6"),
    "doruk": dict(door=[(.885, .41), (.90, .6), (.935, .85), (.93, 1.05), (.905, 1.17), (.84, 1.30), (.45, 1.61), (.2, 1.655), (-.20, 1.66), (-.195, .41)],
        rear=[(-.195, .41), (-.2, 1.66), (-1.01, 1.655), (-1.015, 1.4), (-1.08, 1.2), (-1.095, 1.0), (-1.05, .89), (-.97, .80), (-.90, .62), (-.86, .41)],
        hood=[(1.19, 0), (1.16, .3), (1.11, .55), (1.05, .75), (1.88, .75), (1.98, .64), (2.02, .56), (2.10, .5), (2.13, .3), (2.145, 0)], hy=.9, trunk=[(0, .765), (.665, .765), (.665, 1.12), (.69, 1.15), (.56, 2), (0, 2)], tx=-1.945, hatch=1, motor="v8"),
    "firtina": dict(door=[(.525, .27), (.525, .80), (.49, .86), (.37, .905), (.03, 1.2), (0, 1.225), (-.70, 1.225), (-.735, .9), (-.72, .62), (-.69, .42), (-.635, .27)],
        hood=[(.82, 0), (.80, .3), (.77, .5), (.735, .685), (1.74, .64), (1.76, .57), (1.81, .54), (2.05, .50), (2.09, .3), (2.10, 0)], hy=.56, trunk=[(0, .60), (.285, .60), (.285, .795), (.585, .80), (.585, 2), (0, 2)], tx=-.985, motor="v6"),
    "poyraz": dict(trunk=[(0, .61), (.60, .61), (.64, .75), (.62, .90), (.525, .93), (.515, 1.0), (.475, 2), (0, 2)], tx=-1.44, hatch=1),
    "simsek": dict(deck=[(-.64, 0), (-.64, .58), (-1.1, .60), (-1.50, .58), (-1.60, .5), (-1.62, 0)], dy=.8, motor=None),
    "yirtici": dict(trunk=[(0, .645), (.765, .645), (.765, 1.3), (0, 1.3)], tx=-2.79, bed=1, motor="v6"),
    "yaban": dict(trunk=[(0, .63), (.74, .63), (.74, 1.195), (.62, 1.865), (0, 1.875)], tx=-1.90, side=-1, hatch=1, motor="i4b"),
    "kartalkaya": dict(trunk=[(0, .60), (.805, .60), (.805, 1.235), (.69, 1.83), (0, 1.84)], tx=-1.95, hatch=1, at=(-2.17, 1.845, 0), motor="v8"),
    "zirve": dict(trunk=[(0, .80), (.79, .80), (.79, 1.395), (.675, 2.045), (0, 2.055)], tx=-2.05, side=-1, hatch=1, motor="v8"),
    "kervan": dict(front=[(0, 1.03), (.84, 1.03), (.84, 1.36), (0, 1.36)], fx=2.6, motor="i4"),
    "sahin": dict(motor="i4b"), "serce": dict(motor="i4b"), "toros": dict(motor="i4b"), "yoruk": dict(motor="v8", rear=[(-.265, .25), (-.265, 1.285), (-.80, 1.285), (-1.03, .87), (-1.04, .66), (-.96, .58), (-.90, .46), (-.86, .30), (-.85, .25)]),
    "lodos": dict(rear=[(-.255, .28), (-.255, 1.41), (-.62, 1.39), (-.95, 1.30), (-1.08, 1.2), (-1.10, 1.09), (-1.08, .75), (-1.0, .62), (-.93, .45), (-.91, .28)]),
}
class Mesh:
    def __init__(s, P, N, U, C, T): s.P, s.N, s.U, s.C, s.T = P, N, U, C, T
    def pick(s, k):
        t = s.T[k]; u, inv = np.unique(t, return_inverse=True); return Mesh(s.P[u], s.N[u], s.U[u], None if s.C is None else s.C[u], inv.reshape(-1, 3))
def join(ms):
    ms = [m for m in ms if m is not None and len(m.T)]
    if not ms: return None
    o = np.cumsum([0] + [len(m.P) for m in ms[:-1]]); cat = lambda k: np.concatenate([getattr(m, k) for m in ms])
    return Mesh(cat("P"), cat("N"), cat("U"), None if ms[0].C is None else cat("C"), np.concatenate([m.T + k for m, k in zip(ms, o)]))
def read(f):
    b = open(f, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]; out = {}
    def V(k):
        a = j["accessors"][k]; v = j["bufferViews"][a["bufferView"]]; w = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)[a["type"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
        x = np.frombuffer(B, t, a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w); return x / 65535. if a.get("normalized") else x
    for m in j["meshes"]:
        p = m["primitives"][0]; q = p["attributes"]
        out[m["name"]] = Mesh(V(q["POSITION"]).astype(float), V(q["NORMAL"]).astype(float), V(q["TEXCOORD_0"]).astype(float), V(q["COLOR_0"]).astype(float) if "COLOR_0" in q else None, V(p["indices"]).reshape(-1, 3).astype(int))
    return out
def inside(poly, x, y):
    c = np.zeros(len(x), bool)
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        k = (y0 > y) != (y1 > y); c ^= k & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-15) + x0)
    return c
def border(poly, x, y):
    d = np.full(len(x), 9.)
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        ex, ey = x1 - x0, y1 - y0; L = ex * ex + ey * ey
        if L < 1e-12: continue
        t = np.clip(((x - x0) * ex + (y - y0) * ey) / L, 0, 1); d = np.minimum(d, np.hypot(x - x0 - t * ex, y - y0 - t * ey))
    return d
def slice_(m, s, cand):
    """s: köşelerin çizgiye uzaklığı. Çizgiyi geçen aday üçgenleri böler."""
    t = m.T; v = s[t]; k = cand & (v.min(1) < -2e-4) & (v.max(1) > 2e-4)
    if not k.any(): return m
    P, N, U, C, new, base = [m.P], [m.N], [m.U], [m.C], [], len(m.P)
    for tri in t[k]:
        w = s[tri]; ring = []
        for a in range(3):
            i, j = tri[a], tri[(a + 1) % 3]; ring.append((i, w[a]))
            if (w[a] > 1e-9) != (w[(a + 1) % 3] > 1e-9) and abs(w[a]) > 1e-9 and abs(w[(a + 1) % 3]) > 1e-9:
                f = w[a] / (w[a] - w[(a + 1) % 3]); P.append((m.P[i] * (1 - f) + m.P[j] * f)[None]); N.append(unit(m.N[i] * (1 - f) + m.N[j] * f)[None]); U.append((m.U[i] * (1 - f) + m.U[j] * f)[None])
                if m.C is not None: C.append((m.C[i] * (1 - f) + m.C[j] * f)[None])
                ring.append((base, 0.)); base += 1
        for sg in (1, -1):
            r = [i for i, d in ring if d * sg >= -1e-9]
            for a in range(1, len(r) - 1): new.append((r[0], r[a], r[a + 1]))
    return Mesh(np.concatenate(P), np.concatenate(N), np.concatenate(U), None if m.C is None else np.concatenate(C), np.concatenate([t[~k], np.array(new)]))
def cut(m, poly, ax, ok):
    """Ağı çokgenin kenarlarından böler. ax: izdüşüm eksenleri, ok(orta noktalar): aday bölge."""
    for a, b in zip(poly, poly[1:] + poly[:1]):
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a)
        if L < 1e-6: continue
        e = (b - a) / L; q = m.P[:, ax] - a; s = q[:, 0] * e[1] - q[:, 1] * e[0]; u = q @ e; tu = u[m.T]
        m = slice_(m, s, (tu.max(1) > -.002) & (tu.min(1) < L + .002) & ok(m.P[m.T].mean(1)))
    return m
def comps(m):
    _, g = np.unique((m.P / 2e-4).round().astype(int), axis=0, return_inverse=True); g = g.ravel(); par = np.arange(g.max() + 1)
    t = g[m.T]
    for _ in range(200):
        lo = np.minimum.reduce([par[t[:, 0]], par[t[:, 1]], par[t[:, 2]]]); old = par.copy()
        for c in range(3): np.minimum.at(par, t[:, c], lo)
        par = par[par]
        if (par == old).all(): break
    return par[t[:, 0]]
class Part:
    """Bir kapak: hangi izdüşüm, hangi çokgen, hangi bölge."""
    def __init__(s, id, poly, ax, ok, depth, limit, jamb): s.id, s.poly, s.ax, s.ok, s.depth, s.limit, s.jamb = id, poly, ax, ok, depth, limit, jamb
def split(m, p, kind):
    """(kalan, kapak, kapağın ana sacı mı)"""
    ok = p.ok
    if kind == "interior":
        zi = np.abs(m.P[:, 2]).max() - .15
        if not p.id[:-1] in ("door", "rear"): return m, None, None
        ok = lambda q: p.ok(q) & (np.abs(q[:, 2]) > zi)
    c = comps(m); tri = m.P[m.T]; whole = np.full(len(m.T), -1)
    for g in np.unique(c):
        k = c == g; v = tri[k].reshape(-1, 3); lo, hi = v.min(0), v.max(0); mid = (lo + hi) / 2; sz = hi - lo
        if not ok(mid[None])[0]: continue
        near = inside(p.poly, *mid[None, p.ax].T)[0]
        if p.limit(lo, hi, sz, mid) and (near or p.id[:-1] == "door" and "ayna" == mirror(lo, hi, p)): whole[k] = 1
        elif sz.max() < .22: whole[k] = 0
    todo = whole < 0; fixed = m.pick(whole == 1) if (whole == 1).any() else None; left = [m.pick(whole == 0)] if (whole == 0).any() else []
    if todo.any():
        r = cut(m.pick(todo), p.poly, p.ax, ok); q = r.P[r.T].mean(1); k = ok(q) & inside(p.poly, *q[:, p.ax].T)
        if p.id == "hood" and p.ax == [0, 2] and k.any():   # kaputun altındaki çamurluk kemeri kaputla kalkmasın
            cc = np.full(len(k), -1); cc[k] = comps(r.pick(k))
            for g in np.unique(cc[k]):
                z = k & (cc == g); e = q[z][::max(1, z.sum() // 25)]
                if np.median([p.lid(a, c) - b for a, b, c in e]) > .07: k[z] = False
        if (~k).any(): left.append(r.pick(~k))
        shell = r.pick(k) if k.any() else None
    else: shell = None
    return join(left), fixed, shell
def mirror(lo, hi, p):
    y0, y1 = [f(q[1] for q in p.poly) for f in (min, max)]; x1 = max(q[0] for q in p.poly); z = max(abs(lo[2]), abs(hi[2]))
    return "ayna" if hi[0] - lo[0] < .4 and hi[1] - lo[1] < .4 and lo[1] > (y0 + y1) / 2 - .05 and hi[0] < x1 + .15 and hi[0] > x1 - .75 and hi[2] - lo[2] < .4 else ""
def rim(shell, p):
    """Kapağın çizgi üzerindeki açık kenarları: (p, q, dışa yön, yumuşak yüzey yönü p, q)"""
    _, f, g = np.unique((shell.P / 5e-5).round().astype(int), axis=0, return_index=True, return_inverse=True); g = g.ravel(); t = g[shell.T]; Q = shell.P[f]; NN = np.zeros_like(Q); np.add.at(NN, g, shell.N); NN = unit(NN)
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); th = np.concatenate([t[:, 2], t[:, 0], t[:, 1]]); _, inv, n = np.unique(np.sort(e, 1), axis=0, return_inverse=True, return_counts=True)
    k = n[inv.ravel()] == 1; e, th = e[k], th[k]; a, b = Q[e[:, 0]], Q[e[:, 1]]; mid = (a + b) / 2
    on = (border(p.poly, *a[:, p.ax].T) < 2e-3) & (border(p.poly, *b[:, p.ax].T) < 2e-3) & (border(p.poly, *mid[:, p.ax].T) < 2e-3)
    if p.extra: on |= p.extra(a) & p.extra(b)
    on &= np.linalg.norm(b - a, axis=1) > 1e-5; a, b, mid, e, th = a[on], b[on], mid[on], e[on], th[on]
    d = unit(b - a); o = mid - Q[th]; o = unit(o - (o * d).sum(1)[:, None] * d); uv = shell.U[f]
    return a, b, o, NN[e[:, 0]], NN[e[:, 1]], uv[e[:, 0]], uv[e[:, 1]]
def wall(R, da, db, sg, uv):
    a, b, o, _, _, ua, ub = R; n = len(a); ua = ub = np.tile(uv, (n, 1))
    if not n: return None
    P = np.concatenate([a, b, b + db, a + da]); N = np.tile(o * sg, (4, 1)); U = np.concatenate([ua, ub, ub, ua]); i = np.arange(n); T = np.concatenate([np.stack([i, i + n, i + 2 * n], 1), np.stack([i, i + 2 * n, i + 3 * n], 1)])
    g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); bad = (g * N[T[:, 0]]).sum(1) < 0; T[bad] = T[bad][:, ::-1]; return Mesh(P, N, U, None, T)

# --- Motor ve bagaj: renk köşelerde (alfa: metal) ---
BLK, DARK, ALU, CAST, RUB, WHT, RED, BLUE, YEL, CHR, CARP, STEEL = (.035, .035, .038, .0), (.085, .088, .092, .1), (.42, .43, .44, .75), (.16, .165, .17, .5), (.014, .014, .015, 0.), (.62, .63, .58, 0.), (.42, .02, .015, 0.), (.02, .07, .28, 0.), (.6, .38, .02, 0.), (.6, .61, .63, .95), (.11, .11, .118, 0.), (.25, .26, .27, .8)
class Out:
    def __init__(s): s.m = []
    def add(s, P, N, c, T, fix=True):
        P, N, T = np.asarray(P, float), unit(np.asarray(N, float)), np.asarray(T).reshape(-1, 3).copy()
        if fix: g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); bad = (g * N[T].sum(1)).sum(1) < 0; T[bad] = T[bad][:, ::-1]
        s.m.append(Mesh(P, N, np.full((len(P), 2), -9.), np.broadcast_to(np.asarray(c, float), (len(P), 4)).copy(), T))
    def quad(s, q, c):
        q = np.asarray(q, float); n = np.cross(q[1] - q[0], q[2] - q[0]); s.add(q, np.tile(n, (4, 1)), c, [[0, 1, 2], [0, 2, 3]], False)
    def box(s, m, e, c, r=.012, R=None):
        """Köşesi kırık kutu."""
        m, e = np.asarray(m, float), np.asarray(e, float) / 2; r = min(r, e.min() * .9); R = np.eye(3) if R is None else R
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            for sg in (1, -1):
                q = np.zeros((4, 3)); q[:, ax] = e[ax] * sg; q[:, u] = np.array([-1, 1, 1, -1]) * (e[u] - r); q[:, w] = np.array([-1, -1, 1, 1]) * (e[w] - r); n = np.zeros(3); n[ax] = sg
                s.add(q @ R.T + m, np.tile(R @ n, (4, 1)), c, [[0, 1, 2], [0, 2, 3]])
                for s2 in (1, -1):
                    q = np.zeros((4, 3)); q[:2, ax] = e[ax] * sg; q[2:, ax] = (e[ax] - r) * sg; q[:2, u] = (e[u] - r) * s2; q[2:, u] = e[u] * s2; q[:, w] = np.array([-1, 1, 1, -1]) * (e[w] - r); n = np.zeros(3); n[ax] = sg; n[u] = s2
                    s.add(q @ R.T + m, np.tile(R @ n, (4, 1)), c, [[0, 1, 2], [0, 2, 3]])
    def cyl(s, a, b, r, c, r2=None, k=16, cap=True):
        a, b = np.asarray(a, float), np.asarray(b, float); r2 = r if r2 is None else r2; d = unit(b - a); u = unit(np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0])); w = np.cross(d, u); t = np.arange(k) * 2 * np.pi / k; ring = np.cos(t)[:, None] * u + np.sin(t)[:, None] * w; i = np.arange(k); j = (i + 1) % k
        s.add(np.r_[a + ring * r, b + ring * r2], np.r_[ring, ring], c, np.r_[np.stack([i, j, i + k], 1), np.stack([j, j + k, i + k], 1)])
        if cap:
            for q, rr, n in ((a, r, -d), (b, r2, d)): s.add(np.r_[[q], q + ring * rr], np.tile(n, (k + 1, 1)), c, np.stack([np.zeros(k, int), i + 1, j + 1], 1))
    def tube(s, pts, r, c, k=10, n=14, ribs=0):
        p = np.asarray(pts, float); t = np.linspace(0, len(p) - 1, n if not ribs else ribs * 2 + 1); Q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]]); i = np.minimum(t.astype(int), len(p) - 2); f = (t - i)[:, None]; a, b, d, e = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
        X = .5 * (2 * b + (d - a) * f + (2 * a - 5 * b + 4 * d - e) * f ** 2 + (3 * b - a - 3 * d + e) * f ** 3); D = unit(np.gradient(X, axis=0)); u = unit(np.cross(D, [0, 1, .3])); w = np.cross(D, u); th = np.arange(k) * 2 * np.pi / k; rr = np.full(len(X), r) if not ribs else r * np.where(np.arange(len(X)) % 2, 1.12, .93)
        ring = np.cos(th)[None, :, None] * u[:, None] + np.sin(th)[None, :, None] * w[:, None]; P = (X[:, None] + ring * rr[:, None, None]).reshape(-1, 3); a, b = np.meshgrid(np.arange(len(X) - 1), np.arange(k), indexing="ij"); a, b = a.ravel(), b.ravel(); v = lambda q, z: q * k + z % k
        s.add(P, ring.reshape(-1, 3), c, np.r_[np.stack([v(a, b), v(a, b + 1), v(a + 1, b)], 1), np.stack([v(a, b + 1), v(a + 1, b + 1), v(a + 1, b)], 1)])
def motor(kind, x0, x1, w, lid, floor, cover):
    """x0: ön göğüs, x1: panjur, w: yarım genişlik, lid(x, z): kaputun altındaki yükseklik."""
    o = Out(); L = x1 - x0; cx = x0 + L * .5; yt = min(lid(cx, 0), lid(cx, .25), lid(cx, -.25)) - .075; yb = floor + .03; h = yt - yb; up = lambda x, z, d=.05: lid(x, z) - d
    rot = lambda a: np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    if kind == "i4":      # enine dört silindir
        bw = min(.62, w * .95); bd = min(.30, L * .36); o.box((cx, yb + h * .28, 0), (bd, h * .56, bw), CAST, .02); o.box((cx, yb + h * .66, 0), (bd * .82, h * .24, bw * .96), ALU, .012); o.box((cx, yt - h * .11, 0), (bd * .66, h * .20, bw * .9), cover, .03)
        for z in np.linspace(-.36, .36, 7): o.box((cx, yt - .005, z * bw), (bd * .5, .014, .010), cover, .004)
        for z in np.linspace(-.38, .38, 4): o.tube([(cx + bd * .12, yt - .01, z * bw), (cx + bd * .25, yt + .015, z * bw + .02), (cx + bd * .55, yt - h * .22, z * bw + .03), (cx + bd * .62, yt - h * .42, bw * .30)], .0065, RUB, 6, 10); o.cyl((cx + bd * .12, yt - .03, z * bw), (cx + bd * .12, yt + .012, z * bw), .017, RUB, k=10)
        o.cyl((cx - bd * .12, yt - .01, -bw * .30), (cx - bd * .12, yt + .028, -bw * .30), .034, BLK, .030)
        for z in np.linspace(-.36, .36, 4): o.tube([(cx - bd * .34, yb + h * .66, z * bw), (cx - bd * .62, yb + h * .74, z * bw), (cx - bd * .78, yb + h * .92, z * bw), (cx - bd * .55, yt + .0, z * bw)], .023, ALU, 10, 10)
        o.cyl((cx - bd * .70, yb + h * .84, -bw * .46), (cx - bd * .70, yb + h * .84, bw * .46), .048, ALU)
        for z in np.linspace(-.36, .36, 4): o.tube([(cx + bd * .38, yb + h * .64, z * bw), (cx + bd * .58, yb + h * .60, z * bw), (cx + bd * .66, yb + h * .38, z * bw * .6)], .021, (.20, .13, .09, .6), 8, 8)
        o.box((cx + bd * .60, yb + h * .56, 0), (.02, h * .22, bw * .72), STEEL, .008); side = bw * .5
        for y, x, r in ((.18, -.05, .075), (.55, -.32, .048), (.50, .30, .045)): o.cyl((cx + x * bd * 2, yb + h * y, side + .02), (cx + x * bd * 2, yb + h * y, side + .055), r, STEEL, k=20); o.cyl((cx + x * bd * 2, yb + h * y, side + .055), (cx + x * bd * 2, yb + h * y, side + .06), r * .5, DARK, k=12)
        thr = (cx - bd * .70, yb + h * .84, -bw * .46)
    elif kind == "i4b":   # boyuna dört silindir, üstünde yuvarlak hava filtresi
        bl = min(.58, L * .62); bw = .26; o.box((cx - .04, yb + h * .28, 0), (bl, h * .56, bw), CAST, .02); o.box((cx - .04, yb + h * .62, 0), (bl * .96, h * .20, bw * .85), ALU, .012); o.box((cx - .04, yb + h * .78, .045), (bl * .9, h * .16, bw * .5), cover, .025)
        for x in np.linspace(-.38, .38, 4): o.tube([(cx - .04 + x * bl, yb + h * .60, .15), (cx - .02 + x * bl, yb + h * .74, .20), (cx + x * bl * .5, yb + h * .72, .27), (cx + .10, yb + h * .52, .27)], .0065, RUB, 6, 10)
        o.cyl((cx + .10, yb + h * .40, .25), (cx + .10, yb + h * .60, .25), .045, (.10, .03, .02, 0.)); o.cyl((cx - .04 + bl * .30, yb + h * .84, .045), (cx - .04 + bl * .30, yb + h * .92, .045), .030, BLK, .026)
        fy = min(yb + h * .90, up(cx - .06, -.14, .09)); o.cyl((cx - .06, fy, -.12), (cx - .06, fy + .055, -.12), .125, BLK, k=28); o.cyl((cx - .06, fy + .055, -.12), (cx - .06, fy + .064, -.12), .118, DARK, .108, k=28); o.cyl((cx - .06, fy + .06, -.12), (cx - .06, fy + .08, -.12), .013, CHR, k=8); o.cyl((cx - .06, yb + h * .6, -.12), (cx - .06, fy, -.12), .05, ALU)
        for x in np.linspace(-.36, .36, 4): o.tube([(cx - .04 + x * bl, yb + h * .60, -.12), (cx - .04 + x * bl, yb + h * .64, -.18), (cx - .05 + x * bl * .4, yb + h * .62, -.19)], .020, ALU, 8, 8)
        fx = cx - .04 + bl / 2
        for y, z, r in ((.20, 0, .075), (.62, 0, .06), (.42, -.20, .042)): o.cyl((fx + .01, yb + h * y, z), (fx + .045, yb + h * y, z), r, STEEL, k=20)
        for a in range(5): t = a * 2 * np.pi / 5; o.box((fx + .065, yb + h * .62 + np.sin(t) * .09, np.cos(t) * .09), (.008, .055 + abs(np.sin(t)) * .06, .055 + abs(np.cos(t)) * .06), (.45, .25, .02, 0.), .003)
        o.cyl((fx - .10, yb + h * .42, -.22), (fx + .02, yb + h * .42, -.22), .055, ALU); thr = None
    else:                 # V motor: iki kapak, ortada emme
        n = 4 if kind == "v8" else 3; bl = min(.62 if n == 4 else .5, L * .68); a = .72; o.box((cx, yb + h * .30, 0), (bl, h * .60, .26), CAST, .02)
        for sg in (1, -1):
            R = rot(-a * sg); q = np.array([cx, yb + h * .68, sg * .205]); o.box(q, (bl * .96, .10, .16), ALU, .012, R); o.box(q + R @ [0, .075, 0], (bl * .92, .07, .125), cover, .025, R)
            for x in np.linspace(-.4, .4, 6): o.cyl(q + R @ [x * bl, .105, .045], q + R @ [x * bl, .116, .045], .007, CHR, k=6)
            for x in np.linspace(-.38, .38, n): o.tube([(cx + x * bl, yb + h * .56, sg * .30), (cx + x * bl, yb + h * .50, sg * .37), (cx + x * bl * .8 - .04, yb + h * .28, sg * .38)], .021, (.20, .13, .09, .6), 8, 8); o.tube([(cx + x * bl, yb + h * .60, sg * .29), (cx + x * bl + .02, yb + h * .70, sg * .345), (cx + x * bl * .5 - .1, yb + h * .80, sg * .30)], .0065, RED if n == 4 else RUB, 6, 8)
        o.cyl(np.array([cx + bl * .3, yb + h * .74, .27]), np.array([cx + bl * .3, yb + h * .74 + .06, .31]), .028, BLK); py = yt - .035
        o.box((cx, py - .012, 0), (bl * .74, .055, .15), ALU, .02)
        for x in np.linspace(-.3, .3, n):
            for sg in (1, -1): o.tube([(cx + x * bl, py - .01, sg * .06), (cx + x * bl, py, sg * .115), (cx + x * bl, yb + h * .72, sg * .135)], .020, ALU, 8, 8)
        o.box((cx, py + .022, 0), (bl * .60, .014, .10), cover, .006); fx = cx + bl / 2
        for y, z, r in ((.18, 0, .085), (.52, 0, .055), (.62, .20, .045), (.45, -.21, .048)): o.cyl((fx + .01, yb + h * y, z), (fx + .045, yb + h * y, z), r, STEEL, k=20)
        o.tube([(fx + .028, yb + h * .18, .085), (fx + .028, yb + h * .62, .245), (fx + .028, yb + h * .66, .2), (fx + .028, yb + h * .52, -.05), (fx + .028, yb + h * .45, -.255), (fx + .028, yb + h * .18, -.085)], .011, RUB, 6, 24); thr = (cx + bl * .37, py - .01, 0)
    # Radyatör ve fan
    rx = x1 - .05; ry = min(up(rx, 0, .07), up(rx, w * .5, .07)); rh = min(.40, ry - yb); rw = min(.34, w * .8); o.box((rx, ry - rh / 2, 0), (.035, rh, rw * 2), BLK, .008); o.box((rx, ry - .015, 0), (.055, .04, rw * 2 + .02), DARK, .012); o.cyl((rx, ry, -rw * .7), (rx, ry + .022, -rw * .7), .022, STEEL)
    if kind != "i4b":
        for sg in (1, -1): o.cyl((rx - .025, ry - rh * .52, sg * rw * .5), (rx - .035, ry - rh * .52, sg * rw * .5), min(rw * .44, rh * .42), DARK, k=24); o.cyl((rx - .036, ry - rh * .52, sg * rw * .5), (rx - .055, ry - rh * .52, sg * rw * .5), .04, BLK)
    o.tube([(rx - .02, ry - .05, rw * .55), (rx - .10, ry - .04, rw * .60), (cx + .16, yb + h * .72, rw * .45), (cx + .08, yb + h * .66, .10)], .021, RUB)
    # Akü, sigorta kutusu, hava kutusu, su kapları, amortisör kuleleri, fren merkezi
    def put(x, z, hgt): return np.array([x, max(yb + .08, up(x, z, .035) - hgt / 2), z])
    zz = w * .74; q = put(x1 - L * .24, zz, .17); o.box(q, (.22, .17, .16), BLK if cover != BLK else (.03, .05, .13, 0.), .010); o.box(q + [0, .088, 0], (.21, .016, .15), DARK, .005)
    for k, c in ((-.075, RED), (.075, BLK)): o.cyl(q + [k, .09, .04], q + [k, .112, .04], .014, STEEL, k=10); o.box(q + [k, .112, .04], (.045, .02, .04), c, .006); o.tube([q + [k, .115, .04], q + [k * 1.6, .12, -.05], q + [k * 1.2, .02, -.12], (cx + .05, yb + h * .4, .2)], .0085, c, 7, 12)
    q = put(x0 + L * .30, zz, .11); o.box(q, (.20, .10, .11), BLK, .012); o.box(q + [0, .055, 0], (.19, .014, .10), DARK, .005)
    if thr is not None:
        q = put(x1 - L * .28, -zz * .98, .17); o.box(q, (.27, .13, .20), BLK, .02); o.box(q + [0, .075, 0], (.275, .035, .205), DARK, .012)
        for k in (-.09, 0, .09): o.box(q + [k, .094, 0], (.012, .010, .16), BLK, .003)
        o.tube([q + [-.08, .03, .08], q + [-.16, .05, .16], (np.array(thr) + q) / 2 + [-.03, .06, .03], np.array(thr) + [0, .01, 0]], .038, RUB, 12, ribs=13)
    q = put(x0 + L * .32, -zz, .15); o.box(q, (.13, .13, .13), WHT, .03); o.cyl(q + [0, .06, 0], q + [0, .09, 0], .026, BLK if thr is None else YEL)
    q = put(x1 - L * .06 - .06, zz, .1); o.cyl(q + [0, -.02, 0], q + [0, .035, 0], .024, BLUE); o.cyl(q + [0, -.12, 0], q + [0, -.02, 0], .032, WHT)
    for sg in (1, -1): q = put(x0 + L * .50, sg * (w - .02), .05); o.cyl(q - [0, .12, 0], q, .085, DARK, .070, k=20); o.cyl(q, q + [0, .012, 0], .035, STEEL, k=12)
    q = put(x0 + .07, -w * .48, .17); o.cyl(q - [.02, 0, 0], q + [.05, 0, 0], .095, BLK, .085, k=24); o.cyl(q + [.05, 0, 0], q + [.17, 0, 0], .022, ALU); o.box(q + [.12, .045, 0], (.09, .055, .05), (.55, .5, .32, 0.), .012); o.cyl(q + [.12, .07, 0], q + [.12, .088, 0], .02, BLK)
    o.tube([(x0 + .05, yb + h * .7, w * .5), (x0 + .10, yb + h * .92, w * .2), (cx - .12, yb + h * .82, .12), (cx - .05, yb + h * .6, .16)], .012, RUB, 8); o.tube([(x0 + .04, yb + h * .85, -w * .7), (x0 + .06, up(x0 + .06, 0, .10), -w * .1), (x0 + .05, yb + h * .85, w * .7)], .010, BLK, 7); o.tube([(cx - .02, yb + h * .4, .17), (cx - .03, yt - .03, .19), (cx - .03, yt + .0, .185)], .0045, YEL, 6)
    m = join(o.m); k = np.clip((m.P[:, 1] - yb) / h, 0, 1); m.C[:, :3] *= (.42 + .58 * k)[:, None]; return m
def tub(R, depth, floor, col, squeeze, fcol=None):
    """Açıklığın kenarından aşağı inen tekne."""
    o = Out(); a, b, _, _, _, _, _ = R; da, db = depth; a, b = a + da, b + db; c = np.concatenate([a, b]); mid = (c.min(0) + c.max(0)) / 2; dn = lambda p: np.stack([mid[0] + (p[:, 0] - mid[0]) * squeeze, np.full(len(p), floor), mid[2] + (p[:, 2] - mid[2]) * squeeze], 1); A, B = dn(a), dn(b); n = len(a); i = np.arange(n)
    N = np.stack([mid[0] - (a + b)[:, 0] / 2, np.zeros(n), mid[2] - (a + b)[:, 2] / 2], 1); d = unit(b - a); d[:, 1] = 0; d = unit(d); N = unit(N - (N * d).sum(1)[:, None] * d); c1 = np.array(col); c2 = c1 * [.45, .45, .45, 1]
    o.add(np.concatenate([a, b, B, A]), np.tile(N, (4, 1)), np.concatenate([np.tile(c1, (2 * n, 1)), np.tile(c2, (2 * n, 1))]), np.r_[np.stack([i, i + n, i + 2 * n], 1), np.stack([i, i + 2 * n, i + 3 * n], 1)])
    m0 = np.array([[mid[0], floor, mid[2]]]); o.add(np.concatenate([np.repeat(m0, n, 0), A, B]), np.tile([0, 1, 0], (3 * n, 1)), fcol or c2, np.stack([i, i + n, i + 2 * n], 1)); return join(o.m)
buf, J = b"", {}
def write(f, ms):
    buf = bytearray(); J = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [{"name": "acik", "pbrMetallicRoughness": {}}], "accessors": [], "bufferViews": [], "buffers": []}
    def put(x, typ, ct, mm=False, nr=False):
        buf.extend(b"\0" * (-len(buf) % 4)); J["bufferViews"].append({"buffer": 0, "byteOffset": len(buf), "byteLength": x.nbytes}); buf.extend(x.tobytes()); a = {"bufferView": len(J["bufferViews"]) - 1, "componentType": ct, "count": len(x), "type": typ}
        if mm: a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
        if nr: a["normalized"] = True
        J["accessors"].append(a); return len(J["accessors"]) - 1
    for name, m in ms.items():
        at = {"POSITION": put(m.P.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(unit(m.N).astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(m.U.astype("<f4"), "VEC2", 5126)}
        if m.C is not None: at["COLOR_0"] = put((np.clip(m.C, 0, 1) * 65535).astype("<u2"), "VEC4", 5123, nr=True)
        J["meshes"].append({"name": name, "primitives": [{"attributes": at, "indices": put(m.T.ravel().astype("<u4"), "SCALAR", 5125), "material": 0}]}); J["nodes"].append({"name": name, "mesh": len(J["meshes"]) - 1}); J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1)
    buf.extend(b"\0" * (-len(buf) % 4)); J["buffers"] = [{"byteLength": len(buf)}]; h = json.dumps(J, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4)
    open(f, "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(h) + len(buf)) + struct.pack("<I", len(h)) + b"JSON" + h + struct.pack("<I", len(buf)) + b"BIN\0" + bytes(buf)); return len(buf) // 1024
def height(m):
    """Sacın (x, z) noktasındaki yüksekliği."""
    P, T = m.P, m.T; a, b, c = (P[T[:, k]] for k in range(3)); d = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (c[:, 0] - a[:, 0]) * (b[:, 2] - a[:, 2]); d = np.where(abs(d) < 1e-12, 1e-12, d)
    def f(x, z):
        for k_ in range(12):
            u = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (c[:, 0] - a[:, 0]) * (z - a[:, 2])) / d; v = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (x - a[:, 0]) * (b[:, 2] - a[:, 2])) / d; k = (u >= 0) & (v >= 0) & (u + v <= 1)
            if k.any(): return float((a[:, 1] + u * (b[:, 1] - a[:, 1]) + v * (c[:, 1] - a[:, 1]))[k].max())
            z *= .93; x += (P[:, 0].mean() - x) * .05
        return float(P[:, 1].min())
    return f
COVER = {"i4": BLK, "i4b": (.30, .31, .32, .7), "v6": (.20, .21, .22, .7), "v8": (.40, .02, .015, .1)}
TINT = {"fistik": (.03, .10, .30, .1), "kafile": DARK, "toros": (.02, .12, .30, .1), "serce": (.34, .35, .36, .75), "akbaba": (.02, .07, .35, .1), "simsek": (.5, .30, .02, .1), "doruk": BLK, "bozkir": DARK, "kartalkaya": (.20, .17, .12, .75), "zirve": DARK}
def make(car, q):
    src = read(f"{D}/{car}.glb"); det = read(f"{D}/detay.glb").get(car); body = {k: m for k, m in src.items() if re.fullmatch(r"(\w_)?(paint|glass|lens|trim|trim2|interior)", k)}
    if det is not None: body["detay"] = det
    if "hood" in q and "hood_paint" in src: body["paint"] = src["paint"] = join([src["paint"], src["hood_paint"]])
    parts = []; out = {}; meta = {}; side_max = max(np.abs(m.P[:, 2]).max() for k, m in body.items() if k.endswith("glass") or k == "paint")
    def P_(*a, extra=None): p = Part(*a); p.extra = extra; parts.append(p); return p
    for key, name in (("door", "door"), ("rear", "rear")):
        if key in q:
            for sg, c in ((-1, "l"), (1, "r")):
                P_(name + c, q[key], [0, 1], lambda p, sg=sg: p[:, 2] * sg > .40, np.array([0, 0, -.05 * sg]), lambda lo, hi, sz, mid: sz.max() < .62 and abs(mid[2]) > .5, .10)
    if "hood" in q: hy = q["hy"]; lid0 = height(src["paint"]); P_("hood", top(q["hood"]), [0, 2], lambda p: p[:, 1] > hy, None, lambda lo, hi, sz, mid: sz.max() < .5 and lo[0] > min(p[0] for p in q["hood"]) + .12 and hi[1] > lid0(mid[0], mid[2]) - .02, .05, extra=lambda p: abs(p[:, 1] - hy) < 2e-3).lid = lid0
    if "deck" in q: dy = q["dy"]; P_("trunk", top(q["deck"]), [0, 2], lambda p: p[:, 1] > dy, None if car != "simsek" else np.array([0, -.03, 0]), lambda lo, hi, sz, mid: sz.max() < .5, .05)
    if "trunk" in q: tx = q["tx"]; P_("trunk", mir(q["trunk"]), [2, 1], lambda p: p[:, 0] < tx, None, lambda lo, hi, sz, mid: sz[0] < .55 and hi[0] < tx + .1 and mid[1] > q["trunk"][0][1] + .05, .05, extra=lambda p: abs(p[:, 0] - tx) < 2e-3)
    if "front" in q: fx = q["fx"]; P_("hood", mir(q["front"]), [2, 1], lambda p: p[:, 0] > fx, np.array([-.04, 0, 0]), lambda lo, hi, sz, mid: sz.max() < .3, .05)
    rims = {}; pm = src["paint"]; hx = np.mean([p[0] for p in q["hood"]]) if "hood" in q else np.mean([p[0] for p in q["deck"]]) if "deck" in q else 1.3; up = pm.N[:, 1] > .8; dd_ = np.where(up, np.hypot(pm.P[:, 0] - hx, pm.P[:, 2] - .3), 9); plain = pm.U[dd_.argmin()]   # düz boya noktası
    for p in parts:
        got = {}
        for k in list(body):
            if body[k] is None: continue
            m = body[k]; kind = k.split("_")[-1]
            if k == "detay" and p.id == "hood": continue
            if p.id == "hood" and "hood" in q: m = plane(m, 1, q["hy"], p)
            if p.id == "trunk" and "trunk" in q: m = plane(m, 0, q["tx"], p)
            left, fixed, shell = split(m, p, kind); body[k] = left; got[k] = [fixed, shell]
        sac = "paint" if car != "simsek" else "e_trim"
        sh = [got[k][1] for k in got if k.endswith(sac) and got[k][1] is not None]
        if not sh: print(car, p.id, "SAC YOK"); continue
        R = rim(join(sh), p); dep = lambda s: (np.tile(p.depth * s, (len(R[0]), 1)),) * 2 if p.depth is not None else (-R[3] * .04 * s, -R[4] * .04 * s); da, db = dep(1); rims[p.id] = (R, p)
        for k, (fixed, shell) in got.items():
            add = []
            if shell is not None and k.endswith(sac):
                add.append(wall(R, da, db, 1, plain) if shell is sh[0] else None); _, f, g = np.unique((shell.P / 2e-4).round().astype(int), axis=0, return_index=True, return_inverse=True); NN = np.zeros((len(f), 3)); np.add.at(NN, g.ravel(), shell.N); dd = p.depth if p.depth is not None else -unit(NN)[g.ravel()] * .04
                add.append(Mesh(shell.P + dd, -shell.N, np.tile(plain, (len(shell.P), 1)), None, shell.T[:, ::-1]))
            r = join([fixed, shell] + add)
            if r is not None: out[f"{p.id}__{k}"] = r
        jd = p.jamb / (.05 if p.depth is not None and abs(p.depth[2]) > 0 else .035); ja, jb = dep(jd) if p.ax != [0, 2] else (np.tile([0, -.05, 0], (len(R[0]), 1)),) * 2; w = wall(R, ja, jb, -1, plain); k = next(k for k in got if k.endswith(sac) and got[k][1] is not None); body[k] = join([body[k], w]); p.jd = (ja, jb)
        # Menteşe
        E = np.concatenate([R[0], R[1]]); lo, hi = E.min(0), E.max(0); id = p.id[:-1]
        if id in ("door", "rear"):
            sg = 1 if p.id[-1] == "r" else -1; back = "suicide" in q and id == "rear"; x = lo[0] if back else hi[0]; e = E[abs(E[:, 0] - x) < .06]; at = [x, 0, float(np.abs(e[:, 2]).max() - .012) * sg]
            meta[p.id] = [3, -q["slide"], .10 * sg] if "slide" in q and id == "rear" else [1, (-1.05 if back else 1.05) * sg]
        elif p.id == "hood" and "front" in q: at = [hi[0], hi[1], 0]; meta["hood"] = [2, 1.75]
        elif p.id == "hood": at = [lo[0], float(E[E[:, 0] < lo[0] + .05][:, 1].max()), 0]; meta["hood"] = [2, .85]
        elif "bed" in q: at = [lo[0] + .02, lo[1] + .01, 0]; meta["trunk"] = [2, 1.5]
        elif "side" in q: at = [hi[0] - .1, 0, hi[2] if q["side"] > 0 else lo[2]]; meta["trunk"] = [1, 1.5 * q["side"]]
        else: at = [hi[0], hi[1], 0]; meta["trunk"] = [2, -1.15 if "hatch" in q or car in ("atmaca", "akbaba", "firtina") else -1.0]
        if p.id == "trunk" and "at" in q: at = q["at"]
        meta[p.id] += [round(float(v), 3) for v in at]
    if any(k.split("__")[0] in rims for k in out):
        for k, m in body.items():
            if m is not None and len(m.T): out["body__" + k] = m
    # Motor
    kind = q.get("motor", "i4"); eng = "trunk" if car == "kasirga" else "hood"; cover = TINT.get(car, COVER.get(kind))
    if kind and car not in ("poyraz", "lodos", "cekirge"):
        if eng in rims and "front" not in q:
            R, p = rims[eng]; lid = height(join([out[f"{eng}__{k}"] for k in src if f"{eng}__{k}" in out and k.split("_")[-1] in ("paint", "glass", "trim")])); E = np.concatenate([R[0], R[1]]); lo, hi = E.min(0), E.max(0); fl = max(.24, lo[1] - .52); w = float(min(np.percentile(np.abs(E[:, 2]), 80), .70)); out["motor"] = join([motor(kind, lo[0] + .06, hi[0] - .04, w - .02, lid, fl, cover), tub(R, p.jd, fl, (.085, .087, .09, .1), .90)])
        elif "front" in q:
            o = Out(); R, p = rims["hood"]; x = R[0][:, 0].min() - .05; o.quad([(x - .35, 1.0, -.86), (x - .35, 1.40, -.86), (x - .35, 1.40, .86), (x - .35, 1.0, .86)][::-1], DARK)
            for y in (1.0, 1.40): o.add([(x - .35, y, -.86), (x + .06, y, -.86), (x + .06, y, .86), (x - .35, y, .86)], np.tile([0, 1.2 - y, 0], (4, 1)), DARK, [[0, 1, 2], [0, 2, 3]])
            o.box((x - .12, 1.16, 0), (.05, .24, .9), BLK); [o.box((x - .09, y, 0), (.012, .006, .86), DARK, .002) for y in np.linspace(1.06, 1.26, 14)]; o.box((x - .12, 1.29, 0), (.07, .03, .92), ALU); o.box((x - .1, 1.16, .66), (.16, .2, .2), WHT, .03); o.cyl((x - .1, 1.26, .66), (x - .1, 1.295, .66), .03, BLUE); o.box((x - .1, 1.14, -.66), (.18, .18, .22), BLK, .015); o.tube([(x - .08, 1.28, -.4), (x - .02, 1.31, -.2), (x - .05, 1.30, .2), (x - .08, 1.2, .5)], .015, RUB); out["motor"] = join(o.m)
        else:
            hp = join([m for k, m in src.items() if k.startswith("hood_") and k.split("_")[-1] in ("paint", "trim")]); lo, hi = hp.P.min(0), hp.P.max(0); y0 = float(np.percentile(hp.P[:, 1], 50)); fl = max(.24, y0 - .50); w = min(float(hi[2]) - .10, .66); lid = height(hp)
            out["motor"] = motor(kind, lo[0] + .10, min(hi[0] - .14, lo[0] + 1.15), w, lid, fl, cover)
    # Bagaj
    lug = "hood" if eng == "trunk" else "trunk"
    if lug in rims and "bed" not in q and "front" not in q:
        R, p = rims[lug]; E = np.concatenate([R[0], R[1]]); lo, hi = E.min(0), E.max(0)
        if lug == "trunk" and ("hatch" in q or car in ("atmaca", "akbaba", "firtina")):
            o = Out(); y = lo[1] + .01 if car not in ("atmaca", "akbaba", "firtina") else lo[1] - .22; w = min(.56, float(np.abs(E[:, 2]).max()) - .02); xb = float(E[E[:, 1] < lo[1] + .06][:, 0].min()) + .05; xf = max(hi[0] + .30, xb + .75) if car not in ("kafile", "minibus") else xb + .8; b = y + (.36 if car != "fistik" else .3)
            o.quad([(xb, y, -w), (xb, y, w), (xf, y, w), (xf, y, -w)], CARP); o.quad([(xf, y, -w), (xf, y, w), (xf + .10, b + .02, w), (xf + .10, b + .02, -w)], (.09, .09, .095, 0.))
            for sg in (1, -1): r = [(xb, y, w * .9 * sg), (xf, y, w * sg), (xf + .1, b, w * sg + .05 * sg), (xb + .10, b, w * .92 * sg)]; o.quad(r[::-1] if sg > 0 else r, (.10, .10, .105, 0.))
            o.box((xf - .16, y + .05, w - .17), (.2, .1, .26), RED, .012); o.cyl((xb + .2, y + .002, 0), (xb + .2, y + .006, 0), .03, DARK, k=12); out["bagaj"] = join(o.m)
        else:
            fl = lo[1] - (.42 if car == "kasirga" else .16) if lug == "trunk" else hi[1] - .42; out["bagaj"] = join([tub(R, p.jd, fl if lug == "hood" else .40, (.075, .076, .08, 0.), .94, CARP)])
            o = Out(); cx = (lo[0] + hi[0]) / 2; y = (fl if lug == "hood" else .40); o.box((cx + .1, y + .06, .28 if lug == "trunk" else 0), (.2, .12, .30), RED, .015); o.cyl((cx - .02, y + .002, -.12), (cx - .02, y + .006, -.12), .03, DARK, k=12); out["bagaj"] = join([out["bagaj"]] + o.m)
    os.makedirs(D + "/acik", exist_ok=True); kb = write(f"{D}/acik/{car}.glb", out); print(car, kb, "KB", sum(len(m.T) for m in out.values()), "üçgen", {k: round(float(len(m.T))) for k, m in out.items() if not k.startswith("body")}); return meta
def plane(m, ax, v, p):
    k = lambda q: border(p.poly, *q[:, p.ax].T) < 9
    big = m.P[m.T]; c = big.mean(1); near = inside(p.poly, *c[:, p.ax].T) | (border(p.poly, *c[:, p.ax].T) < .3); return slice_(m, m.P[:, ax] - v, near)
if __name__ == "__main__":
    old = {}
    if os.path.exists(OUT): old = {k: json.loads(v) for k, v in re.findall(r'^\t"(\w+)": (.*),$', open(OUT).read(), re.M)}
    for car in sys.argv[3:] or CARS: old[car] = make(car, CARS[car])
    open(OUT, "w").write("class_name KapakMeta\n## tools/make_kapak.py yazar. Kapak: [eksen, açı, menteşe x, y, z]; eksen 3: sürgü [3, dx, dz, x, y, z].\nconst M := {\n" + "".join(f'\t"{k}": {json.dumps(v)},\n' for k, v in sorted(old.items())) + "}\n")
