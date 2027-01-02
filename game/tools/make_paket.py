"""Mağaza resimleri. Arabalı paketler oyundan çekilir (paket.tscn), motor ve parça paketleri Blender ile çizilir; hepsi aynı stüdyoda birleşir.
python -I tools/make_paket.py <ara dizin> ui/paket   (ara dizinde paket.tscn'nin çıktısı durur)"""
import sys, os, math
import numpy as np
from PIL import Image
SRC, OUT = sys.argv[1], sys.argv[2]
from scipy.ndimage import gaussian_filter
def blur(a, r): return gaussian_filter(a, (r, r, 0))
def load(n):
    return np.asarray(Image.open(f"{SRC}/{n}.png").convert("RGBA")).astype(np.float32) / 255
def join(n, size, q=88, horizon=.4):
    a = load(n + "_on"); h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); u, v = x / w - .5, y / h
    def g(cx, cy, sx, sy): return np.exp(-((u - cx) / sx) ** 2 - ((v - cy) / sy) ** 2)[..., None]
    hz = 1 / (1 + np.exp(-(v - horizon) * 60))[..., None]
    wall = np.array([.035, .05, .066]) + g(0, horizon - .08, .5, .42) * np.array([.13, .18, .225]) + g(.3, horizon - .1, .22, .34) * np.array([.17, .095, .025]); floor = np.array([.022, .028, .036]) + g(0, .72, .55, .3) * np.array([.085, .105, .125])
    bg = wall * (1 - hz) + floor * hz
    ys = np.where(a[..., 3].max(1) > .5)[0]; foot = ys.max() / h
    if os.path.exists(f"{SRC}/{n}_ayna.png"):
        m = load(n + "_ayna")[::-1]; al = m[..., 3:]; near = blur(al, h * .018)
        bg = bg * (1 - .55 * near * hz)
        k = .3 * (1 - np.clip((v[..., None] - foot + .16) / .34, 0, 1)) * hz; m = blur(np.concatenate([m[..., :3] * al, al], -1), 1.6)
        bg = bg * (1 - m[..., 3:] * k) + m[..., :3] * k * 1.5
    if os.path.exists(f"{SRC}/{n}_isik.png"):
        i = load(n + "_isik"); i = i[..., :3] * i[..., 3:]; bg = bg + i + blur(i, h * .03) * .6
    c = bg * (1 - a[..., 3:]) + a[..., :3] * a[..., 3:]
    c = c + blur(np.clip(c - .82, 0, 1), h * .012) * .9 + blur(np.clip(c - .9, 0, 1), h * .04) * .5   # ışık taşması
    c *= 1 - .35 * np.clip(u[..., None] ** 2 * 3 + (v[..., None] - .5) ** 2 * 1.2 - .1, 0, 1)
    c += np.random.default_rng(1).normal(0, .004, (h, w, 1))
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize(size, Image.LANCZOS).save(f"{OUT}/{n}.jpg", quality=q, optimize=True, progressive=False)
for n in ("efsane", "arazi", "vitrin", "govde", "koleksiyon", "hepsi", "motor", "yukseltme", "reklamsiz"):
    if os.path.exists(f"{SRC}/{n}_on.png"): join(n, (1500, 500) if n == "hepsi" else (900, 500))
