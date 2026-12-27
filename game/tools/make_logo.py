"""Logo: HURDADAN paslı sac, ZİRVEYE altın. python -I tools/make_logo.py <anton latin.woff2> <latin-ext.woff2> <hedef>"""
import sys, io, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from fontTools.ttLib import TTFont
from scipy import ndimage as nd
OUT = sys.argv[3]
def font(p, s): t = TTFont(p); t.flavor = None; b = io.BytesIO(); t.save(b); b.seek(0); return ImageFont.truetype(b, s)
S = 460; A, B = font(sys.argv[1], S), font(sys.argv[2], S); rng = np.random.default_rng(5)
def word(t, gap=10):   # İ gibi harfler ikinci dosyadan gelir
    x = 40; im = Image.new("L", (4000, 760)); d = ImageDraw.Draw(im)
    for ch in t:
        f = B if ord(ch) > 255 else A; d.text((x, 60), ch, font=f, fill=255); x += int(f.getlength(ch)) + gap
    return im.crop((0, 0, x + 60, 760))
def noise(h, w, k, seed):
    r = np.random.default_rng(seed); a = np.zeros((h, w)); amp = 1
    for i in range(6):
        n = max(2, int(k * 2 ** i)); g = r.random((n, max(2, n * w // h))); a += amp * nd.zoom(g, (h / g.shape[0], w / g.shape[1]), order=1)[:h, :w]; amp *= .55
    return (a - a.min()) / (a.max() - a.min())
def lerp(st, v):
    p = [q[0] for q in st]; return np.stack([np.interp(v, p, [q[1][c] for q in st]) for c in range(3)], -1)
def metal(mask, kind):
    m = np.asarray(mask).astype(float) / 255; h, w = m.shape
    e = nd.gaussian_filter(np.minimum(nd.distance_transform_edt(m > .5), 15), 1.6); gy, gx = np.gradient(e); lit = np.clip(-gy * .85 - gx * .45, -1, 1)   # pah: ışık sol üstten
    ys = np.where(m.max(1) > .5)[0]; v = np.clip((np.arange(h) - ys[0]) / (ys[-1] - ys[0]), 0, 1)[:, None].repeat(w, 1)
    if kind == "altin":
        c = lerp([(0, (255, 243, 190)), (.40, (250, 196, 62)), (.50, (176, 102, 18)), (.56, (255, 214, 96)), (1, (228, 132, 20))], v + .02 * (noise(h, w, 3, 2) - .5))
        c *= (.97 + .06 * rng.random((h, 1)))[..., None]
    else:
        n = noise(h, w, 5, 9); c = lerp([(0, (226, 230, 232)), (.45, (158, 166, 170)), (.52, (96, 104, 110)), (.6, (176, 184, 188)), (1, (120, 128, 134))], v)
        c *= (.92 + .14 * rng.random((h, 1)))[..., None]; r = np.clip((n + .38 * v - .60) * 7, 0, 1)[..., None]
        c = c * (1 - r) + lerp([(0, (70, 28, 12)), (.5, (150, 66, 24)), (1, (206, 112, 46))], noise(h, w, 24, 4)) * r
    c = c + np.clip(lit, 0, 1)[..., None] * 95 - np.clip(-lit, 0, 1)[..., None] * 110
    o = np.dstack([np.clip(c, 0, 255), m * 255]).astype("uint8"); return Image.fromarray(o, "RGBA")
top, bot = word("HURDADAN"), word("ZİRVEYE")
W, H = 2400, 1360; art = Image.new("RGBA", (W, H))
def put(mask, kind, y, wid):
    im = metal(mask, kind); b = mask.getbbox(); im = im.crop(b); im = im.resize((wid, int(im.height * wid / im.width)), Image.LANCZOS); art.alpha_composite(im, ((W - wid) // 2, y)); return im.height
h1 = put(top, "pas", 120, 1560); h2 = put(bot, "altin", 120 + h1 + 26, 2000)
art = art.transform((W, H), Image.AFFINE, (1, .13, -.13 * H / 2, 0, 1, 0), Image.BICUBIC)   # yarış eğimi
a = art.getchannel("A"); ink = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(2))
o = Image.new("RGBA", (W, H)); sh = Image.new("RGBA", (W, H), (0, 0, 0, 0)); s2 = Image.new("L", (W, H)); s2.paste(ink, (10, 26)); sh.putalpha(s2.filter(ImageFilter.GaussianBlur(20)).point(lambda v: int(v * .75))); o.alpha_composite(sh)
bk = Image.new("RGBA", (W, H), (18, 20, 24, 255)); bk.putalpha(ink); o.alpha_composite(bk); o.alpha_composite(art)
o = o.crop(o.getbbox()); o.resize((1100, int(o.height * 1100 / o.width)), Image.LANCZOS).save(OUT)
