"""Uzaktaki trafik arabaları: cam, çıta, tekerlek gibi on ayrı parça tek hafif parça olur (renk köşelere yazılır).
Boya, far ve fren lambası ayrı kalır; onlar renk değiştirir ve yanar. python -I tools/make_uzak.py meta.json models
meta.json: CarMeta.M'deki wheels, tyre ve rim değerleri."""
import sys, json, struct, io, os, numpy as np
from PIL import Image
META = json.load(open(sys.argv[1])); D = sys.argv[2]
T = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; W = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
class Glb:
    def __init__(s, f):
        b = open(f, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; s.j = json.loads(b[20:20 + n]); s.b = b[28 + n:]; s.im = {}
    def acc(s, i):
        a = s.j["accessors"][i]; v = s.j["bufferViews"][a["bufferView"]]; d = np.dtype(T[a["componentType"]]); w = W[a["type"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); st = v.get("byteStride", d.itemsize * w)
        x = np.stack([np.frombuffer(s.b, d, w, o + k * st) for k in range(a["count"])]) if st != d.itemsize * w else np.frombuffer(s.b, d, w * a["count"], o).reshape(-1, w)
        return x.astype(float) / np.iinfo(d).max if a.get("normalized") else x
    def tex(s, i):
        if i not in s.im:
            q = s.j["images"][s.j["textures"][i]["source"]]
            if "uri" in q: f = open(os.path.join(D, q["uri"]), "rb")
            else: v = s.j["bufferViews"][q["bufferView"]]; o = v.get("byteOffset", 0); f = io.BytesIO(s.b[o:o + v["byteLength"]])
            s.im[i] = np.asarray(Image.open(f).convert("RGB")) / 255.
        return s.im[i]
    def parts(s):
        for n in s.j["nodes"]:
            if "mesh" not in n: continue
            t = np.array(n.get("translation", [0, 0, 0])); assert "matrix" not in n and "rotation" not in n, n["name"]
            for p in s.j["meshes"][n["mesh"]]["primitives"]:
                a = p["attributes"]; m = s.j["materials"][p["material"]].get("pbrMetallicRoughness", {}); v = s.acc(a["POSITION"]) * np.array(n.get("scale", [1, 1, 1])) + t
                yield n["name"], v, s.acc(a["NORMAL"]), s.acc(a["TEXCOORD_0"]) if "TEXCOORD_0" in a else None, s.acc(p["indices"]).ravel().astype(int), m
def wheel(rim, r, wide, at):
    """On iki kenarlı lastik ve jant yüzü."""
    N = 12; out = 1 if at[2] > 0 else -1; a = np.arange(N + 1) * np.pi * 2 / N; c = np.stack([np.cos(a), np.sin(a), 0 * a], 1); P = []; Q = []; C = []; tyre = [.012, .012, .013, 0]
    def tri(p, n, col): P.extend(p); Q.extend(n); C.extend([col] * 3)
    z0, z1 = -wide / 2 * out, wide / 2 * out; Z = np.array([0, 0, out])
    for i in range(N):
        A, B = c[i], c[i + 1]
        o = [A * r + [0, 0, z0], B * r + [0, 0, z0], B * r + [0, 0, z1], A * r + [0, 0, z1]]; f = [(0, 1, 2), (0, 2, 3)]
        for t in f: tri([o[k] for k in t], [[A, B, B, A][k] for k in t], tyre)
        k = .7; q = [A * r + [0, 0, z1], B * r + [0, 0, z1], B * r * k + [0, 0, z1], A * r * k + [0, 0, z1]]
        for t in f: tri([q[k2] for k2 in t], [Z] * 3, tyre)
        d = [0, 0, z1 * .8]; tri([A * r * k + d, B * r * k + d, d], [Z] * 3, rim if i % 2 else [x * .35 for x in rim[:3]] + [rim[3]])
    return np.array(P) + at, np.array(Q, float), np.array(C)
def fix(P, Q, C):
    """Üçgenin yönü dışa bakan normale uyar."""
    p = P.reshape(-1, 3, 3); g = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); bad = (g * Q.reshape(-1, 3, 3).sum(1)).sum(1) < 0; o = np.arange(len(P)).reshape(-1, 3); o[bad] = o[bad][:, ::-1]; o = o.ravel(); return P[o], Q[o], C[o]
rims = {}
def rim_color(k):
    if k not in rims:
        g = Glb(f"{D}/jant_{k}_s.glb"); j = g.j; p = j["meshes"][j["nodes"][0]["mesh"]]["primitives"][0]; v = g.acc(p["attributes"]["POSITION"]); r = np.hypot(v[:, 0], v[:, 1]); c = [q for a, q in p["attributes"].items() if a.startswith("COLOR")]
        col = g.acc(c[0]) if c else np.tile([.4, .4, .42, .8], (len(v), 1)); s = col[r < .62 * r.max()].mean(0); rims[k] = [*np.clip(s[:3] * 1.35, .04, .85), float(min(s[3], .7)) if len(s) > 3 else .6]
    return rims[k]
buf = b""; J = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [{"name": "uzak", "pbrMetallicRoughness": {}}], "accessors": [], "bufferViews": []}
def put(x, typ, ct, mm=False):
    global buf
    buf += b"\0" * (-len(buf) % 4); J["bufferViews"].append({"buffer": 0, "byteOffset": len(buf), "byteLength": x.nbytes}); buf += x.tobytes(); a = {"bufferView": len(J["bufferViews"]) - 1, "componentType": ct, "count": len(x), "type": typ}
    if mm: a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
    J["accessors"].append(a); return len(J["accessors"]) - 1
