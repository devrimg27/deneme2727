"""Kafenin pişmiş modelinde sandalyeler ters duruyordu (sırtlık masaya bakıyordu): her sandalye kendi ekseninde yarım tur döndürülür. Bir kere çalıştırılır.
python -I tools/duzelt_kafe.py models/ic/kafe.glb"""
import sys, json, struct, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
p = sys.argv[1]; b = bytearray(open(p, 'rb').read()); l = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + l]); base = 28 + l
def view(i, t, n):
	a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = base + v.get('byteOffset', 0) + a.get('byteOffset', 0); assert v.get('byteStride') in (None, 4 * n if t == 'f4' else None)
	return np.frombuffer(b, t, a['count'] * n, o).reshape(-1, n)
q = j['meshes'][0]['primitives'][0]; V = view(q['attributes']['POSITION'], 'f4', 3); N_ = view(q['attributes']['NORMAL'], 'f4', 3); I = view(q['indices'], {5125: 'u4', 5123: 'u2'}[j['accessors'][q['indices']]['componentType']], 1).ravel().astype(int).reshape(-1, 3)
u, k = np.unique(np.round(V * 2000).astype(int), axis=0, return_inverse=True); k = k.ravel(); e = k[I]
n, c = connected_components(coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 2]])), shape=(len(u), len(u))), directed=False); c = c[k]
lo = np.full((n, 3), 9e9); hi = -lo
np.minimum.at(lo, c, V); np.maximum.at(hi, c, V)
for X, Z in ((-2.5, .7), (3.3, 1.0)):
	for s in (-1, 1):
		x0, x1 = sorted((X + s * .42, X + s * 1.3))
		ok = (lo[:, 0] > x0) & (hi[:, 0] < x1) & (lo[:, 2] > Z - .45) & (hi[:, 2] < Z + .45) & (hi[:, 1] < 1.2); w = ok[c]
		if not w.any(): print('yok', X, s); continue
		a, z = V[w].min(0), V[w].max(0); top = V[w & (V[:, 1] > .75)]
		print(X, s, int(ok.sum()), a.round(2), z.round(2), 'sırtlık x', top[:, 0].mean().round(2) if len(top) else None)
		if len(sys.argv) > 2: continue
		m = (a + z) / 2
		V[w] = np.stack([2 * m[0] - V[w, 0], V[w, 1], 2 * m[2] - V[w, 2]], 1); N_[w] *= (-1, 1, -1)
if len(sys.argv) < 3: open(p, 'wb').write(b)
