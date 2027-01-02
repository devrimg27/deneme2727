"""İnsanların yüz ve kabartma dokularını Rocketbox (MIT) aslından daha keskin yazar; parlaklık haritasını da çıkarır. GLB'deki kemik ve ağ değişmez.
python -I tools/insan_doku.py <Rocketbox/Assets> <game/models/insan>"""
import sys, glob, json, struct, io, os
import numpy as np
from PIL import Image
A, OUT, *ONLY = sys.argv[1:] # sonda adlar: yalnız onlar
WHO = dict(bekir="Male_Adult_05", cengiz="Business_Male_07", ece="Female_Adult_08", haydar="Male_Adult_14", kemal="Male_Adult_07", mert="Male_Adult_17", nurten="Female_Adult_09", oyuncu="Male_Adult_20", kadin="Female_Adult_07", ortulu="Female_Adult_06", emre="Male_Adult_06", riza="Male_Adult_03", sultan="Female_Adult_04", tolga="Male_Adult_10", yikamaci="Construction_Male_05",
           y1="Female_Adult_06", y2="Female_Adult_14", y3="Female_Adult_05", y4="Male_Adult_02", y5="Male_Adult_11", y6="Male_Adult_13", y7="Business_Male_06", y8="Wood_Male_01", y9="Female_Adult_15", y10="Male_Adult_08")
def src(name, kind, what):
	f = [p for p in glob.glob(f"{A}/Avatars/*/{WHO[name]}/Textures/*") if kind in os.path.basename(p).lower() and what in os.path.basename(p).lower()]
	return Image.open(sorted(f)[0]).convert("RGB") if f else None
for name in ONLY or WHO:
	side = name[0] == "y" and name != "yikamaci"; p = f"{OUT}/{name}.glb"; b = open(p, "rb").read(); l = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + l]); bn = b[20 + l + 8:]
	new = {}; says = []
	for im in j["images"]:
		n = im["name"]; kind = "head" if "head" in n else "body" if "body" in n else None
		if kind is None: continue
		nor = n.endswith("_n"); size = (1024 if side else 2048) if kind == "head" and not nor else 1024 if not side else 512
		if kind == "body" and not nor: continue
		s = src(name, kind, "normal" if nor else "color")
		if s is None: continue
		v = j["bufferViews"][im["bufferView"]]; old = Image.open(io.BytesIO(bn[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")
		d = np.abs(np.asarray(s.resize(old.size, Image.LANCZOS), "f4") - np.asarray(old, "f4")).mean(); says.append((n, old.size[0], size, round(float(d), 1)))
		if d > 9: continue   # sonradan elle değişmiş: dokunma
		q = io.BytesIO(); (s if s.size[0] == size else s.resize((size, size), Image.LANCZOS)).save(q, "JPEG", quality=90, subsampling=0 if nor else 2); new[im["bufferView"]] = q.getvalue(); open(f"{OUT}/{name}_{n}.jpg", "wb").write(q.getvalue())
	sp = src(name, "head", "specular")
	if sp: sp.convert("L").resize((512, 512), Image.LANCZOS).save(f"{OUT}/{name}_isil.jpg", quality=88)
	o = bytearray()
	for i, v in enumerate(j["bufferViews"]):
		a = v.get("byteOffset", 0); d = new.get(i, bn[a:a + v["byteLength"]]); o += b"\0" * (-len(o) % 4); v["byteOffset"] = len(o); v["byteLength"] = len(d); o += d
	o += b"\0" * (-len(o) % 4); j["buffers"][0]["byteLength"] = len(o); t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
	open(p, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(o)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(o), 0x004E4942) + o); print(name, says, flush=True)
