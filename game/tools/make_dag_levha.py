"""Yayla yolunun levhaları: models/sehir/dag_levha.png
Üst sıra: dik yokuş, dik iniş, sert viraj, zincir takmak mecburi. Alt sıra: yayla tabelası, zincirci tabelası.
python -I tools/make_dag_levha.py"""
import math, sys
DORUK = "doruk" in sys.argv   # kuzeydoğudaki dağın levhaları: doruk_levha.png
from PIL import Image, ImageDraw, ImageFont
B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
K = 4; N = 256 * K
RED, MAVI, KAHVE, YES = "#c8102e", "#0a4ea2", "#6b3a1e", "#005c3c"
o = Image.new("RGBA", (4 * N, 2 * N), (0, 0, 0, 0))
def f(s): return ImageFont.truetype(B, int(s * K))
def orta(d, x, y, t, s, c):
    b = d.textbbox((0, 0), t, font=f(s)); d.text((x - (b[0] + b[2]) / 2, y - (b[1] + b[3]) / 2), t, font=f(s), fill=c)
def ucgen():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    def u(e, c):
        p = [(N / 2, N * .09 + e * 2), (N * .96 - e * 1.75, N * .9 - e), (N * .04 + e * 1.75, N * .9 - e)]; d.polygon(p, fill=c); d.line(p + p[:2], fill=c, width=int(7 * K), joint="curve")
        for q in p: d.ellipse((q[0] - 3.5 * K, q[1] - 3.5 * K, q[0] + 3.5 * K, q[1] + 3.5 * K), fill=c)
    u(4 * K, RED); u(24 * K, "#ffffff"); return im, d
for i in range(2):
    im, d = ucgen(); y = .78 * N; a, b = (.27 * N, .74 * N)
    d.polygon([(a, y), (b, y), (b if i == 0 else a, y - .2 * N)], fill="#111111")
    orta(d, (.42 if i == 0 else .58) * N, .50 * N, "%15" if DORUK else "%13", 31, "#111111"); o.paste(im, (i * N, 0))
im, d = ucgen(); w = int(.055 * N)
p = [(.40 * N, .78 * N), (.40 * N, .56 * N)] + [(.50 * N - .10 * N * math.cos(t / 12 * math.pi), .53 * N - .10 * N * math.sin(t / 12 * math.pi)) for t in range(13)] + [(.60 * N, .62 * N)]
d.line(p, fill="#111111", width=w, joint="curve"); d.polygon([(.51 * N, .62 * N), (.69 * N, .62 * N), (.60 * N, .76 * N)], fill="#111111"); o.paste(im, (2 * N, 0))
im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.ellipse((.02 * N, .02 * N, .98 * N, .98 * N), fill="#ffffff"); d.ellipse((.045 * N, .045 * N, .955 * N, .955 * N), fill=MAVI)
c = N / 2; R = .31 * N
d.ellipse((c - R, c - R, c + R, c + R), fill="#ffffff"); d.ellipse((c - R * .58, c - R * .58, c + R * .58, c + R * .58), fill=MAVI)
for k in range(10):
    t = k * math.tau / 10; q = [(c + r * R * math.cos(t + e), c + r * R * math.sin(t + e)) for r, e in ((.60, -.16), (1.13, .16))]; d.line(q, fill=MAVI, width=int(5 * K))
    q = [(c + r * R * math.cos(t + e), c + r * R * math.sin(t + e)) for r, e in ((.60, .48), (1.13, .16))]; d.line(q, fill=MAVI, width=int(5 * K))
o.paste(im, (3 * N, 0))
for i, (bg, a, b, s) in enumerate([(KAHVE, "DORUK", "2,0 km  ↑", 64), (YES, "ARAMA KURTARMA", "60 m  →", 40)] if DORUK else [(KAHVE, "YAYLA KÖYÜ", "1,6 km  ↑", 52), (YES, "ZİNCİRCİ", "120 m  →", 58)]):
    im = Image.new("RGBA", (2 * N, N), bg); d = ImageDraw.Draw(im); d.rounded_rectangle((9 * K, 9 * K, 2 * N - 9 * K, N - 9 * K), 18 * K, outline="white", width=5 * K)
    orta(d, N, .34 * N, a, s, "white"); orta(d, N, .70 * N, b, 48, "white"); o.paste(im, (i * 2 * N, N))
ImageDraw.Draw(o).rectangle((0, 0, 16 * K, 16 * K), fill="#9aa0a4") # direğin ve arka yüzün rengi
o.resize((1024, 512), Image.LANCZOS).save("models/sehir/%s_levha.png" % ("doruk" if DORUK else "dag"), optimize=True)
