"""Motor sesleri: her motor tipi ateşleme sırasından sıfırdan üretilir, üç devirde kusursuz döngü.
python -I tools/make_engines.py audio/motor"""
import sys, wave, os, numpy as np
R = 22050; TAU = np.pi * 2; os.makedirs(sys.argv[1], exist_ok=True)
def save(n, x, peak=.82):
    x = np.tanh(x / np.sqrt(np.mean(x ** 2)) * .30) ; x = x / np.abs(x).max() * peak
    with wave.open(f"{sys.argv[1]}/{n}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
even = lambda n: [(i * 720 / n, 0) for i in range(n)]
# ad: ateşleme (açı, egzoz kolu), kollar [gecikme ms, tını Hz, güç], patlama sertliği, mekanik gürültü, ek
E = {
 "i3": (even(3), [(0, 150, 1)], 1.0, .20, {"hum": .25}),
 "i4": (even(4), [(0, 190, 1)], .9, .16, {}),
 "i4eski": ([(0, 0), (180, 1), (360, 1), (540, 0)], [(0, 130, 1), (1.4, 175, .8)], 1.1, .42, {"tap": .5}),
 "hava": ([(0, 0), (180, 1), (360, 0), (540, 1)], [(0, 210, 1), (2.6, 320, .55)], 1.3, .5, {"tap": .8, "fan": .22}),
 "i4t": (even(4), [(0, 165, 1)], .75, .14, {"turbo": .30}),
 "i5": (even(5), [(0, 175, 1), (0, 420, .3)], 1.0, .18, {"turbo": .12}),
 "v6": ([(i * 120, i % 2) for i in range(6)], [(0, 160, 1), (1.1, 210, .72)], .85, .14, {}),
 "i6": (even(6), [(0, 230, 1)], .7, .12, {"turbo": .16}),
 "v8": ([(a * 90, b) for a, b in enumerate([0, 1, 0, 0, 1, 0, 1, 1])], [(0, 95, 1), (2.2, 125, .85)], 1.25, .10, {}),
 "v10": ([(i * 72, i % 2) for i in range(10)], [(0, 300, 1), (.5, 380, .8)], .8, .12, {}),
 "v12": ([(i * 60, i % 2) for i in range(12)], [(0, 340, 1), (.3, 460, .85)], .6, .10, {"hum": .2}),
 # Özel motor paketi
 "fisek": (even(4), [(0, 215, 1), (.35, 520, .45)], 1.15, .14, {"turbo": .55}),
 "boga": ([(a * 90, b) for a, b in enumerate([0, 1, 0, 0, 1, 0, 1, 1])], [(0, 80, 1), (2.6, 112, .95)], 1.5, .14, {"blower": .5}),
 "anka": ([(i * 60, i % 2) for i in range(12)], [(0, 300, 1), (.45, 520, .95)], .9, .10, {"turbo": .22, "hum": .15}),
 "dizel": (even(4), [(0, 105, 1)], 1.0, .35, {"knock": 1.1, "turbo": .10}),
}
RPM = {"dizel": (850, 2000, 3800)}
for name, (fire, pipes, hard, mech, ex) in E.items():
    rng = np.random.default_rng(abs(hash(name)) % 1 + sum(map(ord, name))); cyl = rng.uniform(.86, 1.12, len(fire))
    for li, rpm in enumerate(RPM.get(name, (950, 2800, 5600))):
        cyc = 120 / rpm; n = max(8, round(1.1 / cyc)); N = int(round(n * cyc * R)); T = N / n    # n tam çevrim
        t = np.arange(N) / R; f = np.fft.rfftfreq(N, 1 / R); out = np.zeros(len(f), complex)
        jit = .10 if li == 0 else .04
        for pi, (delay, tone, gain) in enumerate(pipes):
            x = np.zeros(N)
            for c in range(n):
                for k, (a, b) in enumerate(fire):
                    if b != pi % 2 and len(set(q[1] for q in fire)) > 1: continue
                    p = (c + a / 720) * T + rng.normal() * jit * T * .02; i = int(p) % N; q = p - int(p); s = cyl[k] * rng.uniform(1 - jit, 1 + jit)
                    x[i] += s * (1 - q); x[(i + 1) % N] += s * q
            X = np.fft.rfft(x)
            # Egzoz darbesi: hızlı açılan supap + borunun tınıları
            w = TAU * f; tau = .0011 / hard * (1.4 - .3 * li); H = 1 / (1 + 1j * w * tau) ** 2 * (1j * w * .004) / (1 + 1j * w * .004)
            for m, q, g in ((1, 5, 1.6), (2.05, 6, .9), (3.1, 7, .55), (4.4, 8, .35), (6.3, 9, .22)):
                f0 = tone * m * (1 + .12 * li); H = H * (1 + g / (1 + 1j * q * (f / f0 - f0 / np.maximum(f, 1e-3))))
            out += X * H * gain * np.exp(-1j * w * delay / 1000)
        x = np.fft.irfft(out, N); x /= np.sqrt(np.mean(x ** 2))
        def noise(lo, hi):
            q = np.fft.rfft(rng.normal(size=N)) * (f > lo) * (f < hi) / (1 + (f / hi) ** 2); q = np.fft.irfft(q, N); return q / np.sqrt(np.mean(q ** 2) + 1e-12)
        gate = np.zeros(N)
        for c in range(n):
            for k, (a, b) in enumerate(fire): gate[int((c + a / 720) * T) % N] += cyl[k]
        def env(ms): e = np.fft.irfft(np.fft.rfft(gate) / (1 + 1j * TAU * f * ms / 1000), N); return np.clip(e / e.max(), 0, None)
        x += noise(400, 3200) * env(3.5) * mech * 1.4 + noise(150, 1400) * mech * .35
        if "tap" in ex:   # supap tıkırtısı
            x += noise(2200, 6500) * env(.7) ** 1.5 * ex["tap"] * 1.6
        if "knock" in ex: x += noise(1400, 4200) * env(1.1) ** 1.2 * ex["knock"] * 2.0 + np.sin(TAU * round(900 * N / R) * R / N * t) * env(1.6) * .5
        hz = lambda v: round(v * N / R) * R / N
        if "fan" in ex: x += sum(np.sin(TAU * hz(rpm / 60 * 11 * m) * t + m) / m for m in (1, 2)) * ex["fan"]
        if "turbo" in ex: x += (np.sin(TAU * hz(2600 + 1700 * li) * t + .6 * np.sin(TAU * hz(9) * t)) * .5 + noise(2500 + 1500 * li, 5200 + 1700 * li) * .6) * ex["turbo"] * (.15 + .5 * li)
        if "blower" in ex: x += sum(np.sin(TAU * hz(rpm / 60 * 2.1 * 6 * k) * t + k) / k for k in (1, 2, 3)) * ex["blower"] * (.3 + .35 * li)   # kompresör vınlaması
        if "hum" in ex: x += np.sin(TAU * hz(rpm / 60 * 1.5) * t) * ex["hum"]
        save(f"{name}_{li}", x)
# Gaz kesince egzozdan patlama
rng = np.random.default_rng(3)
for i in range(3):
    t = np.arange(int(.32 * R)) / R; x = rng.normal(size=len(t)) * np.exp(-t * 38); X = np.fft.rfft(x); f = np.fft.rfftfreq(len(t), 1 / R)
    x = np.fft.irfft(X / (1 + (f / (900 + 500 * i)) ** 2), len(t)) * 3 + np.sin(TAU * (95 - 12 * i) * t * np.exp(-t * 4)) * np.exp(-t * 26) * 1.2; save(f"pat{i}", x * np.minimum(1, t / .0008))
