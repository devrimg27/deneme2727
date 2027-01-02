#!/usr/bin/env python3
"""Oyundaki Türkçe yazılardan İngilizcesi eksik olanları bulur.
Kullanım: python3 tools/dil.py            eksikleri yazar, varsa 1 ile biter (GitHub her değişiklikte çalıştırır)
Yeni yazı ekleyince karşılığını dil/en.json dosyasına koy; çevrilmeyecekse (ad, plaka) aynısını yaz."""
import glob, json, os, re, sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
# Oyuncunun görmediği yazılar: ölçüm düzeni, ses ve sunucu araçları.
SKIP = ("lab", "sesli", "skid", "billing", "net", "kural", "dil", "soz", "konus", "kit", "ortam")
# Kodun kendi içinde kullandığı parçalar.
CODE = ("LAB|", "açılış", ", hafıza uyarısı", "Bip01", "res://", "user://", "shader_type", "%s, %d. dk, kademe", "Hurdadan Zirveye %s.png")
OWN = {"Teş", "Den", "aıoueiöü", "aıou", "ö", "ü", "İ", "ı", "34 USTA 34"}
TR = re.compile("[çğıöşüÇĞİÖŞÜâîû]")


def texts(path):
    t, i, out = open(path, encoding="utf8").read(), 0, []
    while i < len(t):
        c = t[i]
        if c == "#":
            while i < len(t) and t[i] != "\n":
                i += 1
        elif c in "\"'":
            q = c * 3 if t[i:i + 3] == c * 3 else c
            j, s = i + len(q), ""
            while t[j:j + len(q)] != q:
                if t[j] == "\\":
                    s += {"n": "\n", "t": "\t", '"': '"', "'": "'", "\\": "\\"}.get(t[j + 1], "\\" + t[j + 1])
                    j += 2
                else:
                    s += t[j]
                    j += 1
            out.append((s, t.count("\n", 0, i) + 1))
            i = j + len(q)
        else:
            i += 1
    return out


def main():
    en = json.load(open("dil/en.json", encoding="utf8"))
    low = {k.strip(" \n:.,!?…").lower() for k in en}
    bad = 0
    for p in sorted(glob.glob("scripts/*.gd")):
        name = os.path.basename(p)[:-3]
        if name in SKIP:
            continue
        for s, line in texts(p):
            if not TR.search(s) or s in en or s in OWN or s.startswith(CODE) or s.strip(" \n:.,!?…").lower() in low:
                continue
            bad += 1
            print("İngilizcesi yok  %s:%d  %r" % (p, line, s))
    print("dil.py: " + ("%d eksik" % bad if bad else "hepsinin İngilizcesi var (%d yazı)" % len(en)))
    return 1 if bad else 0


sys.exit(main())
