"""Haritanın batısı: virajlı yayla yolu, çam ormanlı dağ ve tepedeki köy. Yükseklik haritası, yer türleri, biçim ve ağaç yerleri birlikte çıkar.
Sonuna "doruk" yazılırsa kuzeydoğudaki Doruk: yolu kuzeye çıkar, tepede dağ evi vardır. Burada batıya çıkıyormuş gibi kurulur, yazarken döndürülür
(models/sehir/doruk.glb, doruk_u.glb, doruk_yer.png, doruk_boy.png, scripts/doruk_data.gd).
python -I tools/make_dag.py <doku klasörü>  ->  models/sehir/dag.glb, dag.jpg, dag_n.jpg, dag_yer.png, dag_boy.png, ladin.glb, ladin_u.glb, scripts/dag_data.gd
Dokular: Poly Haven (CC0)."""
import json, math, random, struct, sys, numpy as np
from PIL import Image
R = random.Random(77); NR = np.random.RandomState(5); V = lambda *a: np.array(a, float)
DORUK = "doruk" in sys.argv; AX = 826   # Doruk yolunun şehirden çıktığı sokağın x'i
SUN = V(.46, .72, .52) if DORUK else V(-.52, .72, .46); SUN /= np.linalg.norm(SUN)
CIM, KAYA, TOPRAK, TAS, TAHTA, KUTUK, PADAVRA, ASF, SIVA = range(9); CAM_, DUZ = 20, 21
X0, Z0, X1, Z1 = -880, -400, -280, 100; HW = 3.9
if DORUK: X0, Z0, X1, Z1 = -894, -300, -294, 250
W, H = X1 - X0, Z1 - Z0; VR = 30 if DORUK else 42   # tepedeki düzlüğün yarıçapı

# === Yol: köşeleri yuvarlatılmış çizgi ===
K = [(-254, -28, 0), (-352, -28, 60), (-440, 26, 60), (-548, 48, 40), (-606, 20, 21), (-560, -22, 21), (-470, -36, 90), (-384, -62, 30), (-352, -102, 20), (-392, -134, 22), (-500, -118, 120), (-590, -112, 50), (-650, -140, 21), (-622, -186, 21), (-520, -184, 120), (-430, -204, 40), (-392, -242, 21), (-428, -284, 24), (-540, -262, 110), (-640, -282, 90), (-716, -262, 60), (-762, -222, 0)]
if DORUK: K = [(-184, 0, 0), (-352, 0, 70), (-455, 105, 60), (-600, 150, 90), (-745, 178, 50), (-806, 132, 24), (-772, 84, 24), (-620, 84, 80), (-520, 52, 30), (-505, 2, 22), (-556, -22, 22), (-680, 2, 70), (-780, 22, 24), (-822, -18, 24), (-792, -66, 24), (-690, -62, 60), (-560, -86, 50), (-478, -100, 22), (-452, -146, 22), (-496, -176, 24), (-590, -166, 60), (-668, -186, 0)]
def fillet(K):
    P = [V(*K[0][:2])]
    for i in range(1, len(K) - 1):
        a, b, c = V(*K[i - 1][:2]), V(*K[i][:2]), V(*K[i + 1][:2]); r = K[i][2]; u = (a - b) / np.linalg.norm(a - b); v = (c - b) / np.linalg.norm(c - b)
        h = math.acos(np.clip(u @ v, -1, 1)) / 2; t = r / math.tan(h); m = b + (u + v) / np.linalg.norm(u + v) * r / math.sin(h); p, q = b + u * t, b + v * t
        room = min(np.linalg.norm(a - b), np.linalg.norm(c - b)); assert t < room, (i, t, room)
        a0 = math.atan2(*(p - m)[::-1]); a1 = math.atan2(*(q - m)[::-1]); d = (a1 - a0 + math.pi) % math.tau - math.pi; n = max(3, int(abs(d) * r / 1.5))
        P += [m + r * V(math.cos(a0 + d * k / n), math.sin(a0 + d * k / n)) for k in range(n + 1)]
    return np.array(P + [V(*K[-1][:2])])
raw = fillet(K); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(raw, axis=0), axis=1))]
LEN = L[-1]; SS = np.arange(0, LEN, 2.0); P = np.stack([np.interp(SS, L, raw[:, k]) for k in (0, 1)], 1)
k = np.ones(5) / 5
P = np.stack([np.convolve(np.pad(P[:, i], 2, "edge"), k, "valid") for i in (0, 1)], 1); N = len(P)
T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; RT = np.stack([-T[:, 1], T[:, 0]], 1)   # sağ yan (x,z)
turn = np.abs(np.gradient(np.unwrap(np.arctan2(T[:, 1], T[:, 0])), 2.0))   # eğrilik 1/m
# Eğim: düzlükte yüzde altı, keskin virajda üç, üçüncü bacakta yüzde on üçe varan dik rampa.
g = np.where(turn > .03, .03, .066); i3 = np.argmin(np.hypot(P[:, 0] + (610 if DORUK else 490), P[:, 1] + (-10 if DORUK else 119))); g[i3 - 45:i3 + 35] = .145 if DORUK else .135; g[:64 if DORUK else 50] = 0; g[-(24 if DORUK else 45):] = 0
if DORUK: g = np.where((g > .06) & (g < .07), .078, g)
i5 = np.argmin(np.hypot(P[:, 0] + (700 if DORUK else 560), P[:, 1] + (62 if DORUK else 184))); g[i5 - 20:i5 + 25] = .1
w = np.exp(-np.linspace(-2.2, 2.2, 31) ** 2); g = np.convolve(np.pad(g, 15, "edge"), w / w.sum(), "valid"); hR = np.cumsum(g) * 2.0; hR -= hR[0]
TOP = hR[-1]; VX, VZ = (-676.0, -190.0) if DORUK else (-766.0, -214.0)
print("viraj yerleri", [round(float(turn[c - 14:c + 14].max()), 3) for c in (92, int(N * .30), int(N * .535), int(N * .80))] if DORUK else ""); print("yol %.0f m, tepe %.1f m, en dik %%%.1f, en dar viraj %.0f m" % (LEN, TOP, g.max() * 100, 1 / turn.max()))

# === Yükseklik haritası (1 m) ===
def noise(seed, cell):
    r = np.random.RandomState(seed); gy, gx = H // cell + 3, W // cell + 3; a = r.rand(gy, gx); y, x = np.mgrid[0:H + 1, 0:W + 1] / cell; iy, ix = y.astype(int), x.astype(int); fy, fx = y - iy, x - ix; fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (a[iy, ix] * (1 - fx) + a[iy, ix + 1] * fx) * (1 - fy) + (a[iy + 1, ix] * (1 - fx) + a[iy + 1, ix + 1] * fx) * fy
GX, GZ = np.meshgrid(np.arange(W + 1) + X0, np.arange(H + 1) + Z0); D = np.full(GX.shape, 1e9); NI = np.zeros(GX.shape, int); num = np.zeros(GX.shape); den = np.zeros(GX.shape)
for i in range(N):
    d2 = (GX - P[i, 0]) ** 2 + (GZ - P[i, 1]) ** 2; m = d2 < D; D[m] = d2[m]; NI[m] = i
    if i % 2 == 0: ww = 1 / (d2 + 30.0) ** 2; num += ww * hR[i]; den += ww
