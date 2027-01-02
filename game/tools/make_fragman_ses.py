"""Fragman müziği: baştan sona burada üretilen özgün bir parça (re minör, 96 vuruş). Bölümler Fragman.SHOTS süreleriyle eştir.
python -I tools/make_fragman_ses.py audio/fragman.ogg"""
import sys, wave, subprocess, os, numpy as np
R = 32000; B = 0.625; BAR = 2.5; LEN = 90.0; TAU = 2 * np.pi
rng = np.random.default_rng(1974); out = np.zeros((int(LEN * R), 2)); wet = np.zeros(int(LEN * R))
T = lambda s: np.arange(int(s * R)) / R
N = lambda m: 440 * 2 ** ((m - 69) / 12)
def low(x, f):
    F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F / (1 + (q / f) ** 4), len(x))
def put(at, y, g=1.0, pan=0.0, rev=0.3):
    i = int(at * R); n = min(len(y), len(out) - i)
    if n <= 0: return
    out[i:i + n, 0] += y[:n] * g * (1 - max(pan, 0)); out[i:i + n, 1] += y[:n] * g * (1 + min(pan, 0)); wet[i:i + n] += y[:n] * g * rev
def piano(m, s=3.0, v=1.0):
    t = T(s); f = N(m); y = sum(np.sin(TAU * f * k * np.sqrt(1 + 4e-4 * k * k) * t) * np.exp(-t * (0.9 + 0.55 * k) * (f / 260) ** .4) * v ** (k * .35) / k ** 1.25 for k in range(1, 9) if f * k < R / 2.3)
    return y * np.minimum(1, t / .004) * np.minimum(1, (s - t) / .2) * .5 * v
def strings(m, s, v=1.0, att=.5):
    t = T(s); f = N(m); y = 0
    for d in (-.0035, -.0012, .0014, .004):
        ph = np.cumsum(TAU * f * (1 + d + .0035 * np.sin(TAU * (5.1 + d * 90) * t + d * 999)) / R); y = y + sum(np.sin(ph * k) / k for k in range(1, 9))
    return low(y, 900 + 1700 * v) * np.minimum(1, t / att) * np.minimum(1, (s - t) / .6) * .12 * v
def boom(v=1.0):
    t = T(2.2); return (np.sin(np.cumsum(TAU * (36 + 60 * np.exp(-t * 18)) / R)) * np.exp(-t * 2.4) + low(rng.normal(size=len(t)), 300) * np.exp(-t * 9) * 3) * v
def tom(f, v=1.0):
    t = T(.7); return (np.sin(np.cumsum(TAU * (f + f * .8 * np.exp(-t * 26)) / R)) * np.exp(-t * 7) + low(rng.normal(size=len(t)), 1400) * np.exp(-t * 45)) * v
def tick(v=1.0):
    t = T(.08); n = rng.normal(size=len(t)); return (n - low(n, 3500)) * np.exp(-t * 70) * v * .4
def rise(s):
    t = T(s); n = rng.normal(size=len(t)); return sum(low(n, 300 * 2 ** (k * .9)) * np.clip((t / s) * 6 - k, 0, 1) for k in range(6)) * (t / s) ** 2 * .5
# akorlar: Dm, B♭, F, C / gerilimde Dm, B♭, Gm, A
Dm, Bb, F, C, Gm, A = (38, [62, 65, 69]), (34, [62, 65, 70]), (41, [60, 65, 69]), (36, [60, 64, 67]), (31, [62, 67, 70]), (33, [61, 64, 69])
mel = [74, 72, 69, 65, 67, 69, 65, 62]
def chord(at, c, s, v, hi=0):
    put(at, strings(c[0], s, v), .9); put(at, strings(c[0] + 12, s, v), .6)
    for i, m in enumerate(c[1]): put(at, strings(m + hi, s, v), .6, (i - 1) * .5)
def arp(at, c, v):
    for i, k in enumerate([0, 1, 2, 1]): put(at + i * B, piano([c[0] + 12, *c[1]][k if i else 0] if i else c[0] + 12, 2.4, v), .8, .2 * (i - 1.5))
put(0, boom(.5), .7); put(0, strings(38, 5.6, .4, 2), .8)
# 5-25: yalnız piyano ve ezgi; ihanet planında akor kararır
for b, c in enumerate([Dm, Bb, F, Gm, A, Bb, Gm, A]):
    at = 5 + b * BAR; arp(at, c, .5); put(at, piano(mel[b], 3.5, .75), .9)
    if b >= 3: chord(at, c, BAR + .5, .35)
