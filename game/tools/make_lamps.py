"""Gece ışığı haritası: sokak lambası, vitrin ve benzinlik ışıkları kuş bakışı tek resimde.
python -I tools/make_lamps.py scripts/town_data.gd models/sehir/lamba.png"""
import sys, re, json, numpy as np
from PIL import Image
src = open(sys.argv[1]).read()
P = json.loads(re.search(r"PLACES := (\{.*?\})\n", src)[1])
K = 2; W, H = 728 * K, 406 * K   # scripts/sehir.gdshaderinc MAPS
y, x = np.mgrid[0:H, 0:W]; wx = (x + .5) / K - 287; wz = (y + .5) / K - 301
out = np.zeros((H, W, 3), "f4")
def add(px, pz, r, c, g):
    a, b, q = int((px + 287) * K), int((pz + 301) * K), int(r * 1.6 * K); s = np.s_[max(0, b - q):max(0, b + q), max(0, a - q):max(0, a + q)]
    d2 = (wx[s] - px) ** 2 + (wz[s] - pz) ** 2
    out[s] += (np.exp(-d2 / (r * r * .30)) * g)[..., None] * np.array(c)
for p in P["lamba"]: add(p[0] + np.sin(p[3]) * 1.1, p[2] + np.cos(p[3]) * 1.1, 11, (1.0, .72, .42), .85)
T = lambda c, r: ((c - 6) * 14, (r - 7) * 14)
for c, r, dx, dz, rad, col, g in [(4, 9, 0, 0, 13, (.85, .95, 1), .9), (5, 9, 0, -3, 11, (.8, .92, 1), .8), (6, 4, 0, 6, 9, (1, .85, .6), .7), (5, 4, 0, 5.5, 9, (1, .92, .75), .7), (7, 4, 0, 5, 8, (.8, .9, 1), .6),
        (4, 10, 0, 0, 10, (1, .85, .6), .6), (5, 10, 0, 0, 10, (.85, .95, 1), .7), (8, 10, 0, 0, 9, (1, .7, .4), .4), (7, 10, 0, 5, 9, (1, .85, .6), .5)]:
    a = T(c, r); add(a[0] + dx, a[1] + dz, rad, col, g)
for a in range(4):   # galeri salonu
    for b in range(2): add((32 - 20) * 14 - 13.5 + a * 9, (20.5 - 21) * 14 - .5 + b * 8, 9, (.95, .97, 1), .8)
for dx, dz, rad, g in ((0, 8.4, 9, 1.0), (-7.5, 8.4, 8, .8), (7.5, 8.4, 8, .8), (0, 13.5, 6, .7), (-12, 6, 6, .8), (12, 6, 6, .8), (-12, -5, 8, .7), (12, -5, 8, .7), (0, -14, 9, .6)): add((28 - 20) * 14 + dx, (14 - 21) * 14 + dz, rad, (1, .8, .52), g * .3)   # cami
print(len(P["lamba"]), "lamba", out.max())
Image.fromarray((np.clip(1 - np.exp(-out), 0, 1) ** .5 * 255).astype("u1")).save(sys.argv[2])
