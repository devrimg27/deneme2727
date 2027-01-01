"""Duvarların arasında kalan, sokaktan girilemeyen boşlukları engel yapar: taksi ya da arabadan inen oyuncu oraya düşmez.
Kullanım: python tools/duzelt_cep.py [örnek.png]   (oyuncu yarıçapı 0.3 m; 4 ızgara karesi = 1 m)"""
import base64, io, re, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
F = "scripts/town_data.gd"; t = open(F, encoding="utf8").read()
q = re.search(r'const GRID := "([^"]+)"', t)
g = np.array(Image.open(io.BytesIO(base64.b64decode(q[1]))))
far = nd.distance_transform_edt(np.pad(g != 2, 1, constant_values=True))[1:-1, 1:-1]
lab, n = nd.label(far > 1.25)
size = np.bincount(lab.ravel()); size[0] = 0
main = size.argmax()
reach = nd.distance_transform_edt(lab != main) <= 2.6
bad = (g != 2) & ~reach
print("ana alan %d kare, cep %d kare (%.0f m2), parça %d, içinde asfalt %d" % (size[main], bad.sum(), bad.sum() / 16, nd.label(bad)[1], (bad & (g == 0)).sum()))
l, k = nd.label(bad); z = np.bincount(l.ravel()); z[0] = 0
for i in z.argsort()[::-1][:25]:
    y, x = [int(v.mean()) for v in np.where(l == i)]; print("  %6.0f m2  sütun %.1f satır %.1f" % (z[i] / 16, x / 56, y / 56))
if len(sys.argv) > 1:
    o = np.stack([g * 60] * 3, -1).astype("u1"); o[bad] = (255, 40, 40); Image.fromarray(o).resize((g.shape[1] // 2, g.shape[0] // 2)).save(sys.argv[1]); sys.exit()
g = np.where(bad, 2, g).astype("u1"); b = io.BytesIO(); Image.fromarray(g).save(b, "PNG", optimize=True)
open(F, "w", encoding="utf8").write(t[:q.start(1)] + base64.b64encode(b.getvalue()).decode() + t[q.end(1):])
