"""Test Lab'daki gerçek telefonlardan deneme için seçer: listedeki sırayla, markası ve en eski Android sürümüyle.
python -I telefon_sec.py modeller.json telefon.txt  ->  satır satır: model sürüm ad"""
import json, sys
SANAL = any(l.strip() == "sanal" for l in open(sys.argv[2], encoding="utf-8"))   # "sanal" satırı: sanal telefon (günlük hakkı ayrıdır)
M = [m for m in json.load(open(sys.argv[1])) if m.get("form") == ("VIRTUAL" if SANAL else "PHYSICAL") and m.get("supportedVersionIds") and m.get("formFactor", "PHONE") == "PHONE" and "arm64-v8a" in m.get("supportedAbis", ["arm64-v8a"])]
def boy(m):   # depoda çok bulunan telefon önce: tek tük olanların sırası saatler sürüyor
    c = [v.get("deviceCapacity", "") for v in m.get("perVersionInfo", []) if v.get("versionId") == surum(m)]
    return {"HIGH": 3, "MEDIUM": 2, "LOW": 1, "NONE": 0}.get((c or [""])[0].split("_")[-1], 1)
def surum(m): return max((v for v in m["supportedVersionIds"] if v.isdigit()), key=int)
want = [l.split("#")[0].strip() for l in open(sys.argv[2], encoding="utf-8")]; want = [w for w in want if w and w != "sanal"]
print("Depodaki telefonlar: " + ", ".join(sorted(m.get("name", m["id"]) for m in M)), file=sys.stderr); out = []
for w in want:   # her satır: virgülle ayrılmış ad parçaları, depoda en bol olanı alınır
    q = [m for part in w.split(",") for m in M if part.strip().lower() in (m.get("name", "") + " " + m["id"]).lower() and m["id"] not in [o[0] for o in out] and int(surum(m)) >= 29]
    if q: m = max(q, key=boy); out.append((m["id"], surum(m), m.get("name", ""), "stok", boy(m)))   # eşitse önce yazılan
if not out:   # hiçbiri yoksa ilk iki telefon
    out = [(m["id"], max((v for v in m["supportedVersionIds"] if v.isdigit()), key=int), m.get("name", "")) for m in M[:2]]
for o in out[:4]: print(*o)
