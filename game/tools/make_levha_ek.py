"""levha.jpg'nin alt yarısı: Yeni Şehir'in tabelaları (16-31. gözler).
python -I tools/make_levha_ek.py models/sehir/levha.jpg"""
import sys
from PIL import Image, ImageDraw, ImageFont
FD = "/usr/share/fonts/"; I = FD + "opentype/inter/Inter-ExtraBold.otf"; D = FD + "truetype/dejavu/DejaVuSans-Bold.ttf"
YES, MAV = "#005c3c", "#003a8c"
L = [("TAYFUN MOTORS", "#101114", "#e11d2e", 0), ("DEVLET HASTANESİ", "#f4f6f8", "#0b4aa2", 0), ("ÇINAR ORTAOKULU", "#8d1c22", "#ffffff", 0), ("YENİ ŞEHİR STADI", "#0f2747", "#ffffff", 0),
     ("YENİ ŞEHİR LİMANI", "#123a5c", "#ffffff", 0), ("BALIK HALİ", "#0c6c8c", "#ffffff", 0), ("YENİ ŞEHİR  →", YES, "#ffffff", 1), ("LİMAN  ↑", YES, "#ffffff", 1),
     ("STADYUM  ↑", MAV, "#ffffff", 1), ("HASTANE  →", MAV, "#ffffff", 1), ("TEPE VİLLALARI  ↑", MAV, "#ffffff", 1), ("SAAT KULESİ  →", MAV, "#ffffff", 1),
     ("KUZEY DENİZCİLİK", "#17375e", "#ffffff", 0), ("ACİL", "#c4161c", "#ffffff", 0), ("GİŞE", "#0f2747", "#f5b81c", 0), ("HOŞ GELDİNİZ", YES, "#ffffff", 0)]
old = Image.open(sys.argv[1]).convert("RGB").crop((0, 0, 2048, 1024)); o = Image.new("RGB", (2048, 2048)); o.paste(old, (0, 0))
for i, (t, bg, fg, frame) in enumerate(L):
    im = Image.new("RGB", (1024, 128), bg); d = ImageDraw.Draw(im); s = 96
    while True:
        f = ImageFont.truetype(D if frame else I, s); b = d.textbbox((0, 0), t, font=f)
        if b[2] - b[0] < 900: break
        s -= 3
    if frame: d.rounded_rectangle((10, 10, 1013, 117), 14, outline="white", width=5)
    d.text((512 - (b[0] + b[2]) / 2, 64 - (b[1] + b[3]) / 2), t, font=f, fill=fg); o.paste(im, (i % 2 * 1024, 1024 + i // 2 * 128))
o.save(sys.argv[1], quality=93)
