"""Gece ışığı haritası: sokak lambası, vitrin ve benzinlik ışıkları kuş bakışı tek resimde.
python -I tools/make_lamps.py scripts/town_data.gd models/sehir/lamba.png"""
import sys, re, json, numpy as np
from PIL import Image
src = open(sys.argv[1]).read()
P = json.loads(re.search(r"PLACES := (\{.*?\})\n", src)[1])
K = 3; W, H = 182 * K, 210 * K
y, x = np.mgrid[0:H, 0:W]; wx = (x + .5) / K - 91; wz = (y + .5) / K - 105
out = np.zeros((H, W, 3), "f4")
def add(px, pz, r, c, g):
    d2 = (wx - px) ** 2 + (wz - pz) ** 2
    out[:] += (np.exp(-d2 / (r * r * .30)) * g)[..., None] * np.array(c)
for p in P["lamba"]: add(p[0] + np.sin(p[3]) * 1.1, p[2] + np.cos(p[3]) * 1.1, 11, (1.0, .72, .42), .85)
T = lambda c, r: ((c - 6) * 14, (r - 7) * 14)
for c, r, dx, dz, rad, col, g in [(4, 9, 0, 0, 13, (.85, .95, 1), .9), (5, 9, 0, -3, 11, (.8, .92, 1), .8), (6, 4, 0, 6, 9, (1, .85, .6), .7), (5, 4, 0, 5.5, 9, (1, .92, .75), .7), (7, 4, 0, 5, 8, (.8, .9, 1), .6),
        (4, 10, 0, 0, 10, (1, .85, .6), .6), (5, 10, 0, 0, 10, (.85, .95, 1), .7), (8, 10, 0, 0, 9, (1, .7, .4), .4), (7, 10, 0, 5, 9, (1, .85, .6), .5)]:
    a = T(c, r); add(a[0] + dx, a[1] + dz, rad, col, g)
print(len(P["lamba"]), "lamba", out.max())
Image.fromarray((np.clip(1 - np.exp(-out), 0, 1) ** .5 * 255).astype("u1")).save(sys.argv[2])
