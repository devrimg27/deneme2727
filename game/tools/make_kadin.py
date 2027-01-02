"""Kadın oyuncunun kıyafet maskeleri ve başörtülü hâlinin yüzü (iki Rocketbox insanının yüz dokusu aynı düzendedir: kendi yüzü örtünün içine konur).
python -I tools/make_kadin.py <Rocketbox/Assets> <çalışma klasörü>   (game/ içinden; make_people ve insan_doku'dan önce)
Çalışma klasörüne değişmiş ortulu yüz dokusunu yazar, maskeleri models/insan içine."""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as N
A, W = sys.argv[1:3]
def tga(f, k, s=1024): return np.asarray(Image.open(f"{A}/Avatars/Adults/{f}/Textures/{ {'Female_Adult_07': 'f007', 'Female_Adult_06': 'f202'}[f]}_{k}_color.tga").convert("RGB").resize((s, s), Image.LANCZOS)).astype(float)
def save(ms, out): Image.fromarray((np.clip(np.stack([N.gaussian_filter(k.astype(float), 1.2) for k in ms], -1), 0, 1) * 255).astype("u1")).resize((512, 512), Image.LANCZOS).save(out)
y, x = np.mgrid[0:1024, 0:1024] / 1024.; s = np.minimum(x, 1 - x)
a = N.gaussian_filter(tga("Female_Adult_07", "body"), (3, 3, 0)); warm = a[..., 0] - a[..., 2]
skin = ((y < .28) & (s < .185) & (a[..., 0] > 110)) | ((y > .44) & (y < .65) & (s > .44) & ((a[..., 0] > 105)))
skin = N.binary_dilation(skin, iterations=5)
shoe = ((y > .877) & (s < .30)) | ((y < .285) & (s < .315) & (s > .165) & ~skin & (a.sum(-1) < 190)); shoe &= ~((y < .285) & (s > .30) & (y > .24))
pants = (y > .54) & (y <= .877) & (s < .309)
save((~skin & ~shoe & ~pants, pants, shoe), "models/insan/kadin_maske.png")
a = N.gaussian_filter(tga("Female_Adult_06", "body"), (3, 3, 0)); lum = a.sum(-1)
olive = (a[..., 0] - a[..., 2] > 30) & (a[..., 0] - a[..., 1] < 32)
foot = (y < .30) & (s < .335); hand = foot & (s < .2) & (a[..., 0] > 120)
skin = N.binary_dilation(foot & (a[..., 0] > 105) & ~olive, iterations=2) | hand
shoe = foot & ~skin & (s > .11) & ~(olive & (s > .32)); pants = (y > .615) & (s < .285)
save((~foot & ~pants, pants, shoe), "models/insan/ortulu_maske.png")
# Yüz: gözler, burun ve ağız iki dokuda da aynı yerdedir. Ten rengi eşitlenir.
h, o = tga("Female_Adult_07", "head", 2048), tga("Female_Adult_06", "head", 2048); y, x = np.mgrid[0:2048, 0:2048] / 2048.
d = np.hypot((x - .5) / .245, (y - .31) / .255); face = np.clip((1.0 - d) / .22, 0, 1)[..., None]; face = face * face * (3 - 2 * face)
grey = (o.max(-1) - o.min(-1) < 26) & (o.sum(-1) > 250); skin = N.binary_opening((y > .1) & (y < .62) & (np.abs(x - .5) < .30) & ~grey & (o[..., 0] > 90), iterations=3)
ring = skin & (d > .8) & (d < 1.0); src = (np.hypot(x - .5, (y - .31) * .9) < .2) & (h[..., 0] > 150); g = h[src].mean(0) / o[ring].mean(0)
sm = N.gaussian_filter(skin.astype(float), 3)[..., None]; o2 = o * (1 - sm) + np.clip(o * g, 0, 255) * sm
# Kenarda saç varsa ten sayılmaz
hair = N.gaussian_filter((N.gaussian_filter(h.sum(-1), 6) < 330).astype(float), 10)[..., None] * (d > .72)[..., None]; hair = N.gaussian_filter(hair[..., 0], 8)[..., None]
r = o2 * (1 - face * (1 - hair)) + h * face * (1 - hair)
eye = (y > .83) & (x > .19) & (x < .36); r[eye] = h[eye]
Image.fromarray(r.clip(0, 255).astype("u1")).save(f"{W}/f202_head_color.tga")
sc = N.binary_opening(grey & ~((y > .83) & (x < .36)), iterations=2)
Image.fromarray((N.gaussian_filter(sc.astype(float), 2) * 255).astype("u1")).resize((512, 512), Image.LANCZOS).save("models/insan/ortulu_esarp.png")
