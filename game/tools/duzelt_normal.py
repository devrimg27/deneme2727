"""Araba boyasındaki dalgalı yansımaları giderir: komşu normalleri keskin çizgileri bozmadan yumuşatır.
Kullanım: python -I tools/duzelt_normal.py KAYNAK_KLASÖR HEDEF_KLASÖR ad [ad...]
Kaynak hep convert_cars.py/make_sade.py çıktısı olmalı (iki kere uygulanmaz). Yalnız NORMAL verisi değişir, dosya boyu aynı kalır."""
import sys, json, struct
import numpy as np
from scipy.sparse import coo_matrix
SRC, OUT, NAMES = sys.argv[1], sys.argv[2], sys.argv[3:]
R, PASS, KESKIN = .10, 30, np.cos(np.radians(32))
unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9)
for name in NAMES:
    b = bytearray(open(f"{SRC}/{name}.glb", "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); base = 28 + n
    def view(k):
        a = j["accessors"][k]; v = j["bufferViews"][a["bufferView"]]; w = dict(SCALAR=1, VEC2=2, VEC3=3)[a["type"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
        assert v.get("byteStride", 0) in (0, w * int(t[2]))
        return np.frombuffer(b, t, a["count"] * w, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)
    paints = [m["primitives"][0] for m in j["meshes"] if j["materials"][m["primitives"][0]["material"]]["name"].split(".")[0].endswith("paint")]
    # Kapı, kaput, gövde ayrı parçalar olsa da birlikte yumuşar; aralarında parlama kırılmaz.
    P = [view(p["attributes"]["POSITION"]).astype(float) for p in paints]; N = [view(p["attributes"]["NORMAL"]) for p in paints]
    off = np.cumsum([0] + [len(p) for p in P]); V = np.concatenate(P); M = unit(np.concatenate(N).astype(float)); M0 = M.copy()
    T = np.concatenate([view(p["indices"]).ravel().reshape(-1, 3).astype(int) + o for p, o in zip(paints, off)])
    fa = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1) / 2; area = np.bincount(T.ravel(), np.repeat(fa, 3), len(V)) + 1e-7
    # Aynı yerdeki köşeler birbirine bağlıdır; normal açısı büyükse bağ kopar (keskin kenar).
    _, g = np.unique((V / 4e-4).round().astype(np.int64), axis=0, return_inverse=True); g = g.ravel(); order = np.argsort(g); a, c = [], []
    s = g[order]; k = 1
    while True:
        same = s[k:] == s[:-k]
        if not same.any(): break
        a.append(order[k:][same]); c.append(order[:-k][same]); k += 1
    E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]] + [np.stack([np.concatenate(a), np.concatenate(c)], 1)]); E = np.unique(np.sort(E, 1), axis=0); E = E[E[:, 0] != E[:, 1]]
    L = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1); E = np.r_[E, E[:, ::-1]]; L = np.r_[L, L]
    ok = (M0[E[:, 0]] * M0[E[:, 1]]).sum(1) > KESKIN; E, L = E[ok], L[ok]; w = area[E[:, 1]] * np.exp(-(L / R) ** 2)
    W = coo_matrix((w, (E[:, 0], E[:, 1])), (len(V), len(V))).tocsr()
    for _ in range(PASS): M = unit(W @ M + M * area[:, None])
    # Biçimden çok uzaklaşan normal yumuşakça geri çekilir (24 derecede durur).
    d = np.degrees(np.arccos(np.clip((M * M0).sum(1), -1, 1))); t = (24 * np.tanh(d / 24) / np.maximum(d, 1e-6))[:, None]; M = unit(M0 * (1 - t) + M * t)
    for q, o in zip(paints, off):
        x = j["accessors"][q["attributes"]["NORMAL"]]; v = j["bufferViews"][x["bufferView"]]; at = base + v.get("byteOffset", 0) + x.get("byteOffset", 0)
        r = M[o:o + x["count"]].astype("<f4").tobytes(); N = None; b[at:at + len(r)] = r
    open(f"{OUT}/{name}.glb", "wb").write(b); print(name, len(V), "ortalama %.1f derece" % d.mean())
