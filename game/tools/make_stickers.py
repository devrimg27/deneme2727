"""Araba sticker desenleri. Üst yarı yandan görünüş (sağ uç arabanın önü), alt yarı kuş bakışı.
R: birinci sticker rengi, G: ikinci, B: yazı (sol yanda ters çıkmasın diye ayrı).
python -I tools/make_stickers.py models/sticker"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]; W, H = 2048, 1024     # bir yarı, iki kat büyük çizilir
rng = np.random.default_rng(27)
Y, X = np.mgrid[0:H, 0:W].astype("f4"); U = X / W; V = 1 - Y / H     # V: 0 alt, 1 üst
new = lambda: Image.new("L", (W, H), 0)
arr = lambda im: np.asarray(im, "f4") / 255
def P(pts): return [(p[0] * W, (1 - p[1]) * H) for p in pts]
def blade(d, pts, w0, w1=0.0, mid=None, fill=255):
    """Bezier eğrisi boyunca incelen bıçak."""
    pts = np.array(pts, "f4") * [W, H]; t = np.linspace(0, 1, 60)[:, None]; n = len(pts) - 1
    from math import comb
    c = sum(comb(n, i) * (1 - t) ** (n - i) * t ** i * pts[i] for i in range(n + 1)); g = np.gradient(c, axis=0); g /= np.linalg.norm(g, axis=1)[:, None] + 1e-6
    w = (w0 + (w1 - w0) * t) if mid is None else np.where(t < .5, w0 + (mid - w0) * np.sin(t * np.pi), w1 + (mid - w1) * np.sin(t * np.pi))
    nn = np.stack([-g[:, 1], g[:, 0]], 1) * w * H; a = c + nn; b = c - nn
    d.polygon([(p[0], H - p[1]) for p in np.concatenate([a, b[::-1]])], fill=fill)
def fbm(sx, sy, oct=3):
    o = np.zeros((H, W), "f4"); a = 1
    for i in range(oct):
        im = Image.fromarray((rng.random((max(2, int(sy * 2 ** i)), max(2, int(sx * 2 ** i)))) * 255).astype("u1")).resize((W, H), Image.BICUBIC); o += arr(im) * a; a *= .5
    return (o - o.min()) / (o.max() - o.min())
def grow(m, px): return m.filter(ImageFilter.MaxFilter(px * 2 + 1))
def save(n, side, top):
    z = np.zeros((H, W), "f4"); f = lambda t: np.stack([np.clip(np.asarray(q, "f4"), 0, 1) for q in (list(t) + [z, z])[:3]], -1)
    a = np.concatenate([f(side), f(top)]); Image.fromarray((a * 255).astype("u1")).resize((1024, 1024), Image.LANCZOS).save(f"{OUT}/{n}.png")
band = lambda v, a, b, s=.004: np.clip((v - a) / s, 0, 1) * np.clip((b - v) / s, 0, 1)
one = np.ones((H, W), "f4")
FONT = "fonts/Baloo2.ttf"
def text(items):
    m = new(); d = ImageDraw.Draw(m)
    for t, x, y, s in items: d.text((x * W, (1 - y) * H), t, font=ImageFont.truetype(FONT, int(s * H)), fill=255, anchor="mm", stroke_width=5, stroke_fill=255)
    return arr(m)
# Çift renk
c = .6 + .05 * np.sin(U * 5 + 1); save("ikiton", (band(V, 0, 9) * (V > c), band(V, c - .035, c - .012)), (one, one * 0))
# Yarış şeridi
save("serit", (band(V, .2, .29), band(V, .31, .33) + band(V, .16, .18)), (band(abs(V - .5), .045, .17), band(abs(V - .5), .19, .205)))
# Damalı: arkadan öne dağılır
def chk(n): return ((np.floor(U * n) + np.floor(V * n * .4)) % 2)
def fade(k): return (fbm(38, 16, 1) < k)
save("dama", (chk(34) * (V < .52 + .1 * U) * fade(1.25 - U * 1.35), band(V, .52, .54) * (U < .8)), (chk(34) * (abs(V - .5) < .3) * fade(1.3 - U * 1.2), band(abs(V - .5), .3, .32)))
# Klasik alev: burundan geriye yalayan diller, dipleri damla gibi yuvarlak, kenarı ikinci renkle çekili
def flames(rows, front, tall):
    m = new(); d = ImageDraw.Draw(m); d.rectangle([front * W, (1 - tall[1]) * H, W, (1 - tall[0]) * H], fill=255)
    for y, tip, w, s in rows:
        L = front + .05 - tip; q = [(front + .05, y), (front - L * .25, y - s * .5), (front - L * .6, y + s * 1.6), (tip, y + s * .7)]
        blade(d, q, w, 0)
    f = arr(m.filter(ImageFilter.GaussianBlur(20))); f = np.clip((f - .44) / .03, 0, 1)
    k = arr(grow(Image.fromarray((f * 255).astype("u1")), 9)); return f, np.clip(k - f, 0, 1)
save("alev", flames([(.14, .60, .05, .02), (.26, .40, .06, .035), (.38, .55, .055, .03), (.5, .30, .06, .04), (.61, .58, .05, .03)], .83, (.05, .68)),
     flames([(.1, .62, .055, -.02), (.23, .48, .06, -.03), (.37, .58, .055, -.02), (.5, .42, .06, .0), (.63, .58, .055, .02), (.77, .48, .06, .03), (.9, .62, .055, .02)], .88, (.02, .98)))
# Dövme: kıvrık bıçaklar
def tribal(cx, cy, s, d, m=1):
    for k in range(6):
        a = k / 6; x = cx - s * (a * .9 - .1); q = 1 if k % 2 else -1
        blade(d, [(x + .1 * s, cy), (x, cy + q * .12 * s), (x - .16 * s, cy + q * .34 * s), (x - .34 * s, cy + q * (.16 + .1 * a) * s)], .012, 0, .05 * s)
        blade(d, [(x + .05 * s, cy + q * .05 * s), (x - .08 * s, cy + q * .06 * s), (x - .2 * s, cy + q * .2 * s), (x - .14 * s, cy + q * .4 * s)], .006, 0, .026 * s)
    blade(d, [(cx + .32 * s, cy + .02), (cx, cy - .1 * s), (cx - .5 * s, cy + .12 * s), (cx - 1.1 * s, cy - .02)], 0, 0, .045 * s)
def tri(cs):
    m = new(); d = ImageDraw.Draw(m)
    for c in cs: tribal(*c, d)
    a = arr(m); return a, np.clip(arr(grow(m, 9)) - arr(grow(m, 4)), 0, 1)
save("dovme", tri([(.72, .4, .62)]), tri([(.8, .5, .5), (.38, .28, .3), (.38, .72, .3)]))
# Yarış takımı
s = (V + U * 1.2) ; blk = ((U + V * .25) < .42) * 1.0; stripe = band(U + V * .25, .45, .49) + band(U + V * .25, .51, .53)
save("yaris", (blk * (V < .95), stripe * 1.0, text([("AL SAT USTA", .5, .16, .13), ("TURBO", .24, .43, .15), ("27", .76, .42, .15)])), (band(abs(V - .5), 0, .16) * (U > .3) + (U < .3), band(abs(V - .5), .18, .21) * (U > .3) + band(U, .31, .33)))
# Yıldırım
def bolt(d, x, y, s, sy=1):
    q = [(1.0, .02), (.62, .13), (.68, .02), (.3, .12), (.37, .0), (0, .07), (.44, -.1), (.36, .02), (.76, -.1), (.66, .02), (1.0, -.06)]
    d.polygon(P([(x + a * s, y + b * s * sy) for a, b in q]), fill=255)
def bolts(l):
    m = new(); d = ImageDraw.Draw(m)
    for q in l: bolt(d, *q)
    return arr(m), np.clip(arr(grow(m, 10)) - arr(grow(m, 3)), 0, 1)
save("simsek", bolts([(.08, .4, .86, 1.5), (.4, .2, .4, 1.2)]), bolts([(.5, .5, .48, 1.4), (.05, .25, .5, 1), (.05, .75, .5, 1)]))
# Kamuflaj
def camo(): a = fbm(9, 4); b = fbm(9, 4); return np.clip((a - .54) * 90, 0, 1), np.clip((b - .57) * 90, 0, 1)
save("kamuflaj", camo(), camo())
# İznik çinisi: laleli rozet karoları
def tile(nx):
    ny = nx * .4; x = (U * nx) % 1 - .5; y = (V * ny) % 1 - .5; r = np.hypot(x, y); t = np.arctan2(y, x)
    pet = np.clip((.26 * abs(np.cos(t * 4)) ** .6 + .05 - r) * 60, 0, 1); hol = np.clip((.15 * abs(np.cos(t * 4)) ** .6 + .02 - r) * 60, 0, 1); mid = np.clip((.045 - r) * 80, 0, 1)
    cx = .5 - abs(x); cy = .5 - abs(y); r2 = np.hypot(cx, cy); t2 = np.arctan2(cy, cx); tul = np.clip((.23 * abs(np.cos((t2 - np.pi / 4) * 2)) - r2) * 60, 0, 1); line = np.clip((.012 - np.minimum(cx, cy)) * 200, 0, 1); ring = np.clip((.014 - abs(r - .37)) * 120, 0, 1)
    return np.clip(pet - hol + mid + line + ring, 0, 1), np.clip(tul + hol - mid, 0, 1)
a = tile(9); m = V < .62; save("cini", (a[0] * m + band(V, .62, .64), a[1] * m), tile(9))
# Neon şehir
g = np.random.default_rng(8); sky = np.zeros(W, "f4"); i = 0
while i < W: w = int(g.integers(40, 130)); sky[i:i + w] = g.uniform(.24, .55); i += w
bld = (V < sky[None, :]) * 1.0; win = ((X // 14) % 2 == 0) * ((Y // 20) % 2 == 0) * (np.asarray(Image.fromarray((g.random((H // 20 + 1, W // 14 + 1)) * 255).astype("u1")).resize((W, H), 0)) > 120)
sun = np.hypot((U - .5) * 2, (V - .5)) ; sunm = (sun < .34) * ((V * 26 % 1) > .3 * (1 - V))
grid = np.clip(band((V - .5) ** 1 * 9 % 1, 0, .07) + band(U * 14 % 1, 0, .05), 0, 1)
save("neon", (np.clip(bld - win * bld, 0, 1), np.clip(win * bld + (1 - bld) * band(V, .6, .62), 0, 1)), (grid * (U > .45) + (U <= .45) * sunm, sunm * (U <= .45) * 0 + band(abs(V - .5), .36, .38)))
# Kaplan çizgileri
def tiger(two):
    m = new(); d = ImageDraw.Draw(m); r = np.random.default_rng(4 + two)
    for k in range(17):
        x = .03 + k * .058
        for q in ((0, 1) if two else (1,)):
            y0 = (0 if q == 0 else 1) if two else .8; s = 1 if q == 0 else -1; L = r.uniform(.24, .42) if two else r.uniform(.4, .66); b = r.uniform(-.05, .05)
            blade(d, [(x + .02, y0), (x - .03 + b, y0 + s * L * .4), (x + .05, y0 + s * L * .7), (x - .01 + b, y0 + s * L)], .03, 0, .034)
            if k % 2: blade(d, [(x + .005, y0 + s * L * .25), (x + .03, y0 + s * L * .4), (x + .036, y0 + s * L * .62)], .012, 0)
    a = arr(m); return a, np.clip(arr(grow(m, 11)) - arr(grow(m, 5)), 0, 1) * .9
save("kaplan", tiger(0), tiger(1))
# Ejder pulu
def scales(n):
    o = np.zeros((H, W), "f4"); f = np.zeros((H, W), "f4"); g = np.random.default_rng(6); ny = int(n * .5)
    for j in range(ny + 1, -2, -1):
        cy = j / ny; row = (np.floor(U * n + (j % 2) * .5)); cx = (row + .5 - (j % 2) * .5) / n; d = np.hypot((U - cx) * n, (V - cy) * ny * .62)
        ins = (d < .62) * (V < cy + .02) * 1.0 if False else (d < .62) * 1.0
        tone = (np.sin(row * 12.9 + j * 78.2) * 43758.5) % 1
        o = np.where(ins > 0, np.clip((d - .5) * 14, 0, 1), o); f = np.where(ins > 0, (tone > .72) * np.clip((.5 - d) * 14, 0, 1), f)
    return o, f
save("ejder", scales(26), scales(26))
# --- Koleksiyon paketi ---
# Ebru: su üstünde açılan boya halkaları, tarakla çekilmiş
def ebru(seed):
    r = np.random.default_rng(seed); x = U * 2 + .05 * np.sin(V * 21) + .03 * np.sin(V * 47 + U * 6); y = V + .035 * np.sin(U * 34)
    a = np.zeros((H, W), "f4"); b = np.zeros((H, W), "f4")
    for _ in range(46):
        cx, cy, R = r.uniform(0, 2.1), r.uniform(0, 1), r.uniform(.05, .17); d = np.hypot(x - cx, y - cy) * (1 + .12 * np.sin(np.arctan2(y - cy, x - cx) * 5 + cx * 9)); m = d < R
        k = d / R * r.integers(2, 5); ring = (k % 1) < .55; t = r.random() < .5
        a = np.where(m, ring * t, a); b = np.where(m, ring * (not t), b)
    return a * 1.0, b * 1.0
save("ebru", ebru(3), ebru(5))
# Kilim: basamaklı baklavalar ve elibelinde şeritleri
def kilim(n):
    st = 1 / 13; x = (U * n) % 1; y = (V * n * .4) % 1; qx = np.floor(abs(x - .5) / st) * st; qy = np.floor(abs(y - .5) / st) * st; d = qx + qy
    a = (d < .5) * (d > .36) + (d < .22) * (d > .12) + (d > .74); b = (d < .34) * (d > .24) + (d < .1) + (d > .56) * (d < .66)
    return a * 1.0, b * 1.0
k = kilim(8); q = (V * 40 % 1 > .5) * 1.0; m = band(V, .1, .62); e = band(V, .62, .68) + band(V, .05, .1); zig = (abs((U * 40) % 1 - .5) * 2 > ((V - .62) / .06) % 1) * 1.0
save("kilim", (k[0] * m + e * zig, k[1] * m + e * (1 - zig)), kilim(8))
# Yıldızlı gece: girdaplar ve parlak yıldızlar
def gece(seed, top):
    r = np.random.default_rng(seed); x = U * 2; f = V * 9 + np.sin(U * 9) * .5; hal = np.zeros((H, W), "f4"); core = np.zeros((H, W), "f4")
    for i in range(16 if top else 11):
        cx, cy, R = r.uniform(.05, 1.95), r.uniform(.05, .95) if top else r.uniform(.4, .95), r.uniform(.07, .16); d = np.hypot(x - cx, V - cy); w = np.exp(-(d / R) ** 2 * 1.6)
        f = f * (1 - w) + w * (d / R * 5 + np.arctan2(V - cy, x - cx) / np.pi); hal = np.maximum(hal, (d < R * .8) * ((d / R * 5 + np.arctan2(V - cy, x - cx) / np.pi) % 1 < .4) * 1.0); core = np.maximum(core, np.clip((R * .28 - d) * 90, 0, 1))
    lines = np.clip((.42 - abs(f % 1 - .5) * 2) * 6, 0, 1); hill = (V < .26 + .06 * np.sin(U * 11) + .04 * np.sin(U * 27)) * (0 if top else 1.0)
    return np.clip(lines * (1 - hill) * (1 - core), 0, 1), np.clip(core + hal * .85 + hill * ((V * 26 + np.sin(U * 40) * .4) % 1 < .3), 0, 1)
save("yildizli", gece(4, 0), gece(9, 1))
