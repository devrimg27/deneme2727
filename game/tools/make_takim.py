"""Sürüş takımı: direksiyon, pedallar, vites ve el freni takim_kaynak.png'den kesilir. Kareli zemin ayıklanır, oynayan parçalar ayrılır.
python -I tools/make_takim.py tools/takim_kaynak.png ui"""
import sys, numpy as np, cv2
from PIL import Image
from scipy import ndimage as N
SRC, OUT = sys.argv[1], sys.argv[2]
a = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32); H, W = a.shape[:2]; yy, xx = np.mgrid[0:H, 0:W]
v = a.max(2); bg = (v - a.min(2) < 16) & (v > 118) & (v < 242); bg = N.binary_opening(bg, np.ones((3, 3)))
def keep(m, least):
    l, n = N.label(m); return np.isin(l, np.where(N.sum(m, l, range(n + 1)) > least)[0]) & m
bg = N.binary_closing(np.pad(keep(bg, 500), 8, constant_values=True), np.ones((7, 7)))[8:-8, 8:-8]; fg = keep(N.binary_opening(~bg, np.ones((3, 3))), 4000); fg = ~keep(~fg, 2500)
alpha = np.clip(N.gaussian_filter(N.binary_erosion(fg, iterations=1).astype(np.float32), 1.0) * 1.6 - .5, 0, 1)
def poly(ps):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.round(np.array(ps) * 8).astype(np.int32)], 1, cv2.LINE_8, 3); return N.gaussian_filter(m.astype(np.float32), .8)
def rub(cx, cy, rx, ry, hi=70):
    """Üstündeki parlak işaretleri siler: yerini çevresinin koyusuyla doldurur."""
    m = (((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 < 1) & (v > hi); m = N.binary_dilation(m, iterations=3)
    a[:] = cv2.inpaint(a.astype(np.uint8), m.astype(np.uint8), 5, cv2.INPAINT_TELEA).astype(np.float32)
def save(n, box, al, img=None):
    x0, y0, x1, y1 = box; c = np.dstack([a if img is None else img, al * 255])[y0:y1, x0:x1]; Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), "RGBA").save(f"{OUT}/{n}.png", optimize=True)
# Direksiyon
for q in ((1160, 306), (1133, 334.5), (1188, 335), (1160.5, 361)): rub(*q, 13, 13)
m = keep(N.binary_opening(alpha > .5, np.ones((9, 9))) & (xx > 612) & (xx < 1318) & (yy < 672) & ~((((xx - 966) / 124) ** 2 < 1) & (yy > 128) & (yy < 187)), 9000)
save("direksiyon", (616, 2, 1316, 672), alpha * (yy < 656) * N.binary_dilation(m, iterations=3) * ~((np.abs(xx - 966) < 126) & (yy > 126) & (yy < 192) & ~((yy > 186) & (np.abs(xx - 966) < 60))))
# Pedallar
left = [(88, 224), (102, 210), (196, 210), (215, 232), (214, 262), (205, 325), (199, 368), (184, 404), (174, 411), (106, 411), (94, 404), (82, 376), (76, 320), (82, 250)]
gas = [(480, 192), (494, 179), (588, 179), (607, 194), (607, 250), (594, 390), (583, 466), (563, 490), (457, 490), (446, 474), (448, 440), (462, 330)]
save("gaz", (440, 174, 612, 494), poly(gas))
# Otomatik arabanın freni geniştir: debriyajın yüzü düzleştirilir, orta dilimi çoğaltılır.
def side(y): return np.interp(y, [205, 250, 320, 376, 412], [84, 81, 76, 81, 88]), np.interp(y, [205, 250, 325, 368, 412], [215, 214, 206, 200, 192])
RH, RW = 210, 132; gy, gx = np.mgrid[0:RH, 0:RW].astype(np.float32); sy = gy + 205; l, r = side(sy); k = gx / (RW - 1)
flat = cv2.remap(np.dstack([a, poly(left) * 255]), (l + (r - l) * k).astype(np.float32), sy, cv2.INTER_CUBIC)
c1, c2 = 37, 91; mid = flat[:, c1:c2]; fade = np.linspace(0, 1, 10)[None, :, None]
nxt = mid.copy(); nxt[:, :10] = mid[:, :10] * fade + flat[:, c2:c2 + 10] * (1 - fade)
wide = np.concatenate([flat[:, :c1], mid, nxt, nxt, flat[:, c2:]], 1).clip(0, 255).astype(np.uint8)
Image.fromarray(wide, "RGBA").resize((wide.shape[1] * 2, RH * 2), Image.LANCZOS).save(f"{OUT}/fren.png", optimize=True)
# Pedalların altlığı: pedal yerleri yanlarındaki koyu gövdeyle dolar
b = a.copy(); brake = [(x + 192.5, y + 4) for x, y in left]; hole = N.binary_dilation((poly(left) > .02) | (poly(brake) > .02), iterations=4); hole |= N.binary_dilation(poly(gas) > .02, iterations=3); al = alpha.copy(); al[:338, :640] = 0
col = np.median(a[336:494, 207:214], 1); col = N.gaussian_filter1d(col, 3, axis=0)
for y in range(338, 494): b[y][hole[y]] = col[y - 336] * .8
al[345:420, 90:600] = np.maximum(al[345:420, 90:600], N.gaussian_filter((hole | (al > .5)).astype(np.float32), 1)[345:420, 90:600])
save("pedal_alt", (0, 334, 640, 618), al * N.binary_dilation(keep(N.binary_opening((al > .5) & ((xx < 618) | (yy > 455)) & (xx < 638), np.ones((5, 5))), 20000), iterations=2), b)
# Vites: altlık ve üstte oynayan topuz; üstündeki düz vites şeması silinir, harfi oyun yazar
rub(1489, 302, 50, 27, 60)
knob = [(1424, 300), (1430, 284), (1455, 268), (1490, 264), (1525, 270), (1552, 288), (1560, 318), (1559, 345), (1548, 375), (1530, 408), (1528, 446), (1456, 446), (1453, 410), (1436, 380), (1422, 345), (1421, 318)]
save("topuz", (1414, 260, 1566, 450), poly(knob) * np.where(yy < 385, alpha, 1))
b = a.copy(); k = poly(knob) > .02; k = N.binary_dilation(k, iterations=2) & (yy > 376); al = alpha * (yy > 381) * N.binary_dilation(keep((alpha > .5) & (yy > 381) & (xx > 1302), 20000), iterations=2)
for y in range(376, 452):
    q = np.where(k[y])[0]
    if len(q): b[y, q] = np.array([14, 14, 16])
al[382:452] = np.maximum(al[382:452], k[382:452])
save("vites_alt", (1300, 378, 1672, 768), al, b)
# El freni: kol milinde döner, gövde önünde durur
P = lambda ps: [(x / 2 + 30, y / 2 + 640) for x, y in ps]
arm = poly(P([(8, 30), (140, 14), (740, 88), (835, 112), (905, 172), (975, 252), (870, 296), (780, 345), (735, 345), (690, 300), (640, 299), (90, 230), (8, 200)]))
save("elfren_kol", (30, 644, 530, 820), alpha * arm)
save("elfren_alt", (30, 700, 612, 932), alpha * (1 - arm) * (yy > 700))
