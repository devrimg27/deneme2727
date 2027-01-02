"""Sade gövdeli arabaların eksik parçaları: cam fitili, far çerçevesi, ayna camı, anten, paçalık, gövde altı.
Araba başına tek hafif parça; renk köşelerde, metal alfada (scripts/metal.gdshader vcol). python -I tools/make_detay.py meta.json models"""
import sys, json, struct
import numpy as np
META = json.load(open(sys.argv[1])); D = sys.argv[2]
KROM = {"karayel", "makam", "doruk", "yayla"}  # cam altında krom çıta
LASTIK, KR, AYNA, KOYU = (.012, .012, .013, 0.), (.62, .63, .65, .9), (.05, .055, .06, .55), (.010, .010, .011, 0.)
unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
def read(name):
    b = open(f"{D}/{name}.glb", "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]; out = {}
    def V(k):
        a = j["accessors"][k]; v = j["bufferViews"][a["bufferView"]]; w = dict(SCALAR=1, VEC2=2, VEC3=3)[a["type"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
        return np.frombuffer(B, t, a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)
    for m in j["meshes"]:
        p = m["primitives"][0]; out[m["name"].split(".")[0]] = (V(p["attributes"]["POSITION"]).astype(float), V(p["attributes"]["NORMAL"]).astype(float), V(p["indices"]).reshape(-1, 3).astype(int))
    return out
class Out:
    def __init__(s): s.P, s.N, s.C, s.I, s.n = [], [], [], [], 0
    def add(s, p, n, c, i):
        p, n, i = np.asarray(p, float), unit(np.asarray(n, float)), np.asarray(i).reshape(-1, 3).copy()
        g = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]); bad = (g * n[i].sum(1)).sum(1) < 0; i[bad] = i[bad][:, ::-1]
        s.P.append(p); s.N.append(n); s.C.append(np.broadcast_to(np.asarray(c, float), (len(p), 4))); s.I.append(i + s.n); s.n += len(p)
    def box(s, lo, hi, c, rot=0., at=None):
        lo, hi = np.array(lo, float), np.array(hi, float); m, e = (lo + hi) / 2, (hi - lo) / 2; ca, sa = np.cos(rot), np.sin(rot); R = np.array([[ca, -sa, 0], [sa, ca, 0], [0, 0, 1]])
        for ax in range(3):
            for sg in (1, -1):
                n = np.zeros(3); n[ax] = sg; u, w = np.roll(np.abs(n), 1), np.roll(np.abs(n), 2); q = np.array([(n + u * a + w * b) * e for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) @ R.T + m
                s.add(q, np.tile(R @ n, (4, 1)), c, [[0, 1, 2], [0, 2, 3]])
def loops(P, N, T):
    """Açık kenarları sıralı çizgilere dizer: her nokta için yer ve yüzey yönü."""
    _, f, g = np.unique((P / 5e-4).round().astype(int), axis=0, return_index=True, return_inverse=True); t = g.ravel()[T]; Q = P[f]
    NN = np.zeros_like(Q); np.add.at(NN, g.ravel(), N); NN = unit(NN)
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); third = np.concatenate([t[:, 2], t[:, 0], t[:, 1]]); k = np.sort(e, 1); _, inv, c = np.unique(k, axis=0, return_inverse=True, return_counts=True)
    sel = c[inv.ravel()] == 1; nxt = {}; inn = {}
    for (a, b), o in zip(e[sel], third[sel]): nxt.setdefault(a, []).append(b); inn[(a, b)] = o
    out = []
    while nxt:
        a = next(iter(nxt)); L = [a]; ins = []
        while a in nxt:
            b = nxt[a].pop();
            if not nxt[a]: del nxt[a]
            ins.append(inn[(a, b)]); L.append(b); a = b
        out.append((L, ins))
    return Q, NN, out
def seal(o, P, N, T, inner, outer, h, col, pick=None, least=.25):
    Q, NN, LL = loops(P, N, T)
    for L, ins in LL:
        closed = L[0] == L[-1]; p = Q[L]; n = NN[L]; seg = unit(np.diff(p, axis=0)); ln = np.linalg.norm(np.diff(p, axis=0), axis=1).sum()
        if ln < least or len(L) < 4: continue
        # Kenardan camın içine bakan yön, köşelerde iki kenarın ortalaması (gönye).
        d = np.cross((n[:-1] + n[1:]) / 2, seg); s = np.sign((d * (Q[ins] - p[:-1])).sum(1)); d = unit(d * np.where(s == 0, 1, s)[:, None])
        prev = np.r_[d[-1:] if closed else d[:1], d]; nx = np.r_[d, d[:1] if closed else d[-1:]]; m = unit(prev + nx); m = m / np.clip((m * nx).sum(1), .55, 1)[:, None]
        prof = [(-outer, -.004), (-outer * .6, h), (inner * .8, h), (inner, -.001)]; R = [p + m * a + n * b for a, b in prof]
        keep = np.ones(len(L) - 1, bool) if pick is None else pick((p[:-1] + p[1:]) / 2, (n[:-1] + n[1:]) / 2, seg)
        for k in range(3):
            nn = n if k == 1 else unit(n * .5 + (-m if k == 0 else m)); a, b = R[k], R[k + 1]; i = np.arange(len(L) - 1)[keep]; w = len(L)
            o.add(np.r_[a, b], np.r_[nn, nn], col, np.concatenate([np.stack([i, i + 1, i + w], 1), np.stack([i + 1, i + w + 1, i + w], 1)]))
def top(P, T, x, z):
    """Yukarıdan inen ışının değdiği yükseklik."""
    a, b, c = (P[T[:, k]] for k in range(3)); d = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (c[:, 0] - a[:, 0]) * (b[:, 2] - a[:, 2]); d = np.where(abs(d) < 1e-12, 1e-12, d)
    u = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (c[:, 0] - a[:, 0]) * (z - a[:, 2])) / d; v = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (x - a[:, 0]) * (b[:, 2] - a[:, 2])) / d
    k = (u >= 0) & (v >= 0) & (u + v <= 1); return (a[:, 1] + u * (b[:, 1] - a[:, 1]) + v * (c[:, 1] - a[:, 1]))[k].max() if k.any() else None
