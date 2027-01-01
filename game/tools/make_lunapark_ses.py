"""Lunaparkın sesleri: özgün atlıkarınca valsi, mantar tabancası, teneke, balon, tokuşma, gıcırtı. Hepsi sıfırdan üretilir.
python -I tools/make_lunapark_ses.py <geçici wav klasörü>  (sonra ffmpeg ile audio/lunapark/*.ogg)"""
import sys, wave, numpy as np
R = 32000; TAU = np.pi * 2; rng = np.random.default_rng(9)
T = lambda s: np.arange(int(s * R)) / R
def save(n, x, peak=.8):
    x = x / max(1e-9, np.abs(x).max()) * peak
    with wave.open(f"{sys.argv[1]}/{n}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def low(x, f): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F / (1 + (q / f) ** 4), len(x))
band = lambda x, a, b: low(x, b) - low(x, a)
N = lambda m: 440 * 2 ** ((m - 69) / 12)
# --- Vals: borulu org. Sol majör, 3/4, 32 ölçü; ezgi buraya özeldir.
BEAT = 60 / 176; L = int(32 * 3 * BEAT * R); mix = np.zeros(L)
def put(x, at, g):
    i = int(at * BEAT * R) % L; k = np.arange(len(x)) + i; np.add.at(mix, k % L, x * g)
def pipe(m, b, br=1.0):
    t = T(b * BEAT); f = N(m); e = np.minimum(1, t / .018) * np.minimum(1, (t[-1] - t) / .03).clip(0); v = 1 + .004 * np.sin(TAU * 6.2 * t)
    ph = np.cumsum(TAU * f * v / R); return e * (np.sin(ph) + .42 * np.sin(2 * ph) + .3 * br * np.sin(3 * ph) + .16 * br * np.sin(4 * ph) + .1 * br * np.sin(6 * ph) + .05 * band(rng.normal(size=len(t)), 1500, 5000))
def bell(m):
    t = T(.9); f = N(m); return sum(np.sin(TAU * f * k * t) * a * np.exp(-t * d) for k, a, d in ((1, 1, 5), (2.76, .5, 9), (5.4, .25, 16)))
G, D7, C, Am, Em, A7 = (43, (59, 62, 67)), (38, (60, 62, 66)), (48, (60, 64, 67)), (45, (57, 60, 64)), (40, (59, 64, 67)), (45, (61, 64, 67))
ch = [G, G, D7, D7, D7, D7, G, G, G, G, C, C, D7, D7, G, G, Em, Em, Am, Am, D7, D7, G, G, C, C, G, Em, A7, D7, G, G]
mel = [[(74, 2), (71, 1)], [(67, 1), (71, 1), (74, 1)], [(72, 2), (69, 1)], [(66, 1), (69, 1), (72, 1)], [(76, 1), (74, 1), (72, 1)], [(74, 1), (72, 1), (69, 1)], [(71, 1), (74, 1), (79, 1)], [(79, 2), (None, 1)],
       [(83, 2), (79, 1)], [(74, 1), (79, 1), (83, 1)], [(84, 2), (79, 1)], [(76, 1), (79, 1), (84, 1)], [(83, .5), (81, .5), (78, 1), (74, 1)], [(81, 1), (78, 1), (76, 1)], [(79, 2), (74, 1)], [(79, 2), (None, 1)],
       [(76, 1.5), (78, .5), (79, 1)], [(83, 2), (79, 1)], [(81, 1.5), (79, .5), (76, 1)], [(72, 2), (76, 1)], [(78, 1), (76, 1), (74, 1)], [(81, 1), (79, 1), (78, 1)], [(79, 1), (78, 1), (79, 1)], [(83, 2), (None, 1)],
       [(84, 1), (83, 1), (81, 1)], [(79, 1), (76, 1), (72, 1)], [(74, 1), (79, 1), (83, 1)], [(81, 1), (79, 1), (76, 1)], [(79, .5), (81, .5), (79, 1), (73, 1)], [(74, 1), (78, 1), (81, 1)], [(79, 1), (83, 1), (79, 1)], [(67, 2), (None, 1)]]
for b in range(32):
    r, c = ch[b]; put(pipe(r, .9, .5), b * 3, .8)
    for k in (1, 2): [put(pipe(n, .45, .6), b * 3 + k, .22) for n in c]; n = T(.05); put(band(rng.normal(size=len(n)), 3000, 9000) * np.exp(-n * 90), b * 3 + k, .16)
    n = T(.16); put(np.sin(np.cumsum(TAU * (55 + 60 * np.exp(-n * 40)) / R)) * np.exp(-n * 22), b * 3, .9)
    at = b * 3
    for m, d in mel[b]:
        if m: put(pipe(m, d * .94), at, .62); b >= 16 and put(bell(m + 12), at, .14)
        at += d
# açık havada hoparlör: dipsiz, hafif yankılı
x = band(mix, 170, 5200); d = int(.09 * R); save("vals", x + .22 * np.roll(x, d) + .1 * np.roll(x, 2 * d), .8)
t = T(.22); save("mantar", np.sin(np.cumsum(TAU * (190 + 900 * np.exp(-t * 90)) / R)) * np.exp(-t * 34) + band(rng.normal(size=len(t)), 500, 6000) * np.exp(-t * 60) * 1.6)
for i in range(3):
    t = T(.7); x = np.zeros(len(t))
    for at, g in ((0, 1), (.16 + i * .03, .5), (.3 + i * .05, .3), (.38 + i * .06, .15)):
        k = int(at * R); q = T(.3); y = sum(np.sin(TAU * f * (1 + i * .04) * q + p) * a * np.exp(-q * dd) for f, a, dd, p in ((1180, 1, 26, 0), (1930, .8, 30, 1), (2870, .7, 38, 2), (4310, .5, 50, 3), (620, .5, 30, 0))) + band(rng.normal(size=len(q)), 1500, 9000) * np.exp(-q * 90) * 1.5
        y = y[:len(x) - k]; x[k:k + len(y)] += y * g
    save(f"teneke{i}", x, .7)
t = T(.16); save("balon", band(rng.normal(size=len(t)), 200, 9000) * np.exp(-t * 55) * 2 + np.sin(TAU * 240 * t) * np.exp(-t * 40))
for i in range(2): t = T(.4); save(f"tokus{i}", np.sin(np.cumsum(TAU * (62 + 14 * i + 70 * np.exp(-t * 30)) / R)) * np.exp(-t * 13) + band(rng.normal(size=len(t)), 120, 1300) * np.exp(-t * 26) * 1.4 + .12 * np.sin(TAU * 830 * t) * np.exp(-t * 18))
t = T(2.2); f = 310 + 60 * np.sin(TAU * .45 * t); ph = np.cumsum(TAU * f / R); save("gicirti", band((np.sign(np.sin(ph)) * .5 + np.sin(2.01 * ph)) * (rng.normal(size=len(t)) * .25 + 1), 400, 3200) * np.sin(np.pi * t / 2.2) ** 2 * (.6 + .4 * np.sin(TAU * 17 * t)), .35)
t = T(3.0); ph = np.cumsum(TAU * (58 + 2 * np.sin(TAU * t * 2 / 3)) / R); x = sum(np.sin(ph * k + k) / k for k in (1, 2, 3, 5, 8)) + band(rng.normal(size=len(t)), 200, 1500) * .5; k = int(.3 * R); w = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k] * w + x[-k:] * (1 - w); save("vinlama", y, .5)
