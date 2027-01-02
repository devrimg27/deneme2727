"""Ön konsol ve direksiyon: her arabanın yaşına ve sınıfına göre kendi takımı (tarifler tools/kokpit_tarif.py). Gölgesi köşe rengine pişer.
python -I tools/make_kokpit.py <oyun klasörü> yazi            -> models/kokpit/yazi.png
python -I tools/make_kokpit.py <oyun klasörü> <araba,araba>   -> models/kokpit/<araba>.glb
Ölçüler: tools/kokpit_olcu.json (göstergenin yeri, uzaklığı, kabinin yarı eni). Takım kendi arabasının ölçüsünde çıkar, oyunda esnetilmez.
Eksen (oyun): x ileri, y yukarı, z sağ. Konsolun sıfırı gösterge camının ortası; direksiyonun sıfırı göbeği, x ekseni mil."""
import sys, os, json, math
ROOT, NE = sys.argv[1], sys.argv[2]; P = math.pi; OUT = ROOT + "/models/kokpit"; os.makedirs(OUT, exist_ok=True)
TARIF = {}; exec(open(ROOT + "/tools/kokpit_tarif.py", encoding="utf-8").read(), TARIF); CAR = TARIF["CAR"]; ADLAR = list(CAR)

# ---------------------------------------------------------------- ortak yazı sayfası: (x, y, en, boy)
AW, AH = 2048, 1280
YER = {"lcd_yesil": (0, 0, 470, 100), "lcd_turuncu": (0, 104, 470, 100), "lcd_mavi": (0, 208, 470, 100), "lcd_kirmizi": (0, 312, 470, 100), "olcek": (0, 416, 470, 80), "klima": (0, 500, 470, 80), "klima_k": (0, 584, 470, 72),
    "harita": (480, 0, 640, 360), "kare": (1124, 0, 640, 360), "dik": (1770, 0, 278, 480), "genis": (480, 364, 1000, 270), "dalga": (1484, 364, 280, 270),
    **{n: (i * 204, 664, 200, 200) for i, n in enumerate(["isi", "hava", "ses", "saat", "g_yag", "g_amper", "g_turbo", "g_hararet", "egim"])}, "kaset": (1840, 490, 208, 130),
    **{"ad_" + k: (i % 6 * 340, 880 + i // 6 * 70, 336, 66) for i, k in enumerate(ADLAR)}, **{"am_" + k: (i * 84, 1170, 80, 80) for i, k in enumerate(ADLAR)}}
for i, k in enumerate(ADLAR[24:]): YER["ad_" + k] = (1840, 628 + i * 44, 204, 40); YER["am_" + k] = (1842 + i * 68, 766, 64, 64)   # sonradan gelenler: eskilerin yeri oynamasın
UV = lambda n: (lambda r: (r[0] / AW, 1 - (r[1] + r[3]) / AH, (r[0] + r[2]) / AW, 1 - r[1] / AH))(YER[n])
def sayfa():
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new("RGBA", (AW, AH), (0, 0, 0, 0)); d = ImageDraw.Draw(im); F = lambda n: ImageFont.truetype(ROOT + "/fonts/Baloo2.ttf", n)
    def al(n, renk=None):
        x, y, w, h = YER[n]
        if renk: d.rectangle((x, y, x + w - 1, y + h - 1), fill=renk)
        return x, y, w, h
    # yön haritası
    x, y, w, h = al("harita", (34, 42, 50))
    for i in range(9): d.line((x + i * 90 - 60, y, x + i * 90 + 40, y + h), fill=(66, 78, 88), width=9)
    for i in range(5): d.line((x, y + 30 + i * 84, x + w, y + 10 + i * 84), fill=(66, 78, 88), width=9)
    d.polygon([(x + 420, y + 100), (x + 560, y + 92), (x + 580, y + 180), (x + 440, y + 186)], fill=(44, 84, 58)); d.line([(x + 180, y + h), (x + 160, y + 270), (x + 330, y + 262), (x + 292, y + 100), (x + 640, y + 80)], fill=(70, 160, 255), width=13, joint="curve")
    d.polygon([(x + 330, y + 238), (x + 312, y + 282), (x + 330, y + 272), (x + 348, y + 282)], fill=(255, 255, 255)); d.rectangle((x, y, x + w - 1, y + 52), fill=(16, 22, 28)); d.text((x + 18, y + 29), "300 m  Sahil Caddesi", font=F(32), fill=(240, 245, 248), anchor="lm"); d.text((x + w - 16, y + 29), "12:45", font=F(32), fill=(240, 245, 248), anchor="rm")
    # dik tablet
    x, y, w, h = al("dik", (12, 15, 20)); d.rectangle((x, y + 40, x + w, y + 250), fill=(36, 46, 52))
    for i in range(6): d.line((x + i * 56, y + 40, x + i * 56 - 40, y + 250), fill=(70, 82, 90), width=6)
    d.line([(x + 110, y + 250), (x + 140, y + 150), (x + 278, y + 110)], fill=(255, 140, 40), width=9); d.text((x + 14, y + 21), "12:45", font=F(28), fill=(235, 240, 245), anchor="lm"); d.text((x + w - 14, y + 21), "4x4", font=F(28), fill=(255, 150, 50), anchor="rm")
    d.rounded_rectangle((x + 12, y + 262, x + w - 12, y + 360), 12, fill=(30, 36, 44)); d.text((x + w / 2, y + 292), "Hurda FM", font=F(32), fill=(240, 240, 240), anchor="mm"); d.rectangle((x + 40, y + 328, x + w - 40, y + 334), fill=(80, 88, 98)); d.rectangle((x + 40, y + 328, x + 150, y + 334), fill=(255, 140, 40))
    d.text((x + 60, y + 420), "22°", font=F(50), fill=(110, 190, 255), anchor="mm"); d.text((x + w - 60, y + 420), "22°", font=F(50), fill=(255, 120, 90), anchor="mm")
    # kutulu menü
    x, y, w, h = al("kare", (14, 18, 26)); d.text((x + 22, y + 30), "12:45", font=F(34), fill=(235, 240, 245), anchor="lm"); d.text((x + w - 22, y + 30), "22°", font=F(34), fill=(235, 240, 245), anchor="rm")
    for i, (t, c) in enumerate((("Müzik", (214, 70, 60)), ("Telefon", (60, 170, 90)), ("Yol", (50, 120, 220)), ("Araba", (230, 150, 40)), ("Hava", (70, 165, 200)), ("Ayar", (120, 125, 140)))):
        a, b = x + 24 + i % 3 * 202, y + 62 + i // 3 * 146; d.rounded_rectangle((a, b, a + 188, b + 132), 18, fill=c); d.text((a + 94, b + 70), t, font=F(38), fill=(255, 255, 255), anchor="mm")
    for n, bg, c in (("lcd_yesil", (18, 34, 22), (120, 255, 150)), ("lcd_turuncu", (30, 14, 6), (255, 140, 40)), ("lcd_mavi", (8, 18, 40), (140, 205, 255)), ("lcd_kirmizi", (26, 6, 6), (255, 70, 50))):
        x, y, w, h = al(n, bg); d.text((x + 16, y + h / 2 + 4), "FM1", font=F(30), fill=c, anchor="lm"); d.text((x + 100, y + h / 2 + 6), "98.4", font=F(84), fill=c, anchor="lm"); d.text((x + 290, y + 30), "HURDA FM", font=F(28), fill=c, anchor="lm"); d.text((x + 290, y + 72), "12:45", font=F(34), fill=c, anchor="lm")
    x, y, w, h = al("olcek", (30, 27, 20)); K = (240, 225, 180)
    for i in range(41): d.line((x + 20 + i * 10.7, y + 36, x + 20 + i * 10.7, y + (52 if i % 5 else 60)), fill=K, width=2)
    for i, t in enumerate(("55", "60", "70", "80", "100", "120", "140", "160")): d.text((x + 30 + i * 58, y + 20), t, font=F(26), fill=K, anchor="mm")
    d.rectangle((x + 214, y + 4, x + 219, y + h - 4), fill=(255, 70, 40))
    for n, bg, c in (("klima", (8, 16, 22), (190, 230, 245)), ("klima_k", (24, 10, 4), (255, 150, 60))):
        x, y, w, h = al(n, bg); d.text((x + 70, y + h / 2 + 4), "22.0", font=F(54), fill=c, anchor="mm"); d.text((x + w - 70, y + h / 2 + 4), "21.5", font=F(54), fill=c, anchor="mm"); d.text((x + w / 2, y + h / 2 + 3), "OTO", font=F(34), fill=c, anchor="mm")
        for q in range(5): d.rectangle((x + 275 + q * 12, y + h / 2 + 14 - q * 6, x + 282 + q * 12, y + h / 2 + 18), fill=c)
    # geniş ekran: harita, müzik, saat
    x, y, w, h = al("genis", (12, 14, 18)); im.paste(im.crop((YER["harita"][0], 60, YER["harita"][0] + 480, 330)), (x, y)); d.rounded_rectangle((x + 500, y + 20, x + 740, y + h - 20), 18, fill=(58, 34, 20)); d.text((x + 620, y + 80), "Hurda FM", font=F(38), fill=(255, 235, 215), anchor="mm"); d.text((x + 620, y + 180), "98.4", font=F(76), fill=(255, 190, 120), anchor="mm")
    d.rounded_rectangle((x + 756, y + 20, x + w - 18, y + h - 20), 18, fill=(28, 34, 44)); d.text((x + 868, y + 90), "12:45", font=F(70), fill=(240, 244, 248), anchor="mm"); d.text((x + 868, y + 180), "22° Açık", font=F(38), fill=(150, 200, 235), anchor="mm")
    x, y, w, h = al("dalga", (6, 10, 14))
    for i in range(13): q = 20 + int(170 * abs(math.sin(i * 1.7) * math.cos(i * .6))); d.rectangle((x + 14 + i * 20, y + h - 20 - q, x + 28 + i * 20, y + h - 20), fill=(90, 225, 235))
    # düğme çevreleri
    def halka(n, r0, r1, m, renk, w0=5, a0=135, a1=405):
        x, y, w, h = YER[n]
        for i in range(m):
            a = math.radians(a0 + (a1 - a0) * i / (m - 1)); c = renk(i / (m - 1)); d.line((x + 100 + math.cos(a) * r0, y + 100 + math.sin(a) * r0, x + 100 + math.cos(a) * r1, y + 100 + math.sin(a) * r1), fill=c, width=w0)
    halka("isi", 84, 97, 15, lambda t: (int(80 + 175 * t), int(150 - 80 * t), int(255 - 195 * t), 255), 8); halka("hava", 84, 97, 9, lambda t: (230, 235, 238, 255), 5); halka("ses", 86, 96, 25, lambda t: (190, 196, 200, 255), 3)
    x, y, w, h = YER["saat"]; d.ellipse((x + 2, y + 2, x + 197, y + 197), fill=(244, 238, 222)); halka("saat", 76, 92, 13, lambda t: (30, 28, 26, 255), 5, 0, 360); d.line((x + 100, y + 100, x + 66, y + 62), fill=(20, 20, 22), width=9); d.line((x + 100, y + 100, x + 172, y + 98), fill=(20, 20, 22), width=6); d.ellipse((x + 92, y + 92, x + 108, y + 108), fill=(150, 30, 20))
    for n, t, a in (("g_yag", "YAĞ", 250), ("g_amper", "VOLT", 285), ("g_turbo", "TURBO", 170), ("g_hararet", "ISI", 230)):
        x, y, w, h = YER[n]; d.ellipse((x + 2, y + 2, x + 197, y + 197), fill=(10, 12, 14)); halka(n, 72, 90, 9, lambda t: (255, 80, 50, 255) if t > .85 else (236, 238, 236, 255), 5, 150, 390); d.text((x + 100, y + 150), t, font=F(36), fill=(236, 238, 236), anchor="mm"); q = math.radians(a); d.line((x + 100, y + 100, x + 100 + math.cos(q) * 78, y + 100 + math.sin(q) * 78), fill=(255, 90, 40), width=8); d.ellipse((x + 88, y + 88, x + 112, y + 112), fill=(60, 62, 66))
    x, y, w, h = YER["egim"]; d.ellipse((x + 2, y + 2, x + 197, y + 197), fill=(16, 18, 20)); d.pieslice((x + 12, y + 12, x + 187, y + 187), 0, 180, fill=(110, 78, 46)); halka("egim", 74, 88, 13, lambda t: (236, 238, 236, 255), 4, 180, 360); d.line((x + 40, y + 100, x + 160, y + 100), fill=(255, 210, 60), width=7); d.line((x + 100, y + 100, x + 100, y + 70), fill=(255, 210, 60), width=7)
    x, y, w, h = al("kaset", (22, 23, 25)); d.text((x + w / 2, y + 40), "STEREO", font=F(40), fill=(200, 205, 208), anchor="mm"); d.rectangle((x + 16, y + 74, x + w - 16, y + 112), fill=(4, 4, 5))
    for k in ADLAR:
        x, y, w, h = YER["ad_" + k]; t = CAR[k]["ad"]; n = 62
        while d.textlength(t, font=F(n)) > w - 12: n -= 2
        d.text((x + w / 2, y + h / 2 + 5), t, font=F(n), fill=(222, 224, 226), anchor="mm")
        x0, y0_, w0, _ = YER["am_" + k]; x, y = 0, 0; ana, d0 = im, d; im = Image.new("RGBA", (80, 80), (0, 0, 0, 0)); d = ImageDraw.Draw(im); q = CAR[k].get("amblem", "yuvar"); c = (28, 30, 34)
        if q == "yuvar": d.ellipse((x + 1, y + 1, x + 78, y + 78), fill=(206, 210, 214)); d.ellipse((x + 7, y + 7, x + 72, y + 72), fill=c)
        elif q == "kalkan": d.polygon([(x + 6, y + 4), (x + 74, y + 4), (x + 74, y + 46), (x + 40, y + 78), (x + 6, y + 46)], fill=(206, 210, 214)); d.polygon([(x + 12, y + 10), (x + 68, y + 10), (x + 68, y + 43), (x + 40, y + 70), (x + 12, y + 43)], fill=(130, 24, 18))
        else: d.rounded_rectangle((x + 1, y + 16, x + 78, y + 63), 14, fill=(206, 210, 214)); d.rounded_rectangle((x + 6, y + 21, x + 73, y + 58), 10, fill=c)
        d.text((x + 40, y + 43), "".join(s[0] for s in t.split() if s[0].isalpha())[:2], font=F(38 if q != "kalkan" else 34), fill=(236, 238, 240), anchor="mm")
        ana.paste(im.resize((w0, w0), Image.LANCZOS), (x0, y0_)); im, d = ana, d0
    im.save(OUT + "/yazi.png")
if NE == "yazi": sayfa(); sys.exit()

import bpy, numpy as np
from mathutils import Vector, Matrix
sc = None; PARTS = {}; YAZI = {}; B = None
G = lambda x, y, z: Vector((x, -z, y))
RENK0 = {"ust": ((.040, .041, .044), 0, .75), "alt": ((.060, .060, .063), 0, .7), "gece": ((.012, .012, .013), 0, .5), "gumus": ((.44, .43, .42), .93, .3), "krom": ((.8, .81, .83), 1, .2), "piyano": ((.010, .010, .011), .25, .12), "dikis": ((.42, .36, .28), 0, .8), "deri": ((.034, .033, .033), 0, .6), "kirmizi": ((.24, .012, .01), 0, .4), "ahsap": ((.062, .030, .015), .12, .3), "acikahsap": ((.125, .074, .040), .12, .3), "karbon": ((.022, .023, .026), .3, .3), "bej": ((.17, .145, .11), 0, .7), "gri": ((.115, .117, .12), 0, .7), "turuncu": ((.24, .07, .008), 0, .5), "mavi": ((.02, .06, .2), 0, .5), "krem": ((.22, .205, .17), 0, .5), "boya": ((.2, .2, .2), 0, .3)}
RENK = dict(RENK0)
def emit(node, me, renk):
    c, m, _ = RENK[renk]; q = np.tile((*c, m), len(me.loops)).astype("f4").reshape(-1, 4)
    if "ahsap" in renk or renk == "karbon":   # damar ve örgü
        ko = np.array([me.vertices[l.vertex_index].co for l in me.loops]); q[:, :3] *= (.72 + .5 * np.abs(np.sin(ko[:, 1] * 95 + 3 * np.sin(ko[:, 1] * 23) + ko[:, 2] * 260)))[:, None] if renk != "karbon" else (.7 + .9 * ((np.floor(ko[:, 1] * 160) + np.floor(ko[:, 2] * 160)) % 2))[:, None]
    me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER").data.foreach_set("color", q.ravel())
    o = bpy.data.objects.new(node, me); sc.collection.objects.link(o); PARTS.setdefault(node, []).append(o); return o
def mesh(v, f, smooth=True):
    me = bpy.data.meshes.new("m"); me.from_pydata([G(*p) for p in v], [], f); me.validate(); me.update()
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons)); return me
def finish(o, bev=0., seg=2, ang=35, sub=0):
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    if bev:
        q = o.modifiers.new("b", "BEVEL"); q.width = bev; q.segments = seg; q.limit_method = "ANGLE"; q.angle_limit = math.radians(ang); q.harden_normals = True; bpy.ops.object.modifier_apply(modifier="b")
    q = o.modifiers.new("w", "WEIGHTED_NORMAL"); q.keep_sharp = True; bpy.ops.object.modifier_apply(modifier="w"); o.select_set(False); return o
def kutu(node, c, s, renk, bev=.004, seg=2, M=None):
    """c: orta, s: boy; M: oyun ekseninde döndürme (yerel -> dünya)"""
    v = [(a * s[0] / 2, b * s[1] / 2, d * s[2] / 2) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]; M = M or Matrix.Identity(4)
    v = [tuple(Vector(c) + (M @ Vector(p))) for p in v]; return finish(emit(node, mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]), renk), min(bev, min(s) * .45), seg)
