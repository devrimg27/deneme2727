"""Ambulans sireni: gerçek bir elektronik siren kaydından (freesound 223824, CC0) bir uzun dalga ve hızlı dalgalar.
python -I tools/make_siren.py <kayıt.mp3>   (game/ içinden)"""
import sys, subprocess, wave, numpy as np
R = 22050
x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
def pitch(a):
    """Her 5 ms'de ana ses (Hz)."""
    n = 1024; w = np.hanning(n); h = R // 200; o = []
    for i in range(0, len(a) - n, h):
        s = np.abs(np.fft.rfft(a[i:i + n] * w, 8192)); f = np.fft.rfftfreq(8192, 1 / R); k = (f > 450) & (f < 1900); o.append(f[k][s[k].argmax()])
    return np.array(o), h, n // 2
p, h, c = pitch(x)
def trough(a, b):
    i, j = int((a * R - c) / h), int((b * R - c) / h); i = max(i, 0); return (i + p[i:j].argmin()) * h + c
w0, w1 = trough(0.06, 1.0), trough(7.2, 9.0)
y0, y1 = trough(12.35, 12.72), trough(16.2, 16.72)
print("uzun dalga %.2f-%.2f sn, hızlı dalga %.2f-%.2f sn, %.0f-%.0f Hz" % (w0 / R, w1 / R, y0 / R, y1 / R, p[10:-10].min(), p.max()))
F = int(.02 * R)
def join(parts):
    """Parçalar en pes noktalarında, 20 ms'lik geçişle birleşir; son parça başa da aynı geçişle bağlanır."""
    o = np.zeros(sum(b - a for a, b in parts)); at = 0; r = np.linspace(0, 1, 2 * F)
    for a, b in parts:
        g = x[max(a - F, 0):b + F]; g = np.r_[np.zeros(b - a + 2 * F - len(g)), g].copy(); g[:2 * F] *= r; g[-2 * F:] *= 1 - r
        idx = (np.arange(len(g)) + at - F) % len(o); np.add.at(o, idx, g); at += b - a
    return o
o = join([(w0, w1), (y0, y1)])
# Boynuz hoparlör: pes ve tiz gider, ortası parlar, hafif bozulur. Sonra sokağın ilk yankıları. Hepsi döngüseldir, eki duyulmaz.
n = len(o); fr = np.fft.rfftfreq(n, 1 / R)
def filt(a, g): return np.fft.irfft(np.fft.rfft(a) * g, n)
horn = 1 / (1 + (480 / np.maximum(fr, 1)) ** 4) / (1 + (fr / 5200) ** 4) * (1 + .9 * np.exp(-(np.log2(np.maximum(fr, 1) / 2600) / .7) ** 2))
o = np.tanh(o / np.abs(o).max() * 2.2); o = filt(o, horn)
ir = np.zeros(n); ir[0] = 1; g = np.random.default_rng(3)
for d, v in ((.013, .22), (.029, .2), (.047, .15), (.083, .11)): ir[int(d * R)] += v
t = np.arange(int(.5 * R)) / R; ir[:len(t)] += g.normal(0, 1, len(t)) * np.exp(-t / .13) * .012 * (t > .02)
o = filt(o, np.fft.rfft(ir)); o *= .62 / np.abs(o).max()
with wave.open("audio/loop_siren.wav", "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((o * 32767).astype("<i2").tobytes())