D = np.sqrt(D); roadh = hR[NI]; soft = num / den; fb = (noise(31 if DORUK else 1, 90) - .5) * 26 + (noise(2, 38) - .5) * 11 + (noise(3, 15) - .5) * 4.2
vd = np.hypot(GX - VX, GZ - VZ); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
# Yoldan uzaklaştıkça dağ kendi biçimini alır; köyün arkasında zirveye doğru yükselir, güneyde denize, doğuda şehre iner.
wob = (noise(8, 70) - .5) * 64 + (noise(9, 27) - .5) * 20; back = 44 * ss(70, 210, vd) * ss(-690, -820, GX) + 46 * ss(-305, -395, GZ)
if DORUK: back = 74 * np.exp(-(((GX + 768) / 62) ** 2 + ((GZ + 214) / 46) ** 2)) + 30 * np.exp(-(((GX + 640) / 90) ** 2 + ((GZ + 262) / 30) ** 2)) * ss(36, 70, vd)   # dağ evinin arkasındaki sivri doruk
ht = soft + (fb + back) * ss(14, 62, D)
low = ss(X1 - 14, X1 - 95, GX + wob * ss(X1 - 6, X1 - 40, GX)) * (1 if DORUK else ss(Z1 - 2, Z1 - 52, GZ)); near = 1 - ss(HW + 1.5, 22, D); ht = ht * (low * (1 - near) + near) - .3 * (1 - low)
flat = ss(VR + 18, VR - 8, vd); ht = ht * (1 - flat) + (TOP + (noise(4, 24) - .5) * .5 * ss(10, 30, vd)) * flat
ditch = -.35 * np.exp(-((D - 6.4) / .8) ** 2)   # yol kenarı hendeği
m = ss(HW + 2.0, 11.0, D); ht = np.where(D < 11.5, (roadh - .02 * D / HW) * (1 - m) + ht * m, ht) + ditch * (vd > VR + 4)
ht = np.maximum(ht, .1)
# Batı, kuzey kenarında kesik durmasın: aşağı döner.
kiyi = np.minimum(GX - X0, GZ - Z0)
if DORUK: kiyi = np.minimum(kiyi, Z1 - GZ)
ht = ht * ss(0, 46, kiyi + wob * .8 * ss(0, 22, kiyi)) - 1.0 * (1 - ss(0, 14, kiyi))
def hat(x, z):
    x = np.clip(np.asarray(x, float) - X0, 0, W - .001); z = np.clip(np.asarray(z, float) - Z0, 0, H - .001); i, j = x.astype(int), z.astype(int); u, v = x - i, z - j
    return (ht[j, i] * (1 - u) + ht[j, i + 1] * u) * (1 - v) + (ht[j + 1, i] * (1 - u) + ht[j + 1, i + 1] * u) * v
GYz, GYx = np.gradient(ht); slope = np.hypot(GYx, GYz)

# === Yer türü (2 nokta/m): 0 asfalt, 3 toprak, 2 engel, 255 şehir ===
PX = 2; QX, QZ = np.meshgrid((np.arange(W * PX) + .5) / PX + X0, (np.arange(H * PX) + .5) / PX + Z0)
d = np.full(QX.shape, 1e9, "f4"); ni = np.zeros(QX.shape, "i4")
for i in range(0, N):
    a = [int(np.clip((P[i, k] - o + e) * PX, 0, n)) for k, o, n in ((0, X0, QX.shape[1]), (1, Z0, QX.shape[0])) for e in (-16, 16)]; s = np.s_[a[2]:a[3], a[0]:a[1]]; q = np.hypot(QX[s] - P[i, 0], QZ[s] - P[i, 1]); m = q < d[s]; d[s][m] = q[m]; ni[s][m] = i
side = (QX - P[ni, 0]) * RT[ni, 0] + (QZ - P[ni, 1]) * RT[ni, 1]   # artı: çıkarken sağ
G = np.full(QX.shape, 2, "u1"); G[d < 5.6] = 3; G[d < HW] = 0
CEP = [(92, 1), (int(N * .30), 1), (int(N * .535), -1), (int(N * .80), 1)] if DORUK else [(60, 1), (int(N * .34), 1), (int(N * .62), 1), (int(N * .80), -1)]   # cepler: ilki zincir takma yeri
for c, sg in CEP:
    for j in range(c - 13, c + 14): G[(np.hypot(QX - P[j, 0] - RT[j, 0] * sg * 6.5, QZ - P[j, 1] - RT[j, 1] * sg * 6.5) < 3.2) & (G == 2)] = 3
# cebin altı da düz olsun
for c, sg in CEP:
    for j in range(c - 15, c + 16):
        q = np.hypot(GX - P[j, 0] - RT[j, 0] * sg * 6.5, GZ - P[j, 1] - RT[j, 1] * sg * 6.5); k_ = (1 - ss(3.6, 8.0, q)) * (ss(4.0, 5.4, D) if DORUK else 1); ht = ht * (1 - k_) + hR[j] * k_
G[(np.hypot(QX - VX, QZ - VZ) < VR) & (G == 2)] = 3
# === Korkuluk: yamacın yukarı çıkmadığı her yerde; yoldan neden çıkılamadığı görünsün ===
rail = []
for sg in (-1, 1):
    run = []
    for i in range(int(np.argmax(P[:, 0] < (-205 if DORUK else -291))), N - 24):
        o = P[i] + RT[i] * sg * 13; drop = hR[i] - float(hat(*o)); cep = any(abs(i - c) < 17 and sg == s for c, s in CEP)
        if drop > -.9 and not cep and np.hypot(*(P[i] - (VX, VZ))) > VR + 10: run.append(i)
        else:
            if len(run) > 6: rail.append((sg, run))
            run = []
    if len(run) > 6: rail.append((sg, run))

# === Biçim ===
chunks = {}
def quad(cur, p, uv, lay, tint=0, l=None, n=None):
    p = [np.asarray(v, float) for v in p]; m = np.cross(p[1] - p[0], p[2] - p[0]) if n is None else np.asarray(n, float); m = m / max(np.linalg.norm(m), 1e-9)
    l = l if l is not None else .62 * (.72 + .28 * m[1]); s = 1.0 if m @ SUN > .05 else 0.0; chunks.setdefault(cur, []).append((p, [m] * len(p), uv, (lay, tint), [(l, l, l * 1.03, s)] * len(p)))
SC = {TAS: 2.2, TAHTA: 2.4, KUTUK: 2.2, PADAVRA: 3.0, TOPRAK: 4.0, CIM: 3.0, SIVA: 3.4}
def box(cur, c, s, lay, yaw=0.0, tint=0, skip="", turn=False, l=None):
    cs, sn = math.cos(yaw), math.sin(yaw); ux, uz, UP = V(cs, 0, -sn), V(sn, 0, cs), V(0, 1, 0); hx, hy, hz = [v / 2 for v in s]; c = np.asarray(c, float); k = SC.get(lay, 3.0)
    def f(o, u, v, hu, hv):
        uv = [(-hu / k, hv / k), (hu / k, hv / k), (hu / k, -hv / k), (-hu / k, -hv / k)]; quad(cur, [o - u * hu - v * hv, o + u * hu - v * hv, o + u * hu + v * hv, o - u * hu + v * hv], [(b, a) for a, b in uv] if turn else uv, lay, tint, l)
    if "a" not in skip: f(c + ux * hx, -uz, UP, hz, hy)
    if "b" not in skip: f(c - ux * hx, uz, UP, hz, hy)
    if "c" not in skip: f(c + UP * hy, ux, -uz, hx, hz)
    if "d" not in skip: f(c - UP * hy, ux, uz, hx, hz)
    if "e" not in skip: f(c + uz * hz, ux, UP, hx, hy)
    if "f" not in skip: f(c - uz * hz, -ux, UP, hx, hy)

