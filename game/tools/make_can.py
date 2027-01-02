"""Kilise çanı: tunç çanın kısmi sesleri toplanarak üretilir. python -I tools/make_can.py audio/can.wav"""
import sys, wave, numpy as np
R = 32000; n = int(R * 6.5); t = np.arange(n) / R; f = 262.0; rs = np.random.RandomState(3); y = np.zeros(n)
# oran, güç, sönme süresi (sn): uğultu, asıl, küçük üçlü, beşli, tepe ses ve üstleri; her ses ikizdir, hafif dalgalanır
for k, a, d in ((.5, .55, 5.2), (1.0, .75, 3.4), (1.19, .62, 2.6), (1.5, .30, 1.8), (2.0, .85, 1.7), (2.51, .34, 1.0), (2.66, .25, .9), (3.01, .36, .75), (4.17, .28, .5), (5.43, .18, .32), (6.79, .12, .2), (8.21, .08, .13)):
    for s in (-1, 1): y += a * .5 * np.sin(2 * np.pi * (f * k + s * (.22 + .18 * k)) * t + rs.uniform(0, 6.28)) * np.exp(-t / d * 1.15)
y += rs.normal(0, .5, n) * np.exp(-t / .006) + .4 * np.sin(2 * np.pi * 1900 * t) * np.exp(-t / .02)   # tokmağın vuruşu
e = np.zeros(n)   # açık alanda üç dört yansıma
for q, a in ((.083, .22), (.147, .16), (.231, .11), (.34, .07)): k = int(q * R); e[k:] += y[:n - k] * a
y = (y + e) * np.minimum(1, t / .0015) * np.clip((6.5 - t) / 1.2, 0, 1); y = y / np.abs(y).max() * .9
w = wave.open(sys.argv[1], "wb"); w.setparams((1, 2, R, n, "NONE", "")); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()
