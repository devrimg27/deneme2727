"""Uygulama ikonu ve açılış resmi. python -I tools/make_icon.py <zirve.png kapağı> <logo.png> <hedef klasör>"""
import sys
from PIL import Image, ImageFilter, ImageDraw
src, logo, out = Image.open(sys.argv[1]).convert("RGB"), Image.open(sys.argv[2]).convert("RGBA"), sys.argv[3]
def square(n, box, wid, y):   # kapaktan kare, altında logo
    im = src.crop(box).resize((1024, 1024), Image.LANCZOS); l = logo.resize((wid, logo.height * wid // logo.width), Image.LANCZOS); im = im.convert("RGBA"); im.alpha_composite(l, ((1024 - wid) // 2, y)); return im.convert("RGB").resize((n, n), Image.LANCZOS)
full = lambda n: square(n, (640, 60, 1604, 1024), 960, 10)
for n, f in [(192, "icon"), (512, "icon512"), (1024, "icon1024")]: full(n).save(f"{out}/{f}.png")
# Android yuvarlatılmış ikon: arka katman manzara+araba, ön katman logo (güvenli alan ortadaki 264 nokta)
src.crop((500, 0, 1524, 1024)).resize((432, 432), Image.LANCZOS).save(f"{out}/icon_bg.png")
f = Image.new("RGBA", (432, 432)); w = 250; l = logo.resize((w, logo.height * w // logo.width), Image.LANCZOS); f.alpha_composite(l, ((432 - w) // 2, 100)); f.save(f"{out}/icon_fg.png")
s = Image.new("RGBA", (1100, 640)); s.alpha_composite(logo, (0, (640 - logo.height) // 2)); s.save(f"{out}/kapak/splash.png")
