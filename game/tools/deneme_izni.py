"""Google'ın gerçek telefon deneme aracı (Firebase Test Lab, "game loop") oyunu açabilsin diye bildirime TEST_LOOP süzgeci ekler.
Yalnız deneme paketinin şablonuna uygulanır.  python -I tools/deneme_izni.py <şablon.apk> <çıkan şablon>"""
import sys, struct, zipfile
SRC, DST = sys.argv[1:3]
U = struct.unpack
def patch(b):
    t, h, sz, n, st, fl, ss, sts = U("<HHIIIIII", b[8:36]); assert (t, st, fl & 256) == (1, 0, 0), "beklenmeyen dizgi havuzu"
    off = [U("<I", b[8 + h + 4 * k:12 + h + 4 * k])[0] for k in range(n)]; data = b[8 + ss:8 + sz]; S = []
    for o in off: l = U("<H", data[o:o + 2])[0]; S.append(data[o + 2:o + 2 + 2 * l].decode("utf-16le"))
    p = 8 + sz; t2, rh, rc = U("<HHI", b[p:p + 8]); assert t2 == 0x180; ids = list(U("<%dI" % ((rc - rh) // 4), b[p + rh:p + rc])); body = b[p + rc:]
    # mimeType özniteliği kaynak tablosuna girer: ondan sonraki dizgilerin sırası bir kayar.
    k = len(ids); new = 0x01010026 not in ids
    if new: ids.append(0x01010026); S.insert(k, "mimeType")
    mv = lambda i: i + 1 if new and k <= i < 0x7fffffff else i
    want = ["intent-filter", "action", "category", "data", "com.google.intent.action.TEST_LOOP", "android.intent.category.DEFAULT", "application/javascript"]
    S += [w for w in want if w not in S]; ix = S.index; ns = ix("http://schemas.android.com/apk/res/android"); out = b""; p = 0; done = False
    def start(tag, attr=None):
        a = struct.pack("<iiiII", ns, ids.index(0x01010026) if attr[0] == "mimeType" else ix(attr[0]), ix(attr[1]), 0x03000008, ix(attr[1])) if attr else b""
        return struct.pack("<HHIIiiiHHHHHH", 0x102, 16, 36 + len(a), 0, -1, -1, ix(tag), 20, 20, 1 if attr else 0, 0, 0, 0) + a
    end = lambda tag: struct.pack("<HHIIiii", 0x103, 16, 24, 0, -1, -1, ix(tag)); one = lambda tag, a, v: start(tag, (a, v)) + end(tag)
    add = start("intent-filter") + one("action", "name", want[4]) + one("category", "name", want[5]) + one("data", "mimeType", want[6]) + end("intent-filter")
    while p < len(body):
        t2, hh, c = U("<HHI", body[p:p + 8]); q = bytearray(body[p:p + c]); fix = lambda at: struct.pack_into("<i", q, at, mv(U("<i", q[at:at + 4])[0])); fix(12); act = False
        if t2 in (0x100, 0x101, 0x102, 0x103): fix(16); fix(20)
        if t2 == 0x104: fix(16)
        if t2 == 0x102:
            # Deneme aracı oyunu "sonuç bekleyerek" açar; ayrı görevde açılan etkinlik beklemeyi hemen bitirir. O yüzden sıradan açılışa döner.
            for i in range(U("<H", q[28:30])[0]):
                o = 36 + 20 * i
                if U("<i", q[o + 4:o + 8])[0] >= 0 and S[mv(U("<i", q[o + 4:o + 8])[0])] == "launchMode": struct.pack_into("<I", q, o + 16, 0)
            for i in range(U("<H", q[28:30])[0]):
                o = 36 + 20 * i; fix(o); fix(o + 4); fix(o + 8)
                if q[o + 15] == 3: fix(o + 16)
                if S[U("<i", q[20:24])[0]] == "activity-alias" and S[U("<i", q[o + 4:o + 8])[0]] == "name" and S[U("<i", q[o + 16:o + 20])[0]].endswith("GodotAppLauncher"): act = True
        out += q; p += c
        if act: out += add; done = True
    assert done, "oyunun etkinliği bulunamadı"
    off, data = [], b""
    for s in S: off.append(len(data)); e = s.encode("utf-16le"); data += struct.pack("<H", len(e) // 2) + e + b"\0\0"
    data += b"\0" * (-len(data) % 4); ss = h + 4 * len(S)
    r = struct.pack("<HHIIIIII", 1, h, ss + len(data), len(S), 0, fl, ss, 0) + struct.pack("<%dI" % len(off), *off) + data + struct.pack("<HHI", 0x180, 8, 8 + 4 * len(ids)) + struct.pack("<%dI" % len(ids), *ids) + out
    return struct.pack("<HHI", 3, 8, len(r) + 8) + r
with zipfile.ZipFile(SRC) as a, zipfile.ZipFile(DST, "w") as z:
    for i in a.infolist():
        d = a.read(i); z.writestr(i, patch(d) if i.filename == "AndroidManifest.xml" else d, i.compress_type)
print("tamam", DST)