def loft(node, rings, renk, close=False, cap=False, bev=0., ang=35, yon=None):
    n = len(rings[0]); v = [p for r in rings for p in r]; f = [(i * n + a, i * n + (a + 1) % n, (i + 1) * n + (a + 1) % n, (i + 1) * n + a) for i in range(len(rings) - 1) for a in range(n if close else n - 1)]
    if cap: f += [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]
    o = finish(emit(node, mesh(v, f), renk), bev, ang=ang)
    if yon:   # açık yüzey: sürücüye bakan tarafı görünsün
        q = G(*yon)
        if sum(p.normal.dot(q) * p.area for p in o.data.polygons) < 0: o.data.flip_normals()
    return o
def dugme(node, c, r, h, renk, M, n=28, ring=None):
    """x eksenine bakan düğme; M ile döner"""
    prof = [(0, r), (-h * .8, r * .96), (-h, r * .82), (-h, 0.0005)]
    if ring: dugme(node, c, r * 1.16, h * .35, ring, M, n)
    loft(node, [[tuple(Vector(c) + M @ Vector((x, math.cos(a * 2 * P / n) * q, math.sin(a * 2 * P / n) * q))) for a in range(n)] for x, q in prof], renk, True)
EG = lambda d: Matrix.Rotation(math.radians(d), 4, "Z")   # yüzü yukarı yatırır (oyun ekseninde z çevresi)
def yazi(node, c, w, h, ad, M):
    YAZI.setdefault(node, []).append(([tuple(Vector(c) + M @ Vector(p)) for p in ((0, -h / 2, -w / 2), (0, -h / 2, w / 2), (0, h / 2, w / 2), (0, h / 2, -w / 2))], UV(ad)))
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
BIR = Matrix.Identity(4)
# Gövdenin yandan görünüşü: camdan başlar, sürücüye döner, dizlerin üstünde içeri girer. İkinci sayı: üst döşemenin bittiği nokta.
KESIT = {
 "yumusak": ([(.36, .012), (.24, .012), (.12, .004), (.05, -.008), (.0, -.018), (-.033, -.028), (-.044, -.040), (-.045, -.052), (-.039, -.064), (-.025, -.072), (-.021, -.080), (-.025, -.122), (-.033, -.182), (-.025, -.212), (-.011, -.224), (.005, -.242), (.03, -.302), (.075, -.352), (.155, -.362)], 8),
 "kutu": ([(.36, .010), (.2, .008), (.06, .004), (.0, .0), (-.034, -.004), (-.040, -.008), (-.043, -.016), (-.043, -.048), (-.037, -.053), (-.025, -.055), (-.021, -.060), (-.018, -.13), (-.016, -.19), (-.010, -.212), (.02, -.225), (.06, -.23), (.1, -.27), (.2, -.28)], 8),
 "ince": ([(.36, .0), (.15, .0), (.04, -.002), (-.004, -.006), (-.017, -.013), (-.022, -.023), (-.018, -.032), (-.010, -.037), (-.007, -.044), (-.004, -.15), (-.001, -.185), (.008, -.2), (.03, -.206), (.2, -.21)], 6),
 "raf": ([(.36, .008), (.2, .006), (.06, .0), (.0, -.008), (-.035, -.018), (-.050, -.028), (-.054, -.038), (-.050, -.048), (-.030, -.054), (-.014, -.060), (-.010, -.085), (-.016, -.106), (-.042, -.115), (-.053, -.126), (-.053, -.144), (-.040, -.162), (-.010, -.195), (.04, -.25), (.1, -.30), (.2, -.31)], 8),
 "dik": ([(.36, .004), (.2, .004), (.06, .002), (.0, .0), (-.022, -.004), (-.030, -.012), (-.030, -.028), (-.022, -.035), (-.017, -.044), (-.020, -.12), (-.027, -.2), (-.023, -.25), (-.01, -.28), (.04, -.31), (.2, -.32)], 6),
 "pist": ([(.36, .0), (.2, -.004), (.08, -.012), (.02, -.026), (-.02, -.042), (-.034, -.054), (-.036, -.064), (-.028, -.074), (-.010, -.082), (.0, -.094), (.004, -.14), (.014, -.17), (.04, -.2), (.1, -.24), (.2, -.25)], 7)}

