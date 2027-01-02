"""Yön tabelalarının resmi: python -I tools/make_yon.py  ->  models/sehir/yon.png
Satırlar: solda ad şeritleri (640x64), sağda oklar ve mesafeler. Sıra scripts/yon.gd ile aynıdır. Yazı: DejaVu Sans Bold."""
import os
from PIL import Image, ImageDraw, ImageFont
AD = ["Garaj", "Yeni Şehir", "Test Pisti", "Köprü", "Benzinlik", "Necati Usta", "Ekspertiz", "Hurdacı", "Mezat", "Oto Galeri", "Banka", "Yedek Parça", "Cami · Kilise", "Sahil", "Hastane", "Stadyum", "Liman", "İş Merkezi", "Tepe Villaları", "Yarış Alanı"]
KAHVE = {"Test Pisti", "Köprü", "Cami · Kilise", "Sahil", "Stadyum", "Yarış Alanı"}   # gezilecek yerler kahverengi, ötekiler mavi
MAVI, KAHVE_R, W, GRI = (16, 66, 150), (112, 58, 24), (246, 246, 242), (138, 142, 146)
K = 4; SX, SY = 1024, 1536
im = Image.new("RGB", (SX, SY), GRI)
F = lambda n: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", n)
def cell(x, y, w, h, bg, f):
    c = Image.new("RGB", (w * K, h * K), bg); f(ImageDraw.Draw(c), w * K, h * K); im.paste(c.resize((w, h), Image.LANCZOS), (x, y))
def name(t):
    def f(d, w, h):
        n = 48 * K
        while d.textlength(t, font=F(n)) > w - 20 * K: n -= K
        d.text((8 * K, h / 2), t, font=F(n), fill=W, anchor="lm")
    return f
for i, t in enumerate(AD): cell(0, i * 72, 512, 72, KAHVE_R if t in KAHVE else MAVI, name(t))
def arrow(k):   # 0 düz, 1 sağ, 2 sol
    def f(d, w, h):
        c = lambda x, y: ((x, y) if k == 0 else ((1 - y, x) if k == 1 else (y, 1 - x)))
        p = [(.5, .08), (.86, .46), (.62, .46), (.62, .92), (.38, .92), (.38, .46), (.14, .46)]
        d.polygon([(c(*q)[0] * w, c(*q)[1] * h) for q in p], fill=W)
    return f
for b, bg in enumerate((MAVI, KAHVE_R)):
    for k in range(3): cell(520 + k * 80, b * 80, 72, 72, bg, arrow(k))
    for i in range(16):   # 100 m ... 900 m, 1 km ... ; 0: 100 m altı
        t = "%d m" % ((i + 1) * 100) if i < 9 else ("1 km", "1,2 km", "1,5 km", "2 km", "2,5 km", "3 km", "4 km")[i - 9]
        cell(520 + b * 192, 160 + i * 72, 184, 72, bg, lambda d, w, h, t=t: d.text((w - 10 * K, h / 2), t, font=F(38 * K), fill=W, anchor="rm"))
cell(784, 0, 72, 72, W, lambda d, w, h: None)
def yaya(d, w, h):   # yaya geçidi: mavi kare, beyaz üçgen, yürüyen adam ve çizgiler
    P = lambda *q: [(x * w, y * h) for x, y in q]; B_ = (18, 20, 22); L = lambda a, b, t: (d.line(P(a, b), fill=B_, width=int(t * w)), [d.ellipse([x * w - t * w / 2, y * h - t * w / 2, x * w + t * w / 2, y * h + t * w / 2], fill=B_) for x, y in (a, b)])
    d.rectangle([w * .02, h * .02, w * .98, h * .98], fill=W); d.rectangle([w * .045, h * .045, w * .955, h * .955], fill=MAVI); d.polygon(P((.5, .1), (.93, .88), (.07, .88)), fill=W)
    d.ellipse([w * .475, h * .27, w * .555, h * .35], fill=B_)
    L((.51, .4), (.495, .57), .075); L((.5, .57), (.57, .67), .045); L((.57, .67), (.59, .78), .04); L((.49, .57), (.45, .68), .045); L((.45, .68), (.385, .77), .04); L((.52, .4), (.59, .5), .032); L((.49, .4), (.42, .51), .032)
    for x in (.2, .33, .46, .59, .72): d.polygon(P((x, .8), (x + .07, .8), (x + .055, .86), (x - .015, .86)), fill=B_)
cell(520, 1320, 208, 208, MAVI, yaya)
def kasis(d, w, h):   # kasis: kırmızı çerçeveli üçgen
    P = lambda *q: [(x * w, y * h) for x, y in q]; B_ = (18, 20, 22)
    d.polygon(P((.5, .0), (1, 1), (0, 1)), fill=(196, 22, 28)); d.polygon(P((.5, .24), (.84, .9), (.16, .9)), fill=W); d.rectangle([w * .25, h * .76, w * .75, h * .82], fill=B_); d.pieslice([w * .36, h * .62, w * .64, h * .9], 180, 360, fill=B_)
cell(960, 1320, 56, 56, (38, 41, 44), lambda d, w, h: None)   # levhaların arkası ve direkler
cell(920, 640, 96, 96, (84, 88, 92), lambda d, w, h: None)   # levhaların arkası: çıplak sac
cell(736, 1320, 208, 208, GRI, kasis)
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../models/sehir/yon.png"), optimize=True)
