"""Sarmal kepengin sesi: motor uğultusu, lamaların tıkırtısı, sonda kutuya vuruş. python -I tools/make_kepenk.py audio/kepenk.wav"""
import sys, wave, numpy as np
R = 22050; r = np.random.default_rng(5); T = 1.95; t = np.arange(int(T * R)) / R
def band(x, a, b):
    F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F * (q > a) * np.exp(-(q / b) ** 2), len(x))
sp = np.clip(t / .25, 0, 1) * np.clip((1.75 - t) / .15, 0, 1)
ph = 2 * np.pi * np.cumsum(96 * (.55 + .45 * sp)) / R
x = sum(np.sin(ph * k + k) / k ** .8 for k in range(1, 9)) * .10 * sp
x += band(r.normal(size=len(t)), 150, 900) * .35 * sp
for k in np.arange(.12, 1.7, .047):
    k += r.uniform(-.008, .008); i = int(k * R); n = int(.05 * R); u = np.arange(n) / R; f = r.uniform(900, 1900)
    s = (np.sin(2 * np.pi * f * u) + .7 * np.sin(2 * np.pi * f * 2.63 * u) + r.normal(size=n) * .8) * np.exp(-u * r.uniform(70, 130)) * r.uniform(.12, .3); x[i:i + n] += s[:len(x) - i]
i = int(1.68 * R); u = t[:len(t) - i]; x[i:] += (np.sin(2 * np.pi * 74 * u) * 1.1 + np.sin(2 * np.pi * 410 * u) * .4 + r.normal(size=len(u)) * .5) * np.exp(-u * 26)
e = np.zeros_like(x)
for d, g in ((.031, .3), (.053, .22), (.089, .14)): e[int(d * R):] += x[:-int(d * R)] * g
x = np.tanh((x + e) * 1.3); x *= np.clip((T - t) / .1, 0, 1); x = x / abs(x).max() * .62
with wave.open(sys.argv[1], 'wb') as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(R); o.writeframes((x * 32767).astype('<i2').tobytes())