def konsol(k, s):
    o = OLCU[k]; far = o["far"] / .7; pz = o["p"][2]; room = .56 if k == "simsek" else min(1.0, max(o["room"], o["ext"] * .84))
    L, R = -(room + pz) / far, (room - pz) / far; K = "konsol"; prof, kir = KESIT[s["kesit"]]
    W, H = .176, .076; T = EG(-21); en = s.get("en", .25); zc = max(-pz / far, W + .03 + en / 2); en = min(en, 2 * (R - zc) - .1); z0, z1 = zc - en / 2, zc + en / 2; donuk = s.get("don", 0)
    def kesit(z):
        orta = ss(z0 - .05, z0, z) * (1 - ss(z1, z1 + .06, z)) * s.get("karin", .6); uc = max(ss(-L - .1, -L, -z), ss(R - .09, R, z)); t = .005 * ss(z1, z1 + .15, z) - .03 * uc
        return [(x - (.02 * orta if x < .1 else 0) + .012 * uc * (x < .1), y + t * (1 if x < .1 else .5)) for x, y in prof]
    zs = np.array(sorted({round(float(q), 4) for q in np.concatenate([np.linspace(L, R, 34), np.linspace(z0 - .06, z0 + .01, 5), np.linspace(z1 - .01, z1 + .07, 5), np.linspace(L, L + .1, 6), np.linspace(R - .09, R, 6)])}))
    A = [kesit(z) for z in zs]
    loft(K, [[(x, y, z) for x, y in q[:kir + 1]] for z, q in zip(zs, A)], "ust", yon=(-.3, 1, 0)); loft("boya" if s.get("boyali") else K, [[(x, y, z) for x, y in q[kir:]] for z, q in zip(zs, A)], "boya" if s.get("boyali") else "alt", yon=(-1, 0, 0))
    def yuz(z, y):   # ön yüzde, verilen yükseklikteki nokta
        q = kesit(z)
        for (xa, ya), (xb, yb) in zip(q[kir:], q[kir + 1:]):
            if yb <= y <= ya: return xa + (xb - xa) * (ya - y) / max(1e-6, ya - yb)
        return q[-1][0] if y < q[-1][1] else q[kir][0]
    if s.get("dikis"):
        for z in np.arange(L + .02, R - .02, .0135):
            if abs(z) < W + .012: continue
            q = kesit(z); i = kir - 2; kutu(K, (q[i][0] - .0006, q[i][1] + .003, z), (.0022, .0022, .0085), "dikis", 0)
    def serit(a, b, y0, y1, renk, out=.0025, node=K):
        """Ön yüzü izleyen kaplama: a..b boyunca, y0 (üst) ile y1 (alt) arası."""
        if b - a < .03: return
        z = np.linspace(a, b, max(4, int((b - a) / .05))); ys = np.linspace(y0, y1, max(2, int((y0 - y1) / .012) + 1)); r = []
        for q in z: r.append([(yuz(q, y0) + .005, y0, q)] + [(yuz(q, y) - out, y, q) for y in ys] + [(yuz(q, y1) + .005, y1, q)])
        loft(node, r, renk, True, True, .0012)
    def izgara(c, w, h, M, renk="gumus", yuvar=False, n=0):
        c = Vector(c)
        if yuvar:
            r = min(w, h) / 2; loft(K, [[tuple(c + M @ Vector((x, math.cos(a) * q, math.sin(a) * q))) for a in np.linspace(0, 2 * P, 32, endpoint=False)] for x, q in ((.008, r * 1.02), (-.006, r * 1.02), (-.009, r * .97), (-.007, r * .86), (.004, r * .84), (.004, .0005))], renk, True)
            kutu(K, c + M @ Vector((-.001, 0, 0)), (.003, r * 1.55, r * 1.1), "gece", .001, 1, M)
            for i in range(-2, 3): kutu(K, c + M @ Vector((-.004, 0, 0)), (.006, .0032, r * 1.68 * math.sqrt(1 - (i * .3) ** 2)), "ust", .0008, 1, M @ Matrix.Translation((0, i * r * .3, 0)) if False else M) if i == 0 else kutu(K, c + M @ Vector((-.004, i * r * .3, 0)), (.006, .003, r * 1.68 * math.sqrt(1 - (i * .3) ** 2)), "ust", .0008, 1, M)
            dugme(K, c + M @ Vector((-.005, 0, 0)), r * .2, .005, renk, M, 16); return
        kutu(K, c + M @ Vector((.004, 0, 0)), (.014, h, w), renk, min(.006, h * .2), 3, M); kutu(K, c + M @ Vector((-.0032, 0, 0)), (.002, h - .01, w - .01), "gece", .001, 1, M)
        n = n or max(2, int(h / .011))
        for i in range(n): kutu(K, c + M @ Vector((-.0052, (i - (n - 1) / 2) * (h - .014) / max(1, n - 1) * .9, 0)), (.0062, .0026, w - .012), "ust", .0008, 1, M @ EG(14))
        kutu(K, c + M @ Vector((-.009, 0, 0)), (.006, h * .3, .007), "piyano", .002, 2, M)
    py = s.get("petek_y", -.09); pr = s.get("petek_renk", "gumus"); yv = s.get("petek", "kare")
    uz = min(.1, (-W - .025 - L) - .02)
    # yanlardaki petekler
    if yv != "yok":
        for z, w in ((L + .02 + uz / 2, uz), (R - .075, .1)):
            h = {"kare": .056, "yuvar": .068, "ince": .032}[yv]; w = w if w > .04 else .04
            izgara((yuz(z, py) - .004, py, z), w, h, EG(-6), pr, yv == "yuvar")
    # yolcu tarafı
    ya, yb = z1 + .03, R - (.14 if yv != "yok" and s.get("petek_y", -.09) > -.12 else .02)
    for a, b, renk, *q in s.get("seritler", []):
        serit(ya, yb, a, b, renk, *q); serit(L + .02 + (uz + .012 if yv != "yok" else 0), -W - .022, a, b, renk, *q)
    if s.get("goz"):
        a, b = s["goz"]; serit(ya, R - .03, a + .003, b - .003, "gece", .0012); serit(ya + .004, R - .034, a, b, s.get("goz_renk", "alt") if not s.get("boyali") else "boya", .005, "boya" if s.get("boyali") else K); q = (ya + R - .03) / 2; x = yuz(q, a - .02)
        if s.get("mandal", "cubuk") == "cubuk": kutu(K, (x - .008, a - .016, q), (.008, .010, .08), pr, .003)
        else: dugme(K, (x - .005, a - .02, q), .011, .012, "krom", BIR, 20)
    if s.get("ad_y"): y = s["ad_y"]; w = s.get("ad_en", .15); q = ya + w * .55 + .03 + abs(donuk) * .1; yazi("konsol_etiket", (yuz(q, y) - .0068, y, q), w, w * .196, "ad_" + k, EG(-3))
    if s.get("tutamak"):   # yolcunun tutunduğu kol
        z, y = (ya + R - .05) / 2, s["tutamak"]; x = yuz(z, y); w = min(.13, (R - .05 - ya) / 2 - .01); c = [(x + .005, y, z - w), (x - .032, y, z - w * .86), (x - .034, y, z), (x - .032, y, z + w * .86), (x + .005, y, z + w)]
        loft(K, [[(p[0] + math.cos(a) * .007, p[1] + math.sin(a) * .009, p[2] + (math.cos(a) * .007 if 0 < i < 4 and i != 2 else 0) * (-1 if i > 2 else 1)) for a in np.linspace(0, 2 * P, 10, endpoint=False)] for i, p in enumerate(c)], s.get("tutamak_renk", "ust"), True, True)
    # orta sütun: tarifteki sıralar yukarıdan aşağı dizilir
    sira = s["orta"]; BOY = {"petek": .056, "petek_ince": .034, "petek_yuvar": .07, "lcd": .034, "teyp": .052, "radyo": .05, "klima3": .056, "klima2": .05, "klimalcd": .042, "surgu": .05, "dugme": .016, "saatler": .062, "saat": .05, "bos": .012, "goz": .05, "harita": 0, "kare": 0, "dik": 0, "genis": 0, "kaset": .05, "dortlu": .018, "rolik": .016}
    ic = en - .03; ek = lambda n: ic * {"harita": .5, "kare": .5, "dik": 1.25, "genis": .27}.get(n, 0) * s.get("ekran", 1)
    top = s.get("orta_y", -.05); boy = sum(max(BOY[n], ek(n)) + .008 for n in sira) + .012; eg = s.get("yatik", 8); M = Matrix.Rotation(donuk, 4, "Y") @ EG(-eg); cy = top - boy / 2; x0 = min(yuz(q, y) - (y - cy) * math.tan(math.radians(eg)) for y in np.linspace(max(top - boy, -.2), min(top, prof[kir][1]), 24) for q in (zc, z0, z1)) - s.get("cikik", .012); C = Vector((x0 + .012, cy, zc))
    Q = lambda x, y, z: C + M @ Vector((x, y, z)); on = s.get("orta_renk", "piyano")
    if sira: kutu(K, Q(.022, 0, 0), (.07, boy + .02, en + .022), s.get("orta_cerceve", "ust"), .014, 4, M); kutu(K, Q(-.0125, 0, 0), (.004, boy, en), on, .0018, 2, M)
    y = boy / 2 - .008
    def tus(q, yy, w, h, renk="alt", x=-.0165): kutu(K, Q(x, yy, q), (.005, h, w), renk, .0016, 2, M)
    for n in sira:
        h = max(BOY[n], ek(n)); c = y - h / 2; y -= h + .008; f = -.0147
        if n.startswith("petek"):
            m = s.get("orta_petek", 2); yu = n == "petek_yuvar"; w = (ic - (.03 if "dortlu" not in sira else .006)) / m
            for i in range(m): izgara(Q(-.0165, c, (i - (m - 1) / 2) * (ic - w) / max(1, m - 1) if m > 1 else 0), w if not yu else h, h, M, pr, yu)
            if m == 2 and "dortlu" not in sira: tus(0, c, .016, .018, "kirmizi")
        elif n in ("lcd", "teyp"):
            w = ic - .06; kutu(K, Q(-.0146, c, 0), (.003, h, ic), "gece", .0015, 2, M); yazi("konsol_yazi", Q(-.0163, c + (.009 if n == "teyp" else 0), 0), w * .92, .028, s.get("lcd", "lcd_yesil"), M)
            for q in (-1, 1): dugme(K, Q(-.0155, c, q * (ic / 2 - .016)), .0125, .014, "ust", M, 22, "gumus")
            if n == "teyp":
                for i in range(6): tus((i - 2.5) * w / 6, c - .017, w / 6 - .004, .009)
        elif n == "kaset":
            kutu(K, Q(-.0146, c, 0), (.004, h, ic), "gece", .0015, 2, M); yazi("konsol_etiket", Q(-.0168, c, -.01), h * 1.5, h * .92, "kaset", M); yazi("konsol_yazi", Q(-.0168, c + .008, .062), .05, .0125, s.get("lcd", "lcd_yesil"), M)
            for i in range(3): tus(.045 + i * .017, c - .013, .014, .01, "gumus")
            for q in (-1, 1): dugme(K, Q(-.0155, c, -ic / 2 + .013 if q < 0 else ic / 2 - .012), .010, .013, "gumus", M, 20)
        elif n == "radyo":   # eski radyo: ölçek, iki krom düğme, beş tuş
            kutu(K, Q(-.0146, c, 0), (.004, h, ic), "krom", .003, 2, M); kutu(K, Q(-.0162, c, 0), (.003, h - .008, ic - .008), "gece", .002, 2, M); yazi("konsol_yazi", Q(-.0181, c + .008, 0), ic - .075, .022, "olcek", M)
            for i in range(5): tus((i - 2) * (ic - .08) / 5, c - .0135, (ic - .08) / 5 - .003, .0105, "krem", -.019)
            for q in (-1, 1): dugme(K, Q(-.0175, c, q * (ic / 2 - .019)), .0125, .016, "krom", M, 22)
        elif n in ("klima3", "klima2"):
            m = int(n[-1]); r = min(.024, h * .43); 
            for i, a in zip(range(m), ("isi", "hava", "ses")):
                q = (i - (m - 1) / 2) * (ic - r * 2.6) / (m - 1); dugme(K, Q(f, c, q), r, .016, s.get("dugme_renk", "ust"), M, 30, pr); kutu(K, Q(-.0312, c + r * .5, q), (.002, r * .6, .0025), "gumus" if s.get("dugme_renk", "ust") == "ust" else "gece", .0006, 1, M); yazi("konsol_etiket", Q(-.01495, c, q), r * 2.95, r * 2.95, a, M)
            if m == 2:
                for i in range(4): tus((i % 2 - .5) * .03, c + (.012 if i < 2 else -.012), .026, .018)
        elif n == "klimalcd":
            kutu(K, Q(-.0146, c, 0), (.003, h, ic), "gece", .0015, 2, M); yazi("konsol_yazi", Q(-.0163, c + .007, 0), ic - .07, .024, s.get("klima", "klima"), M)
            for q in (-1, 1): dugme(K, Q(-.0155, c, q * (ic / 2 - .018)), .0145, .012, "ust", M, 24, "gumus")
            for i in range(6): tus((i - 2.5) * (ic - .08) / 6, c - .0145, (ic - .08) / 6 - .003, .009)
        elif n == "surgu":   # sürgülü kalorifer
            kutu(K, Q(-.0146, c, 0), (.003, h, ic), "gece", .0015, 2, M)
            for i, q in enumerate((-.25, .2, -.05)): yy = c + (1 - i) * .0145; kutu(K, Q(-.0166, yy, -.01), (.002, .0028, ic * .72), ("mavi", "kirmizi", "gri")[i], .0008, 1, M); kutu(K, Q(-.021, yy, q * ic), (.012, .0095, .012), "krem" if i < 2 else "gri", .002, 2, M)
            dugme(K, Q(-.0155, c, ic / 2 - .016), .0125, .013, "ust", M, 20, "gumus")
        elif n in ("dugme", "rolik"):
            m = s.get("dugme_say", 6); 
            for i in range(m): tus((i - (m - 1) / 2) * ic / m, c, ic / m - .004, .014, "kirmizi" if "dortlu" not in sira and "petek" not in sira and i == m // 2 else ("gumus" if n == "rolik" else "alt"))
        elif n == "dortlu":
            for i in range(5): tus((i - 2) * .036, c, .032 if i != 2 else .03, .015, "kirmizi" if i == 2 else "alt")
        elif n in ("saatler", "saat"):
            l = s.get("saatler", ["g_yag", "g_hararet", "g_amper"]) if n == "saatler" else ["saat"]; r = min(h / 2, ic / len(l) / 2 - .003)
            for i, a in enumerate(l):
                q = (i - (len(l) - 1) / 2) * ic / len(l); loft(K, [[tuple(Q(x, c + math.cos(a2) * rr, q + math.sin(a2) * rr)) for a2 in np.linspace(0, 2 * P, 32, endpoint=False)] for x, rr in ((-.010, r), (-.021, r), (-.023, r * .96), (-.0215, r * .88), (-.0165, r * .86))], pr, True); yazi("konsol_yazi" if n == "saatler" else "konsol_etiket", Q(-.0170, c, q), r * 1.76, r * 1.76, a, M)
        elif n == "goz":
            kutu(K, Q(-.0146, c, 0), (.003, h, ic), "gece", .003, 2, M); kutu(K, Q(-.018, c - h / 2 + .004, 0), (.012, .006, ic), "ust", .002, 2, M)
        elif n in ("harita", "kare", "dik", "genis"):
            w = min(ic, h * {"dik": .58, "genis": 3.7}.get(n, 1.78)); kutu(K, Q(-.0150, c, 0), (.005, h + .006, w + .012), "piyano", .002, 2, M); yazi("konsol_yazi", Q(-.0182, c, 0), w, h, n, M)
    if s.get("ayak"):   # vites tüneline inen parça
        a = Q(0, -boy / 2, 0); y1 = -.5; loft(K, [[(a.x + dx + t * .05, a.y + .01 + (y1 - a.y) * t, zc + z * (en / 2 + .006) * (1 - .12 * t)) for dx, z in ((.09, -1), (.002, -1), (-.006, -.93), (-.006, .93), (.002, 1), (.09, 1))] for t in (0, .3, .7, 1)], s.get("ayak_renk", "alt"), yon=(-1, 0, 0))
    if s.get("tablet"):   # konsolun üstünde duran ekran
        n, w, y = s["tablet"]; h = w / {"harita": 1.78, "kare": 1.78, "genis": 3.7}[n]; TM = EG(-10); c = Vector((yuz(zc, -.06) - .008, y, zc)); c.x = min(c.x, kesit(zc)[kir - 2][0] - .012); kutu(K, c + TM @ Vector((.007, 0, 0)), (.013, h + .016, w + .016), "piyano", .005, 3, TM); kutu(K, c + TM @ Vector((.03, -h * .3, 0)), (.05, h * .4, w * .4), "ust", .01, 2, TM); yazi("konsol_yazi", c + TM @ Vector((-.0006, 0, 0)), w, h, n, TM)
    if s.get("ustsaat"):   # konsolun tepesinde ek göstergeler
        l = s["ustsaat"]
        for i, a in enumerate(l):
            r = .03; c = Vector((-.02, .012 + r * .7, zc + (i - (len(l) - 1) / 2) * .072)); TM = Matrix.Rotation(-.25, 4, "Y") @ EG(-12)
            loft(K, [[tuple(c + TM @ Vector((x, math.cos(q) * rr, math.sin(q) * rr))) for q in np.linspace(0, 2 * P, 32, endpoint=False)] for x, rr in ((.05, .0005), (.05, r * .8), (.02, r * 1.02), (-.012, r * 1.05), (-.014, r), (-.012, r * .92), (-.002, r * .9))], "ust", True); yazi("konsol_yazi", c + TM @ Vector((-.003, 0, 0)), r * 1.8, r * 1.8, a, TM)
    # gösterge yuvası. Cam 22 derece yatıktır.
    sp = s.get("siper", "kemer")
    def kemer(w, h, n=36):
        r = []; e = {"kemer": .52, "kutu": .2, "yay": .8, "ikiz": .52, "genis": .3}.get(sp, .5)
        for i in range(n + 1):
            a = P * i / n; c, q = math.cos(a), math.sin(a); z = -w * math.copysign(abs(c) ** e, c); hh = h * abs(q) ** e
            if sp == "ikiz": hh *= .80 + .20 * abs(math.sin(min(1, abs(z) / w) * P * .98)) ** .6 if 0 < i < n else 1
            r.append(Vector((0, hh, z)))
        return r
    if sp in ("kemer", "kutu", "yay", "ikiz", "genis"):
        lst = [(.004, W - .004, H + .016, 1), (-.05, W - .001, H + .019, 1), (-.064, W + .004, H + .024, 1), (-.066, W + .010, H + .030, 1), (-.058, W + .015, H + .034, 1), (-.02, W + .02, H + .035, 1), (.05, W + .022, H + .022, 1), (.13, W + .014, H - .01, 1), (.2, W, H * .55, 1), (.27, W * .9, H * .2, 1)]
        if sp == "kutu": lst = [(.004, W - .004, H + .016, 1), (-.045, W - .002, H + .018, 1), (-.052, W + .002, H + .021, 1), (-.052, W + .012, H + .027, 1), (-.046, W + .016, H + .030, 1), (.06, W + .016, H + .026, 1), (.15, W + .012, H * .75, 1), (.24, W, H * .3, 1)]
        loft(K, [[tuple(T @ (p + Vector((x, -.028, 0)))) for p in kemer(w, h)] for x, w, h, _ in lst], s.get("siper_renk", "ust"), yon=(0, 1, 0))
        if s.get("dikis"):
            for z in np.arange(-W + .03, W - .03, .0135): kutu(K, T @ Vector((-.0485, H + .007, z)), (.0025, .0018, .0085), "dikis", 0, 1, T)
        kutu(K, T @ Vector((.012, 0, 0)), (.012, .15, W * 2 - .006), "gece", .002, 1, T); kutu(K, T @ Vector((-.022, -.078, 0)), (.06, .024, W * 2 + .02), "ust", .009, 3, T)
    elif sp == "tek":   # tek yuvarlak saat, krom halkalı
        r = .0775; loft(K, [[tuple(T @ Vector((x, math.cos(a) * q, math.sin(a) * q))) for a in np.linspace(0, 2 * P, 48, endpoint=False)] for x, q in ((.1, r * 1.12), (.01, r * 1.1), (-.006, r * 1.09), (-.011, r * 1.04), (-.008, r * .98), (.004, r * .965))], "krom", True); kutu(K, T @ Vector((.012, 0, 0)), (.006, r * 1.6, r * 1.6), "gece", .001, 1, T)
        loft(K, [[tuple(T @ Vector((x, math.cos(a) * q, math.sin(a) * q))) for a in np.linspace(-1.75, 1.75, 30)] for x, q in ((.0, r * 1.12), (-.03, r * 1.14), (-.036, r * 1.18), (-.02, r * 1.24), (.06, r * 1.2), (.16, r * .95), (.26, r * .5))], "ust", yon=(0, 1, 0))
    elif sp == "ekran":   # çerçevesiz, dikilen dijital ekran
        kutu(K, T @ Vector((.010, .0, 0)), (.014, .148, W * 2 + .012), "piyano", .006, 3, T); kutu(K, T @ Vector((.05, -.05, 0)), (.08, .06, W * 1.2), "ust", .012, 3, T); kutu(K, T @ Vector((-.004, -.080, 0)), (.03, .012, W * 2 + .012), pr, .004, 2, T)
    # direksiyon kolonu ve kollar
    Z = Vector((-.13, -.078, 0))
    loft(K, [[tuple(Z + Vector((x, math.sin(a) * q * .8 - (x + .05) * .3, math.cos(a) * q))) for a in np.linspace(0, 2 * P, 24, endpoint=False)] for x, q in ((-.03, .02), (-.03, .04), (-.02, .047), (.1, .052), (.2, .056))], "ust", True)
    for q in (-1, 1):
        a = Z + Vector((.02, -.01, q * .045)); b = a + Vector((-.012, .02, q * .13)); d = (b - a).normalized(); u = d.cross(Vector((1, 0, 0))).normalized(); w = d.cross(u); ince = s.get("kol_renk")
        loft(K, [[tuple(a + (b - a) * t + (u * math.cos(g) + w * math.sin(g) * .7) * (r * (.55 if ince and t > .3 and t < .8 else 1))) for g in np.linspace(0, 2 * P, 12, endpoint=False)] for t, r in ((0, .007), (.6, .006), (.64, .0105), (.95, .010), (1, .006), (1.005, .0004))], ince or "ust", True)

# ---------------------------------------------------------------- direksiyon: yüzü -x'e bakar
def direksiyon(k, s):
    s = {**dict(yari=.186, kalin=.0155, kol=[(90, .027, .017), (-90, .027, .017), (180, .03, .016)], gobek=(.056, .068, .62), kol_renk="ust", sus="gumus", tus=True, dikis=True, cember="deri", duz=False, delik=0, korna=False, tutma=.22), **s}
    D = "direksiyon"; RR = s["yari"]; kal = s["kalin"]
    def yarc(a):   # altı düz direksiyon
        c = -math.cos(a); return RR * (min(1, .80 / c) if s["duz"] and c > .80 else 1) if s["duz"] else RR
    rg = []
    for a in np.linspace(0, 2 * P, 72, endpoint=False):
        d = min(abs(((a - g + P) % (2 * P)) - P) for g in (P * .3, -P * .3)); t = 1 + s["tutma"] * math.exp(-(d / .16) ** 2); r = yarc(a)
        rg.append([(-math.sin(q) * kal * 1.06 * t, math.cos(a) * (r + math.cos(q) * kal * .92 * t), math.sin(a) * (r + math.cos(q) * kal * .92 * t)) for q in np.linspace(0, 2 * P, 14, endpoint=False)])
    loft(D, rg + [rg[0]], s["cember"], True)
    if s["dikis"]:
        for i in range(120):
            a = 2 * P * i / 120; r = yarc(a) - kal * .92; kutu(D, (0, math.cos(a) * r, math.sin(a) * r), (.0085 if i % 2 else .004, .0012, .0018), "dikis", 0, 1, Matrix.Rotation(a, 4, "X"))
    if s.get("isaret"): kutu(D, (0, RR, 0), (kal * 2.3, kal * 2.1, .016), s["isaret"], .004, 2)
    if s["korna"]:   # krom korna halkası
        r0 = RR * .62; loft(D, [[(-.012 + math.sin(q) * .003, math.cos(a) * (r0 + math.cos(q) * .003), math.sin(a) * (r0 + math.cos(q) * .003)) for q in np.linspace(0, 2 * P, 8, endpoint=False)] for a in np.linspace(P * .5, P * 1.5, 40)], "krom", True)
    gy, gz, us = s["gobek"]
    for ac, w0, w1 in s["kol"]:
        a = math.radians(ac); r0 = min(gy, gz) * .75; r1 = yarc(a) - kal * .5; MM = Matrix.Rotation(a, 4, "X"); cuk = lambda t: .0224 * (1 - t) ** 1.5; rr = []
        for t in np.linspace(0, 1, 9):
            r = r0 + (r1 - r0) * t; w = w0 + (w1 - w0) * t + (.012 * (1 - 4 * t * (1 - t)) if w1 > .01 else 0); x = cuk(t); rr.append([tuple(MM @ Vector(p)) for p in ((x - .009, r, -w), (x - .011, r, -w * .7), (x - .011, r, w * .7), (x - .009, r, w), (x + .004, r, w * .9), (x + .004, r, -w * .9))])
        loft(D, rr, s["kol_renk"], True, True, .0015)
        if s["sus"]: loft(D, [[tuple(MM @ Vector((cuk(t) - .0150 + (.004 if i in (0, 3) else 0), r0 + .012 + (r1 - r0 - .02) * t, (w0 + (w1 - w0) * t) * q))) for i, q in enumerate((-.62, -.58, .58, .62))] for t in np.linspace(.12, 1, 7)], s["sus"], yon=(-1, 0, 0))
        for i in range(s["delik"]):   # yarış direksiyonunun delikleri
            t = .42 + i * .5 / max(1, s["delik"]); rd = (w0 + (w1 - w0) * t) * (.5 - .06 * i); loft(D, [[tuple(MM @ Vector((x + cuk(t), r0 + (r1 - r0) * t + math.cos(q) * v, math.sin(q) * v))) for q in np.linspace(0, 2 * P, 20, endpoint=False)] for x, v in ((-.0112, rd * 1.15), (-.0135, rd * 1.08), (-.0118, rd), (-.0114, .0003))], "gece", True)
    gob = lambda x, t: [(x, (math.copysign(abs(math.cos(a)) ** us, math.cos(a)) * gy - .004) * t, math.copysign(abs(math.sin(a)) ** us, math.sin(a)) * gz * t) for a in np.linspace(0, 2 * P, 40, endpoint=False)]
    loft(D, [gob(*q) for q in ((.03, .8), (.012, .98), (-.002, 1.0), (-.012, .97), (-.019, .88), (-.0225, .7), (-.024, .4), (-.0245, .01))], s.get("gobek_renk", "deri"), True)
    r = s.get("amblem", .019); dugme(D, (-.0242, 0, 0), r * 1.12, .0035, "krom" if s["sus"] != "karbon" else "piyano", BIR, 32); yazi("direksiyon_etiket", (-.0281, 0, 0), r * 1.9, r * 1.9, "am_" + k, BIR)
    if s["tus"]:
        for q in (-1, 1):
            for i in range(3): kutu(D, (-.0085, .013 - .013 * i, q * (gz + .024)), (.006, .0095, .019), "piyano", .002, 2)
    if s.get("vites"):   # direksiyon arkasındaki vites kulakları
        for q in (-1, 1): kutu(D, (.018, .035, q * .115), (.004, .085, .03), s["vites"], .003, 2, Matrix.Rotation(-q * .25, 4, "X"))

def yazilar(node, L):
    me = bpy.data.meshes.new(node); v, f = [], []
    for q, _ in L: f.append(tuple(range(len(v), len(v) + 4))); v += [G(*p) for p in q]
    me.from_pydata(v, [], f); u = me.uv_layers.new()
    for i, (_, (a, b, c, e)) in enumerate(L):
        for j, t in enumerate(((a, b), (c, b), (c, e), (a, e))): u.data[i * 4 + j].uv = t
    o = bpy.data.objects.new(node, me); sc.collection.objects.link(o); me.materials.append(bpy.data.materials.new("yazi")); return o

OLCU = json.load(open(ROOT + "/tools/kokpit_olcu.json"))
for k in NE.split(","):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; PARTS.clear(); YAZI.clear(); s = CAR[k]; RENK.clear(); RENK.update(RENK0)
    for a, b in s.get("renk", {}).items(): RENK[a] = RENK0[b] if isinstance(b, str) else (b, 0, .6)
    konsol(k, s); direksiyon(k, s.get("teker", {}))
    sc.render.engine = "CYCLES"; sc.cycles.samples = 40; w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = .16; son = []
    for node, os_ in PARTS.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in os_: o.select_set(True)
        bpy.context.view_layer.objects.active = os_[0]; bpy.ops.object.join() if len(os_) > 1 else None; o = os_[0]; o.name = node; o.data.name = node
        m = bpy.data.materials.new("govde"); m.use_nodes = True; o.data.materials.clear(); o.data.materials.append(m); son.append(o)
        if node == "direksiyon": o.location = G(0, 5, 0)
    for o in son:
        me = o.data; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        ao = me.color_attributes.new("AO", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = ao; me.attributes.active_color_name = "AO"; bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        n = len(me.loops); q = np.zeros(n * 4, "f4"); me.color_attributes["AO"].data.foreach_get("color", q); c = np.zeros(n * 4, "f4"); me.color_attributes["Col"].data.foreach_get("color", c); q, c = q.reshape(-1, 4), c.reshape(-1, 4)
        c[:, :3] *= .12 + .88 * q[:, :1] ** 1.2; me.color_attributes["Col"].data.foreach_set("color", c.ravel()); me.color_attributes.remove(me.color_attributes["AO"]); me.attributes.active_color_name = "Col"; me.color_attributes.render_color_index = 0; o.location = (0, 0, 0)
    for n, l in YAZI.items(): yazilar(n, l)
    print("ÜÇGEN", k, [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in son], flush=True)
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=f"{OUT}/{k}.glb", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False, export_texcoords=True)
