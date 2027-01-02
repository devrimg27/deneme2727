"""Düğün müzikleri: salona giriş ezgisi (yaylı, arp, piyano) ve davul zurnalı halay. Besteler buraya özeldir, sıfırdan üretilir.
python -I tools/make_dugun_ses.py <geçici wav klasörü>  (sonra ffmpeg ile audio/dugun_*.ogg)"""
import sys, wave, numpy as np
R = 32000; TAU = np.pi * 2; rng = np.random.default_rng(21)
T = lambda s: np.arange(int(s * R)) / R
N = lambda m: 440 * 2 ** ((m - 69) / 12)
def low(x, f): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F / (1 + (q / f) ** 4), len(x))
band = lambda x, a, b: low(x, b) - low(x, a)
def room(x, s, k): # salonun yankısı
    n = int(s * R); h = rng.normal(size=n) * np.exp(-np.arange(n) / n * 6.5); h = band(h, 200, 4200); L = len(x); w = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(h, L), L); return x + k * w / np.abs(w).max() * np.abs(x).max()
def save(n, x, peak=.8):
    x = np.tanh(x / np.abs(x).max() * 1.25); x = x / np.abs(x).max() * peak
    with wave.open(f"{sys.argv[1]}/{n}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
class Mix:
    def __init__(s, beats, bpm): s.b = 60 / bpm; s.x = np.zeros(int(beats * s.b * R))
    def put(s, y, at, g=1.0): k = (np.arange(len(y)) + int(at * s.b * R)) % len(s.x); np.add.at(s.x, k, y * g)
# --- Giriş: re majör, ağır 4/4, 16 ölçü
m = Mix(64, 76)
def string(n, d, a=.16):
    t = T(d + .35); f = N(n); y = np.zeros(len(t))
    for det in (-.0032, .0006, .0037):
        ph = np.cumsum(TAU * f * (1 + det) * (1 + .0045 * np.sin(TAU * (5.3 + det * 60) * t + det * 900) * np.minimum(1, t / .5)) / R) + det * 4000
        for k in range(1, 9): y += np.sin(ph * k) / k ** 1.25 * (1 if f * k < 7000 else 0)
    return y * np.minimum(1, t / a) * np.clip((d + .35 - t) / .35, 0, 1) ** 1.3
def harp(n):
    t = T(1.9); f = N(n); return sum(np.sin(TAU * f * k * t * (1 + .0002 * k * k)) * g * np.exp(-t * (2.2 + k * 1.5)) for k, g in ((1, 1), (2, .5), (3, .28), (4, .12), (5, .06))) * np.minimum(1, t / .003)
CH = [(50, 57, 62, 66), (45, 57, 61, 64), (47, 59, 62, 66), (42, 54, 57, 61), (43, 55, 59, 62), (50, 57, 62, 66), (40, 55, 59, 64), (45, 57, 61, 67)]
MEL = [[(78, 2), (76, 1), (74, 1)], [(73, 2), (76, 2)], [(74, 2), (71, 1), (74, 1)], [(73, 3), (69, 1)], [(71, 1.5), (73, .5), (74, 1), (79, 1)], [(78, 2), (74, 2)], [(76, 1.5), (78, .5), (79, 1), (76, 1)], [(73, 1), (74, 1), (76, 2)],
       [(81, 2), (78, 1), (79, 1)], [(81, 1), (79, 1), (76, 2)], [(78, 1.5), (79, .5), (81, 1), (78, 1)], [(76, 1), (73, 1), (69, 2)], [(74, 1), (76, 1), (78, 1), (79, 1)], [(81, 2), (78, 2)], [(79, 1), (78, 1), (76, 1), (73, 1)], [(74, 4)]]
for b in range(16):
    c = CH[b % 8] if b < 15 else CH[0]
    m.put(string(c[0] - 12 if c[0] > 44 else c[0], 4 * m.b, .25), b * 4, .17)
    for n in c[1:]: m.put(string(n, 4 * m.b, .35), b * 4, .055)
    for k in range(8): m.put(harp([c[1], c[2], c[3], c[2] + 12, c[3] + 12, c[2] + 12, c[3], c[2]][k]), b * 4 + k * .5, .17)
    at = b * 4
    for n, d in MEL[b]: m.put(string(n, d * m.b * .96, .09), at, .20); b >= 8 and m.put(string(n - 12, d * m.b * .96, .12), at, .09); at += d
save("dugun_giris", band(room(m.x, 1.9, .34), 60, 9000), .8)
# --- Halay: davul zurna, 4/4, la hüseyni yörüğü (si'si hafif pes)
m = Mix(64, 132)
def tok():
    t = T(.55); return np.sin(np.cumsum(TAU * (58 + 52 * np.exp(-t * 26)) / R)) * np.exp(-t * 8.5) * 1.5 + band(rng.normal(size=len(t)), 90, 900) * np.exp(-t * 34) * .9 + .35 * np.sin(TAU * 117 * t) * np.exp(-t * 13)
def cub(g=1.0): t = T(.12); return (band(rng.normal(size=len(t)), 900, 6000) * np.exp(-t * 62) + .35 * np.sin(TAU * 310 * t) * np.exp(-t * 50)) * g # çubuk
def el(): # alkış
    t = T(.16); y = np.zeros(len(t))
    for i in range(7): k = int(rng.uniform(0, .022) * R); q = np.exp(-t[: len(t) - k] * rng.uniform(70, 120)); y[k:] += band(rng.normal(size=len(t)), 700 + 120 * i, 3300 + 200 * i)[: len(t) - k] * q
    return y
F = np.arange(1, 21)
def zurna(n, d, slide=0.0, orn=False):
    t = T(d); cents = -.28 if n % 12 == 11 else 0.0; f = N(n + cents); vib = .010 * np.sin(TAU * 6.1 * t + 1) * np.clip((t - .12) / .2, 0, 1)
    p = f * (1 + vib) * 2 ** (slide * np.exp(-t * 32) / 12)
    if orn: p = p * np.where((t > .05) & (t < .11), 2 ** (2 / 12), 1) # çarpma
    ph = np.cumsum(TAU * p / R); y = np.zeros(len(t))
    for k in F:
        fr = f * k; g = (1 / (1 + ((fr - 1250) / 520) ** 2) + .8 / (1 + ((fr - 2900) / 700) ** 2) + .12) * (fr < 9000)
        y += np.sin(ph * k + k * .3) * g * (1 + .12 * np.sin(TAU * (3.7 + k) * t))
    y += band(rng.normal(size=len(t)), 2000, 7000) * .12; return y * np.minimum(1, t / .012) * np.clip((t[-1] - t) / .02, 0, 1)
A = [[(81, 1), (81, .5), (83, .5), (84, 1), (83, .5), (81, .5)], [(83, 1), (81, .5), (79, .5), (81, 2)], [(81, .5), (83, .5), (84, .5), (86, .5), (84, 1), (83, .5), (81, .5)], [(83, .5), (81, .5), (79, .5), (78, .5), (76, 2)],
     [(76, .5), (79, .5), (81, .5), (83, .5), (84, 1), (83, .5), (81, .5)], [(83, .5), (84, .5), (83, .5), (81, .5), (79, 1), (81, 1)], [(79, .5), (78, .5), (76, .5), (78, .5), (79, .5), (81, .5), (83, .5), (79, .5)], [(81, 1), (79, .5), (78, .5), (76, 1), (None, 1)]]
B = [[(88, 2), (86, .5), (84, .5), (86, .5), (84, .5)], [(83, 1), (84, .5), (86, .5), (84, 2)], [(86, 1), (84, .5), (83, .5), (84, 1), (83, .5), (81, .5)], [(83, .5), (81, .5), (79, .5), (81, .5), (83, 2)],
     [(84, 1), (84, .5), (86, .5), (88, 1), (86, .5), (84, .5)], [(86, .5), (84, .5), (83, .5), (81, .5), (83, 1), (81, 1)], [(79, .5), (81, .5), (83, .5), (81, .5), (79, .5), (78, .5), (79, .5), (78, .5)], [(76, 1), (81, .5), (79, .5), (81, 1), (None, 1)]]
for b, bar in enumerate(A + B):
    at = b * 4; last = None
    for i, (n, d) in enumerate(bar):
        if n: m.put(zurna(n - 5, d * m.b * .97, 0 if last is None else np.clip(last - n, -2, 2), orn=d >= 1 and i % 2 == 0), at, .30); m.put(zurna(64, d * m.b, 0), at, .05); last = n
        at += d
    for k, g in ((0, 1.0), (1.5, .75), (2, .9), (3, .55 if b % 4 != 3 else 1)) + (((3.5, .8),) if b % 4 == 3 else ()): m.put(tok(), b * 4 + k, g)
    for k in np.arange(.5, 4, .5): m.put(cub(1 if k % 1 else .6), b * 4 + k, .28)
    for k in (3.25, 3.75) if b % 2 else (): m.put(cub(), b * 4 + k, .2)
    for k in (1, 3): m.put(el(), b * 4 + k, .30)
save("dugun_halay", band(room(m.x, 1.1, .16), 45, 9500), .85)
