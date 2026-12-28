"""Şehrin yüzey dokuları: fotoğraf katmanları (Poly Haven, CC0), pencereler, tabelalar, raflar.
python3 -I tools/make_town_art.py <poly haven tex klasörü> <hedef>"""
import sys, os, random, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
SRC, OUT = sys.argv[1:3]
R = random.Random(27); N = np.random.default_rng(27)
FD = "/usr/share/fonts/"
F = {"inter": FD + "opentype/inter/Inter-ExtraBold.otf", "disp": FD + "opentype/inter/InterDisplay-Bold.otf", "car": FD + "truetype/crosextra/Carlito-Bold.ttf", "serif": FD + "truetype/dejavu/DejaVuSerif-Bold.ttf",
     "baloo": os.path.join(os.path.dirname(os.path.abspath(__file__)), "../fonts/Baloo2.ttf")}

# --- Fotoğraf katmanları: sıra make_town.py içindeki L ile aynı ---
LAYERS = ["asphalt_04", "aerial_asphalt_01", "concrete_pavers", "square_concrete_pavers", "concrete_wall_008", "painted_plaster_wall*", "white_rough_plaster", "red_brick_03",
          "clay_roof_tiles_02", "leafy_grass", "granite_tile", "long_white_tiles", "marble_01", "stadium_limestone_gravel_floor", "coast_sand_03", "forest_ground_04"]
