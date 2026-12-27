"""Polis ve ambulans giydirmesi, hız ve radar levhaları, siren sesi. Hepsi burada çizilir.
python -I tools/make_trafik.py"""
import sys, wave, numpy as np
from PIL import Image, ImageDraw, ImageFont
W, H = 2048, 1024
Y, X = np.mgrid[0:H, 0:W].astype("f4"); U = X / W; V = 1 - Y / H
arr = lambda im: np.asarray(im, "f4") / 255
band = lambda v, a, b, s=.004: np.clip((v - a) / s, 0, 1) * np.clip((b - v) / s, 0, 1)
F = lambda px: ImageFont.truetype("fonts/Baloo2.ttf", int(px))
z = np.zeros((H, W), "f4")
def text(items):
    m = Image.new("L", (W, H), 0); d = ImageDraw.Draw(m)
    for t, x, y, s in items: d.text((x * W, (1 - y) * H), t, font=F(s * H), fill=255, anchor="mm", stroke_width=4, stroke_fill=255)
    return arr(m)
def save(n, side, top, left):
    """left: sol yüzün yazısı. Orada resim ters döner, onun için ayna hâlinde alfa kanalına konur."""
    f = lambda t: np.stack([np.clip(q, 0, 1) for q in t], -1)
    a = np.concatenate([np.concatenate([f(side), f(top)]), 1 - np.concatenate([left[:, ::-1], z])[..., None]], -1)
    a = np.clip(a, 0, 1).reshape(1024, 2, 1024, 2, 4).mean((1, 3)) # resize alfayla çarpar, yazı bozulur
    Image.fromarray((a * 255).astype("u1")).save(f"models/sticker/{n}.png")
def front(t, u, s, flip=False, wide=1.0, rear=False):
    """Kaputta ve tavanın önünde, karşıdan bakana düz duran yazı (flip: aynada düz okunsun diye ters)."""
    f = F(400); w = int(f.getlength(t)) + 40; m = Image.new("L", (w, 460), 0); ImageDraw.Draw(m).text((w / 2, 250), t, font=f, fill=255, anchor="mm", stroke_width=10, stroke_fill=255)
    if flip: m = m.transpose(Image.FLIP_LEFT_RIGHT)
    m = m.rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT if rear else Image.FLIP_TOP_BOTTOM).resize((int(s * W), int(wide * H)), Image.LANCZOS); o = Image.new("L", (W, H), 0); o.paste(m, (int((u - s / 2) * W), int((1 - wide) / 2 * H))); return arr(o)