for name in [*META, "ambulans"]:
    m = META[name if name in META else "minibus"]; g = Glb(f"{D}/{name}_s.glb"); P, Q, C = [], [], []; seen = []
    for nm, v, n, uv, ix, mat in g.parts():
        kind = nm.split("_")[-1]; part = nm.split("_")[0] if "_" in nm else ""
        if kind in ("paint", "lamp", "interior") or part in ("brake",) or part.startswith("kit"): continue
        seen.append(nm); base = np.array(mat.get("baseColorFactor", [1, 1, 1, 1]))[:3]; p = v[ix]; q = n[ix]
        if kind in ("glass", "lens"): c = np.tile([.006, .009, .011, .16], (len(ix), 1))
        else:
            c = np.tile([*base, 0.], (len(ix), 1))
            if "baseColorTexture" in mat:
                t = g.tex(mat["baseColorTexture"]["index"]); u = np.repeat(uv[ix].reshape(-1, 3, 2).mean(1), 3, 0) % 1; H, L = t.shape[:2]; c[:, :3] *= lin(t[np.minimum((u[:, 1] * H).astype(int), H - 1), np.minimum((u[:, 0] * L).astype(int), L - 1)])
            if "metallicRoughnessTexture" in mat:
                t = g.tex(mat["metallicRoughnessTexture"]["index"]); c[:, 3] = t[np.minimum((u[:, 1] * t.shape[0]).astype(int), t.shape[0] - 1), np.minimum((u[:, 0] * t.shape[1]).astype(int), t.shape[1] - 1), 2] * mat.get("metallicFactor", 1)
        P.append(p); Q.append(q); C.append(c)
    for w in m["wheels"]: a, b, c = wheel(rim_color(m["rim"]), *m["tyre"], np.array(w)); P.append(a); Q.append(b); C.append(c)
    P, Q, C = np.concatenate(P), np.concatenate(Q), np.concatenate(C)
    n0 = sum(len(x) for x in P[:0]); k = len(P) - 4 * 12 * 5 * 3; a, b, c = fix(P[k:], Q[k:], C[k:]); P[k:], Q[k:], C[k:] = a, b, c
    key = np.concatenate([np.round(P * 300), np.round(Q * 30), np.round(C * 60)], 1); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P, Q, C = P[first], Q[first], C[first]; t = inv.reshape(-1, 3); t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    at = {"POSITION": put(P.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(Q.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(np.full((len(P), 2), -9, "<f4"), "VEC2", 5126)}; at["COLOR_0"] = put((np.clip(C, 0, 1) * 65535).astype("<u2"), "VEC4", 5123); J["accessors"][-1]["normalized"] = True
    J["meshes"].append({"name": name, "primitives": [{"attributes": at, "indices": put(t.ravel().astype("<u4"), "SCALAR", 5125), "material": 0}]}); J["nodes"].append({"name": name, "mesh": len(J["meshes"]) - 1}); J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1); print(name, len(t), len(P), seen, rims[m["rim"]] and "")
buf += b"\0" * (-len(buf) % 4); J["buffers"] = [{"byteLength": len(buf)}]; h = json.dumps(J, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4)
open(D + "/uzak.glb", "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(h) + len(buf)) + struct.pack("<I", len(h)) + b"JSON" + h + struct.pack("<I", len(buf)) + b"BIN\0" + buf); print(len(buf) // 1024, "KB")