def noise(w, h, k, seed=0):
    g = np.random.default_rng(seed)
    o = np.zeros((h, w)); amp = 1
    for i in range(4):
        t = Image.fromarray((g.random((max(2, h * k // w), k)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
        o += np.asarray(t) / 255 * amp; amp /= 2; k *= 2
    return o / o.max()

S = 1024
cols, nors = [], []
for l in LAYERS:
    n = l.strip("*")
    a = np.asarray(Image.open(f"{SRC}/{n}/Diffuse.jpg").convert("RGB").resize((S, S), Image.LANCZOS)).astype(float) / 255
    if l.endswith("*"):   # boyanacak sıva: rengi al, yalnız leke kalsın
        g = a.mean(2); g = g / g.mean() * 0.86; a = np.repeat(g[..., None], 3, 2)
    if n == "leafy_grass":
        a = a * [0.66, 0.72, 0.72]
    if n in ("concrete_wall_008", "square_concrete_pavers", "stadium_limestone_gravel_floor", "marble_01"):
        a = a * 0.4 + a.mean(2, keepdims=True) * 0.6
    if n == "clay_roof_tiles_02":
        a = (a * 0.62 + a.mean(2, keepdims=True) * 0.38) * 0.9
    if n == "concrete_pavers":
        a = a * [1.32, 1.34, 1.36]
    cols.append(Image.fromarray((a.clip(0, 1) * 255).astype("uint8")))
    nors.append(Image.open(f"{SRC}/{n}/nor_gl.jpg").convert("RGB").resize((S // 2, S // 2), Image.LANCZOS))
def stack(ims, p, q):
    o = Image.new("RGB", (ims[0].width, ims[0].height * len(ims)))
    for i, m in enumerate(ims):
        o.paste(m, (0, i * m.height))
    o.save(p, quality=q)
# 16. katman: yol yamaları, 2x2 göz (rögar, yağmur ızgarası, çatlak, taze yama); zemini asfaltın kendisi
def patches():
    base = np.asarray(cols[0].resize((512, 512), Image.LANCZOS)).astype(float) / 255; bn = np.asarray(nors[0].resize((256, 256), Image.LANCZOS)).astype(float) / 255
    c = np.tile(base, (2, 2, 1)); n = np.tile(bn, (2, 2, 1)); yy, xx = np.mgrid[0:512, 0:512]; xx = xx + 16 * (noise(512, 512, 9, 7) - .5) + 5 * (noise(512, 512, 60, 8) - .5); yy = yy + 16 * (noise(512, 512, 9, 9) - .5) + 5 * (noise(512, 512, 60, 10) - .5)
    lid = Image.open(SRC + "/../kapak.png").convert("RGBA"); d = ImageDraw.Draw(lid); d.rectangle((62, 212, 450, 300), fill=(78, 72, 66, 255))
    f = ImageFont.truetype(F["inter"], 74); d.text((256, 254), "SU", font=f, fill=(112, 106, 100, 255), anchor="mm")
    lid = np.asarray(lid.resize((250, 250), Image.LANCZOS)).astype(float) / 255
    k = (abs(xx - 256) < 178) & (abs(yy - 256) < 178); c[:512, :512][k] = c[:512, :512][k] * .55 + .30 * np.array([.42, .41, .39])
    e = k & ~((abs(xx - 256) < 172) & (abs(yy - 256) < 172)); c[:512, :512][e] = .09
    m = lid[..., 3:]; q = c[131:381, 131:381]; q[:] = q * (1 - m) + lid[..., :3] * .8 * m
    yy, xx = np.mgrid[0:512, 0:512]; g = (abs(xx - 256) < 96) & (abs(yy - 256) < 170); c[:512, 512:][g] = [.24, .22, .21]; h = g & (abs(xx - 256) < 78) & (abs(yy - 256) < 154) & ((yy - 102) % 26 < 15); c[:512, 512:][h] = .012
    cr = np.asarray(Image.open(f"{SRC}/../worn_cracked_plaster_d.jpg").convert("L").resize((512, 512), Image.LANCZOS)).astype(float) / 255; cr = np.clip((cr - .22) / .2, 0, 1)
    r = np.hypot(xx - 256, yy - 256) / 256 + .35 * (noise(512, 512, 6, 5) - .5); w = np.clip((.85 - r) / .3, 0, 1); c[512:, :512] *= (1 - w * (1 - cr) * .92)[..., None]
    xx = xx + 22 * (noise(512, 512, 7, 11) - .5) + 6 * (noise(512, 512, 60, 12) - .5); yy = yy + 22 * (noise(512, 512, 7, 13) - .5); t = (abs(xx - 256) < 232) & (abs(yy - 256) < 232); c[512:, 512:][t] = c[512:, 512:][t] * .6; e = t & ~((abs(xx - 256) < 220) & (abs(yy - 256) < 220)); c[512:, 512:][e] = .06
    cols.append(Image.fromarray((c.clip(0, 1) * 255).astype("uint8"))); nors.append(Image.fromarray((n.clip(0, 1) * 255).astype("uint8")))
patches()
stack(cols, OUT + "/yuzey.jpg", 90); stack(nors, OUT + "/yuzey_n.jpg", 92)

# Pencereler (pencere.png): tools/make_windows.py

# --- Tabelalar: 2x16 göz, her biri 1024x128 ---
SIGNS = [("GÜNEŞ MARKET", "#c8102e", "white", "inter"), ("ÇARŞI FIRINI", "#7a3b12", "#ffe3a3", "serif"), ("DOSTLAR KIRAATHANESİ", "#14532d", "white", "car"), ("ECZANE  ŞİFA", "#f4f4f4", "#c8102e", "inter"),
    ("BERBER HASAN", "#111827", "#f5b81c", "serif"), ("ÖZ KASAP", "#8b0000", "white", "inter"), ("ANADOLU LOKANTASI", "#92400e", "#fff3d6", "car"), ("USTA NALBUR", "#1d4ed8", "white", "inter"),
    ("KARDEŞLER OTO YEDEK PARÇA", "#f5b81c", "#111111", "inter"), ("KIRTASİYE  DEFNE", "#0f766e", "white", "disp"), ("LÂLE KUAFÖR", "#be185d", "white", "serif"), ("TERZİ NİYAZİ", "#e9e2cf", "#3b2a1a", "serif"),
    ("YILDIZ TELEFON", "#0b1220", "#7dd3fc", "disp"), ("MANAV  BEREKET", "#166534", "#fde047", "baloo"), ("EMLAK  KÖŞE", "#1e3a8a", "#ffffff", "inter"), ("KURU TEMİZLEME", "#e0f2fe", "#075985", "disp"),
    ("SAHİL BALIK", "#0c4a6e", "white", "serif"), ("PASTANE  FISTIK", "#fdf2f8", "#9d174d", "baloo"), ("TÜTÜN GAZETE", "#292524", "#fafaf9", "car"), ("SPOR SALONU", "#111111", "#ef4444", "inter"),
    ("LASTİK ROT BALANS", "#facc15", "#111111", "inter"), ("DÖNER SALONU", "#b91c1c", "#fef08a", "inter"), ("ÇAY BAHÇESİ", "#365314", "#fef9c3", "serif"), ("MAHALLE BANKASI", "#0b3b7a", "#ffffff", "disp"),
    ("USTA GARAJ", "#12343b", "#f5b81c", "inter"), ("PETROL 27", "#b8321f", "white", "inter"), ("OTO YIKAMA", "#0369a1", "white", "inter"), ("DEPO MEZADI", "#e8b41a", "#17262b", "inter"),
    ("MARKET", "#ffffff", "#b8321f", "inter"), ("NECATİ USTA  OTO TAMİR", "#1f2933", "#f5b81c", "inter"), ("OTO EKSPERTİZ", "#f8fafc", "#0f5fa8", "inter"), ("HURDACI ŞEREF", "#7a2e12", "#ffe9c4", "inter")]
o = Image.new("RGB", (2048, 2048))
for i, (t, bg, fg, f) in enumerate(SIGNS):
    im = Image.new("RGB", (1024, 128), bg); d = ImageDraw.Draw(im)
    s = 92
    while True:
        ft = ImageFont.truetype(F[f], s); b = d.textbbox((0, 0), t, font=ft)
        if b[2] - b[0] < 940: break
        s -= 3
    d.text((512 - (b[0] + b[2]) / 2, 64 - (b[1] + b[3]) / 2), t, font=ft, fill=fg)
    d.rectangle((3, 3, 1020, 124), outline=fg, width=3)
    a = np.asarray(im).astype(float) * (0.82 + 0.22 * noise(1024, 128, 5, i))[..., None]
    a *= (1 - 0.25 * (np.mgrid[0:128, 0:1024][0] / 128) ** 6)[..., None]
    o.paste(Image.fromarray(a.clip(0, 255).astype("uint8")), (i % 2 * 1024, i // 2 * 128))
o.save(OUT + "/tabela.jpg", quality=90)

# Dükkân rafları (raf.jpg): tools/make_shelves.py
