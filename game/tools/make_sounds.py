"""Kumanda sesleri: marş, sinyal, silecek, el freni, düğme, radyo ezgileri. Hepsi burada sıfırdan üretilir.
python -I tools/make_sounds.py audio"""
import sys, wave, numpy as np
R = 22050
rng = np.random.default_rng(5)
def save(n, x, peak=0.8):
    x = x / max(1e-9, np.abs(x).max()) * peak
    with wave.open(f"{sys.argv[1]}/{n}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def T(s): return np.arange(int(s * R)) / R
def low(x, f):
    F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F / (1 + (q / f) ** 4), len(x))
def band(x, a, b): return low(x, b) - low(x, a)
# Marş motoru: dişli vızıltısı, her sıkıştırmada zorlanır.
def crank(s):
    t = T(s); beat = 0.62 + 0.38 * np.sin(TAU * 5.4 * t) ; ph = np.cumsum(TAU * (205 + 34 * np.sin(TAU * 5.4 * t)) / R)
    x = sum(np.sin(ph * k) / k for k in (1, 2, 3, 5)) * beat * 0.5 + band(rng.normal(size=len(t)), 300, 2600) * beat * 1.1
    return x * np.minimum(1, t / 0.03) * np.minimum(1, (s - t) / 0.04)
TAU = np.pi * 2
def catch():
    t = T(0.75); f = 24 + 42 * np.exp(-t * 3.4) + 8; ph = np.cumsum(TAU * f / R)
    x = np.sign(np.sin(ph)) * 0.3 + np.sin(ph) + 0.6 * np.sin(2 * ph + 1) + low(rng.normal(size=len(t)), 500) * 2.2
    return low(x, 900) * np.minimum(1, t / 0.03) * np.exp(-t * 2.2) * 1.8
a = crank(0.75); save("mars", np.concatenate([a * 0.7, catch()]))
a = crank(1.7); save("mars_uzun", np.concatenate([a * 0.7, catch()]))
t = T(1.3); save("mars_yok", np.concatenate([crank(1.3) * np.linspace(1, 0.5, len(t))]), 0.6)
def tick(f, d, s=0.06):
    t = T(s); return np.sin(TAU * f * t) * np.exp(-t * d) + band(rng.normal(size=len(t)), 1500, 7000) * np.exp(-t * d * 2) * 1.5
save("tik", tick(1900, 160), 0.5); save("tak", tick(1300, 150), 0.5); save("dugme", tick(900, 120), 0.6)
t = T(0.5); x = np.zeros(len(t))
for i in range(7):
    k = int((0.03 + i * 0.055) * R); q = tick(1500 + 60 * i, 140); x[k:k + len(q)] += q * (0.6 + 0.06 * i)
