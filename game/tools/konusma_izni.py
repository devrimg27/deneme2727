"""Android 11 ve sonrası: oyunun telefondaki seslendirme hizmetini görebilmesi için bildirime <queries> ekler.
python -I tools/konusma_izni.py <Godot'un android_release.apk şablonu> <çıkan şablon>"""
import sys, struct, zipfile
SRC, DST = sys.argv[1:3]
def patch(b):
    t, h, sz, n, st, fl, ss, sts = struct.unpack("<HHIIIIII", b[8:36]); assert (t, st, fl & 256) == (1, 0, 0), "beklenmeyen dizgi havuzu"
    off = [struct.unpack("<I", b[8 + h + 4 * k:12 + h + 4 * k])[0] for k in range(n)]; data = b[8 + ss:8 + sz]
    def text(o): l = struct.unpack("<H", data[o:o + 2])[0]; return data[o + 2:o + 2 + 2 * l].decode("utf-16le")
    S = [text(o) for o in off]
    if "queries" in S: return b
    ix = lambda s: S.index(s)
    for s in ("queries", "intent", "android.intent.action.TTS_SERVICE"):
        off.append(len(data)); data += struct.pack("<H", len(s)) + s.encode("utf-16le") + b"\0\0"; S.append(s)
    data += b"\0" * (-len(data) % 4); n = len(S); ss = h + 4 * n
    pool = struct.pack("<HHIIIIII", t, h, ss + len(data), n, 0, fl, ss, 0) + struct.pack("<%dI" % n, *off) + data
    ns = ix("http://schemas.android.com/apk/res/android")
    def start(tag, attr=()):
        a = b"".join(struct.pack("<iiiII", ns, ix(k), ix(v), 0x03000008, ix(v)) for k, v in attr)
        return struct.pack("<HHIIiiiHHHHHH", 0x102, 16, 36 + len(a), 0, -1, -1, ix(tag), 20, 20, len(attr), 0, 0, 0) + a
    end = lambda tag: struct.pack("<HHIIiii", 0x103, 16, 24, 0, -1, -1, ix(tag))
    add = start("queries") + start("intent") + start("action", [("name", "android.intent.action.TTS_SERVICE")]) + end("action") + end("intent") + end("queries")
    body = b[8 + sz:]; p = 0
    while True:
        t2, _, c = struct.unpack("<HHI", body[p:p + 8])
        if t2 == 0x102 and S[struct.unpack("<i", body[p + 20:p + 24])[0]] == "application": break
        p += c
    out = pool + body[:p] + add + body[p:]
    return struct.pack("<HHI", 3, 8, len(out) + 8) + out
with zipfile.ZipFile(SRC) as a, zipfile.ZipFile(DST, "w") as z:
    for i in a.infolist():
        d = a.read(i); z.writestr(i, patch(d) if i.filename == "AndroidManifest.xml" else d, i.compress_type)
print("tamam", DST)
