"""Lunaparkın levhaları. python -I tools/make_lunapark_yazi.py <Baloo2.ttf> models/lunapark"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
def board(n, t, w, h, bg, bg2, fg, edge):
    im = Image.new("RGB", (w, h)); d = ImageDraw.Draw(im); cx, cy = w / 2, h * 1.1
    import math
    for i in range(36):
        a, b = math.pi * i / 36 + math.pi, math.pi * (i + 1) / 36 + math.pi; r = w * 1.2; d.polygon([(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(b) * r, cy + math.sin(b) * r)], fill=(bg, bg2)[i % 2])
    s = h
    while True:
        f = ImageFont.truetype(sys.argv[1], s); f.set_variation_by_axes([800]); b = d.textbbox((0, 0), t, font=f, stroke_width=s // 14)
        if b[2] - b[0] < w * .93 and b[3] - b[1] < h * .86: break
        s -= 2
    x, y = (w - b[2] - b[0]) / 2, (h - b[3] - b[1]) / 2; sh = Image.new("L", (w, h)); ImageDraw.Draw(sh).text((x + s * .05, y + s * .07), t, font=f, fill=170, stroke_width=s // 12, stroke_fill=170); im.paste((15, 12, 20), (0, 0), sh.filter(ImageFilter.GaussianBlur(s / 30))); d = ImageDraw.Draw(im)
    d.text((x, y), t, font=f, fill=fg, stroke_width=s // 13, stroke_fill=edge); im.save(f"{sys.argv[2]}/{n}.jpg", quality=90)
board("yazi_tak", "LUNAPARK", 1024, 204, "#1f4fa8", "#2763c9", "#ffd23e", "#a3141d")
board("yazi_araba", "ÇARPIŞAN ARABALAR", 1024, 148, "#173f8a", "#1f52ad", "#ffffff", "#c8202a")
board("yazi_atis", "ATIŞ · VUR KAZAN", 768, 128, "#c8202a", "#dd3a35", "#ffe069", "#3b0c10")
board("yazi_seker", "PAMUK ŞEKER", 512, 122, "#e0559a", "#ee78b2", "#ffffff", "#8c1f58")
board("yazi_gise", "GİŞE", 256, 70, "#f2b21b", "#ffc93f", "#7a1016", "#fff3cf")
board("yazi_alan", "PANAYIR ALANI", 768, 148, "#1c6b4a", "#237d57", "#ffffff", "#0c3323")
