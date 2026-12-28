"""Ağaç ve çalıların yaprak kartları: Poly Haven'ın taranmış yaprakları (island_tree_02, CC0) ince dallara tek tek dizilir.
python -I tools/make_yaprak.py <island_tree_02_leaves_diff_1k.jpg> <hedef klasör>   -> yaprak.png (geniş yaprak), igne.png (çam ve selvi)"""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
SRC, OUT = sys.argv[1:3]; R = random.Random(5); K = 2; N = 512 * K
im = Image.open(SRC).convert("RGB")
def leaf(b):
	c = im.crop(b); a = np.asarray(c).astype(float); m = Image.fromarray(((a.max(2) > 34) * 255).astype("uint8")).filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.MinFilter(3))
	g = a.mean(2, keepdims=True); a = g + (a - g) * .62; a = a * np.array([.93, 1.04, 1.0]) * (118 / max(a[a.max(2) > 34].mean(), 1))
	c = Image.fromarray(a.clip(0, 255).astype("uint8")).convert("RGBA"); c.putalpha(m); return c
LEAVES = [leaf(b) for b in ((12, 14, 152, 412), (168, 14, 348, 408), (528, 40, 668, 378), (12, 636, 190, 1008))]
def paste(card, p, ang, size, tone):
	l = R.choice(LEAVES); h = max(8, int(size)); w = max(5, int(size * R.uniform(.42, .62)))
	l = l.resize((w, h), Image.LANCZOS)
	if R.random() < .5: l = l.transpose(Image.FLIP_LEFT_RIGHT)
	a = np.asarray(l).astype(float).copy(); a[..., :3] *= np.array(tone) * np.linspace(1.12, .86, h)[:, None, None]
	q = Image.new("RGBA", (2 * h, 2 * h)); q.paste(Image.fromarray(a.clip(0, 255).astype("uint8")), (h - w // 2, 0)); q = q.rotate(-math.degrees(ang), Image.BICUBIC)
	x, y = int(p[0]) - h, int(p[1]) - h; box = [max(0, -x), max(0, -y), min(2 * h, N - x), min(2 * h, N - y)]
	if box[2] > box[0] and box[3] > box[1]: card.alpha_composite(q.crop(box), (x + box[0], y + box[1]))
def card():
	c = Image.new("RGBA", (N, N)); d = ImageDraw.Draw(c); twigs = []
	n = 15; o = R.uniform(0, 6.28)
	for i in range(n):   # göbekten dışa giden dalcıklar
		a = o + i * math.tau / n + R.uniform(-.35, .35); L = N * R.uniform(.14, .3); b = a + R.uniform(-1.2, 1.2); r = N * R.uniform(.0, .17); p = [N / 2 + math.cos(b) * r, N / 2 + math.sin(b) * r]; bend = R.uniform(-.9, .9); pts = []
		for k in range(15): pts.append((p[0], p[1], a, k / 14)); p = [p[0] + math.cos(a) * L / 14, p[1] + math.sin(a) * L / 14]; a += bend / 14
		twigs.append(pts)
	for layer in range(3):   # alttakiler gölgede, üsttekiler güneşte
		t0 = (.5, .74, 1.02)[layer]
		for pts in twigs if layer else twigs + twigs:
			d = ImageDraw.Draw(c); d.line([q[:2] for q in pts], fill=(int(92 * t0), int(78 * t0), int(56 * t0), 255), width=5 * K)
			for x, y, a, f in pts:
				for s in (-1, 1):
					if R.random() < (.95, .8, .62)[layer]:
						t = t0 * R.uniform(.82, 1.16); y_ = R.uniform(-.06, .12)
						paste(c, (x + R.uniform(-9, 9) * K, y + R.uniform(-9, 9) * K), a + math.pi / 2 + s * R.uniform(.45, 1.15) * (1 - f * .6), R.uniform(46, 68) * K * (1 - .3 * f), (t * (1 + y_), t, t * (1 - y_)))
	return c.resize((512, 512), Image.LANCZOS)
def needles():
	c = Image.new("RGBA", (N, N)); d = ImageDraw.Draw(c); tw = []
	for i in range(54):
		a = i * math.tau / 27 + R.uniform(-.3, .3); b = a + R.uniform(-1, 1); r = N * R.uniform(0, .26); tw.append((N / 2 + math.cos(b) * r, N / 2 + math.sin(b) * r, a, N * R.uniform(.12, .24), R.uniform(-.8, .8)))
	for layer in range(3):
		t0 = (.42, .7, 1.0)[layer]
		for x, y, a, L, bend in (tw if layer else tw + tw):
			for k in range(44):
				x += math.cos(a) * L / 44; y += math.sin(a) * L / 44; a += bend / 44
				for s in (-1, 1):
					g = a + s * R.uniform(.25, .95); l = R.uniform(15, 27) * K * (1 - k / 80); t = t0 * R.uniform(.7, 1.2) * 1.08
					d.line([(x, y), (x + math.cos(g) * l, y + math.sin(g) * l)], fill=(int(86 * t), int(116 * t), int(62 * t), 255), width=int(2.4 * K))
	return c.resize((512, 512), Image.LANCZOS)
def atlas(card, out):
	at = Image.new("RGBA", (1024, 1024))
	for i in range(4): at.paste(card(), (i % 2 * 512, i // 2 * 512))
	# Boşlukların rengi yaprak yeşili olsun: uzakta küçülünce kenarı kararmasın.
	a = np.asarray(at).astype(float); w = a[..., 3:] / 255; f = np.asarray(Image.fromarray((a[..., :3] * w).astype("uint8")).filter(ImageFilter.GaussianBlur(12))).astype(float) / (np.asarray(Image.fromarray((w[..., 0] * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(12))).astype(float)[..., None] / 255 + .02)
	mean = (a[..., :3] * w).sum((0, 1)) / w.sum(); print("ortalama", mean.round(), "doluluk", w.mean().round(3))
	rgb = np.where(w > .3, a[..., :3], np.where(f.sum(2, keepdims=True) > 90, f, mean)); Image.fromarray(np.dstack([rgb.clip(0, 255), a[..., 3]]).astype("uint8")).save(out, optimize=True)
if __name__ == "__main__":
	from multiprocessing import Process
	ps = [Process(target=atlas, args=q) for q in ((card, OUT + "/yaprak.png"), (needles, OUT + "/igne.png"))]
	[p.start() for p in ps]; [p.join() for p in ps]