save("elfren", x, 0.6)
t = T(0.55); save("silecek", band(rng.normal(size=len(t)), 350, 1500) * np.sin(np.pi * t / 0.55) ** 2 + 0.2 * np.sin(TAU * 140 * t) * np.sin(np.pi * t / 0.55) ** 2, 0.35)
t = T(0.9); save("cam", (np.sin(TAU * 118 * t) + 0.6 * np.sin(TAU * 236 * t) + band(rng.normal(size=len(t)), 200, 1200)) * np.minimum(1, t / 0.05) * np.minimum(1, (0.9 - t) / 0.06), 0.35)
save("loop_ruzgar", (lambda n: n[R // 2:] * 1.0)(low(rng.normal(size=R * 3), 420)), 0.6)
# Radyo: üç kısa, özgün, döngülü parça.
def pluck(f, s, br=0.5):
    n = int(R * s); p = int(R / f); b = rng.uniform(-1, 1, p); out = np.empty(n)
    for i in range(0, n, p):
        m = min(p, n - i); out[i:i + m] = b[:m]; b = 0.996 * ((1 - br) * b + br * np.roll(b, 1))
    return out * np.minimum(1, np.arange(n)[::-1] / (0.02 * R))
def pad(f, s):
    t = T(s); e = np.minimum(1, t / 0.08) * np.minimum(1, (s - t) / 0.08)
    return sum(np.sin(TAU * f * k * (1 + d) * t) / k for k in (1, 2, 3) for d in (-0.002, 0.002)) * e
def lead(f, s):
    t = T(s); v = 1 + 0.006 * np.sin(TAU * 5.6 * t) * np.minimum(1, t / 0.2)
    ph = np.cumsum(TAU * f * v / R); return (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.22 * np.sin(3 * ph)) * np.minimum(1, t / 0.02) * np.minimum(1, (s - t) / 0.05)
def kick():
    t = T(0.22); return np.sin(np.cumsum(TAU * (50 + 110 * np.exp(-t * 32)) / R)) * np.exp(-t * 14)
def dum():
    t = T(0.25); return np.sin(TAU * 92 * t) * np.exp(-t * 15) + 0.2 * low(rng.normal(size=len(t)), 900) * np.exp(-t * 60)
def tekn():
    t = T(0.09); return band(rng.normal(size=len(t)), 1800, 6000) * np.exp(-t * 60) * 2
def hat():
    t = T(0.05); return band(rng.normal(size=len(t)), 5000, 10000) * np.exp(-t * 90) * 1.5
def snare():
    t = T(0.16); return band(rng.normal(size=len(t)), 900, 6000) * np.exp(-t * 24) * 1.6 + np.sin(TAU * 190 * t) * np.exp(-t * 30)
N = lambda m: 440 * 2 ** ((m - 69) / 12)
class Song:
    def __init__(s, bpm, beats): s.b = 60 / bpm; s.x = np.zeros(int(beats * s.b * R))
    def at(s, beat, y, g):
        i = int(beat * s.b * R) % len(s.x); k = min(len(y), len(s.x) - i); s.x[i:i + k] += y[:k] * g
        if k < len(y): s.x[:len(y) - k] += y[k:] * g
# 1: hicaz esintili oyun havası, 2/4 düm tek
s = Song(104, 32); H = [62, 63, 66, 67, 69, 70, 73, 74]
mel = [4, 3, 2, 1, 2, 3, 4, 4, 5, 4, 3, 2, 3, 2, 1, 0, 0, 2, 4, 5, 7, 6, 5, 4, 5, 4, 3, 2, 1, 2, 1, 0]
for i, k in enumerate(mel):
    s.at(i, pluck(N(H[k]), s.b * 1.6), 0.5); s.at(i + 0.5, pluck(N(H[k]), s.b), 0.28)
for i in range(16):
    s.at(i * 2, dum(), 0.9); s.at(i * 2 + 0.5, tekn(), 0.35); s.at(i * 2 + 1, dum(), 0.6); s.at(i * 2 + 1.5, tekn(), 0.45)
    s.at(i * 2, pluck(N([38, 38, 43, 38][i // 4]), s.b * 2, 0.6), 0.5)
save("radyo1", s.x, 0.7)
# 2: gece sürüşü, sentetik
s = Song(96, 32)
for j, (r, ch) in enumerate([(45, (57, 60, 64)), (41, (57, 60, 65)), (48, (55, 60, 64)), (43, (55, 59, 62))] * 2):
    for n in ch: s.at(j * 4, pad(N(n), s.b * 4), 0.11)
    for i in range(8): s.at(j * 4 + i * 0.5, low(np.sign(lead(N(r), s.b * 0.45)), 700), 0.3)
    for i in range(4): s.at(j * 4 + i, kick(), 0.9); s.at(j * 4 + i + 0.5, hat(), 0.25)
    for i in (1, 3): s.at(j * 4 + i, snare(), 0.4)
for b, n, l in [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 2), (4, 72, 1), (5, 74, 1), (6, 69, 2), (8, 76, 1.5), (9.5, 79, .5), (10, 76, 2), (12, 74, 3), (16, 81, 1.5), (17.5, 79, .5), (18, 76, 2), (20, 77, 1), (21, 76, 1), (22, 72, 2), (24, 74, 1), (25, 76, 1), (26, 72, 2), (28, 71, 3)]:
    s.at(b, lead(N(n), l * s.b), 0.2)
save("radyo2", s.x, 0.7)
# 3: ağır, telli türkü havası
s = Song(76, 24); M = [57, 59, 60, 62, 64, 65, 67, 69]
for i, k in enumerate([4, 5, 4, 3, 2, 3, 4, 7, 6, 5, 4, 3, 4, 3, 2, 1, 2, 3, 2, 1, 0, 1, 0, 0]):
    s.at(i, pluck(N(M[k] + 12), s.b * 2.2, 0.4), 0.6); s.at(i + 0.02, pluck(N(M[k]), s.b * 2.2), 0.3)
    s.at(i + 0.66, pluck(N(M[max(0, k - 1)] + 12), s.b * 0.8, 0.4), 0.22)
for i in range(6):
    for n in [(45, 52, 57), (50, 57, 62), (45, 52, 57), (43, 50, 55), (52, 56, 59), (45, 52, 57)][i]:
        s.at(i * 4, pluck(N(n), s.b * 4, 0.6), 0.35); s.at(i * 4 + 2, pluck(N(n), s.b * 2, 0.6), 0.25)
save("radyo3", s.x, 0.7)
# Havalı süspansiyon: hava boşalırken tıslama, sonunda kısa bir oturma sesi.
rng = np.random.default_rng(17); t = T(1.1)
x = band(rng.normal(size=len(t)), 1800, 7500) * np.minimum(1, t * 30) * np.exp(-np.maximum(0, t - .55) * 9) * (1 + .15 * np.sin(2 * np.pi * 11 * t))
x[int(.62 * R):] += low(rng.normal(size=len(t) - int(.62 * R)), 160) * np.exp(-t[:len(t) - int(.62 * R)] * 22) * 6
save("hava", x, 0.55)