put(12.5, boom(.8), .8)
# 25-32.5: bugün, yaylılar açılır
for b, c in enumerate([Dm, Bb, F]):
    at = 25 + b * BAR; arp(at, c, .7); chord(at, c, BAR + .6, .6); put(at, piano([74, 77, 81][b], 3, .9), .9); put(at + 2 * B, piano([72, 74, 79][b], 2.4, .8), .7)
# 32.5-42.5: dört yer, her vuruşta davul başlar
for b, c in enumerate([Dm, Bb, F, C]):
    at = 32.5 + b * BAR; put(at, boom(.8), .8); chord(at, c, BAR + .4, .75, 0 if b < 2 else 0); arp(at, c, .8)
    for i in range(8): put(at + i * B / 2, tick(.5 + .4 * (i % 2 == 0)), .8, .3)
# 42.5-50: Tayfun, karanlık
put(41.0, rise(1.5), .5); put(42.5, boom(1.1), 1)
for b, c in enumerate([Dm, Gm, A]):
    at = 42.5 + b * BAR; chord(at, c, BAR + .5, .7); put(at, strings(26 + (b == 1) * 5 + (b == 2) * 7 , BAR + .3, .9), .8)
    for i in range(4): put(at + i * B, tom(62 if i % 2 == 0 else 52, .6), .7)
put(48.5, rise(1.5), .8)
# 50-60: tam gaz
for b, c in enumerate([Dm, Bb, F, C]):
    at = 50 + b * BAR; put(at, boom(1.2), 1); chord(at, c, BAR + .3, 1.0, 12 if b > 1 else 0); chord(at, c, BAR + .3, .9)
    for i in range(16):
        k = at + i * B / 4; put(k, strings([c[0] + 24, c[1][1], c[1][2], c[1][1]][i % 4], .17, 1.1, .01), 1.5, .3 * (-1) ** i)
        if i in (0, 3, 6, 8, 11, 14): put(k, tom(74 if i % 8 else 56, .9), .8, -.2)
        put(k, tick(.6), .8, .4)
    for i, m in enumerate([[74, 77, 76, 74], [77, 81, 79, 77], [81, 84, 82, 81], [79, 76, 79, 81]][b]): put(at + i * B, strings(m, B + .15, 1.1, .05), 1.1)
# 60-67.5: ansızın sessizlik, piyano
put(60, boom(1.2), .9)
for b, c in enumerate([Dm, Bb, F]):
    at = 60 + b * BAR; arp(at, c, .45); put(at + (.6 if b == 0 else 0), piano(mel[b] , 3.6, .7), .9); chord(at, c, BAR + .5, .25)
# 67.5-75: Yadigâr, yeniden yükseliş
put(72.4, rise(2.6), 1.0)
for b, c in enumerate([Bb, C, A]):
    at = 67.5 + b * BAR; chord(at, c, BAR + .5, .5 + .25 * b); arp(at, c, .7)
    for i in range(4 * (b + 1)): put(at + i * BAR / (4 * (b + 1)), tom(58, .3 + .25 * b), .7)
# 75: isim, büyük vuruş ve sönüş
put(75, boom(1.6), 1.2)
for k in (0, .02): put(75 + k, tom(48, 1.3), 1)
for b, c in enumerate([Dm, Bb, F, C, Dm]):
    at = 75 + b * BAR; v = 1.05 - b * .19; chord(at, c, BAR + .7 if b < 4 else 4.6, v, 0); arp(at, c, .8 - b * .1) if b < 4 else put(at, piano(50, 4.6, .6), .9); put(at, piano([74, 77, 81, 79, 74][b], 4, .9 - b * .1), .9)
# salon yankısı
n = T(2.4); imp = [low(rng.normal(size=len(n)), 4200) * np.exp(-n * 2.6) for _ in range(2)]
for c in range(2):
    k = len(wet) + len(n); out[:, c] += np.fft.irfft(np.fft.rfft(wet, k) * np.fft.rfft(imp[c], k), k)[:len(wet)] * .035
x = np.tanh(out / np.percentile(np.abs(out), 99.7) * .85); x[-R:] *= np.linspace(1, 0, R)[:, None]
w = sys.argv[1] + ".wav"
with wave.open(w, "wb") as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(R); f.writeframes((x * 30000).astype("<i2").tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "3", sys.argv[1]], check=True); os.remove(w)
for a in range(0, 90, 5): print(a, round(float(np.sqrt((x[a * R:(a + 5) * R] ** 2).mean())), 3), end="  ")
