"""Oyuncunun kıyafet maskesi: kırmızı üst, yeşil alt, mavi ayakkabı. python -I tools/make_maske.py  (game/ içinden)"""
from PIL import Image, ImageDraw
import numpy as np
from scipy import ndimage as N
a = np.asarray(Image.open("models/insan/oyuncu_oyuncu_body.jpg").convert("RGB")).astype(float)
b = N.gaussian_filter(a, (4, 4, 0)); r, bl = b[..., 0], b[..., 2]
y, x = np.mgrid[0:1024, 0:1024] / 1024.0
skin = N.binary_opening((r > 120) & (r - bl > 35) & (y > .62), iterations=3) & ((x < .27) | (x > .73))
im = Image.new("L", (1024, 1024)); d = ImageDraw.Draw(im)
# Ayakkabı adası: şapkanın (kapüşon) kenarından ayrılır.
left = [(.18, .69), (.326, .69), (.326, .765), (.298, .80), (.345, .872), (.425, .975), (.425, 1), (.18, 1)]
for s in (0, 1): d.polygon([((1 - u if s else u) * 1024, v * 1024) for u, v in left], fill=255)
shoe = (np.asarray(im) > 0) & ~skin
pants = (y < .475) & ((x < .305) | (x > .695)) & (bl >= r - 2)
pants = N.binary_opening(pants, iterations=4) | ((y < .43) & ((x < .3) | (x > .7)))
top = ~pants & ~skin & ~shoe
m = np.stack([N.gaussian_filter(k.astype(float), 1.2) for k in (top, pants, shoe)], -1)
Image.fromarray((np.clip(m, 0, 1) * 255).astype("uint8")).resize((512, 512), Image.LANCZOS).save("models/insan/oyuncu_maske.png")