# --- Arazi: 50 metrelik parçalar; yola yakın sık, uzakta seyrek ---
def sunlit(x, y, z):
    """Dağın kendi gölgesi: güneşe doğru yürü."""
    o = np.ones_like(x); d = SUN
    for t in np.r_[np.arange(3, 30, 3), np.arange(32, 200, 9)]: o *= np.clip(1 - (hat(x + d[0] * t, z + d[2] * t) - (y + .5 + d[1] * t)) / (1 + t * .04), 0, 1)
    return o
def terrain(x0, z0, size, step, name, lift=0.0):
    n = int(round(size / step)); a = np.arange(n + 1) * step; x, z = np.meshgrid(x0 + a, z0 + a); y = hat(x, z); e = 1.0 if step < 4 else step * .5
    nx, nz = (hat(x - e, z) - hat(x + e, z)) / (2 * e), (hat(x, z - e) - hat(x, z + e)) / (2 * e); nn = np.stack([nx, np.ones_like(nx), nz], -1); nn /= np.linalg.norm(nn, axis=-1)[..., None]
    ao = sum(np.clip((hat(x + math.cos(t) * r, z + math.sin(t) * r) - y) / r, -.3, 1.2) for t in np.arange(8) * math.pi / 4 for r in (5.0, 16.0)) / 16; l = np.clip(.66 - ao * .55, .26, .78); s = sunlit(x, y, z) * (nn @ SUN > 0)
    roadcut = np.zeros_like(x)
    if step < 4:   # asfaltın altında kalan zemin biraz iner
        dd = np.interp(0, [0], [0]) + np.min(np.hypot(x[..., None] - P[None, None, :, 0], z[..., None] - P[None, None, :, 1]), -1); roadcut = np.where(dd < 5.2, .3, 0)
    pos = np.stack([x, y - roadcut + lift, z], -1); tri = []; idx = lambda i, j: j * (n + 1) + i
    for j in range(n):
        for i in range(n): tri += [idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j), idx(i + 1, j + 1), idx(i, j + 1)]
    pos, nn, col = pos.reshape(-1, 3), nn.reshape(-1, 3), np.stack([l, l, l * 1.04, s], -1).reshape(-1, 4)
    # Kenar etekleri: komşu parçanın sıklığı başka olunca çatlak görünmesin.
    edge = [idx(i, 0) for i in range(n + 1)], [idx(n, j) for j in range(n + 1)], [idx(i, n) for i in range(n, -1, -1)], [idx(0, j) for j in range(n, -1, -1)]; b = len(pos); ex = [v for q in edge for v in q]
    lowp = pos[ex] - V(0, 2.5 if step < 9 else 5, 0); k = 0
    for q in edge:
        for i in range(len(q) - 1): tri += [q[i], b + k + i + 1, q[i + 1], q[i], b + k + i, b + k + i + 1]
        k += len(q)
    pos = np.vstack([pos, lowp]); nn = np.vstack([nn, nn[ex]]); col = np.vstack([col, col[ex]]); return name, pos.astype("f4"), nn.astype("f4"), (pos[:, [0, 2]]).astype("f4"), np.zeros((len(pos), 2), "f4"), col.astype("f4"), np.array(tri, "u4")
