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
stack(cols, OUT + "/yuzey.jpg", 90); stack(nors, OUT + "/yuzey_n.jpg", 92)

def noise(w, h, k, seed=0):
    g = np.random.default_rng(seed)
    o = np.zeros((h, w)); amp = 1
    for i in range(4):
        t = Image.fromarray((g.random((max(2, h * k // w), k)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
        o += np.asarray(t) / 255 * amp; amp /= 2; k *= 2
    return o / o.max()

# --- Pencereler: 8x2 göz, her biri 256x512. Alfa: 255 çerçeve, düşükse cam ---
W, H = 256, 512
sheet = Image.new("RGBA", (W * 8, H * 2))
def window(i, door=False):
    K = 2; w, h = W * K, H * K
    # içerisi: derine doğru kararan oda, perde
    room = np.zeros((h, w, 3)); yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w]).reshape(2, 1, 1)
    base = np.array(R.choice([(0.16, 0.14, 0.12), (0.12, 0.13, 0.15), (0.18, 0.15, 0.1)]))
    room[:] = base * (1.25 - yy[..., None] * 0.7)
    kind = R.choice(["tul", "tul", "tul", "yari", "stor", "koyu", "jaluzi", "acik"])
    folds = 0.5 + 0.5 * np.sin(xx * 58 + 3.2 * np.sin(xx * 13 + i) + 0.5 * np.sin(yy * 4)) 
    def cloth(c, m):
        nonlocal room
        k = (0.55 + 0.45 * folds)[..., None] * np.array(c) * (0.86 + 0.2 * (1 - yy))[..., None]
        room = room * (1 - m[..., None]) + k * m[..., None]
    if kind == "tul": cloth((0.80, 0.79, 0.74), np.full((h, w), 0.72))
    elif kind == "yari": cloth((0.78, 0.76, 0.7), ((xx < 0.36) | (xx > 0.66)) * 0.88)
    elif kind == "koyu":
        cloth((0.80, 0.79, 0.74), np.full((h, w), 0.6)); cloth(R.choice([(0.45, 0.2, 0.16), (0.24, 0.3, 0.36), (0.5, 0.4, 0.24)]), ((xx < 0.24) | (xx > 0.78)) * 0.97)
    elif kind == "stor":
        b = R.uniform(0.35, 0.8); room = np.where((yy < b)[..., None], np.array([0.72, 0.68, 0.58]) * (0.95 - 0.12 * yy)[..., None], room)
    elif kind == "jaluzi": room = np.where((np.mod(yy * 44, 1) < 0.72)[..., None], np.array([0.66, 0.66, 0.64]) * (0.7 + 0.3 * np.mod(yy * 44, 1))[..., None], room * 0.6)
    im = Image.fromarray((room.clip(0, 1) * 255).astype("uint8")).convert("RGBA"); im.putalpha(40)
    d = ImageDraw.Draw(im)
    if kind in ("yari", "acik") and not door:   # saksı
        for q in range(R.randint(1, 3)):
            x = int(w * R.uniform(0.2, 0.7)); d.rectangle((x, h * 0.84, x + 46, h * 0.95), fill=(120, 62, 40, 60))
            for _ in range(26):
                a = R.uniform(-2.6, -0.5); r = R.uniform(30, 110); d.line((x + 23, h * 0.84, x + 23 + math.cos(a) * r, h * 0.84 + math.sin(a) * r), fill=(44, 84, 34, 60), width=9)
    fr = R.choice([(232, 232, 228), (232, 232, 228), (226, 224, 214), (92, 62, 40), (70, 74, 78)])
    def bar(b):
        x0, y0, x1, y1 = [int(v) for v in b]
        d.rectangle((x0, y0, x1, y1), fill=fr + (255,))
        d.line((x0, y0, x0, y1), fill=tuple(min(255, int(c * 1.08)) for c in fr) + (255,), width=3); d.line((x1, y0, x1, y1), fill=tuple(int(c * 0.6) for c in fr) + (255,), width=4); d.line((x0, y1, x1, y1), fill=tuple(int(c * 0.6) for c in fr) + (255,), width=4)
    t = int(w * 0.075)
    bar((0, 0, w, t)); bar((0, h - t, w, h)); bar((0, 0, t, h)); bar((w - t, 0, w, h))
    m = 0.5 if door else R.choice([0.5, 0.5, 0.64])
    bar((w * m - t * 0.7, 0, w * m + t * 0.7, h))
    if door: bar((0, h * 0.62, w, h * 0.66)); d.rectangle((t, h * 0.66, w * m - t * 0.7, h - t), fill=tuple(int(c * 0.93) for c in fr) + (255,))
    elif R.random() < 0.3: bar((0, h * 0.27, w, h * 0.27 + t))
    d.rectangle((w * m + t * 0.1, h * 0.5, w * m + t * 0.42, h * 0.5 + 60), fill=(150, 150, 150, 255))
    return im.resize((W, H), Image.LANCZOS)
for i in range(16):
    sheet.paste(window(i, i >= 12), (i % 8 * W, i // 8 * H))
sheet.save(OUT + "/pencere.png")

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

# --- Dükkân rafları: 4x2 göz, her biri 512x512 ---
o = Image.new("RGB", (2048, 1024))
PAL = {"market": [(200, 40, 40), (240, 190, 40), (40, 110, 190), (60, 150, 70), (240, 240, 235), (230, 120, 40)], "ekmek": [(196, 130, 62), (214, 156, 86), (170, 100, 44), (226, 178, 110)], "kitap": [(170, 60, 60), (60, 90, 150), (70, 130, 90), (230, 220, 200), (220, 170, 60)],
       "alet": [(120, 124, 128), (200, 60, 40), (50, 80, 140), (60, 60, 62), (220, 170, 40)], "ilac": [(245, 245, 245), (225, 235, 240), (200, 225, 215), (180, 205, 230)], "manav": [(200, 50, 40), (240, 140, 30), (90, 150, 50), (250, 210, 60), (110, 50, 100)],
       "giysi": [(60, 70, 100), (150, 60, 70), (210, 200, 180), (90, 110, 90), (40, 40, 44)], "cam": [(180, 200, 210), (60, 70, 80), (220, 225, 230)]}
for i, k in enumerate(["market", "ekmek", "ilac", "alet", "kitap", "manav", "giysi", "cam"]):
    im = Image.new("RGB", (1024, 1024), (206, 198, 182)); d = ImageDraw.Draw(im); p = PAL[k]
    rows = {"giysi": 2, "manav": 4, "cam": 4}.get(k, 6)
    for r in range(rows):
        y0 = 40 + r * 940 // rows; h = 940 // rows
        d.rectangle((10, y0, 1014, y0 + h - 8), fill=(74, 66, 56))
        x = 18
        while x < 1000:
            w = R.randint(18, 60) if k != "giysi" else R.randint(26, 52); c = R.choice(p); hh = int(h * R.uniform(0.5, 0.86)); n = R.randint(1, 5)
            for _ in range(n):
                if x + w > 1008: break
                j = R.uniform(0.75, 1.1); cc = tuple(min(255, int(v * j)) for v in c); b = (x, y0 + h - 12 - hh, x + w - 3, y0 + h - 12)
                if k in ("ekmek", "manav"):
                    for q in range(3): d.ellipse((x, y0 + h - 12 - hh + q * hh // 4, x + w, y0 + h - 12 - hh + q * hh // 4 + w * 0.9), fill=tuple(int(v * (0.8 + 0.1 * q)) for v in cc))
                else:
                    d.rectangle(b, fill=cc)
                    d.rectangle((x + 2, b[1] + hh * 0.3, x + w - 5, b[1] + hh * 0.55), fill=tuple(int(v * 0.55 + 110) for v in cc)); d.line((x + w - 4, b[1], x + w - 4, b[3]), fill=tuple(v // 2 for v in cc), width=3)
                x += w
            x += R.randint(0, 10)
        d.rectangle((0, y0 + h - 12, 1024, y0 + h), fill=(150, 142, 128))
        a = np.asarray(im).astype(float)
        yy = np.arange(1024)[:, None, None]
        im = Image.fromarray(a.astype("uint8")); d = ImageDraw.Draw(im)
    im = im.filter(ImageFilter.GaussianBlur(1.2)).resize((512, 512), Image.LANCZOS)
    o.paste(im, (i % 4 * 512, i // 4 * 512))
o.save(OUT + "/raf.jpg", quality=88)
