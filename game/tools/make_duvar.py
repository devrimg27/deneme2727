"""Duvar resmini fotoğraftan ayırır: python -I tools/make_duvar.py kaynak.png  ->  models/sehir/duvar.png
Kaynak resim oyunun sahibinindir. Boyanın çevresindeki duvar, klima ve pencere atılır; kenar aşınmış boya gibi biter."""
import os, sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
im = Image.open(sys.argv[1]).convert("RGB"); W, H = im.size
a = np.asarray(im, "f4") / 255
P = [  # boyanın dış çizgisi
 [(222, 118), (240, 92), (275, 78), (312, 90), (320, 118), (430, 118), (438, 140), (330, 156), (560, 236), (700, 262), (830, 306), (930, 318), (900, 356), (924, 400), (916, 440), (944, 478), (936, 530), (960, 590), (926, 620), (952, 660), (934, 706), (880, 660), (770, 632), (690, 580), (560, 552), (420, 478), (306, 476), (330, 524),
  (372, 536), (416, 590), (426, 640), (408, 676), (446, 740), (440, 690), (470, 628), (532, 612), (620, 622), (630, 690), (660, 684), (700, 640), (744, 684), (826, 700), (900, 748), (975, 760), (930, 812), (1016, 794), (1020, 815), (960, 852), (1012, 850), (976, 900), (1000, 950), (1022, 990), (1010, 1040), (1022, 1090), (1016, 1190), (970, 1200), (900, 1260), (720, 1340), (590, 1362), (556, 1410), (548, 1350), (404, 1430), (440, 1380), (364, 1384), (400, 1310), (350, 1345), (314, 1340), (298, 1374), (286, 1330), (230, 1300), (150, 1356), (50, 1410), (60, 1330), (98, 1230), (62, 1090), (100, 985), (160, 920), (150, 880), (200, 730), (262, 690), (258, 570), (290, 540), (246, 470), (240, 380), (226, 290), (240, 160)]]
m = Image.new("L", (W, H), 0); d = ImageDraw.Draw(m)
for p in P: d.polygon(p, fill=255)
core = np.asarray(m.filter(ImageFilter.GaussianBlur(5)), "f4") / 255
r, g, b = a[..., 0], a[..., 1], a[..., 2]; mx, mn = a.max(-1), a.min(-1); sat = (mx - mn) / np.maximum(mx, .01)
# sıva rengi: orta parlaklıkta, az doygun sarımsı gri
wall = np.clip(1 - np.abs(mx - .66) / .24, 0, 1) ** .5 * np.clip((.46 - sat) / .16, 0, 1) * np.clip((sat - .1) / .08, 0, 1) * (r > b)
wall = np.asarray(Image.fromarray((wall * 255).astype("u1")).filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.GaussianBlur(2)), "f4") / 255
# İçeride kalan sıva da biraz geçirgen olsun ki oyundaki duvarın kendisi görünsün; elin ve bayrağın içi dolu kalır.
solid = Image.new("L", (W, H), 0); e = ImageDraw.Draw(solid)
e.polygon([(372, 930), (560, 880), (950, 830), (965, 960), (700, 1020), (440, 1080), (360, 1070)], fill=255); e.polygon([(372, 930), (560, 880), (950, 830), (965, 960), (700, 1020), (440, 1080), (360, 1070)], fill=255); e.polygon([(276, 156), (920, 330), (905, 620), (760, 610), (540, 530), (310, 455), (268, 440)], fill=255); e.polygon([(270, 580), (350, 530), (420, 610), (400, 660), (350, 760), (380, 840), (330, 1010), (270, 1110), (190, 1240), (90, 1100), (110, 1000), (190, 850), (215, 730), (270, 690)], fill=255)
solid = np.asarray(solid.filter(ImageFilter.GaussianBlur(6)), "f4") / 255
al = core * np.maximum(1 - wall * .95, solid)
al = np.clip((al - .08) / .8, 0, 1)
x0, y0, x1, y1 = 40, 68, 1024, 1420
rgb = a[y0:y1, x0:x1]; al = al[y0:y1, x0:x1]
# saydam yerlerin rengi komşusundan yayılır: uzaktan bakınca açık çerçeve çıkmasın
blur = np.asarray(Image.fromarray((np.dstack([rgb * al[..., None]]) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(9)), "f4") / 255
ba = np.asarray(Image.fromarray((al * 255).astype("u1")).filter(ImageFilter.GaussianBlur(9)), "f4") / 255
rgb = np.where(al[..., None] > .5, rgb, np.clip(blur / np.maximum(ba, .02)[..., None], 0, 1))
out = Image.fromarray((np.dstack([rgb, al]) * 255).astype("u1"), "RGBA")
q = np.asarray(out.resize((768, 1056), Image.LANCZOS))
c = Image.new("RGBA", (768, 1056)); c.paste(Image.fromarray(q), (0, 0))
c.save(sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../models/sehir/duvar.png"), optimize=True)
