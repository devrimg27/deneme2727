"""Yer haritasındaki (scripts/town_data.gd GRID) görünmez engelleri açar. make_town.py ve make_arka.gd'den sonra bir kez: python -I tools/duzelt_izgara.py
Pist yolu için yarılan tepenin eski engelleri ve çevre yolunun iki başındaki korkuluksuz noktalar toprağa (3) döner."""
import base64, io, os, re, numpy as np
from PIL import Image
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); p = os.path.join(K, "scripts/town_data.gd"); t = open(p, encoding="utf8").read()
m = re.search(r'const GRID := "([^"]+)"', t); g = np.array(Image.open(io.BytesIO(base64.b64decode(m.group(1)))).convert("L")); hy = np.array(Image.open(os.path.join(K, "models/sehir/tepe.png")))
zz, xx = np.mgrid[0:g.shape[0], 0:g.shape[1]]; x = (xx + .5) / 4 - 287; z = (zz + .5) / 4 - 301
h = hy[np.clip(np.round(z + 301).astype(int), 0, hy.shape[0] - 1), np.clip(np.round(x + 287).astype(int), 0, hy.shape[1] - 1)]
a = (g == 2) & (x > 903) & (x < 945) & (z > -142) & (z < 60) & (h <= 50)
for u, v in ((206.5, -213.2), (794.5, -241.5)): a |= (g == 2) & (np.hypot(x - u, z - v) < 1.6)
# Arka avludaki binalar: engel kare ortasına değil binanın kendisine oturur. (kare x, z, bina x, z; make_arka.gd yazar)
HOMES = [(-84.0, -98.0, -83.96, -98.0), (-70.0, -98.0, -69.54, -98.98), (-56.0, -98.0, -55.3, -97.62), (-42.0, -98.0, -41.6, -97.58), (-28.0, -98.0, -28.96, -98.38), (28.0, -98.0, 27.22, -97.1), (42.0, -98.0, 41.64, -98.88), (56.0, -98.0, 56.92, -97.56), (70.0, -98.0, 70.18, -97.12), (84.0, -98.0, 83.68, -98.38), (-84.0, -84.0, -84.2, -84.76), (-70.0, -84.0, -69.64, -83.52), (70.0, -84.0, 69.42, -84.64), (84.0, -84.0, 84.28, -84.26), (-84.0, -70.0, -83.3, -69.04), (84.0, -70.0, 83.48, -69.84), (-84.0, -56.0, -83.6, -56.1), (84.0, -56.0, 83.72, -55.26), (-84.0, 0.0, -85.0, 0.23), (84.0, 0.0, 84.44, -0.12), (-84.0, 56.0, -84.86, 55.52), (84.0, 56.0, 84.92, 55.02)]
for a0, b0, x0, z0 in HOMES:
    g[(np.abs(x - a0) < 6.1) & (np.abs(z - b0) < 6.1) & (g == 2)] = 1
for a0, b0, x0, z0 in HOMES: g[(np.abs(x - x0) < 5.6) & (np.abs(z - z0) < 5.6)] = 2
print("açılan", a.sum()); g[a] = 3; o = io.BytesIO(); Image.fromarray(g).save(o, "PNG", optimize=True)
open(p, "w", encoding="utf8").write(t[:m.start(1)] + base64.b64encode(o.getvalue()).decode() + t[m.end(1):])
