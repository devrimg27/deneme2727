"""Godot'nun içe aktardığı sahneleri (.godot/imported/*.scn) kayıpsız, daha sıkı paketler: 4 KB'lık parçalar yerine 256 KB, zstd 19.
Motor parça boyunu dosyadan okur; içerik bayt bayt aynıdır, her dosyada doğrulanır. Paketten önce çalıştırılır.
python -I tools/sahne_sikistir.py <game klasörü>   (pip: zstandard)"""
import glob, hashlib, os, re, struct, sys
from concurrent.futures import ProcessPoolExecutor
import zstandard as Z
BLOCK = 1 << 18

def unpack(d):
	mode, bs, total = struct.unpack("<III", d[4:16])
	if d[:4] != b"RSCC" or mode != 2: return None
	n = total // bs + 1; sizes = struct.unpack("<%dI" % n, d[16:16 + 4 * n]); at = 16 + 4 * n; out = []; x = Z.ZstdDecompressor()
	for i, s in enumerate(sizes):
		k = bs if i < n - 1 else total % bs
		if k: out.append(x.decompress(d[at:at + s], max_output_size=k))
		at += s
	return bs, b"".join(out)

def pack(raw):
	c = Z.ZstdCompressor(level=19); n = len(raw) // BLOCK + 1
	b = [c.compress(raw[i * BLOCK:(i + 1) * BLOCK]) for i in range(n)]
	return b"RSCC" + struct.pack("<III", 2, BLOCK, len(raw)) + struct.pack("<%dI" % n, *map(len, b)) + b"".join(b) + b"RSCC"

def one(p):
	d = open(p, "rb").read(); u = unpack(d) if d[:4] == b"RSCC" else None
	if u is None or u[0] == BLOCK: return len(d), len(d)
	n = pack(u[1])
	if len(n) >= len(d): return len(d), len(d)
	assert unpack(n)[1] == u[1], p
	# Godot dosyanın özetini yanına yazar; eskisi kalırsa yeniden içe aktarır.
	md = p[:-4] + ".md5"; t = open(md).read(); old = hashlib.md5(d).hexdigest()
	assert 'dest_md5="%s"' % old in t, "özet tutmuyor: " + p
	open(p + ".yeni", "wb").write(n); os.replace(p + ".yeni", p)
	open(md, "w").write(t.replace(old, hashlib.md5(n).hexdigest()))
	return len(d), len(n)

if __name__ == "__main__":
	l = sorted(glob.glob(sys.argv[1] + "/.godot/imported/*.scn"), key=os.path.getsize, reverse=True)
	with ProcessPoolExecutor(4) as e: r = list(e.map(one, l))
	print("%d sahne: %d MB -> %d MB" % (len(l), sum(a for a, _ in r) / 1e6, sum(b for _, b in r) / 1e6))