# Polis: beyaz gövde, mavi kuşak, içinde beyaz POLİS, önünde arkasında eğik çizgiler; arka çamurluğun üstünden dolanan mavi yay
slant = U + (V - .4) * .11
low = band(V, .335, .515); arch = np.hypot((U - .185) * 2.7, V - .24)
stripes = lambda a, n, w, g: sum(band(slant, a + i * (w + g), a + i * (w + g) + w) for i in range(n))
blue = low * band(slant, .415, .70) + low * stripes(.335, 4, .0125, .008) + band(V, .37, .515) * stripes(.80, 4, .011, .009) + band(arch, .33, .44) * (V > .335) * (U < .31) * (U > .012)
name = text([("POLİS", .555, .417, .165)])
save("polis", (blue, z, name), (front("POLİS", .815, .10, wide=.52) + front("POLİS", .10, .07, wide=.42, rear=True), z, z), text([("POLİS", 1 - .555, .417, .165)]))
# Ambulans: iki kırmızı şerit, arka sacda büyük 112, kaputta ayna yazısı, alnında 112
band2 = band(V, .275, .345) * (U < .90) + band(V, .24, .256) * (U < .93)
side = lambda f: text([("112", f(.175), .60, .17), ("ACİL SAĞLIK", f(.175), .765, .052), ("HİZMETLERİ", f(.175), .71, .052), ("AMBULANS", f(.42), .385, .075)])
save("ambulans", (band2, z, side(lambda x: x)), (front("AMBULANS", .905, .05, flip=True, wide=.66) + front("112", .655, .075, wide=.42), z, z), side(lambda x: 1 - x))
# Levhalar: 4 x 2
A = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
def cell(i, f):
    n = 1024; m = Image.new("RGBA", (n, n), (150, 156, 158, 0)); f(ImageDraw.Draw(m), n); A.paste(m.resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
def limit(t):
    def f(d, n):
        d.ellipse([8, 8, n - 8, n - 8], fill=(238, 238, 234, 255)); d.ellipse([24, 24, n - 24, n - 24], fill=(196, 22, 28, 255)); d.ellipse([150, 150, n - 150, n - 150], fill=(243, 243, 239, 255))
        d.text((n / 2, n / 2 + 40), t, font=F(560), fill=(18, 20, 22, 255), anchor="mm", stroke_width=10, stroke_fill=(18, 20, 22, 255))
    return f
for i, t in enumerate(["30", "50", "70", "90"]): cell(i, limit(t))
def radar(d, n):
    d.rounded_rectangle([8, 8, n - 8, n - 8], 70, fill=(240, 240, 238, 255)); d.rounded_rectangle([34, 34, n - 34, n - 34], 52, fill=(20, 74, 158, 255))
    w = (245, 245, 242, 255); d.rounded_rectangle([200, 250, 560, 480], 40, fill=w); d.ellipse([300, 290, 450, 440], fill=(20, 74, 158, 255))
    for r in (170, 270, 370): d.arc([500 - r + 90, 365 - r, 500 + r + 90, 365 + r], -38, 38, fill=w, width=44)
    d.text((n / 2, 680), "RADAR", font=F(270), fill=w, anchor="mm", stroke_width=6, stroke_fill=w); d.text((n / 2, 875), "HIZ KONTROLÜ", font=F(140), fill=w, anchor="mm")
cell(4, radar)
def school(d, n):
    d.polygon([(n / 2, 30), (n - 14, n - 90), (14, n - 90)], fill=(196, 22, 28, 255)); d.polygon([(n / 2, 210), (n - 170, n - 175), (170, n - 175)], fill=(243, 243, 239, 255))
    k = (18, 20, 22, 255)
    for x, s in ((430, 1.0), (600, .85)):
        y = 800; d.ellipse([x - 42 * s, y - 330 * s, x + 42 * s, y - 246 * s], fill=k); d.line([(x, y - 240 * s), (x, y - 110 * s)], fill=k, width=int(64 * s))
        d.line([(x, y - 120 * s), (x - 50 * s, y)], fill=k, width=int(34 * s)); d.line([(x, y - 120 * s), (x + 55 * s, y - 5)], fill=k, width=int(34 * s)); d.line([(x - 5, y - 215 * s), (x + 78 * s, y - 150 * s)], fill=k, width=int(26 * s))
cell(5, school)
cell(6, lambda d, n: d.rectangle([0, 0, n, n], fill=(150, 156, 158, 255)))   # direk ve levha arkası
cell(7, lambda d, n: (d.rectangle([0, 0, n, n], fill=(196, 200, 200, 255)), d.rectangle([90, 90, n - 90, 470], fill=(20, 22, 24, 255)), d.ellipse([330, 540, 700, 910], fill=(16, 18, 26, 255)), d.ellipse([440, 640, 600, 800], fill=(70, 90, 140, 255))))   # radar kutusunun yüzü
A.save("models/sehir/trafik.png")
# Siren: iki sesli uzun dalga; hoparlörün orta sesleri
R = 22050; n = int(R * 4.0); t = np.arange(n) / R
f = 960 + 420 * np.sin(2 * np.pi * t / 4.0 * 1 - np.pi / 2) ; f = np.round(f.mean() * 4) / 4 + (f - f.mean()); ph = np.cumsum(f) / R; ph *= np.round(ph[-1]) / ph[-1]
x = sum(np.sin(2 * np.pi * k * ph) / k ** 1.25 for k in range(1, 9)); x = np.tanh(x * 1.4)
q = np.fft.rfft(x); fr = np.fft.rfftfreq(n, 1 / R); x = np.fft.irfft(q * np.exp(-((np.log2(np.maximum(fr, 1) / 1500)) / 1.5) ** 2), n)
e = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(np.r_[1, np.zeros(1800), .28, np.zeros(2600), .15, np.zeros(n - 4403)]), n); x = e / np.abs(e).max() * .7
with wave.open("audio/loop_siren.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
# Vites geçmeyince dişli hırlaması: birbirine sürten iki dişli, sonunda tok bir vuruş
n = int(R * .62); t = np.arange(n) / R; g = np.random.default_rng(4)
buzz = np.sign(np.sin(2 * np.pi * np.cumsum(118 - 38 * t / t[-1]) / R)) * (.55 + .45 * np.sin(2 * np.pi * 31 * t)); x = buzz * .5 + g.normal(0, .55, n) * (np.abs(buzz) > .55)
q = np.fft.rfft(x); fr = np.fft.rfftfreq(n, 1 / R); x = np.fft.irfft(q * (np.exp(-((np.log2(np.maximum(fr, 1) / 900)) / 1.1) ** 2) + .5 * np.exp(-((fr - 2600) / 500) ** 2)), n)
x *= np.minimum(1, t / .02) * np.clip((.5 - t) / .06, 0, 1); x /= np.abs(x).max(); u = np.maximum(t - .47, 0); x = x * .6 + np.sin(2 * np.pi * 74 * u) * np.exp(-u * 26) * (t > .47) * .85
with wave.open("audio/disli.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(x, -1, 1) * 32767 * .8).astype("<i2").tobytes())