meshes = []; C = 50
for cz in range(H // C):
    for cx in range(W // C):
        x, z = X0 + cx * C, Z0 + cz * C; dn = D[cz * C:cz * C + C + 1, cx * C:cx * C + C + 1].min(); vn = vd[cz * C:cz * C + C + 1, cx * C:cx * C + C + 1].min(); st = 2.0 if dn < 22 else (2.5 if vn < 46 else (5.0 if dn < 75 else 10.0))
        meshes.append(terrain(x, z, C, st, "arazi_%d_%d" % (cx, cz)))
        if st < 9: meshes.append(terrain(x, z, C, 12.5, "uzak_%d_%d" % (cx, cz)))
# --- Yol şeridi: UV.x ortadan uzaklık, UV.y yol boyu (çizgi ve kar izi gölgelendiricide) ---
hump = (lambda x: .165 * min(max((-187.5 - x) / 2.0, 0), 1) * min(max((x + 199) / 4.0, 0), 1)) if DORUK else lambda x: .165 * min(max((-256.5 - x) / 2.0, 0), 1) * min(max((x + 268) / 4.0, 0), 1)
last = N - 1
for i in range(0, last):
    j = i + 1; a, b = [(hR[t] + .035 + hump(P[t, 0]) + (0 if t > 12 else -.03)) for t in (i, j)]; us = [-5.95, -HW, -1.9, 0, 1.9, HW, 5.95]; dy = lambda u: -.018 * abs(u) / HW if abs(u) < 5 else -.3
    for u0, u1 in zip(us[:-1], us[1:]):
        ps = [V(P[t, 0] + RT[t, 0] * u, h + dy(u), P[t, 1] + RT[t, 1] * u) for t, u, h in ((i, u0, a), (i, u1, a), (j, u1, b), (j, u0, b))]
        if np.cross(ps[1] - ps[0], ps[3] - ps[0])[1] < 0: ps = [ps[1], ps[0], ps[3], ps[2]]; uv = [(u1, SS[i]), (u0, SS[i]), (u0, SS[j]), (u1, SS[j])]
        else: uv = [(u0, SS[i]), (u1, SS[i]), (u1, SS[j]), (u0, SS[j])]
        quad("yol_%d" % (i // 40), ps, uv, ASF, 0, .6)
def relight(key):
    """Yolun ve köyün ışığı: dağın gölgesi düşer."""
    for k, q in enumerate(chunks[key]):
        p, n, uv, lt, c = q; c = [(a[0], a[1], a[2], a[3] * float(sunlit(np.array([v[0]]), np.array([v[1] + .3]), np.array([v[2]]))[0])) for v, a in zip(p, c)]; chunks[key][k] = (p, n, uv, lt, c)
for k in [k for k in chunks if k.startswith("yol_")]: relight(k)
# --- Korkuluk: çelik ray, direkler; kar direkleri ---
for sg, run in rail:
    for i, j in zip(run[:-1], run[1:]):
        key = "ray_%d" % (i // 60); a, b = [V(P[t, 0] + RT[t, 0] * sg * 5.68, hR[t], P[t, 1] + RT[t, 1] * sg * 5.68) for t in (i, j)]
        out = V(RT[i, 0], 0, RT[i, 1]) * sg
        for y0, y1, e0, e1 in ((.42, .52, 0, -.05), (.52, .62, -.05, 0), (.62, .72, 0, -.05), (.72, .8, -.05, 0)):
            ps = [a + V(0, y0, 0) + out * e0, b + V(0, y0, 0) + out * e0, b + V(0, y1, 0) + out * e1, a + V(0, y1, 0) + out * e1]; uv = [(0, 0)] * 4; quad(key, ps if sg < 0 else ps[::-1], uv, DUZ, 1); quad(key, ps[::-1] if sg < 0 else ps, uv, DUZ, 2)
        if i % 2 == 0: box(key, a + V(0, .32, 0) + out * .1, (.1, .95, .14), DUZ, math.atan2(-T[i, 1], T[i, 0]), 2, "d")
posts = []
for i in range(56, N - 26, 10):
    for sg in (-1, 1):
        if any(abs(i - c) < 17 and sg == s for c, s in CEP): continue
        p = P[i] + RT[i] * sg * 6.1; y = float(hat(*p))
        for k in range(5): box("direk_%d" % (i // 90), (p[0], y + .25 + k * .5, p[1]), (.07, .5, .07), DUZ, 0, 3 if k % 2 else 4, "d" if k < 4 else "d")

# === Köy ===
solid = []
def block(x, z, a, b, yaw, h=None):
    """Engel haritasında dönük dikdörtgen."""
    cs, sn = math.cos(yaw), math.sin(yaw); u = (QX - x) * cs - (QZ - z) * sn; v = (QX - x) * sn + (QZ - z) * cs; G[(np.abs(u) < a / 2) & (np.abs(v) < b / 2)] = 2
def house(x, z, yaw, w, dp, floors=2, wall=KUTUK, tint=0, chim=True, porch=True):
    """Taş temel, ahşap gövde, padavra çatı; yüzü yerel +z'ye bakar."""
    cur = "koy"; y = float(hat(x, z)) - .15; cs, sn = math.cos(yaw), math.sin(yaw); at = lambda a, b, c: V(x + a * cs + c * sn, y + b, z - a * sn + c * cs); bx = lambda a, b, c, s, lay, t=0, sk="", tr=False: box(cur, at(a, b, c), s, lay, yaw, t, sk, tr)
    hb = 1.1 if floors == 1 else 2.5; hu = 2.5; top = hb + hu; bx(0, hb / 2, 0, (w, hb, dp), TAS, 0, "cd"); bx(0, hb + .09, 0, (w + .24, .18, dp + .24), TAHTA, 0); bx(0, hb + .18 + hu / 2, 0, (w + .06, hu, dp + .06), wall, tint, "cd")
    for a in (-1, 1):
        for b in (-1, 1): bx(a * (w / 2 + .02), hb + .18 + hu / 2, b * (dp / 2 + .02), (.2, hu, .2), TAHTA, 0, "cd", True)
    # Çatı: kenardan geniş saçak, alnı tahta
    top += .18; ov = .75; rise = dp * .36; hl, hd = w / 2 + .55, dp / 2 + ov; yr = top + rise; ye = top - rise * ov / (dp / 2)
    for s in (-1, 1):
        q = [at(-hl, ye, s * hd), at(hl, ye, s * hd), at(hl, yr, 0), at(-hl, yr, 0)]; ln = math.hypot(hd, yr - ye); uv = [(-hl / 3, ln / 3), (hl / 3, ln / 3), (hl / 3, 0), (-hl / 3, 0)]
        if s < 0: q = [q[1], q[0], q[3], q[2]]
        quad(cur, q, uv, PADAVRA, 0, .74); q2 = [v - V(0, .14, 0) for v in q][::-1]; quad(cur, q2, [(a * 1.2, b * 1.2) for a, b in uv[::-1]], TAHTA, 0, .22)
        e = [at(-hl, ye - .14, s * hd), at(hl, ye - .14, s * hd), at(hl, ye, s * hd), at(-hl, ye, s * hd)]; quad(cur, e if s > 0 else [e[1], e[0], e[3], e[2]], [(-hl / 2.4, .06), (hl / 2.4, .06), (hl / 2.4, 0), (-hl / 2.4, 0)], TAHTA, 0, .5)
    for s in (-1, 1):
        g3 = [at(s * (w / 2 + .03), top, s * -1 * -dp / 2), at(s * (w / 2 + .03), top, s * -dp / 2), at(s * (w / 2 + .03), yr, 0)]; quad(cur, g3, [(-dp / 4.8, rise / 2.4), (dp / 4.8, rise / 2.4), (0, 0)], TAHTA, 0, .5)
        for t in (-1, 1):   # alın tahtası
            a, b = at(s * hl, ye - .02, t * hd), at(s * hl, yr - .02, 0); q = [a - V(0, .2, 0), b - V(0, .2, 0), b + V(0, .03, 0), a + V(0, .03, 0)]; quad(cur, q if s * t < 0 else q[::-1], [(0, .1), (2, .1), (2, 0), (0, 0)] if s * t < 0 else [(0, 0), (2, 0), (2, .1), (0, .1)], TAHTA, 0, .55)
    def win(a, b, s, ww=.85, hh=1.05, side=None):
        """Pencere: beyaz kasa, cam, kanat çıtaları."""
        if side is None: o = lambda u, v, e: (a + u, b + v, s * (dp / 2 + .03 + e)); z_ = lambda u, v, t: (u, v, t)
        else: o = lambda u, v, e: (side * (w / 2 + .03 + e), b + v, a + u); z_ = lambda u, v, t: (t, v, u)
        bx(*o(0, 0, 0), z_(ww, hh, .05), CAM_, 0)
        for u in (-1, 0, 1): bx(*o(u * ww / 2, 0, .03), z_(.07, hh + .07, .08), DUZ, 5)
        for v in (-1, .2, 1): bx(*o(0, v * hh / 2, .03), z_(ww, .07, .08), DUZ, 5)
        bx(*o(0, -hh / 2 - .07, .07), z_(ww + .2, .06, .2), TAHTA, 0)
    yu = hb + .18 + 1.35; n = max(2, int(w / 2.3))
    for i in range(n):
        a = -w / 2 + w * (i + .5) / n
        if floors == 1 and i == n // 2: continue
        win(a, yu, 1); win(a, yu, -1)
    for s in (-1, 1):
        for a in (-dp / 4, dp / 4): win(a, yu, 0, side=s)
    yd = 0 if floors > 1 else hb + .18; dx = 0 if floors > 1 else -w / 2 + w * (n // 2 + .5) / n   # kapı
    bx(dx, yd + 1.05, dp / 2 + .05, (1.0, 2.1, .08), TAHTA, 6, "", True); bx(dx, yd + 2.16, dp / 2 + .07, (1.24, .12, .14), TAHTA); [bx(dx + e * .56, yd + 1.08, dp / 2 + .07, (.12, 2.16, .14), TAHTA, 0, "", True) for e in (-1, 1)]; bx(dx + .36, yd + 1.05, dp / 2 + .12, (.05, .16, .05), DUZ, 2)
    if floors > 1:
        for a in (-w * .32, w * .32): win(a, 1.5, 1, .7, .7)
    if porch:   # balkon ya da sundurma
        yb = hb + .1; pd = 1.5; bx(0, yb, dp / 2 + pd / 2, (w, .12, pd), TAHTA)
        for i in range(int(w / 1.6) + 1):
            a = -w / 2 + .1 + (w - .2) * i / int(w / 1.6); bx(a, yb + .5, dp / 2 + pd - .07, (.09, .9, .09), TAHTA, 0, "", True)
            if i % 2 == 0 and hb > .5: bx(a, yb / 2, dp / 2 + pd - .1, (.14, yb, .14), TAHTA, 0, "", True)
        gap = 1.2 if floors == 1 else 0
        for yy in (.45, .92):
            for s in (-1, 1): wl = (w - gap * 2) / 2 if gap else w / 2; bx(s * (w / 2 - wl / 2), yb + yy, dp / 2 + pd - .07, (wl, .08, .07), TAHTA)
        if floors == 1:
            for k in range(4): bx(0, yb - .14 - k * .27, dp / 2 + pd + .15 + k * .28, (1.7, .27, .3), TAS)
        else:
            for k in range(9): bx(w / 2 + .55, yb - .12 - k * .27, dp / 2 + 1.1 - k * .3, (1.0, .1, .32), TAHTA)
            bx(w / 2 + .55, yb / 2, dp / 2 + 1.3, (.12, yb, .12), TAHTA, 0, "", True)
    if chim: bx(w * .22, yr - .1, -dp * .16, (.7, 1.7, .7), TAS); bx(w * .22, yr + .8, -dp * .16, (.86, .1, .86), TAS)
    for s in (-1, 1): bx(s * (w / 2 - .9), .45, -dp / 2 - .35, (1.5, .9, .5), KUTUK, 0, "f", True)   # odun istifi
    block(x, z, w + .9, dp + .9, yaw)
    if porch: p = at(0, 0, dp / 2 + .9); block(p[0], p[2], w, 1.5, yaw)
def face(x, z, tx, tz): return math.atan2(tx - x, tz - z)
HOMES = [(-793, -205, 9.0, 6.6, 2, KUTUK, 0), (-783, -238, 7.4, 6.0, 1, TAHTA, 0), (-757, -248, 8.2, 6.2, 2, KUTUK, 0), (-789, -180, 7.0, 5.8, 1, KUTUK, 0), (-762, -178, 8.6, 6.4, 2, TAHTA, 0), (-735, -190, 7.2, 6.0, 1, KUTUK, 0), (-728, -236, 7.6, 6.0, 2, TAHTA, 0)]
if DORUK: HOMES = [(-690, -204, 10.0, 7.0, 2, KUTUK, 0)]
for x, z, w, dp, f, wl, t in HOMES: house(x, z, face(x, z, VX, VZ), w, dp, f, wl, t)
DEDE = (-793 + 9.5, -205 - 9.0)
def sundurma(x, z, yaw, w=5.2, d=6.6):
    """Önü açık araba barınağı: taş temel, üç yanı tahta, üstü tek yana eğik padavra."""
    y = float(hat(x, z)); cs, sn = math.cos(yaw), math.sin(yaw); at = lambda a, b, c: V(x + a * cs + c * sn, y + b, z - a * sn + c * cs); bx = lambda a, b, c, s, l, t=0, sk="", tr=False: box("koy", at(a, b, c), s, l, yaw, t, sk, tr)
    bx(0, 1.3, -d / 2, (w, 2.9, .14), TAHTA); [bx(s * w / 2, 1.3, 0, (.14, 2.9, d), TAHTA) for s in (-1, 1)]
    bx(0, .1, -d / 2 - .1, (w + .5, .8, .3), TAS); [bx(s * (w / 2 + .1), .1, 0, (.3, .8, d + .4), TAS) for s in (-1, 1)]
    for s in (-1, 0, 1): bx(s * w / 2, 1.55, d / 2 + .1, (.2, 3.3, .2), TAHTA, 6, "", True) if s else None
    bx(0, 3.12, d / 2 + .1, (w + .5, .24, .2), TAHTA, 6)
    a, b = 3.36, 2.66; e, f = w / 2 + .5, d / 2 + .9; q = [at(-e, a, f), at(e, a, f), at(e, b, -f), at(-e, b, -f)]; quad("koy", q, [(-e / 3, 0), (e / 3, 0), (e / 3, f / 1.5), (-e / 3, f / 1.5)], PADAVRA, 0, .74); quad("koy", [v - V(0, .13, 0) for v in q][::-1], [(-e / 2, 0), (e / 2, 0), (e / 2, f), (-e / 2, f)], TAHTA, 0, .22)
    for u, v in ((0, 1), (1, 2), (2, 3), (3, 0)): quad("koy", [q[u] - V(0, .13, 0), q[v] - V(0, .13, 0), q[v], q[u]], [(0, .05), (2, .05), (2, 0), (0, 0)], TAHTA, 0, .5)
    c = at(0, 0, -d / 2); block(c[0], c[2], w + .4, .5, yaw)
    for s in (-1, 1): c = at(s * w / 2, 0, 0); block(c[0], c[2], .5, d + .4, yaw)
def direk(x, z, h):
    """Telsiz direği: kırmızı beyaz kuşaklı, gergili."""
    y = float(hat(x, z))
    for k in range(int(h / 1.5)): box("koy", (x, y + k * 1.5 + .75, z), (.34 - k * .012, 1.5, .34 - k * .012), DUZ, .4, 3 if k % 2 else 4)
    for k in (.55, .8): box("koy", (x + .5, y + h * k, z), (.9, .9, .12), DUZ, .3, 4)
    for t in range(3):
        a = t * math.tau / 3; p, q = V(x, y + h * .8, z), V(x + math.cos(a) * 5, y, z + math.sin(a) * 5); n = V(-math.sin(a), 0, math.cos(a)) * .03
        for s in (1, -1): quad("koy", [p - n, q - n, q + n, p + n][::s], [(0, 0)] * 4, DUZ, 1)
    posts.append((x, z, .6))
if DORUK:
    DEDE = (-672.0, -213.0); AY = face(*DEDE, VX + 6, VZ + 4); sundurma(*DEDE, AY); direk(-698, -186, 15)
# Ahır: uzun, alçak, taş; önünde saman balyaları
if not DORUK: house(-808, -222, face(-808, -222, VX, VZ), 11, 6.4, 1, TAHTA, 0, False, False)
def hay(x, z, y0=0):
    y = float(hat(x, z)) + .45 + y0; yaw = R.random() * 3; n = 12
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n; c, s = math.cos(yaw), math.sin(yaw); f = lambda t, e: V(x + c * e * .55 - s * math.cos(t) * .6, y + .1 + math.sin(t) * .6, z - s * e * .55 - c * math.cos(t) * .6)
        quad("koy", [f(a, -1), f(a, 1), f(b, 1), f(b, -1)], [(i / 6, 0), (i / 6, .4), ((i + 1) / 6, .4), ((i + 1) / 6, 0)], TOPRAK, 7, .35 + .3 * math.sin(a))
        for e in (-1, 1): q = [V(x + c * e * .55, y + .1, z - s * e * .55), f(a, e), f(b, e)]; quad("koy", q if e < 0 else [q[0], q[2], q[1]], [(0, 0), (.2, 0), (0, .2)], TOPRAK, 7, .5)
    if y0 == 0: posts.append((x, z, .75))
for x, z in () if DORUK else ((-799.5, -229), (-798.2, -227.2), (-800.6, -226.8)): hay(x, z)
# Çeşme: taş alınlık, yalak
fx, fz = (VX - 1, VZ + 21) if DORUK else (VX + 11, VZ - 9); y = float(hat(fx, fz)); yw = face(fx, fz, VX, VZ); cs, sn = math.cos(yw), math.sin(yw)
at = lambda a, b, c: V(fx + a * cs + c * sn, y + b, fz - a * sn + c * cs)
box("koy", at(0, .95, 0), (2.4, 2.0, .6), TAS, yw); box("koy", at(0, 2.02, 0), (2.7, .16, .8), TAS, yw, 8); box("koy", at(0, .3, .85), (2.2, .6, 1.1), TAS, yw, 0, "c"); box("koy", at(0, .48, .85), (1.9, .02, .8), CAM_, yw); box("koy", at(0, 1.1, .42), (.07, .07, .3), DUZ, yw, 2); box("koy", at(0, 1.5, .31), (.9, .5, .03), TAS, yw, 8); block(fx, fz + .3, 2.6, 2.4, yw)
# Çitler: bahçelerin önü
def fence(a, b):
    a, b = V(*a), V(*b); L = np.linalg.norm(b - a); n = int(L / 2.0); yaw = math.atan2(-(b - a)[1], (b - a)[0])
    for i in range(n + 1):
        p = a + (b - a) * i / n; yy = float(hat(*p)); box("koy", (p[0], yy + .5, p[1]), (.12, 1.15, .12), TAHTA, yaw, 0, "d", True)
        if i < n:
            q = a + (b - a) * (i + .5) / n; y2 = float(hat(*q))
            for h in (.45, .9): box("koy", (q[0], y2 + h, q[1]), (2.0, .11, .05), TAHTA, yaw)
    c = (a + b) / 2; block(c[0], c[1], L, .35, yaw)
for a, b in (((-662, -210), (-652, -203)), ((-698, -196), (-703, -186))) if DORUK else (((-803, -196), (-799, -186)), ((-778, -172), (-770, -171)), ((-750, -174), (-741, -181)), ((-726, -200), (-723, -212)), ((-737, -247), (-747, -254)), ((-768, -256), (-776, -249)), ((-793, -243), (-800, -236))): fence(a, b)
# Kenardaki zincirci: küçük tahta kulübe
ci = CEP[0][0]; zx, zz = P[ci] + RT[ci] * (15.5 if DORUK else 13.2); ht_z = hR[ci]; q = np.hypot(GX - zx, GZ - zz); k_ = (1 - ss(9, 17, q)) * ss(6.2, 9, D) if DORUK else 1 - ss(5, 11, q); ht = ht * (1 - k_) + ht_z * k_
SHOP = (float(zx), float(zz), face(zx, zz, *P[ci]))
if DORUK: house(zx, zz, SHOP[2], 9.4, 6.0, 2, SIVA, 4, True, True); q_ = P[ci + 8] + RT[ci + 8] * 12.5; direk(q_[0], q_[1], 12)   # arama kurtarma karakolu
else: house(zx, zz, SHOP[2], 5.2, 4.2, 1, TAHTA, 0, True, True)
# Kaya kümeleri
def rock(x, z, r, cur):
    y = float(hat(x, z)) - r * .25; n, mm = 9, 5; jit = NR.rand(mm + 1, n) * .38 + .8; f = lambda i, j: (lambda a, e, k: V(x + math.cos(a) * math.cos(e) * r * k, y + math.sin(e) * r * .8 * k, z + math.sin(a) * math.cos(e) * r * k))(i * math.tau / n, j / mm * math.pi / 2, jit[j][i % n])
    for j in range(mm):
        for i in range(n): p = [f(i, j), f(i, j + 1), f(i + 1, j + 1), f(i + 1, j)]; quad(cur, p if j < mm - 1 else [p[0], p[1], p[3]], [(i * .25 * r, -j * .2 * r), (i * .25 * r, -(j + 1) * .2 * r), ((i + 1) * .25 * r, -(j + 1) * .2 * r), ((i + 1) * .25 * r, -j * .2 * r)][:4 if j < mm - 1 else 3], KAYA, 0, .42 + .2 * j / mm)
def boulder(x, z, r, cur, gr):
    """Kırık kaya: rastgele düzlemlerle kesilmiş gövde, yüzeyi pürüzlü."""
    pl = [(lambda v: v / np.linalg.norm(v))(gr.normal(size=3)) for _ in range(13)]; dd = gr.uniform(.72, 1.0, 13); fl = V(*gr.uniform(.8, 1.2, 3)) * (1, .82, 1); tw = gr.uniform(0, 6.28); n, mm = 16, 10; y = float(hat(x, z)) + r * .38; g = {}
    for j in range(mm + 1):
        for i in range(n):
            e = -math.pi / 2 + j * math.pi / mm; a = i * math.tau / n + tw; u = V(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)); k = min([d / max(u @ p, .05) for p, d in zip(pl, dd)] + [1.15]); k *= 1 + .025 * (math.sin(i * 12.9 + j * 78.2 + tw) if 0 < j < mm else 0); g[i, j] = V(x, y, z) + u * k * r * fl
    for j in range(mm):
        for i in range(n):
            q = [g[i, j], g[i, j + 1], g[(i + 1) % n, j + 1], g[(i + 1) % n, j]]; c = sum(q) / 4; m = np.cross(q[1] - q[3], q[2] - q[0]); m = m / max(np.linalg.norm(m), 1e-9); m = m if m @ (c - V(x, y, z)) > 0 else -m; ax = np.abs(m); pr = (lambda p: (p[0] / 1.6, p[2] / 1.6)) if ax[1] > max(ax[0], ax[2]) else ((lambda p: (p[2] / 1.6, p[1] / 1.6)) if ax[0] > ax[2] else (lambda p: (p[0] / 1.6, p[1] / 1.6)))
            if c[1] > float(hat(c[0], c[2])) - .2: quad(cur, q, [pr(p) for p in q], KAYA, 8, (.44 + .2 * m[1]) * (.55 + .45 * min(1, max(0, (c[1] - y + r * .4) / (r * .7)))), m)
for t in range(900):
    i = R.randrange(60, N - 20); sg = R.choice((-1, 1)); o = R.uniform(7.5, 26); x, z = P[i] + RT[i] * sg * o; r = R.uniform(.5, 1.9)
    a, b = int((z - Z0)), int((x - X0))
    if len([1 for c in chunks if c.startswith("kaya")]) and sum(len(chunks[c]) for c in chunks if c.startswith("kaya")) > 6200: break
    if D[a, b] < 6.8 + r or vd[a, b] < VR + 8 or np.hypot(x - zx, z - zz) < 15 or slope[a, b] < .22 and R.random() < .6 or any(abs(i - c) < 18 and sg == s for c, s in CEP): continue
    rock(x, z, r, "kaya_%d" % (i // 90))
# Ağaçlar
trees = []; cell = {}
for t in range(60000):
    x, z = R.uniform(X0 + 20, X1 - 16), R.uniform(Z0 + 20, Z1 - 20); a, b = int(z - Z0), int(x - X0); d0, h0 = D[a, b], ht[a, b]
    dens = .95 if d0 < 45 else .6
    if d0 < 9.5 or vd[a, b] < VR + 10 and not (vd[a, b] > VR + 2 and z < VZ) or slope[a, b] > 1.15: continue
    if DORUK and G[int((z - Z0) * PX), int((x - X0) * PX)] != 2: continue
    if np.hypot(x - zx, z - zz) < (12 if DORUK else 9) or DORUK and R.random() < ss(105, 165, h0) or any(np.hypot(x - P[c, 0] - RT[c, 0] * s * 8, z - P[c, 1] - RT[c, 1] * s * 8) < 18 and d0 < 13 for c, s in CEP): continue
    gap = 5.2 if d0 < 40 else 8.5; kx, kz = int(x // 9), int(z // 9)
    if any((x - p[0]) ** 2 + (z - p[2]) ** 2 < gap * gap for i in (-1, 0, 1) for j in (-1, 0, 1) for p in cell.get((kx + i, kz + j), ())): continue
    if x > (-314 if DORUK else -340) and R.random() < .5: continue
    q = (round(x, 1), round(float(h0) - .15, 2), round(z, 1), round(R.random() * 6.28, 2), round(R.uniform(.72, 1.35), 2)); cell.setdefault((kx, kz), []).append(q); trees.append(q)
    if len(trees) >= (2400 if DORUK else 2600): break
TASLAR = []
if DORUK:   # hikâyede yola düşen üç yığın: sağ şeridi kapatır, soldan geçilir
    for k, (i, sg) in enumerate(((66 * 4, 1), (112 * 4, 1), (158 * 4, 1))):
        cx, cz = P[i] + RT[i] * sg * 2.5; TASLAR.append((cx, cz, math.atan2(T[i][1], T[i][0])))
        for a, d, r in ((0, 0, 1.25), (.6, 1.25, .8), (2.1, 1.35, .95), (3.3, 1.2, .7), (4.4, 1.4, .85), (5.4, 1.3, .6), (1.3, 2.0, .35), (3.9, 2.1, .3), (5.9, 1.9, .4)): boulder(cx + math.cos(a) * d, cz + math.sin(a) * d, r, "tas_%d" % k, np.random.default_rng(int(a * 10) + k * 97 + 3))
print("ağaç", len(trees), "kaya", sum(len(v) for k, v in chunks.items() if k.startswith("kaya")))
for k in ("koy",): relight(k)

# === GLB ===
def glb(path, meshes, mats):
    bins = b""; views, acc, ms, nodes = [], [], [], []
    def put(a, comp, typ, tgt, mm=False):
        nonlocal bins; raw = a.tobytes(); raw += b"\0" * (-len(raw) % 4); views.append({"buffer": 0, "byteOffset": len(bins), "byteLength": len(raw), "target": tgt}); bins += raw; d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": typ}
        if mm: d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    for name, pos, nor, uv, uv2, col, tri, mat in meshes:
        at = {"POSITION": put(pos, 5126, "VEC3", 34962, True), "NORMAL": put(nor, 5126, "VEC3", 34962), "TEXCOORD_0": put(uv, 5126, "VEC2", 34962)}
        if uv2 is not None: at["TEXCOORD_1"] = put(uv2, 5126, "VEC2", 34962)
        at["COLOR_0"] = put((np.clip(col, 0, 1) * 65535).astype("u2"), 5123, "VEC4", 34962); acc[-1]["normalized"] = True
        ms.append({"name": name, "primitives": [{"attributes": at, "indices": put(tri, 5125, "SCALAR", 34963), "material": mat}]}); nodes.append({"mesh": len(ms) - 1, "name": name})
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": ms, "materials": [{"name": n} for n in mats], "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(bins)}]}
    t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(bins)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(bins), 0x004E4942) + bins)
out = [m + (0,) for m in meshes]
# Kaydedilen yükseklik değişti (zincirci düzlüğü): etkilenen parçalar yeniden
for i, m in enumerate(out):
    if m[0].startswith("arazi") or m[0].startswith("uzak"):
        cx, cz = map(int, m[0].split("_")[1:]); x, z = X0 + cx * C, Z0 + cz * C
        if x - 18 < zx < x + C + 18 and z - 18 < zz < z + C + 18: st = 2.0 if m[0].startswith("arazi") else 12.5; out[i] = terrain(x, z, C, st, m[0]) + (0,)
for key, qs in chunks.items():
    pos, nor, uv, uv2, col, tri = [], [], [], [], [], []
    for p, n, u, lt, c in qs:
        b = len(pos); pos += list(p); nor += n; uv += u; uv2 += [lt] * len(p); col += c; tri += [b, b + 1, b + 2] + ([b, b + 2, b + 3] if len(p) == 4 else [])
    out.append((key, np.array(pos, "f4"), np.array(nor, "f4"), np.array(uv, "f4"), np.array(uv2, "f4"), np.array(col, "f4"), np.array(tri, "u4"), 0))
# Godot ön yüzü saat yönünde sayar, glTF tersine: çarpım yönüne göre düzelt
for i, m in enumerate(out):
    tri = m[6].reshape(-1, 3); p = m[1]; n = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]]); bad = (n * m[2][tri[:, 0]]).sum(1) < 0
    if not m[0].startswith(("arazi", "uzak")): tri[bad] = tri[bad][:, ::-1]
    else: up = np.abs(n[:, 1]) > 1e-3; b2 = bad & up; tri[b2] = tri[b2][:, ::-1]
if DORUK:   # kuzeye döndür: x' = AX - z, z' = x
    spin = lambda v, o: np.stack([o - v[:, 2], v[:, 1], v[:, 0]], -1).astype("f4")
    out = [(m[0], spin(m[1], AX), spin(m[2], 0), *m[3:]) for m in out]
    glb("models/sehir/doruk_u.glb", [m for m in out if m[0].startswith("uzak") or m[0].startswith("arazi") and not any(k[0] == m[0].replace("arazi", "uzak") for k in out)], ["dag"]); glb("models/sehir/doruk.glb", [m for m in out if not m[0].startswith("uzak") and (not m[0].startswith("arazi") or any(k[0] == m[0].replace("arazi", "uzak") for k in out))], ["dag"])
else: glb("models/sehir/dag.glb", out, ["dag"])
print("üçgen", sum(len(m[6]) for m in out) // 3, "yakın", sum(len(m[6]) for m in out if not m[0].startswith("uzak")) // 3)

# --- Ladin: gövde ve kat kat sarkan dallar ---
def spruce(path, tiers, per, hgt=11.0):
    r = random.Random(3); p, n, u, c, t = [], [], [], [], []; bp, bn, bu, bc, bt = [], [], [], [], []
    for k in range(tiers):
        f = k / (tiers - 1); y = 1.3 + (hgt - 1.6) * f ** .92; rad = (2.45 * (1 - f) ** .82 + .22) * r.uniform(.9, 1.1); off = r.random() * 6.28
        for i in range(per if f < .8 else max(3, per - 2)):
            a = off + i * math.tau / (per if f < .8 else max(3, per - 2)) + r.uniform(-.15, .15); d = V(math.cos(a), 0, math.sin(a)); s = V(-d[2], 0, d[0]); w_ = rad * .74; drop = rad * (.72 - .2 * f) * (1.25 if per < 5 else 1); b = len(p); up = V(0, 1, 0); in_ = V(0, y, 0) + d * .05
            q = [in_ - s * w_ * .55, in_ + s * w_ * .55, in_ + d * rad + s * w_ - up * drop, in_ + d * rad - s * w_ - up * drop]; p += q; nn = d * .55 + up * .8; nn /= np.linalg.norm(nn); n += [nn] * 4; u += [(0, 1), (1, 1), (1, 0), (0, 0)]; lg = .55 + .45 * f; c += [(0.1, lg * .75, 0, 1)] * 2 + [(.8, lg, 0, 1)] * 2; t += [b, b + 1, b + 2, b, b + 2, b + 3]
    b = len(p); p += [V(-.3, hgt - 1.2, 0), V(.3, hgt - 1.2, 0), V(.05, hgt + .5, 0), V(-.05, hgt + .5, 0), V(0, hgt - 1.2, -.3), V(0, hgt - 1.2, .3), V(0, hgt + .5, .05), V(0, hgt + .5, -.05)]; n += [V(.3, .9, .3)] * 8; u += [(0, 1), (1, 1), (1, 0), (0, 0)] * 2; c += [(.5, 1, 0, 1)] * 8; t += [b, b + 1, b + 2, b, b + 2, b + 3, b + 4, b + 5, b + 6, b + 4, b + 6, b + 7]
    m = 7 if per > 4 else 4
    for i in range(m + 1):
        a = i * math.tau / m; d = V(math.cos(a), 0, math.sin(a)); bp += [d * .2 + V(0, -.4, 0), d * .03 + V(0, hgt - .6, 0)]; bn += [d, d]; bu += [(i / m, 0), (i / m, 5)]; bc += [(.5, .5, .5, 1), (.8, .8, .8, 1)]
        if i < m: b = i * 2; bt += [b, b + 1, b + 3, b, b + 3, b + 2]
    A = lambda v: np.array(v, "f4")
    # tek ağ, iki yüzey: agac.glb ile aynı düzen
    glb(path, [("ladin", A(p), A(n), A(u), None, A(c), np.array(t, "u4"), 0), ("govde", A(bp), A(bn), A(bu), None, A(bc), np.array(bt, "u4"), 1)], ["yaprak", "kabuk"]); print(path, len(t) // 3, len(bt) // 3)
if not DORUK: spruce("models/sehir/ladin.glb", 17, 6); spruce("models/sehir/ladin_u.glb", 8, 4)

# === Haritalar, veri ===
for x, z, r in posts: G[np.hypot(QX - x, QZ - z) < r] = 2
AD = "doruk" if DORUK else "dag"; cep = [(*(P[c] + RT[c] * s * 6.3), *T[c], hR[c], s) for c, s in CEP]; PR, MV, MD, MS, MT, ALAN = P, (VX, VZ), DEDE, SHOP, trees, (X0, Z0, W, H)
GL = G
if DORUK:
    G = G.T[:, ::-1]; ht = ht.T[:, ::-1]; PR = np.stack([AX - P[:, 1], P[:, 0]], 1); MV = (AX - VZ, VX); MD = (AX - DEDE[1], DEDE[0]); MS = (AX - SHOP[1], SHOP[0], SHOP[2] - math.pi / 2)
    MT = [(round(AX - t[2], 1), t[1], t[0], t[3], t[4]) for t in trees]; cep = [(AX - c[1], c[0], -c[3], c[2], *c[4:]) for c in cep]; ALAN = (AX - Z1, X0, H, W)
Image.fromarray(np.ascontiguousarray(G)).save("models/sehir/%s_yer.png" % AD, optimize=True)
h16 = np.clip((ht + 5) * 200, 0, 65535).astype("u2"); Image.fromarray(np.dstack([h16 >> 8, h16 & 255, h16 * 0]).astype("u1")).save("models/sehir/%s_boy.png" % AD, optimize=True)
fmt = lambda v: "[" + ", ".join("%.1f" % a for a in v) + "]"
open("scripts/%s_data.gd" % AD, "w").write("""class_name %sData
## tools/make_dag.py yazar, elle değiştirilmez.
const X0 := %d
const Z0 := %d
const W := %d
const H := %d
const PX := %d
const LEN := %.1f
const TOP := %.2f
## Yolun ortası, sekiz metrede bir: x, z, yükseklik
const PX_ := %s
const PZ_ := %s
const PY_ := %s
const VILLAGE := Vector2(%.1f, %.1f)
const DEDE := Vector2(%.1f, %.1f)
const SHOP := Vector3(%.2f, %.2f, %.3f) # x, z, yön
## Cepler: yol noktası (x, z), yönü (x, z), yan
const CEP := %s
const TREES := %s
%s""" % (AD.capitalize(), *ALAN, PX, LEN, TOP, fmt(PR[::4, 0]), fmt(PR[::4, 1]), fmt(hR[::4]), *MV, *MD, *MS, json.dumps([[round(float(v), 2) for v in c[:5]] + [c[5]] for c in cep]), json.dumps(MT), "const TAS := %s # düşen kayalar: x, z, yön\nconst ARAC := %.3f # barınağın baktığı yön\n" % (json.dumps([[round(float(AX - z), 2), round(float(x), 2), round(-a - math.pi / 2, 3)] for x, z, a in TASLAR]), AY - math.pi / 2) if DORUK else ""))

# --- Dokular: dokuz kat ---
if len(sys.argv) > 1 and not DORUK:
    src = sys.argv[1]; names = ["forrest_ground_01", "rock_face_03", "forest_ground_04", "rustic_stone_wall_02", "weathered_brown_planks", "wood_plank_wall", "roof_slates_02"]; Sx = 512; A = Image.new("RGB", (Sx, Sx * 9)); B = Image.new("RGB", (Sx, Sx * 9), (128, 128, 255)); y0 = Image.open("models/sehir/yuzey.jpg").convert("RGB"); y1 = Image.open("models/sehir/yuzey_n.jpg").convert("RGB"); z = y0.width
    for i, t in enumerate(names):
        im = np.asarray(Image.open("%s/%s.jpg" % (src, t)).convert("RGB").resize((Sx, Sx), Image.LANCZOS), "f4")
        if t == "rock_face_03": gr = im.mean(2, keepdims=True); im = gr * .72 + im * .28; im = np.clip((im - im.mean()) * 1.25 + im.mean() * 1.12, 0, 255)
        if t == "forrest_ground_01": im = im * (.86, .93, .72)
        A.paste(Image.fromarray(np.clip(im, 0, 255).astype("u1")), (0, i * Sx)); B.paste(Image.open("%s/n_%s.jpg" % (src, t)).convert("RGB").resize((Sx, Sx), Image.LANCZOS), (0, i * Sx))
    for i, l in ((7, 0), (8, 5)): A.paste(y0.crop((0, l * z, z, l * z + z)).resize((Sx, Sx)), (0, i * Sx)); B.paste(y1.crop((0, l * z, z, l * z + z)).resize((Sx, Sx)), (0, i * Sx))
    A.save("models/sehir/dag.jpg", quality=88); B.save("models/sehir/dag_n.jpg", quality=90)
# --- Kuş bakışı deneme resmi ---
s = .5 + .5 * np.clip((-GYx * SUN[0] - GYz * SUN[2] + SUN[1]) / np.sqrt(1 + slope ** 2), 0, 1); im = np.dstack([s * 255 * k for k in (.6, .72, .5)]).astype("u1"); im = np.array(Image.fromarray(im[:H, :W]).resize((W * 2, H * 2))); im[GL == 0] = (60, 60, 60); im[GL == 3] = im[GL == 3] // 2 + (90, 70, 40); Image.fromarray(im).save((sys.argv[2] if len(sys.argv) > 2 else "/dev/null") if len(sys.argv) > 2 else "/tmp/dag_on.png")
