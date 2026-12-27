"""Ambulans kasası: minibüsün hafif hâlinden yüksek tavanlı, arkası sac kapalı van yapar.
python -I tools/make_ambulans.py models"""
import json, struct, sys, numpy as np
from PIL import Image
D = sys.argv[1]; b = open(D + "/minibus_s.glb", "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
def ac(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]; k = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[a["type"]]
    return np.frombuffer(B, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k).copy()
Y0, K = 1.12, 1.62
M = {}
for m in j["meshes"]:
    p = m["primitives"][0]; q = p["attributes"]; M[m["name"].split(".")[0]] = dict(v=ac(q["POSITION"]), n=ac(q["NORMAL"]), uv=ac(q["TEXCOORD_0"]), i=ac(p["indices"]).reshape(-1, 3).astype("u4"), mat=p["material"])
P, G = M["paint"], M["glass"]; tx = np.asarray(Image.open(f"{D}/{j['images'][0]['uri']}").convert("RGB")).astype("f4") / 255
at = lambda uv: tx[(uv[:, 1] % 1 * (tx.shape[0] - 1)).astype(int), (uv[:, 0] % 1 * (tx.shape[1] - 1)).astype(int)]
c = P["v"][P["i"]].mean(1); cu = P["uv"][P["i"]].mean(1)
P["i"] = P["i"][~((c[:, 1] > 1.86) & (abs(c[:, 2]) > .4) & (at(cu)[:, 1] < .5) & (c[:, 0] < 1.4))]       # tavan çıtaları
flat = np.where((P["v"][:, 1] > 1.93) & (abs(P["v"][:, 2]) < .4) & (P["v"][:, 0] < .6) & (at(P["uv"])[:, 1] > .95))[0]; ref = P["uv"][flat[np.argmax(at(P["uv"][flat])[:, 0])]]
for q in M.values():                                                  # tavan yükselir, eğimler ona göre dikleşir
    h = q["v"][:, 1] > Y0; q["v"][h, 1] = Y0 + (q["v"][h, 1] - Y0) * K; q["n"][h, 1] /= K; q["n"] /= np.linalg.norm(q["n"], axis=1)[:, None] + 1e-9
c = G["v"][G["i"]].mean(1); f = G["v"][G["i"]]; nn = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-9
shut = (abs(nn[:, 2]) > .5) & (c[:, 0] < -1.1); I = G["i"][shut]; G["i"] = G["i"][~shut]          # yan camların yerine boyalı sac
u, k = np.unique(I, return_inverse=True); v = G["v"][u]; v[:, 2] += np.sign(v[:, 2]) * .004
P["i"] = np.concatenate([P["i"], k.reshape(-1, 3) + len(P["v"])]).astype("u4"); P["v"] = np.concatenate([P["v"], v]); P["n"] = np.concatenate([P["n"], G["n"][u]]); P["uv"] = np.concatenate([P["uv"], np.tile(ref, (len(u), 1))]).astype("f4")
o = dict(asset=j["asset"], scene=0, scenes=[dict(nodes=list(range(len(M))))], nodes=[], meshes=[], materials=j["materials"], textures=j["textures"], images=j["images"], accessors=[], bufferViews=[]); R = b""
def add(a, t, ty):
    global R
    o["bufferViews"].append(dict(buffer=0, byteOffset=len(R), byteLength=a.nbytes)); R += a.tobytes(); R += b"\0" * (-len(R) % 4)
    d = dict(bufferView=len(o["bufferViews"]) - 1, componentType=t, count=len(a), type=ty)
    if ty == "VEC3": d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    o["accessors"].append(d); return len(o["accessors"]) - 1
if "samplers" in j: o["samplers"] = j["samplers"]
for nme, q in M.items():
    use, k = np.unique(q["i"], return_inverse=True)
    o["meshes"].append(dict(name=nme, primitives=[dict(material=q["mat"], indices=add(k.astype("<u4").ravel(), 5125, "SCALAR"), attributes=dict(POSITION=add(q["v"][use].astype("<f4"), 5126, "VEC3"), NORMAL=add(q["n"][use].astype("<f4"), 5126, "VEC3"), TEXCOORD_0=add(q["uv"][use].astype("<f4"), 5126, "VEC2")))])); o["nodes"].append(dict(name=nme, mesh=len(o["meshes"]) - 1))
o["buffers"] = [dict(byteLength=len(R))]; t = json.dumps(o).encode(); t += b" " * (-len(t) % 4)
open(D + "/ambulans_s.glb", "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(t) + len(R)) + struct.pack("<I", len(t)) + b"JSON" + t + struct.pack("<I", len(R)) + b"BIN\0" + R); print("tavan", P["v"][:, 1].max(), "sac", len(I))