buf = b""; J = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [{"name": "detay", "pbrMetallicRoughness": {}}], "accessors": [], "bufferViews": []}
def put(x, typ, ct, mm=False):
    global buf
    buf += b"\0" * (-len(buf) % 4); J["bufferViews"].append({"buffer": 0, "byteOffset": len(buf), "byteLength": x.nbytes}); buf += x.tobytes(); a = {"bufferView": len(J["bufferViews"]) - 1, "componentType": ct, "count": len(x), "type": typ}
    if mm: a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
    J["accessors"].append(a); return len(J["accessors"]) - 1
for name in "fistik ruzgar yayla karayel kafile atmaca bozkir kasirga keci doruk minibus akbaba makam".split():
    m = META[name]; g = read(name); o = Out(); P, N, T = g["paint"]; G = g["glass"]
    seal(o, *G, .013, .005, .006, LASTIK)
    if name in KROM: seal(o, *G, -.002, .016, .006, KR, lambda q, n, t: (abs(n[:, 2]) > .6) & (abs(t[:, 0]) > .8) & (q[:, 1] < G[0][:, 1].mean()))
    seal(o, *g["lamp"], .004, .003, .003, KOYU, least=.12)
    # Ayna: camın hizasından dışarı taşan küçük küme.
    gz = np.abs(G[0][:, 2]).max(); belt = np.percentile(G[0][:, 1], 20); body = np.abs(P[(P[:, 1] > belt - .02)][:, 2]).max()
    for sd in (1, -1):
        q = P[(P[:, 1] > belt - .06) & (P[:, 2] * sd > gz + .05) & (P[:, 0] > m["cabin_f"] - 1.25)]
        if len(q) < 8: continue
        z0, z1 = np.percentile(np.abs(q[:, 2]), [12, 97]); y0, y1 = np.percentile(q[:, 1], [4, 96]); x = np.percentile(q[:, 0], 3)
        if z1 - z0 < .05 or y1 - y0 < .05: continue
        dz, dy = (z1 - z0) * .10, (y1 - y0) * .13; Z = np.array([z0 + dz, z1 - dz, z1 - dz, z0 + dz]) * sd; Y = [y0 + dy, y0 + dy, y1 - dy, y1 - dy]
        o.add(np.stack([np.full(4, x - .006), Y, Z], 1), np.tile([-1, .05, .12 * sd], (4, 1)), AYNA, [[0, 1, 2], [0, 2, 3]])
        print(name, "ayna", round(x, 2), round(y0, 2), round(y1, 2), round(z0, 2), round(z1, 2))
    # Tavan anteni
    ax = m["cabin_r"] + .42; ay = None if name in ("keci", "bozkir") else top(P, T, ax, 0.)
    if ay and ay > m["top"] - .2:
        o.box((ax - .03, ay - .004, -.016), (ax + .03, ay + .014, .016), KOYU); o.box((ax - .10, ay + .085, -.003), (ax + .10, ay + .091, .003), KOYU, rot=np.radians(-52))
    # Gövde altı: güneş alttan sızıp yere ışık düşürmesin.
    y = min(m["wheel"] * .55, .19); s = m["side"] - .17
    for sg in (1, -1): o.add([[m["back"] + .22, y, -s], [m["front"] - .30, y, -s], [m["front"] - .30, y, s], [m["back"] + .22, y, s]], np.tile([0, sg, 0], (4, 1)), KOYU, [[0, 1, 2], [0, 2, 3]])
    if name in ("bozkir", "keci", "minibus", "kafile", "yayla"):
        for w in m["wheels"]:
            r, wd = m["tyre"]; x = w[0] - r - .045; o.box((x - .006, .11, w[2] - wd * .5), (x + .006, r * 1.05, w[2] + wd * .5), KOYU)
    P, N, C, I = (np.concatenate(k) for k in (o.P, o.N, o.C, o.I)); at = {"POSITION": put(P.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(N.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(np.full((len(P), 2), -9, "<f4"), "VEC2", 5126)}
    at["COLOR_0"] = put((np.clip(C, 0, 1) * 65535).astype("<u2"), "VEC4", 5123); J["accessors"][-1]["normalized"] = True
    J["meshes"].append({"name": name, "primitives": [{"attributes": at, "indices": put(I.ravel().astype("<u4"), "SCALAR", 5125), "material": 0}]}); J["nodes"].append({"name": name, "mesh": len(J["meshes"]) - 1}); J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1); print(name, len(I), "üçgen")
buf += b"\0" * (-len(buf) % 4); J["buffers"] = [{"byteLength": len(buf)}]; h = json.dumps(J, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4)
open(D + "/detay.glb", "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(h) + len(buf)) + struct.pack("<I", len(h)) + b"JSON" + h + struct.pack("<I", len(buf)) + b"BIN\0" + buf); print(len(buf) // 1024, "KB")
