"""Her arabanın kendi kornası, sıfırdan üretilir. python -I tools/make_kornalar.py audio/korna"""
import sys, wave, os, numpy as np
R = 22050; TAU = np.pi * 2; os.makedirs(sys.argv[1], exist_ok=True); rng = np.random.default_rng(8)
def low(x, f):
    F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F / (1 + (q / f) ** 4), len(x))
# ad: [notalar Hz, ses biçimi, süre, parlaklık Hz, titreme]
#  disk: cızırtılı tek zar; boru: salyangoz, dolgun; hava: kamyon havalısı; bip: ince
H = {"cekirge": [[392], "disk", .42, 2600, .02], "fistik": [[494], "bip", .32, 3200, 0], "poyraz": [[415, 498], "disk", .42, 3000, 0], "yoruk": [[277, 330], "boru", .62, 1900, .006],
 "ruzgar": [[420, 500], "boru", .45, 3000, 0], "yayla": [[370, 440], "boru", .5, 2600, 0], "karayel": [[400, 510], "boru", .5, 3400, 0], "keci": [[311, 466], "disk", .45, 2500, .008],
 "bozkir": [[262, 330, 392], "boru", .65, 2300, 0], "firtina": [[349, 440], "disk", .5, 2800, .004], "atmaca": [[330, 415], "boru", .5, 3000, 0], "lodos": [[440, 554], "boru", .42, 3600, 0],
 "kafile": [[349, 415], "boru", .5, 2400, 0], "minibus": [[294, 370], "boru", .6, 2200, 0], "doruk": [[294, 349, 440], "boru", .6, 2500, 0], "kervan": [[165, 208, 247], "hava", .9, 1700, .004],
 "akbaba": [[370, 466], "boru", .42, 3500, 0], "makam": [[262, 311, 392, 523], "boru", .7, 2800, 0], "kasirga": [[523, 659, 784], "boru", .45, 4200, 0], "serce": [[440], "disk", .36, 2900, .012],
 "toros": [[349], "disk", .5, 2200, .016], "sahin": [[392, 494], "disk", .55, 3200, .004], "yirtici": [[233, 294, 349], "boru", .7, 2400, 0], "simsek": [[466, 587, 698], "boru", .4, 4000, 0],
 "yaban": [[277, 349], "disk", .6, 2300, .006], "kartalkaya": [[262, 330, 415, 494], "boru", .65, 3000, 0], "zirve": [[185, 233, 277], "hava", .7, 2000, .003]}
for name, (notes, kind, s, bright, shake) in H.items():
    t = np.arange(int((s + .12) * R)) / R; x = 0
    for i, f in enumerate(notes):
        f = f * (1 + rng.uniform(-.004, .004)); v = 1 + shake * np.sin(TAU * 23 * t + i) - (.05 * np.exp(-t * 40) if kind != "hava" else .12 * np.exp(-t * 9)); ph = np.cumsum(TAU * f * v / R)
        n = {"disk": 22, "boru": 14, "hava": 18, "bip": 7}[kind]
        w = {"disk": lambda k: 1 / k ** .55 * (1.25 if k % 2 else .7), "boru": lambda k: 1 / k ** .95 * (1.5 if k in (3, 4, 5) else 1), "hava": lambda k: 1 / k ** .7, "bip": lambda k: 1 / k ** 1.1}[kind]
        x = x + sum(np.sin(ph * k + k * k * .7) * w(k) for k in range(1, n) if f * k < R / 2.2)
    if kind == "disk": x = x + low(rng.normal(size=len(t)), 5000) * .5
    if kind == "hava": x = x + low(rng.normal(size=len(t)), 2500) * .9
    x = low(x, bright); a = {"disk": .008, "boru": .02, "hava": .07, "bip": .01}[kind]
    x = np.tanh(x / np.abs(x).max() * 2.2) * np.minimum(1, t / a) * np.clip((s + .1 - t) / (.05 if kind != "hava" else .1), 0, 1); x = x / np.abs(x).max() * .8
    with wave.open(f"{sys.argv[1]}/{name}.wav", "wb") as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(R); o.writeframes((x * 32767).astype("<i2").tobytes())
