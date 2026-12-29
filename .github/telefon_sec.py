"""Test Lab'daki gerçek telefonlardan deneme için seçer: listedeki sırayla, markası ve en eski Android sürümüyle.
python -I telefon_sec.py modeller.json telefon.txt  ->  satır satır: model sürüm ad"""
import json, sys
M = [m for m in json.load(open(sys.argv[1])) if m.get("form") == "PHYSICAL" and m.get("supportedVersionIds") and m.get("formFactor", "PHONE") == "PHONE" and "arm64-v8a" in m.get("supportedAbis", ["arm64-v8a"])]
want = [l.split("#")[0].strip() for l in open(sys.argv[2], encoding="utf-8")]; want = [w for w in want if w]
print("Depodaki telefonlar: " + ", ".join(sorted(m.get("name", m["id"]) for m in M)), file=sys.stderr); out = []
for w in want:   # her satır: virgülle ayrılmış ad parçaları, ilk bulunan alınır
    for part in w.split(","):
        q = [m for m in M if part.strip().lower() in (m.get("name", "") + " " + m["id"]).lower() and m["id"] not in [o[0] for o in out] and max(int(v) for v in m["supportedVersionIds"] if v.isdigit()) >= 29]
        if q: m = q[0]; out.append((m["id"], max((v for v in m["supportedVersionIds"] if v.isdigit()), key=int), m.get("name", ""))); break
if not out:   # hiçbiri yoksa ilk iki telefon
    out = [(m["id"], max((v for v in m["supportedVersionIds"] if v.isdigit()), key=int), m.get("name", "")) for m in M[:2]]
for o in out[:4]: print(*o)
